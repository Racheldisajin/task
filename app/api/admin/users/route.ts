import { NextRequest, NextResponse } from 'next/server';
import bcrypt from 'bcryptjs';
import { getSessionUser } from '@/lib/api-auth';
import { query } from '@/lib/db';
import { hasWorkspaceAdminAccess } from '@/lib/workspace-permissions';
import { getRequestWorkspaceContext } from '@/lib/workspace-context';
import { WorkspaceModel } from '@/models/WorkspaceModel';
import { ensureUniqueUsername, generateUsernameFromFullName, syncUsernameAcrossTables } from '@/lib/user-admin';

function isTruthy(value: any) {
  return value === true || value === 1 || value === '1' || value === 'true' || value === 'yes';
}

async function resolvePrimaryWorkspaceOrganization(workspaceId: string | null | undefined) {
  if (!workspaceId) return null;
  const rows = await query<any[]>(
    `
      SELECT unit_name
      FROM organizational_units
      WHERE workspace_id = ?
        AND is_active = 1
        AND unit_type = 'company'
      ORDER BY level ASC, id ASC
      LIMIT 1
    `,
    [workspaceId]
  );
  return rows[0]?.unit_name || null;
}

async function syncPrimaryAssignmentFromJobPosition(params: {
  workspaceId: string | null | undefined;
  username: string;
  jobPosition?: string | null;
  assignedBy: string;
}) {
  const workspaceId = params.workspaceId;
  const jobPosition = String(params.jobPosition || '').trim();
  if (!workspaceId || !jobPosition) return false;

  const units = await query<any[]>(
    `
      SELECT id, unit_name, unit_type
      FROM organizational_units
      WHERE workspace_id = ?
        AND is_active = 1
        AND LOWER(TRIM(unit_name)) = LOWER(TRIM(?))
      ORDER BY
        CASE WHEN unit_type = 'company' THEN 0 ELSE 1 END,
        level ASC,
        id ASC
      LIMIT 1
    `,
    [workspaceId, jobPosition]
  );

  if (units.length === 0) return false;

  const unit = units[0];
  const organizationName = await resolvePrimaryWorkspaceOrganization(workspaceId);
  const assignmentRole = String(unit.unit_type || '').toLowerCase() === 'company' ? 'owner' : 'staff';

  await query('UPDATE org_unit_staff SET is_primary = FALSE WHERE username = ?', [params.username]);
  await query(
    `
      INSERT INTO org_unit_staff (org_unit_id, username, role, is_primary, assigned_by, assigned_at)
      VALUES (?, ?, ?, 1, ?, NOW())
      ON DUPLICATE KEY UPDATE
        role = VALUES(role),
        is_primary = 1,
        assigned_by = VALUES(assigned_by),
        assigned_at = NOW()
    `,
    [unit.id, params.username, assignmentRole, params.assignedBy]
  );
  await query(
    `
      UPDATE users
      SET job_position = ?, organization = COALESCE(?, organization), updated_at = NOW()
      WHERE username = ?
    `,
    [unit.unit_name, organizationName, params.username]
  );

  return true;
}

async function syncActiveWorkspaceMembership(workspaceId: string | null | undefined, username: string, role?: string | null) {
  if (!workspaceId) return;

  const existing = await query<any[]>(
    'SELECT role FROM workspace_members WHERE workspace_id = ? AND username = ? LIMIT 1',
    [workspaceId, username]
  );
  const currentRole = String(existing[0]?.role || 'member').toLowerCase();
  const nextRole = String(role || currentRole || 'member').toLowerCase();
  const workspaceRole = nextRole === 'admin'
    ? 'admin'
    : nextRole === 'owner'
      ? 'owner'
      : nextRole === 'manager'
        ? 'manager'
        : nextRole === 'guest'
          ? 'guest'
          : 'member';

  await WorkspaceModel.addMember({
    workspaceId,
    username,
    role: workspaceRole,
    isPrimary: true,
    joinedBy: username
  });
  await WorkspaceModel.ensurePrimaryMember(workspaceId, username);

  if (workspaceRole === 'owner') {
    await query('UPDATE workspaces SET owner_username = ?, updated_at = NOW() WHERE workspace_id = ?', [username, workspaceId]);
  }
}

/** GET /api/admin/users - list users in the active workspace or all active users for superadmin scope */
export async function GET(req: NextRequest) {
  const user = await getSessionUser(req);
  const workspaceContext = await getRequestWorkspaceContext(req);
  if (!hasWorkspaceAdminAccess(user as any, workspaceContext.activeWorkspace)) {
    return NextResponse.json({ success: false, error: 'Admin access required' }, { status: 403 });
  }

  const activeWorkspaceId = workspaceContext.activeWorkspace?.workspace_id || null;
  const users = activeWorkspaceId
    ? await query<any[]>(`
        SELECT DISTINCT
          u.username, u.full_name, u.email, u.avatar, u.role,
          u.is_active, u.phone, u.job_position, u.organization,
          u.employee_id, u.created_at, u.updated_at,
          wm.role AS workspace_role,
          COALESCE(primary_unit.unit_name, u.job_position) AS primary_job_position,
          COALESCE(primary_company.unit_name, u.organization) AS primary_organization
        FROM workspace_members wm
        JOIN users u ON u.username = wm.username
        LEFT JOIN org_unit_staff primary_staff
          ON primary_staff.username = u.username
         AND primary_staff.is_primary = 1
        LEFT JOIN organizational_units primary_unit
          ON primary_unit.id = primary_staff.org_unit_id
         AND primary_unit.is_active = 1
         AND primary_unit.workspace_id = ?
        LEFT JOIN organizational_units primary_company
          ON primary_company.workspace_id = ?
         AND primary_company.is_active = 1
         AND primary_company.unit_type = 'company'
         AND primary_company.unit_code = TRIM(BOTH '/' FROM SUBSTRING_INDEX(primary_unit.path, '/', 2))
        WHERE wm.workspace_id = ?
        ORDER BY u.full_name ASC, u.username ASC
      `, [activeWorkspaceId, activeWorkspaceId, activeWorkspaceId])
    : await query<any[]>(`
        SELECT
          username, full_name, email, avatar, role, is_active, phone,
          job_position, organization, employee_id, created_at, updated_at,
          NULL AS workspace_role,
          job_position AS primary_job_position,
          organization AS primary_organization
        FROM users ORDER BY full_name ASC
      `);

  return NextResponse.json({ success: true, users });
}

/** POST /api/admin/users - create new user/employee */
export async function POST(req: NextRequest) {
  const user = await getSessionUser(req);
  const workspaceContext = await getRequestWorkspaceContext(req);
  if (!hasWorkspaceAdminAccess(user as any, workspaceContext.activeWorkspace)) {
    return NextResponse.json({ success: false, error: 'Admin access required' }, { status: 403 });
  }
  const adminUser = user!;

  const body = await req.json().catch(() => ({}));
  const full_name = String(body?.full_name || '').trim();
  const email = body?.email ? String(body.email).trim() : null;
  const phone = body?.phone ? String(body.phone).trim() : null;
  const role = String(body?.role || 'user').trim().toLowerCase() === 'admin' ? 'admin' : 'user';
  const password = String(body?.password || '').trim();
  const is_active = body?.is_active === undefined ? 1 : (isTruthy(body?.is_active) ? 1 : 0);
  const job_position = body?.job_position ? String(body.job_position).trim() : null;
  const organization = body?.organization ? String(body.organization).trim() : null;
  const employee_id = body?.employee_id ? String(body.employee_id).trim() : null;
  const workspace_role = String(body?.workspace_role || role).trim().toLowerCase();
  const requestedWorkspaceId = body?.workspace_id ? String(body.workspace_id).trim() : '';

  let username = String(body?.username || '').trim();
  if (!username && full_name) {
    username = generateUsernameFromFullName(full_name);
  }
  username = await ensureUniqueUsername(username || 'user');

  if (!username || !full_name || !password) {
    return NextResponse.json({ success: false, error: 'username, password, and full_name are required' }, { status: 400 });
  }

  const existing = await query<any[]>('SELECT id FROM users WHERE username = ? LIMIT 1', [username]);
  if (existing.length > 0) {
    return NextResponse.json({ success: false, error: 'Username already exists' }, { status: 400 });
  }

  if (email) {
    const existingEmail = await query<any[]>('SELECT id FROM users WHERE email = ? LIMIT 1', [email]);
    if (existingEmail.length > 0) {
      return NextResponse.json({ success: false, error: 'Email already in use' }, { status: 400 });
    }
  }

  const accessibleWorkspaces = await WorkspaceModel.getUserWorkspaces(adminUser.username);
  const targetWorkspace = requestedWorkspaceId
    ? accessibleWorkspaces.find(ws => ws.workspace_id === requestedWorkspaceId) || null
    : workspaceContext.activeWorkspace || accessibleWorkspaces[0] || null;

  if (!targetWorkspace?.workspace_id) {
    return NextResponse.json({ success: false, error: 'Workspace target tidak ditemukan' }, { status: 400 });
  }

  if (targetWorkspace.role !== 'owner' && targetWorkspace.role !== 'admin') {
    return NextResponse.json({ success: false, error: 'Anda tidak punya izin admin di workspace tersebut' }, { status: 403 });
  }

  const hashedPassword = await bcrypt.hash(password, 10);
  await query(
    `INSERT INTO users (
      username, password, full_name, email, phone, job_position, organization, employee_id, role, is_active
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [username, hashedPassword, full_name, email, phone, job_position, organization, employee_id, role, is_active]
  );

  const activeWorkspaceId = targetWorkspace.workspace_id;
  const workspaceRecord = await WorkspaceModel.getWorkspaceById(activeWorkspaceId);
  const targetOrganization = organization || workspaceRecord?.name || workspaceContext.activeWorkspace?.name || null;

  await syncActiveWorkspaceMembership(activeWorkspaceId, username, workspace_role || role);
  await syncPrimaryAssignmentFromJobPosition({
    workspaceId: activeWorkspaceId,
    username,
    jobPosition: job_position,
    assignedBy: adminUser.username
  });

  if (targetOrganization && !job_position) {
    await query(
      `UPDATE users
       SET organization = COALESCE(?, organization),
           updated_at = NOW()
       WHERE username = ?`,
      [targetOrganization, username]
    );
  }

  try {
    const agentId = `agent_${username}_${Date.now()}`;
    const agentName = `${full_name}'s AI Assistant`;

    await query(
      `INSERT INTO ai_agents (agent_id, workspace_id, name, role, system_prompt, model, is_personal, owner_username, created_by, is_active, created_at)
       VALUES (?, ?, ?, ?, ?, ?, 1, ?, ?, 1, NOW())`,
      [agentId, activeWorkspaceId, agentName, 'Personal Assistant', `You are a personal AI assistant for ${full_name}.`, 'openai/gpt-oss-20b', username, adminUser.username]
    );
  } catch (aiErr) {
    console.error('Failed to create personal AI assistant:', aiErr);
  }

  return NextResponse.json({ success: true, message: 'User created successfully with personal AI assistant', username });
}

/** PUT /api/admin/users - update any user */
export async function PUT(req: NextRequest) {
  const user = await getSessionUser(req);
  const workspaceContext = await getRequestWorkspaceContext(req);
  if (!hasWorkspaceAdminAccess(user as any, workspaceContext.activeWorkspace)) {
    return NextResponse.json({ success: false, error: 'Admin access required' }, { status: 403 });
  }
  const adminUser = user!;

  const body = await req.json().catch(() => ({}));
  const current_username = String(body?.current_username || body?.username || '').trim();
  const requestedUsername = String(body?.new_username || body?.username || '').trim();
  const full_name = body?.full_name !== undefined ? String(body.full_name || '').trim() : undefined;
  const email = body?.email !== undefined ? String(body.email || '').trim() : undefined;
  const avatar = body?.avatar !== undefined ? String(body.avatar || '').trim() : undefined;
  const role = body?.role !== undefined ? (String(body.role).trim().toLowerCase() === 'admin' ? 'admin' : 'user') : undefined;
  const is_active = body?.is_active !== undefined ? (isTruthy(body.is_active) ? 1 : 0) : undefined;
  const phone = body?.phone !== undefined ? String(body.phone || '').trim() : undefined;
  const job_position = body?.job_position !== undefined ? String(body.job_position || '').trim() : undefined;
  const organization = body?.organization !== undefined ? String(body.organization || '').trim() : undefined;
  const employee_id = body?.employee_id !== undefined ? String(body.employee_id || '').trim() : undefined;
  const workspace_role = body?.workspace_role !== undefined ? String(body.workspace_role || '').trim().toLowerCase() : undefined;
  const password = body?.password ? String(body.password).trim() : '';
  const activeWorkspaceId = workspaceContext.activeWorkspace?.workspace_id || null;

  if (!current_username) return NextResponse.json({ success: false, error: 'current_username required' }, { status: 400 });

  const existing = await query<any[]>('SELECT * FROM users WHERE username = ? LIMIT 1', [current_username]);
  if (existing.length === 0) {
    return NextResponse.json({ success: false, error: 'User not found' }, { status: 404 });
  }

  let nextUsername = current_username;
  if (requestedUsername && requestedUsername !== current_username) {
    nextUsername = await ensureUniqueUsername(requestedUsername, current_username);
  } else if (!requestedUsername && full_name && body?.autogenerate_username === true) {
    nextUsername = await ensureUniqueUsername(generateUsernameFromFullName(full_name), current_username);
  }

  const updates: string[] = [];
  const values: any[] = [];

  if (nextUsername !== current_username) {
    updates.push('username = ?');
    values.push(nextUsername);
  }
  if (full_name !== undefined) { updates.push('full_name = ?'); values.push(full_name || null); }
  if (email !== undefined) { updates.push('email = ?'); values.push(email || null); }
  if (avatar !== undefined) { updates.push('avatar = ?'); values.push(avatar || null); }
  if (role !== undefined) { updates.push('role = ?'); values.push(role); }
  if (is_active !== undefined) { updates.push('is_active = ?'); values.push(is_active); }
  if (phone !== undefined) { updates.push('phone = ?'); values.push(phone || null); }
  if (job_position !== undefined) { updates.push('job_position = ?'); values.push(job_position || null); }
  if (organization !== undefined) { updates.push('organization = ?'); values.push(organization || null); }
  if (employee_id !== undefined) { updates.push('employee_id = ?'); values.push(employee_id || null); }
  if (password) {
    updates.push('password = ?');
    values.push(await bcrypt.hash(password, 10));
  }

  if (updates.length > 0) {
    updates.push('updated_at = NOW()');
    values.push(current_username);
    await query(`UPDATE users SET ${updates.join(', ')} WHERE username = ?`, values);
  }

  if (nextUsername !== current_username) {
    await syncUsernameAcrossTables(current_username, nextUsername);
  }

  if (activeWorkspaceId) {
    await syncActiveWorkspaceMembership(activeWorkspaceId, nextUsername, workspace_role || role);
    if (job_position !== undefined && job_position) {
      await syncPrimaryAssignmentFromJobPosition({
        workspaceId: activeWorkspaceId,
        username: nextUsername,
        jobPosition: job_position,
        assignedBy: adminUser.username
      });
    }
  }

  return NextResponse.json({ success: true, message: 'User updated successfully', username: nextUsername });
}

/** DELETE /api/admin/users - deactivate or hard delete */
export async function DELETE(req: NextRequest) {
  const user = await getSessionUser(req);
  const workspaceContext = await getRequestWorkspaceContext(req);
  if (!hasWorkspaceAdminAccess(user as any, workspaceContext.activeWorkspace)) {
    return NextResponse.json({ success: false, error: 'Admin access required' }, { status: 403 });
  }

  const { searchParams } = new URL(req.url);
  const username = String(searchParams.get('username') || '').trim();
  const hardDelete = isTruthy(searchParams.get('hard'));

  if (!username) {
    return NextResponse.json({ success: false, error: 'username is required' }, { status: 400 });
  }

  await query('DELETE FROM workspace_members WHERE username = ?', [username]);
  await query('DELETE FROM user_roles WHERE username = ?', [username]);
  await query('DELETE FROM user_agent_assignments WHERE username = ?', [username]);
  await query('DELETE FROM org_unit_staff WHERE username = ?', [username]);
  await query('DELETE FROM chat_members WHERE username = ?', [username]).catch(() => {});
  await query('DELETE FROM notifications WHERE username = ?', [username]).catch(() => {});
  await query('UPDATE workspaces SET owner_username = NULL WHERE owner_username = ?', [username]).catch(() => {});
  await query('UPDATE ai_agents SET owner_username = NULL WHERE owner_username = ?', [username]).catch(() => {});
  await query('UPDATE ai_agents SET created_by = NULL WHERE created_by = ?', [username]).catch(() => {});

  if (hardDelete) {
    await query('DELETE FROM users WHERE username = ?', [username]);
    return NextResponse.json({ success: true, message: 'User deleted permanently' });
  }

  await query('UPDATE users SET is_active = 0, updated_at = NOW() WHERE username = ?', [username]);
  return NextResponse.json({ success: true, message: 'User deactivated successfully' });
}

import { NextRequest, NextResponse } from 'next/server';
import bcrypt from 'bcryptjs';
import { getSessionUser } from '@/lib/api-auth';
import { query } from '@/lib/db';
import { isPlatformSuperAdminUser } from '@/lib/workspace-permissions';
import { ensureUniqueUsername, generateUsernameFromFullName, syncUsernameAcrossTables } from '@/lib/user-admin';
import { WorkspaceModel } from '@/models/WorkspaceModel';

function isTruthy(value: string | null) {
  return ['1', 'true', 'yes', 'on'].includes(String(value || '').toLowerCase());
}

async function syncSuperAdminWorkspaceAssignment(params: {
  workspaceId?: string | null;
  username: string;
  role?: string | null;
  workspaceRole?: string | null;
  jobPosition?: string | null;
  organization?: string | null;
  assignedBy: string;
}) {
  const workspaceId = String(params.workspaceId || '').trim();
  const jobPosition = String(params.jobPosition || '').trim();
  if (!workspaceId) return;

  await WorkspaceModel.addMember({
    workspaceId,
    username: params.username,
    role: String(params.workspaceRole || params.role || 'member').toLowerCase() === 'owner'
      ? 'owner'
      : String(params.workspaceRole || params.role || 'member').toLowerCase() === 'admin'
        ? 'admin'
        : String(params.workspaceRole || params.role || 'member').toLowerCase() === 'manager'
          ? 'manager'
          : String(params.workspaceRole || params.role || 'member').toLowerCase() === 'guest'
            ? 'guest'
            : 'member',
    isPrimary: true,
    joinedBy: params.assignedBy,
  });
  await WorkspaceModel.ensurePrimaryMember(workspaceId, params.username);

  if (jobPosition) {
    const unitRows = await query<any[]>(`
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
    `, [workspaceId, jobPosition]);

    if (unitRows.length > 0) {
      const unit = unitRows[0];
      await query('UPDATE org_unit_staff SET is_primary = FALSE WHERE username = ?', [params.username]);
      await query(`
        INSERT INTO org_unit_staff (org_unit_id, username, role, is_primary, assigned_by, assigned_at)
        VALUES (?, ?, ?, TRUE, ?, NOW())
        ON DUPLICATE KEY UPDATE
          role = VALUES(role),
          is_primary = VALUES(is_primary),
          assigned_by = VALUES(assigned_by),
          assigned_at = NOW()
      `, [unit.id, params.username, unit.unit_type === 'company' ? 'owner' : 'staff', params.assignedBy]);

      const workspaceRow = await WorkspaceModel.getWorkspaceById(workspaceId);
      await query(`
        UPDATE users
        SET job_position = ?, organization = COALESCE(?, organization), updated_at = NOW()
        WHERE username = ?
      `, [unit.unit_name, workspaceRow?.name || params.organization || null, params.username]);
    }
  }
}

async function cleanupUserLinks(username: string) {
  await query('DELETE FROM workspace_members WHERE username = ?', [username]);
  await query('DELETE FROM user_roles WHERE username = ?', [username]);
  await query('DELETE FROM user_agent_assignments WHERE username = ?', [username]);
  await query('DELETE FROM org_unit_staff WHERE username = ?', [username]);
  await query('DELETE FROM chat_members WHERE username = ?', [username]).catch(() => {});
  await query('DELETE FROM notifications WHERE username = ?', [username]).catch(() => {});
  await query('UPDATE workspaces SET owner_username = NULL WHERE owner_username = ?', [username]).catch(() => {});
  await query('UPDATE ai_agents SET owner_username = NULL WHERE owner_username = ?', [username]).catch(() => {});
  await query('UPDATE ai_agents SET created_by = NULL WHERE created_by = ?', [username]).catch(() => {});
}

/** GET /api/super-admin/users */
export async function GET(req: NextRequest) {
  const user = await getSessionUser(req);
  if (!isPlatformSuperAdminUser(user as any)) {
    return NextResponse.json({ success: false, error: 'Super admin access required' }, { status: 403 });
  }
  const actorUsername = user?.username || 'superadmin';

  const includePassword = isTruthy(new URL(req.url).searchParams.get('include_password'));
  const users = await query<any[]>(`
    SELECT
      u.id,
      u.username,
      u.full_name,
      u.email,
      u.phone,
      u.avatar,
      u.employee_id,
      u.job_position,
      u.organization,
      COALESCE(primary_wm.workspace_id, owned_ws.workspace_id, NULL) AS primary_workspace_id,
      COALESCE(primary_ws.name, owned_ws.name, NULL) AS primary_workspace_name,
      COALESCE(primary_wm.role, CASE WHEN owned_ws.workspace_id IS NOT NULL THEN 'owner' ELSE NULL END) AS workspace_role,
      u.role,
      u.is_active,
      u.created_at,
      u.updated_at
      ${includePassword ? ', u.password AS password_hash' : ''}
    FROM users u
    LEFT JOIN workspace_members primary_wm
      ON primary_wm.username = u.username
     AND primary_wm.is_primary = 1
    LEFT JOIN workspaces primary_ws
      ON primary_ws.workspace_id = primary_wm.workspace_id
    LEFT JOIN workspaces owned_ws
      ON LOWER(COALESCE(owned_ws.owner_username, '')) = LOWER(u.username)
     AND owned_ws.is_active = 1
    ORDER BY u.created_at DESC
  `);

  return NextResponse.json({ success: true, data: users });
}

/** POST /api/super-admin/users */
export async function POST(req: NextRequest) {
  const user = await getSessionUser(req);
  if (!isPlatformSuperAdminUser(user as any)) {
    return NextResponse.json({ success: false, error: 'Super admin access required' }, { status: 403 });
  }
  const actorUsername = user?.username || 'superadmin';

  const body = await req.json().catch(() => ({}));
  const full_name = String(body?.full_name || '').trim();
  const email = body?.email ? String(body.email).trim() : null;
  const phone = body?.phone ? String(body.phone).trim() : null;
  const password = String(body?.password || '').trim();
  const role = String(body?.role || 'user').trim().toLowerCase() === 'admin' ? 'admin' : 'user';
  const is_active = body?.is_active === false || body?.is_active === 0 || String(body?.is_active) === '0' ? 0 : 1;
  const workspace_role = String(body?.workspace_role || role).trim().toLowerCase();
  const workspace_id = body?.workspace_id ? String(body.workspace_id).trim() : '';
  const job_position = body?.job_position ? String(body.job_position).trim() : null;
  const organization = body?.organization ? String(body.organization).trim() : null;

  let username = String(body?.username || '').trim();
  if (!username && full_name) {
    username = generateUsernameFromFullName(full_name);
  }
  username = await ensureUniqueUsername(username || 'user');

  if (!full_name || !password) {
    return NextResponse.json({ success: false, error: 'full_name and password are required' }, { status: 400 });
  }

  const existingUsername = await query<any[]>('SELECT id FROM users WHERE username = ? LIMIT 1', [username]);
  if (existingUsername.length > 0) {
    return NextResponse.json({ success: false, error: 'Username already exists' }, { status: 400 });
  }

  if (email) {
    const existingEmail = await query<any[]>('SELECT id FROM users WHERE email = ? LIMIT 1', [email]);
    if (existingEmail.length > 0) {
      return NextResponse.json({ success: false, error: 'Email already exists' }, { status: 400 });
    }
  }

  const hashedPassword = await bcrypt.hash(password, 10);

  await query(
    `INSERT INTO users (
      username, password, full_name, email, phone, job_position, organization, role, is_active
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [username, hashedPassword, full_name, email, phone, job_position, organization, role, is_active]
  );

  if (workspace_id) {
    await syncSuperAdminWorkspaceAssignment({
      workspaceId: workspace_id,
      username,
      role,
      workspaceRole: workspace_role,
      jobPosition: job_position,
      organization,
      assignedBy: actorUsername,
    });
  }

  return NextResponse.json({ success: true, message: 'User created successfully', username });
}

/** PUT /api/super-admin/users */
export async function PUT(req: NextRequest) {
  const user = await getSessionUser(req);
  if (!isPlatformSuperAdminUser(user as any)) {
    return NextResponse.json({ success: false, error: 'Super admin access required' }, { status: 403 });
  }
  const actorUsername = user?.username || 'superadmin';

  const body = await req.json().catch(() => ({}));
  const current_username = String(body?.current_username || body?.username || '').trim();
  const next_username_input = body?.new_username ?? body?.username;
  const full_name = body?.full_name !== undefined ? String(body.full_name).trim() : undefined;
  const email = body?.email !== undefined ? String(body.email || '').trim() : undefined;
  const phone = body?.phone !== undefined ? String(body.phone || '').trim() : undefined;
  const role = body?.role !== undefined ? (String(body.role).trim().toLowerCase() === 'admin' ? 'admin' : 'user') : undefined;
  const is_active = body?.is_active !== undefined ? (body.is_active ? 1 : 0) : undefined;
  const workspace_role = body?.workspace_role !== undefined ? String(body.workspace_role).trim().toLowerCase() : undefined;
  const password = body?.password ? String(body.password).trim() : '';
  const workspace_id = body?.workspace_id !== undefined ? String(body.workspace_id || '').trim() : undefined;
  const job_position = body?.job_position !== undefined ? String(body.job_position || '').trim() : undefined;
  const organization = body?.organization !== undefined ? String(body.organization || '').trim() : undefined;

  if (!current_username) {
    return NextResponse.json({ success: false, error: 'current_username is required' }, { status: 400 });
  }

  const currentUserRows = await query<any[]>('SELECT username, full_name, email, phone, role, is_active FROM users WHERE username = ? LIMIT 1', [current_username]);
  const currentUser = currentUserRows[0];
  if (!currentUser) {
    return NextResponse.json({ success: false, error: 'User not found' }, { status: 404 });
  }

  let nextUsername = current_username;
  const requestedUsername = String(next_username_input || '').trim();
  if (requestedUsername && requestedUsername !== current_username) {
    nextUsername = await ensureUniqueUsername(requestedUsername, current_username);
  }

  const updates: string[] = [];
  const values: any[] = [];

  if (nextUsername !== current_username) {
    updates.push('username = ?');
    values.push(nextUsername);
  }
  if (full_name !== undefined) {
    updates.push('full_name = ?');
    values.push(full_name || null);
  }
  if (email !== undefined) {
    updates.push('email = ?');
    values.push(email || null);
  }
  if (phone !== undefined) {
    updates.push('phone = ?');
    values.push(phone || null);
  }
  if (job_position !== undefined) {
    updates.push('job_position = ?');
    values.push(job_position || null);
  }
  if (organization !== undefined) {
    updates.push('organization = ?');
    values.push(organization || null);
  }
  if (role !== undefined) {
    updates.push('role = ?');
    values.push(role);
  }
  if (is_active !== undefined) {
    updates.push('is_active = ?');
    values.push(is_active);
  }
  if (password) {
    const hashedPassword = await bcrypt.hash(password, 10);
    updates.push('password = ?');
    values.push(hashedPassword);
  }

  if (updates.length === 0 && !workspace_role) {
    return NextResponse.json({ success: false, error: 'No changes provided' }, { status: 400 });
  }

  if (updates.length > 0) {
    updates.push('updated_at = NOW()');
    values.push(current_username);
    await query(`UPDATE users SET ${updates.join(', ')} WHERE username = ?`, values);
  }

  if (nextUsername !== current_username) {
    await syncUsernameAcrossTables(current_username, nextUsername);
  }

  if (workspace_id) {
    await syncSuperAdminWorkspaceAssignment({
      workspaceId: workspace_id,
      username: nextUsername,
      role: role || currentUser.role,
      workspaceRole: workspace_role,
      jobPosition: job_position,
      organization,
      assignedBy: actorUsername,
    });
  }

  return NextResponse.json({ success: true, message: 'User updated successfully', username: nextUsername });
}

/** DELETE /api/super-admin/users */
export async function DELETE(req: NextRequest) {
  const user = await getSessionUser(req);
  if (!isPlatformSuperAdminUser(user as any)) {
    return NextResponse.json({ success: false, error: 'Super admin access required' }, { status: 403 });
  }

  const { searchParams } = new URL(req.url);
  const username = String(searchParams.get('username') || '').trim();
  const hardDelete = isTruthy(searchParams.get('hard'));

  if (!username) {
    return NextResponse.json({ success: false, error: 'username is required' }, { status: 400 });
  }

  if (hardDelete) {
    await cleanupUserLinks(username);
    await query('DELETE FROM users WHERE username = ?', [username]);
    return NextResponse.json({ success: true, message: 'User deleted permanently' });
  }

  await cleanupUserLinks(username);
  await query('UPDATE users SET is_active = 0, updated_at = NOW() WHERE username = ?', [username]);
  return NextResponse.json({ success: true, message: 'User deactivated successfully' });
}

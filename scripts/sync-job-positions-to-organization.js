const mysql = require('mysql2/promise');
require('dotenv').config();

function normalizeUnitCode(source) {
  return String(source || '')
    .trim()
    .toUpperCase()
    .replace(/\s+/g, '_')
    .replace(/[^A-Z0-9_]/g, '')
    .replace(/^_+|_+$/g, '') || 'UNIT';
}

async function makeUniqueUnitCode(connection, baseCode) {
  const [existing] = await connection.execute(`
    SELECT id
    FROM organizational_units
    WHERE unit_code = ?
    LIMIT 1
  `, [baseCode]);

  if (existing.length === 0) return baseCode;

  let suffix = 2;
  while (suffix < 1000) {
    const candidate = `${baseCode}_${suffix}`;
    const [rows] = await connection.execute(`
      SELECT id
      FROM organizational_units
      WHERE unit_code = ?
      LIMIT 1
    `, [candidate]);
    if (rows.length === 0) return candidate;
    suffix++;
  }

  return `${baseCode}_${Date.now()}`;
}

async function resolveCompanyNameFromPath(connection, path, fallbackOrganization, workspaceId) {
  const [fallbackCompany] = await connection.execute(workspaceId ? `
    SELECT unit_name
    FROM organizational_units
    WHERE unit_type = 'company' AND is_active = 1 AND workspace_id = ?
    ORDER BY level ASC, id ASC
    LIMIT 1
  ` : `
    SELECT unit_name
    FROM organizational_units
    WHERE unit_type = 'company' AND is_active = 1
    ORDER BY level ASC, id ASC
    LIMIT 1
  `, workspaceId ? [workspaceId] : []);

  const fallbackName = fallbackOrganization || fallbackCompany[0]?.unit_name || 'Unknown Company';
  const pathParts = String(path || '').split('/').filter((part) => part.trim() !== '');
  if (pathParts.length === 0) return fallbackName;

  const placeholders = pathParts.map(() => '?').join(',');
  const [pathUnits] = await connection.execute(workspaceId ? `
    SELECT id, unit_code, unit_name, unit_type, level
    FROM organizational_units
    WHERE is_active = 1
      AND workspace_id = ?
      AND (unit_code IN (${placeholders}) OR id IN (${placeholders}))
  ` : `
    SELECT id, unit_code, unit_name, unit_type, level
    FROM organizational_units
    WHERE is_active = 1
      AND (unit_code IN (${placeholders}) OR id IN (${placeholders}))
  `, workspaceId ? [workspaceId, ...pathParts, ...pathParts] : [...pathParts, ...pathParts]);

  const byCode = new Map(pathUnits.map((unit) => [String(unit.unit_code), unit]));
  const byId = new Map(pathUnits.map((unit) => [String(unit.id), unit]));
  const orderedUnits = pathParts
    .map((part) => byCode.get(part) || byId.get(part))
    .filter(Boolean);

  const companyUnit =
    [...orderedUnits].reverse().find((unit) => unit.unit_type === 'company' && Number(unit.level) > 0) ||
    [...orderedUnits].reverse().find((unit) => unit.unit_type === 'company' && Number(unit.level) === 0);
  return companyUnit?.unit_name || fallbackName;
}

async function ensureWorkspaceRootUnit(connection, workspaceId, workspaceName, createdBy) {
  const normalizedCode = String(workspaceId)
    .replace(/^WS[-_]?/i, '')
    .replace(/[^A-Z0-9]+/gi, '_')
    .replace(/^_+|_+$/g, '')
    .toUpperCase();
  const rootCode = `WS_${normalizedCode || 'WORKSPACE'}`;
  const rootName = workspaceName || 'Workspace';

  const [existing] = await connection.execute(`
    SELECT id, workspace_id, unit_code, unit_name
    FROM organizational_units
    WHERE is_active = 1
      AND workspace_id = ?
      AND unit_code = ?
    LIMIT 1
  `, [workspaceId, rootCode]);

  if (existing.length > 0) {
    const root = existing[0];
    await connection.execute(`
      UPDATE organizational_units
      SET workspace_id = ?, unit_code = ?, unit_name = ?, unit_type = 'company', office_type = 'none',
          parent_id = NULL, level = 0, path = ?, sort_order = 0,
          owner_username = ?, direksi_username = NULL, manager_username = NULL,
          description = ?, color = '#7c3aed', icon = 'building', is_active = 1, updated_at = NOW()
      WHERE id = ?
    `, [
      workspaceId,
      rootCode,
      rootName,
      `/${rootCode}`,
      createdBy,
      `Workspace root for ${rootName}`,
      root.id
    ]);
    return { rootId: Number(root.id), rootCode, rootName };
  }

  const [result] = await connection.execute(`
    INSERT INTO organizational_units
      (workspace_id, unit_code, unit_name, unit_type, office_type, parent_id, level, path, sort_order,
       owner_username, direksi_username, manager_username, description, color, icon, is_active, created_by)
    VALUES
      (?, ?, ?, 'company', 'none', NULL, 0, ?, 0, ?, NULL, NULL, ?, '#7c3aed', 'building', 1, ?)
  `, [
    workspaceId,
    rootCode,
    rootName,
    `/${rootCode}`,
    createdBy,
    `Workspace root for ${rootName}`,
    createdBy
  ]);

  return { rootId: Number(result.insertId), rootCode, rootName };
}

async function ensureOrgUnitForJobPosition(connection, workspaceId, rootId, rootPath, jobPosition, createdBy, sortOrder) {
  const unitName = String(jobPosition || '').trim();
  const desiredCode = normalizeUnitCode(unitName);

  const [existing] = await connection.execute(`
    SELECT id, unit_name, unit_code, path
    FROM organizational_units
    WHERE workspace_id = ?
      AND is_active = 1
      AND LOWER(unit_name) = LOWER(?)
    LIMIT 1
  `, [workspaceId, unitName]);

  if (existing.length > 0) {
    return { id: Number(existing[0].id), unitName, unitCode: existing[0].unit_code, path: existing[0].path, created: false };
  }

  const unitCode = await makeUniqueUnitCode(connection, desiredCode);

  const [result] = await connection.execute(`
    INSERT INTO organizational_units
      (workspace_id, unit_code, unit_name, unit_type, parent_id, level, path, sort_order, color, icon, description, office_type, created_by, is_active)
    VALUES (?, ?, ?, 'division', ?, 1, ?, ?, '#6366f1', 'briefcase', ?, 'none', ?, 1)
  `, [
    workspaceId,
    unitCode,
    unitName,
    rootId,
    `${rootPath}/${unitCode}`,
    sortOrder,
    `Division for ${unitName} employees`,
    createdBy
  ]);

  return { id: Number(result.insertId), unitName, unitCode, path: `${rootPath}/${unitCode}`, created: true };
}

async function pickWorkspace(connection) {
  const slug = String(process.env.WORKSPACE_SLUG || 'raymaizing').trim();
  const name = String(process.env.WORKSPACE_NAME || 'Raycorp').trim();
  const workspaceId = String(process.env.WORKSPACE_ID || '').trim();

  if (workspaceId) {
    const [rows] = await connection.execute(`
      SELECT workspace_id, name, slug, owner_username
      FROM workspaces
      WHERE workspace_id = ? OR id = ?
      LIMIT 1
    `, [workspaceId, workspaceId]);
    if (rows.length > 0) return rows[0];
  }

  const [rows] = await connection.execute(`
    SELECT workspace_id, name, slug, owner_username
    FROM workspaces
    WHERE slug = ? OR LOWER(name) = LOWER(?)
    ORDER BY updated_at DESC, id DESC
    LIMIT 1
  `, [slug, name]);

  return rows[0] || null;
}

async function main() {
  const connection = await mysql.createConnection({
    host: process.env.DB_HOST || '127.0.0.1',
    port: parseInt(process.env.DB_PORT || '3306', 10),
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: process.env.DB_NAME || 'raymaizing-task-db',
  });

  try {
    const workspace = await pickWorkspace(connection);
    if (!workspace) {
      throw new Error('Workspace target not found. Set WORKSPACE_ID, WORKSPACE_SLUG, or WORKSPACE_NAME.');
    }

    const workspaceId = workspace.workspace_id || workspace.id;
    const workspaceName = workspace.name || 'Workspace';
    const createdBy = workspace.owner_username || 'system';

    console.log(`Syncing workspace ${workspaceName} (${workspaceId})...`);

    const { rootId, rootCode } = await ensureWorkspaceRootUnit(connection, workspaceId, workspaceName, createdBy);
    const rootPath = `/${rootCode}`;

    const [jobPositions] = await connection.execute(`
      SELECT DISTINCT TRIM(u.job_position) AS job_position
      FROM workspace_members wm
      JOIN users u ON u.username = wm.username
      WHERE wm.workspace_id = ?
        AND u.is_active = 1
        AND u.job_position IS NOT NULL
        AND TRIM(u.job_position) != ''
      ORDER BY job_position ASC
    `, [workspaceId]);

    let createdUnits = 0;
    let updatedAssignments = 0;
    let updatedUsers = 0;

    for (let index = 0; index < jobPositions.length; index++) {
      const jobPosition = String(jobPositions[index].job_position || '').trim();
      if (!jobPosition) continue;

      const unit = await ensureOrgUnitForJobPosition(connection, workspaceId, rootId, rootPath, jobPosition, createdBy, index + 1);
      if (unit.created) createdUnits += 1;

      const [users] = await connection.execute(`
        SELECT u.username, u.full_name, u.organization, u.job_position
        FROM workspace_members wm
        JOIN users u ON u.username = wm.username
        WHERE wm.workspace_id = ?
          AND u.is_active = 1
          AND LOWER(TRIM(u.job_position)) = LOWER(?)
        ORDER BY u.full_name ASC, u.username ASC
      `, [workspaceId, jobPosition]);

      for (const user of users) {
        await connection.execute('UPDATE org_unit_staff SET is_primary = FALSE WHERE username = ?', [user.username]);
        await connection.execute(`
          INSERT INTO org_unit_staff (org_unit_id, username, role, is_primary, assigned_by, assigned_at)
          VALUES (?, ?, 'staff', TRUE, ?, NOW())
          ON DUPLICATE KEY UPDATE
            role = VALUES(role),
            is_primary = VALUES(is_primary),
            assigned_by = VALUES(assigned_by),
            assigned_at = NOW()
        `, [unit.id, user.username, createdBy]);

        const companyName = await resolveCompanyNameFromPath(connection, unit.path, user.organization, workspaceId);
        await connection.execute(`
          UPDATE users
          SET job_position = ?, organization = ?, updated_at = NOW()
          WHERE username = ?
        `, [unit.unitName, companyName, user.username]);

        updatedAssignments += 1;
        updatedUsers += 1;
        console.log(`✅ ${user.full_name} (@${user.username}) -> ${unit.unitName}`);
      }
    }

    console.log('\nDone.');
    console.log(`Created units: ${createdUnits}`);
    console.log(`Updated assignments: ${updatedAssignments}`);
    console.log(`Updated users: ${updatedUsers}`);
  } finally {
    await connection.end();
  }
}

main().catch((error) => {
  console.error('Sync failed:', error);
  process.exitCode = 1;
});

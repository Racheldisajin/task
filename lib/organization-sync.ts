import { query } from '@/lib/db';

export type SyncWorkspaceOrganizationResult = {
  workspaceId: string;
  rootId: number;
  rootName: string;
  rootCode: string;
  createdUnits: number;
  updatedAssignments: number;
  updatedUsers: number;
  results: Array<{
    username: string;
    full_name?: string | null;
    job_position: string;
    organization: string;
    unit_code: string;
    unit_id: number;
    created_unit?: boolean;
  }>;
};

function normalizeUnitCode(source: string) {
  return source
    .trim()
    .toUpperCase()
    .replace(/\s+/g, '_')
    .replace(/[^A-Z0-9_]/g, '')
    .replace(/^_+|_+$/g, '') || 'UNIT';
}

async function makeUniqueUnitCode(baseCode: string) {
  const [existing] = await query<any[]>(`
    SELECT id
    FROM organizational_units
    WHERE unit_code = ?
    LIMIT 1
  `, [baseCode]);

  if (existing.length === 0) return baseCode;

  let suffix = 2;
  while (suffix < 1000) {
    const candidate = `${baseCode}_${suffix}`;
    const [rows] = await query<any[]>(`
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

async function resolveCompanyNameFromPath(
  path?: string | null,
  fallbackOrganization?: string | null,
  workspaceId?: string | null
) {
  const fallbackCompany = await query<any[]>(workspaceId ? `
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
  const pathUnits = await query<any[]>(workspaceId ? `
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

export async function ensureWorkspaceRootUnit(workspaceId: string, workspaceName: string, createdBy: string) {
  const normalizedCode = String(workspaceId)
    .replace(/^WS[-_]?/i, '')
    .replace(/[^A-Z0-9]+/gi, '_')
    .replace(/^_+|_+$/g, '')
    .toUpperCase();
  const rootCode = `WS_${normalizedCode || 'WORKSPACE'}`;
  const rootName = workspaceName || 'Workspace';

  const existing = await query<any[]>(`
    SELECT id, workspace_id, unit_code, unit_name
    FROM organizational_units
    WHERE is_active = 1
      AND workspace_id = ?
      AND unit_code = ?
    LIMIT 1
  `, [workspaceId, rootCode]);

  if (existing.length > 0) {
    const root = existing[0];
    if (
      root.workspace_id !== workspaceId ||
      root.unit_code !== rootCode ||
      root.unit_name !== rootName
    ) {
      await query(`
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
    }
    return { rootId: Number(root.id), rootCode, rootName };
  }

  const result = await query<any>(`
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

async function ensureOrgUnitForJobPosition(
  workspaceId: string,
  rootId: number,
  rootPath: string,
  jobPosition: string,
  createdBy: string,
  sortOrder: number
) {
  const unitName = jobPosition.trim();
  const desiredCode = normalizeUnitCode(unitName);

  const existing = await query<any[]>(`
    SELECT id, unit_name, unit_code, path
    FROM organizational_units
    WHERE workspace_id = ?
      AND is_active = 1
      AND LOWER(unit_name) = LOWER(?)
    LIMIT 1
  `, [workspaceId, unitName]);

  if (existing.length > 0) {
    return { id: Number(existing[0].id), unitName, unitCode: existing[0].unit_code as string, path: existing[0].path as string, created: false };
  }

  const unitCode = await makeUniqueUnitCode(desiredCode);

  const result = await query<any>(`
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

export async function syncWorkspaceJobPositionsToOrganization(params: {
  workspaceId: string;
  workspaceName: string;
  createdBy: string;
}) {
  const { workspaceId, workspaceName, createdBy } = params;
  const { rootId, rootCode, rootName } = await ensureWorkspaceRootUnit(workspaceId, workspaceName, createdBy);
  const rootPath = `/${rootCode}`;

  const jobPositions = await query<any[]>(`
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
  const results: SyncWorkspaceOrganizationResult['results'] = [];

  let sortOrder = 1;
  for (const row of jobPositions) {
    const jobPosition = String(row.job_position || '').trim();
    if (!jobPosition) continue;

    const unit = await ensureOrgUnitForJobPosition(workspaceId, rootId, rootPath, jobPosition, createdBy, sortOrder++);
    if (unit.created) createdUnits++;

    const users = await query<any[]>(`
      SELECT u.username, u.full_name, u.organization, u.job_position
      FROM workspace_members wm
      JOIN users u ON u.username = wm.username
      WHERE wm.workspace_id = ?
        AND u.is_active = 1
        AND LOWER(TRIM(u.job_position)) = LOWER(?)
      ORDER BY u.full_name ASC, u.username ASC
    `, [workspaceId, jobPosition]);

    for (const user of users) {
      await query('UPDATE org_unit_staff SET is_primary = FALSE WHERE username = ?', [user.username]);
      await query(`
        INSERT INTO org_unit_staff (org_unit_id, username, role, is_primary, assigned_by, assigned_at)
        VALUES (?, ?, 'staff', TRUE, ?, NOW())
        ON DUPLICATE KEY UPDATE
          role = VALUES(role),
          is_primary = VALUES(is_primary),
          assigned_by = VALUES(assigned_by),
          assigned_at = NOW()
      `, [unit.id, user.username, createdBy]);

      const companyName = await resolveCompanyNameFromPath(unit.path, user.organization, workspaceId);
      await query(`
        UPDATE users
        SET job_position = ?, organization = ?, updated_at = NOW()
        WHERE username = ?
      `, [unit.unitName, companyName, user.username]);

      updatedAssignments++;
      updatedUsers++;
      results.push({
        username: user.username,
        full_name: user.full_name,
        job_position: unit.unitName,
        organization: companyName,
        unit_code: unit.unitCode,
        unit_id: unit.id,
        created_unit: unit.created
      });
    }
  }

  return {
    workspaceId,
    rootId,
    rootName,
    rootCode,
    createdUnits,
    updatedAssignments,
    updatedUsers,
    results
  } satisfies SyncWorkspaceOrganizationResult;
}

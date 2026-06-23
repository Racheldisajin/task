import { query } from '@/lib/db';
import { normalizeText } from '@/lib/normalizers';
import { hasWorkspaceAdminAccess, isPlatformSuperAdminUser, type WorkspaceAccessUser } from '@/lib/workspace-permissions';

export interface WorkspaceVisibilityContext {
  username: string;
  full_name?: string | null;
  role?: string | null;
}

function dedupeStrings(values: Array<string | null | undefined>) {
  return Array.from(
    new Set(
      values
        .map((value) => normalizeText(value)?.toLowerCase())
        .filter((value): value is string => Boolean(value))
    )
  );
}

function buildLikePatterns(values: Array<string | null | undefined>) {
  return dedupeStrings(values).flatMap((value) => [`%@${value}%`, `%${value}%`]);
}

export async function getRelatedWorkspaceUsernames(
  username: string,
  workspaceId?: string | null
): Promise<string[]> {
  const safeUsername = normalizeText(username)?.toLowerCase();
  if (!safeUsername) return [];

  if (!workspaceId) {
    return [safeUsername];
  }

  const rows = await query<Array<{ username: string }>>(`
    SELECT DISTINCT peer.username
    FROM org_unit_staff origin
    JOIN organizational_units ou ON ou.id = origin.org_unit_id
    JOIN org_unit_staff peer ON peer.org_unit_id = origin.org_unit_id
    JOIN users u ON u.username = peer.username AND u.is_active = 1
    WHERE LOWER(origin.username) = LOWER(?)
      AND ou.is_active = 1
      AND ou.workspace_id = ?
  `, [safeUsername, workspaceId]);

  return dedupeStrings([
    safeUsername,
    ...rows.map((row) => row.username)
  ]);
}

function buildCsvMatchClause(alias: string, column: string, usernames: string[]) {
  const safeUsernames = dedupeStrings(usernames);
  if (safeUsernames.length === 0) return { sql: '0=1', params: [] as string[] };

  const clauses = safeUsernames.map(() => `FIND_IN_SET(?, REPLACE(LOWER(COALESCE(${alias}.${column}, '')), ' ', '')) > 0`);
  return {
    sql: `(${clauses.join(' OR ')})`,
    params: safeUsernames
  };
}

function buildMentionClause(alias: string, fields: string[], user: WorkspaceVisibilityContext) {
  const patterns = buildLikePatterns([user.username, user.full_name]);
  if (patterns.length === 0) {
    return { sql: '0=1', params: [] as string[] };
  }

  const clauses: string[] = [];
  const params: string[] = [];
  for (const pattern of patterns) {
    for (const field of fields) {
      clauses.push(`LOWER(COALESCE(${alias}.${field}, '')) LIKE ?`);
      params.push(pattern);
    }
  }

  return {
    sql: clauses.length > 0 ? `(${clauses.join(' OR ')})` : '0=1',
    params
  };
}

export async function buildProjectVisibilityScope(
  alias: string,
  workspaceId: string | null | undefined,
  user: WorkspaceVisibilityContext,
  activeWorkspace?: { role?: string | null } | null
) {
  if (!workspaceId) {
    return { sql: '1=0', params: [] as string[] };
  }

  if (hasWorkspaceAdminAccess(user as WorkspaceAccessUser, activeWorkspace) || isPlatformSuperAdminUser(user as WorkspaceAccessUser)) {
    return { sql: `${alias}.workspace_id = ?`, params: [workspaceId] };
  }

  const relatedUsernames = await getRelatedWorkspaceUsernames(user.username, workspaceId);
  const ownerClause = buildCsvMatchClause(alias, 'owner', relatedUsernames);
  const assigneeClause = buildCsvMatchClause(alias, 'assignees', relatedUsernames);
  const teamMemberClause = `EXISTS (
    SELECT 1
    FROM team_members tm
    WHERE tm.item_type = 'project'
      AND tm.item_id = ${alias}.project_id
      AND LOWER(tm.username) = LOWER(?)
  )`;
  const mentionClause = buildMentionClause(alias, ['notes', 'brief', 'accounts', 'asset_bundle', 'url'], user);

  return {
    sql: `${alias}.workspace_id = ? AND (${[
      ownerClause.sql,
      assigneeClause.sql,
      teamMemberClause,
      mentionClause.sql
    ].join(' OR ')})`,
    params: [
      workspaceId,
      ...ownerClause.params,
      ...assigneeClause.params,
      user.username,
      ...mentionClause.params
    ]
  };
}

export async function buildTaskVisibilityScope(
  alias: string,
  workspaceId: string | null | undefined,
  user: WorkspaceVisibilityContext,
  activeWorkspace?: { role?: string | null } | null
) {
  if (!workspaceId) {
    return { sql: '1=0', params: [] as string[] };
  }

  if (hasWorkspaceAdminAccess(user as WorkspaceAccessUser, activeWorkspace) || isPlatformSuperAdminUser(user as WorkspaceAccessUser)) {
    return { sql: `${alias}.workspace_id = ?`, params: [workspaceId] };
  }

  const relatedUsernames = await getRelatedWorkspaceUsernames(user.username, workspaceId);
  const taskOwnerClause = buildCsvMatchClause(alias, 'assignee', relatedUsernames);
  const taskAssigneeClause = buildCsvMatchClause(alias, 'assignees', relatedUsernames);
  const projectOwnerClause = buildCsvMatchClause('p', 'owner', relatedUsernames);
  const projectAssigneeClause = buildCsvMatchClause('p', 'assignees', relatedUsernames);
  const taskTeamMemberClause = `EXISTS (
    SELECT 1
    FROM team_members tm
    WHERE tm.item_type = 'task'
      AND tm.item_id = ${alias}.task_id
      AND LOWER(tm.username) = LOWER(?)
  )`;
  const projectTeamMemberClause = `EXISTS (
    SELECT 1
    FROM team_members tm
    WHERE tm.item_type = 'project'
      AND tm.item_id = p.project_id
      AND LOWER(tm.username) = LOWER(?)
  )`;
  const mentionClause = buildMentionClause(alias, ['notes', 'brief', 'accounts', 'asset_bundle', 'url'], user);
  const projectMentionClause = buildMentionClause('p', ['notes', 'brief', 'accounts', 'asset_bundle', 'url'], user);

  return {
    sql: `${alias}.workspace_id = ? AND (${[
      taskOwnerClause.sql,
      taskAssigneeClause.sql,
      projectOwnerClause.sql,
      projectAssigneeClause.sql,
      taskTeamMemberClause,
      projectTeamMemberClause,
      mentionClause.sql,
      projectMentionClause.sql
    ].join(' OR ')})`,
    params: [
      workspaceId,
      ...taskOwnerClause.params,
      ...taskAssigneeClause.params,
      ...projectOwnerClause.params,
      ...projectAssigneeClause.params,
      user.username,
      user.username,
      ...mentionClause.params,
      ...projectMentionClause.params
    ]
  };
}

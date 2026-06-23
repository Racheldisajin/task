import { query } from '@/lib/db';
import { usernameFromFullName } from '@/lib/utils';

export async function ensureUniqueUsername(baseUsername: string, currentUsername?: string | null) {
  const base = String(baseUsername || '').trim() || 'user';
  let candidate = base;
  let suffix = 2;

  while (true) {
    const rows = await query<Array<{ username: string }>>(
      currentUsername
        ? 'SELECT username FROM users WHERE username = ? AND username <> ? LIMIT 1'
        : 'SELECT username FROM users WHERE username = ? LIMIT 1',
      currentUsername ? [candidate, currentUsername] : [candidate]
    );

    if (rows.length === 0) return candidate;
    candidate = `${base}${suffix++}`;
  }
}

export function generateUsernameFromFullName(fullName: string | null | undefined) {
  return usernameFromFullName(fullName);
}

async function updateDirectColumn(table: string, column: string, oldUsername: string, newUsername: string) {
  try {
    await query(
      `UPDATE \`${table}\` SET \`${column}\` = ? WHERE \`${column}\` = ?`,
      [newUsername, oldUsername]
    );
  } catch (error) {
    console.warn(`[user-admin] Skip ${table}.${column}:`, (error as any)?.message || error);
  }
}

async function updateCsvColumn(table: string, column: string, oldUsername: string, newUsername: string) {
  try {
    await query(
      `UPDATE \`${table}\`
       SET \`${column}\` = TRIM(BOTH ',' FROM REPLACE(CONCAT(',', COALESCE(\`${column}\`, ''), ','), CONCAT(',', ?, ','), CONCAT(',', ?, ',')))
       WHERE \`${column}\` IS NOT NULL AND \`${column}\` <> '' AND (FIND_IN_SET(?, REPLACE(\`${column}\`, ' ', '')) > 0 OR \`${column}\` = ?)`,
      [oldUsername, newUsername, oldUsername, oldUsername]
    );
  } catch (error) {
    console.warn(`[user-admin] Skip CSV ${table}.${column}:`, (error as any)?.message || error);
  }
}

export async function syncUsernameAcrossTables(oldUsername: string, newUsername: string) {
  const normalizedOld = String(oldUsername || '').trim();
  const normalizedNew = String(newUsername || '').trim();

  if (!normalizedOld || !normalizedNew || normalizedOld === normalizedNew) return;

  const directColumns = [
    ['workspace_members', 'username'],
    ['user_roles', 'username'],
    ['user_agent_assignments', 'username'],
    ['org_unit_staff', 'username'],
    ['chat_members', 'username'],
    ['chat_sessions', 'username'],
    ['notifications', 'username'],
    ['sessions', 'username'],
    ['workspaces', 'owner_username'],
    ['workspaces', 'created_by'],
    ['ai_agents', 'owner_username'],
    ['ai_agents', 'created_by'],
    ['workspace_invites', 'invited_by'],
    ['workspace_invites', 'accepted_by'],
    ['projects', 'owner'],
    ['tasks', 'owner'],
    ['projects', 'created_by'],
    ['tasks', 'created_by'],
  ] as const;

  for (const [table, column] of directColumns) {
    await updateDirectColumn(table, column, normalizedOld, normalizedNew);
  }

  await updateCsvColumn('projects', 'assignees', normalizedOld, normalizedNew);
  await updateCsvColumn('tasks', 'assignees', normalizedOld, normalizedNew);
  await updateCsvColumn('chat_conversations', 'participants', normalizedOld, normalizedNew);
}

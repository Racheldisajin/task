/**
 * Rename usernames in the local database so they follow the current full_name
 * convention used by the UI and CRUD forms.
 *
 * Preserves a small set of system usernames that are intentionally stable.
 */

require('dotenv').config();
const mysql = require('mysql2/promise');

const PRESERVE_USERNAMES = new Set([
  'admin',
  'vixv',
  'hazevixv-admin',
  'superadmin',
]);

function slugify(text) {
  return String(text || '')
    .toLowerCase()
    .trim()
    .replace(/['"]/g, '')
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .replace(/-{2,}/g, '-') || 'workspace';
}

function usernameFromFullName(fullName) {
  const compact = slugify(fullName).replace(/-/g, '');
  return compact || 'user';
}

async function ensureUniqueUsername(connection, baseUsername, currentUsername) {
  const base = String(baseUsername || '').trim() || 'user';
  let candidate = base;
  let suffix = 2;

  while (true) {
    const [rows] = await connection.execute(
      currentUsername
        ? 'SELECT username FROM users WHERE username = ? AND username <> ? LIMIT 1'
        : 'SELECT username FROM users WHERE username = ? LIMIT 1',
      currentUsername ? [candidate, currentUsername] : [candidate]
    );

    if (!rows.length) return candidate;
    candidate = `${base}${suffix++}`;
  }
}

async function updateDirectColumn(connection, table, column, oldUsername, newUsername) {
  try {
    await connection.execute(
      `UPDATE \`${table}\` SET \`${column}\` = ? WHERE \`${column}\` = ?`,
      [newUsername, oldUsername]
    );
  } catch (error) {
    console.warn(`[skip] ${table}.${column}: ${error.message}`);
  }
}

async function updateCsvColumn(connection, table, column, oldUsername, newUsername) {
  try {
    await connection.execute(
      `UPDATE \`${table}\`
       SET \`${column}\` = TRIM(BOTH ',' FROM REPLACE(CONCAT(',', COALESCE(\`${column}\`, ''), ','), CONCAT(',', ?, ','), CONCAT(',', ?, ',')))
       WHERE \`${column}\` IS NOT NULL AND \`${column}\` <> '' AND (FIND_IN_SET(?, REPLACE(\`${column}\`, ' ', '')) > 0 OR \`${column}\` = ?)`,
      [oldUsername, newUsername, oldUsername, oldUsername]
    );
  } catch (error) {
    console.warn(`[skip csv] ${table}.${column}: ${error.message}`);
  }
}

async function syncUsernameAcrossTables(connection, oldUsername, newUsername) {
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
  ];

  for (const [table, column] of directColumns) {
    await updateDirectColumn(connection, table, column, oldUsername, newUsername);
  }

  await updateCsvColumn(connection, 'projects', 'assignees', oldUsername, newUsername);
  await updateCsvColumn(connection, 'tasks', 'assignees', oldUsername, newUsername);
  await updateCsvColumn(connection, 'chat_conversations', 'participants', oldUsername, newUsername);
}

async function main() {
  const connection = await mysql.createConnection({
    host: process.env.DB_HOST || '127.0.0.1',
    port: Number(process.env.DB_PORT || 3306),
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: process.env.DB_NAME || 'raymaizing-task-db',
  });

  try {
    const [users] = await connection.query(`
      SELECT username, full_name, role, is_active
      FROM users
      ORDER BY CASE
        WHEN username IN ('admin', 'vixv', 'hazevixv-admin') THEN 0
        ELSE 1
      END, full_name ASC, username ASC
    `);

    const changes = [];

    for (const user of users) {
      const currentUsername = String(user.username || '').trim();
      const fullName = String(user.full_name || '').trim();

      if (!currentUsername || !fullName || PRESERVE_USERNAMES.has(currentUsername.toLowerCase())) {
        continue;
      }

      const baseUsername = usernameFromFullName(fullName);
      const nextUsername = await ensureUniqueUsername(connection, baseUsername, currentUsername);

      if (nextUsername === currentUsername) continue;

      await connection.execute(
        'UPDATE users SET username = ?, updated_at = NOW() WHERE username = ?',
        [nextUsername, currentUsername]
      );

      await syncUsernameAcrossTables(connection, currentUsername, nextUsername);

      changes.push({
        from: currentUsername,
        to: nextUsername,
        full_name: fullName,
        role: user.role,
        is_active: Number(user.is_active) === 1,
      });
    }

    const [sampleRows] = await connection.query(`
      SELECT username, full_name, email, role
      FROM users
      ORDER BY full_name ASC
      LIMIT 20
    `);

    console.log(JSON.stringify({
      database: process.env.DB_NAME || 'raymaizing-task-db',
      renamed: changes.length,
      changes: changes.slice(0, 20),
      sample: sampleRows,
    }, null, 2));
  } finally {
    await connection.end();
  }
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});

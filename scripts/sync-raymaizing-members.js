const mysql = require('mysql2/promise');
require('dotenv').config();

async function main() {
  const conn = await mysql.createConnection({
    host: process.env.DB_HOST || '127.0.0.1',
    port: Number(process.env.DB_PORT || 3306),
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: process.env.DB_NAME || 'ray-task_management',
  });

  const [workspaces] = await conn.query(`
    SELECT workspace_id
    FROM workspaces
    WHERE is_active = 1
      AND (
        LOWER(name) = 'raymaizing'
        OR LOWER(slug) = 'raymaizing'
      )
    ORDER BY created_at ASC
    LIMIT 1
  `);

  if (!workspaces.length) {
    console.log('Raymaizing workspace not found. Nothing to sync.');
    await conn.end();
    return;
  }

  const workspaceId = workspaces[0].workspace_id;
  await conn.query(
    'UPDATE workspaces SET owner_username = ? WHERE workspace_id = ?',
    ['vixv', workspaceId]
  );

  const [users] = await conn.query(`
    SELECT username, role
    FROM users
    WHERE is_active = 1
    ORDER BY username ASC
  `);

  let synced = 0;
  for (const user of users) {
    const role = String(user.username).toLowerCase() === 'vixv'
      ? 'owner'
      : String(user.role || '').toLowerCase() === 'admin'
        ? 'admin'
        : 'member';

    await conn.query(
      `INSERT INTO workspace_members (workspace_id, username, role, is_primary, joined_by)
       VALUES (?, ?, ?, 1, ?)
       ON DUPLICATE KEY UPDATE
         role = VALUES(role),
         is_primary = VALUES(is_primary),
         joined_by = VALUES(joined_by)`,
      [workspaceId, user.username, role, user.username]
    );

    await conn.query('UPDATE workspace_members SET is_primary = 0 WHERE username = ? AND workspace_id <> ?', [user.username, workspaceId]);
    synced++;
  }

  console.log(JSON.stringify({ workspaceId, synced }, null, 2));
  await conn.end();
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});

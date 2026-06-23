require('dotenv').config();
const mysql = require('mysql2/promise');

async function main() {
  const connection = await mysql.createConnection({
    host: process.env.DB_HOST || '127.0.0.1',
    port: Number(process.env.DB_PORT || 3306),
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: process.env.DB_NAME || 'raymaizing-task-db',
  });

  try {
    const [workspaces] = await connection.query(`
      SELECT workspace_id, owner_username
      FROM workspaces
      WHERE is_active = 1 AND owner_username IS NOT NULL AND owner_username <> ''
    `);

    let updated = 0;
    let inserted = 0;

    for (const workspace of workspaces) {
      const workspaceId = String(workspace.workspace_id || '').trim();
      const ownerUsername = String(workspace.owner_username || '').trim();
      if (!workspaceId || !ownerUsername) continue;

      const [ownerUserRows] = await connection.execute(
        'SELECT username FROM users WHERE username = ? LIMIT 1',
        [ownerUsername]
      );
      if (ownerUserRows.length === 0) {
        continue;
      }

      const [existing] = await connection.execute(
        'SELECT id FROM workspace_members WHERE workspace_id = ? AND username = ? LIMIT 1',
        [workspaceId, ownerUsername]
      );

      if (existing.length > 0) {
        await connection.execute(
          'UPDATE workspace_members SET role = ?, is_primary = 1, joined_by = COALESCE(joined_by, ?), joined_at = COALESCE(joined_at, NOW()) WHERE workspace_id = ? AND username = ?',
          ['owner', ownerUsername, workspaceId, ownerUsername]
        );
        updated += 1;
      } else {
        await connection.execute(
          `INSERT INTO workspace_members (workspace_id, username, role, is_primary, joined_by)
           VALUES (?, ?, 'owner', 1, ?)`,
          [workspaceId, ownerUsername, ownerUsername]
        );
        inserted += 1;
      }
    }

    console.log(JSON.stringify({
      database: process.env.DB_NAME || 'raymaizing-task-db',
      workspaces_scanned: workspaces.length,
      owners_updated: updated,
      owners_inserted: inserted
    }, null, 2));
  } finally {
    await connection.end();
  }
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});

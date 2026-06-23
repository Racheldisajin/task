/**
 * Update foreign keys that reference users.username so username edits cascade
 * through the database instead of being blocked.
 */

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
    const [rows] = await connection.query(`
      SELECT
        k.TABLE_NAME,
        k.CONSTRAINT_NAME,
        k.COLUMN_NAME,
        r.DELETE_RULE
      FROM information_schema.KEY_COLUMN_USAGE k
      JOIN information_schema.REFERENTIAL_CONSTRAINTS r
        ON r.CONSTRAINT_SCHEMA = k.CONSTRAINT_SCHEMA
       AND r.CONSTRAINT_NAME = k.CONSTRAINT_NAME
      WHERE k.TABLE_SCHEMA = DATABASE()
        AND k.REFERENCED_TABLE_NAME = 'users'
        AND k.REFERENCED_COLUMN_NAME = 'username'
      ORDER BY k.TABLE_NAME, k.CONSTRAINT_NAME
    `);

    const executed = [];

    for (const row of rows) {
      const table = String(row.TABLE_NAME);
      const constraint = String(row.CONSTRAINT_NAME);
      const column = String(row.COLUMN_NAME);
      const deleteRule = String(row.DELETE_RULE || 'NO ACTION').toUpperCase();

      await connection.query(`ALTER TABLE \`${table}\` DROP FOREIGN KEY \`${constraint}\``);
      await connection.query(
        `ALTER TABLE \`${table}\`
           ADD CONSTRAINT \`${constraint}\`
           FOREIGN KEY (\`${column}\`)
           REFERENCES users(\`username\`)
           ON UPDATE CASCADE
           ON DELETE ${deleteRule}`
      );

      executed.push({ table, constraint, column, deleteRule });
    }

    console.log(JSON.stringify({
      database: process.env.DB_NAME || 'raymaizing-task-db',
      updated: executed.length,
      executed,
    }, null, 2));
  } finally {
    await connection.end();
  }
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});

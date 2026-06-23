/**
 * Normalize local user passwords so every account can log in with the same
 * known credential during development.
 *
 * This is intended for the local raymaizing-task-db environment.
 */

require('dotenv').config();
const mysql = require('mysql2/promise');
const bcrypt = require('bcryptjs');

const NEW_PASSWORD = 'raytask123';

async function main() {
  const connection = await mysql.createConnection({
    host: process.env.DB_HOST || '127.0.0.1',
    port: Number(process.env.DB_PORT || 3306),
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: process.env.DB_NAME || 'raymaizing-task-db',
  });

  try {
    const hash = await bcrypt.hash(NEW_PASSWORD, 10);
    const [result] = await connection.execute(
      'UPDATE users SET password = ?, updated_at = NOW() WHERE is_active = 1',
      [hash]
    );

    console.log(JSON.stringify({
      updated: result.affectedRows,
      password: NEW_PASSWORD,
      database: process.env.DB_NAME || 'raymaizing-task-db',
    }, null, 2));
  } finally {
    await connection.end();
  }
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});

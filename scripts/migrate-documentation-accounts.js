const mysql = require('mysql2/promise');
require('dotenv').config();

async function addColumnIfMissing(connection, dbName, tableName, columnDef) {
  const [rows] = await connection.execute(
    `SELECT COLUMN_NAME
     FROM INFORMATION_SCHEMA.COLUMNS
     WHERE TABLE_SCHEMA = ? AND TABLE_NAME = ? AND COLUMN_NAME = ?`,
    [dbName, tableName, columnDef.name]
  );

  if (rows.length > 0) {
    console.log(`- ${tableName}.${columnDef.name} already exists`);
    return;
  }

  await connection.execute(
    `ALTER TABLE \`${tableName}\` ADD COLUMN \`${columnDef.name}\` ${columnDef.definition}`
  );
  console.log(`- Added ${tableName}.${columnDef.name}`);
}

async function migrate() {
  const dbName = process.env.DB_NAME || 'ray-task_management';
  const connection = await mysql.createConnection({
    host: process.env.DB_HOST || '127.0.0.1',
    port: Number(process.env.DB_PORT || 3306),
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: dbName,
    multipleStatements: true,
  });

  try {
    console.log(`Migrating documentation/account fields in ${dbName}...`);

    await addColumnIfMissing(connection, dbName, 'projects', {
      name: 'accounts',
      definition: 'LONGTEXT COLLATE utf8mb4_unicode_ci DEFAULT NULL AFTER `url`'
    });

    await addColumnIfMissing(connection, dbName, 'tasks', {
      name: 'accounts',
      definition: 'LONGTEXT COLLATE utf8mb4_unicode_ci DEFAULT NULL AFTER `url`'
    });

    await connection.execute(`
      UPDATE projects
      SET asset_bundle = CONCAT_WS('\\n\\n',
        IF(notes IS NULL OR notes = '', NULL, CONCAT('Notes\\n', notes)),
        IF(url IS NULL OR url = '', NULL, CONCAT('URLs\\n', url)),
        IF(accounts IS NULL OR accounts = '', NULL, CONCAT('Accounts\\n', accounts)),
        IF(brief IS NULL OR brief = '', NULL, CONCAT('Brief\\n', brief))
      )
      WHERE asset_bundle IS NULL OR asset_bundle = ''
    `);

    await connection.execute(`
      UPDATE tasks
      SET asset_bundle = CONCAT_WS('\\n\\n',
        IF(notes IS NULL OR notes = '', NULL, CONCAT('Notes\\n', notes)),
        IF(url IS NULL OR url = '', NULL, CONCAT('URLs\\n', url)),
        IF(accounts IS NULL OR accounts = '', NULL, CONCAT('Accounts\\n', accounts)),
        IF(brief IS NULL OR brief = '', NULL, CONCAT('Brief\\n', brief))
      )
      WHERE asset_bundle IS NULL OR asset_bundle = ''
    `);

    console.log('Documentation/account fields are ready.');
  } catch (error) {
    console.error('Migration failed:', error.message);
    process.exitCode = 1;
  } finally {
    await connection.end();
  }
}

migrate();

/**
 * Import user-related data from ray-raycorp_task_management into the local DB.
 *
 * Copies:
 * - organizational_units
 * - users
 * - user_roles
 *
 * Also aligns the local users schema with the source schema so login hashes and
 * hierarchy references remain valid.
 */

require('dotenv').config();
const mysql = require('mysql2/promise');

const SOURCE_DB = 'ray-raycorp_task_management';
const TARGET_DB = process.env.DB_NAME || 'raymaizing-task-db';

async function columnExists(connection, tableName, columnName, dbName = TARGET_DB) {
  const [rows] = await connection.execute(
    `SELECT COUNT(*) AS cnt
     FROM information_schema.columns
     WHERE table_schema = ? AND table_name = ? AND column_name = ?`,
    [dbName, tableName, columnName]
  );
  return rows[0].cnt > 0;
}

async function indexExists(connection, tableName, indexName, dbName = TARGET_DB) {
  const [rows] = await connection.execute(
    `SELECT COUNT(*) AS cnt
     FROM information_schema.statistics
     WHERE table_schema = ? AND table_name = ? AND index_name = ?`,
    [dbName, tableName, indexName]
  );
  return rows[0].cnt > 0;
}

async function ensureUsersSchema(connection) {
  if (!(await columnExists(connection, 'users', 'employee_id'))) {
    await connection.execute(`ALTER TABLE users ADD COLUMN employee_id VARCHAR(100) NULL AFTER phone`);
  }

  if (!(await columnExists(connection, 'users', 'hierarchy_level'))) {
    await connection.execute(
      `ALTER TABLE users ADD COLUMN hierarchy_level ENUM('owner','direksi','manager','staff') DEFAULT 'staff' AFTER is_active`
    );
  }

  if (!(await columnExists(connection, 'users', 'direktur_level'))) {
    await connection.execute(
      `ALTER TABLE users ADD COLUMN direktur_level ENUM('owner','direktur_office','direktur_manufacturing','manager','staff') DEFAULT 'staff' AFTER hierarchy_level`
    );
  }

  if (!(await columnExists(connection, 'users', 'division'))) {
    await connection.execute(`ALTER TABLE users ADD COLUMN division VARCHAR(100) NULL AFTER direktur_level`);
  }

  if (!(await columnExists(connection, 'users', 'manager_username'))) {
    await connection.execute(`ALTER TABLE users ADD COLUMN manager_username VARCHAR(50) NULL AFTER division`);
  }

  if (!(await columnExists(connection, 'users', 'direksi_username'))) {
    await connection.execute(`ALTER TABLE users ADD COLUMN direksi_username VARCHAR(50) NULL AFTER manager_username`);
  }

  if (!(await columnExists(connection, 'users', 'org_unit_id'))) {
    await connection.execute(`ALTER TABLE users ADD COLUMN org_unit_id INT NULL AFTER direksi_username`);
  }

  await connection.execute(`ALTER TABLE users MODIFY organization VARCHAR(255) NULL`);
  await connection.execute(`ALTER TABLE users MODIFY job_position VARCHAR(255) NULL`);

  if (!(await indexExists(connection, 'users', 'idx_employee_id'))) {
    await connection.execute(`CREATE INDEX idx_employee_id ON users(employee_id)`);
  }

  if (!(await indexExists(connection, 'users', 'idx_is_active'))) {
    await connection.execute(`CREATE INDEX idx_is_active ON users(is_active)`);
  }

  if (!(await indexExists(connection, 'users', 'fk_manager'))) {
    await connection.execute(`CREATE INDEX fk_manager ON users(manager_username)`);
  }

  if (!(await indexExists(connection, 'users', 'fk_direksi'))) {
    await connection.execute(`CREATE INDEX fk_direksi ON users(direksi_username)`);
  }

  if (!(await indexExists(connection, 'users', 'fk_org_unit'))) {
    await connection.execute(`CREATE INDEX fk_org_unit ON users(org_unit_id)`);
  }
}

async function ensureOrgRelationColumns(connection) {
  if (!(await columnExists(connection, 'projects', 'org_unit_id'))) {
    await connection.execute(`ALTER TABLE projects ADD COLUMN org_unit_id INT NULL AFTER workspace_id`);
  }

  if (!(await columnExists(connection, 'tasks', 'org_unit_id'))) {
    await connection.execute(`ALTER TABLE tasks ADD COLUMN org_unit_id INT NULL AFTER workspace_id`);
  }
}

async function createOrReplaceHierarchyView(connection) {
  await connection.execute(`DROP VIEW IF EXISTS v_org_hierarchy`);
  await connection.execute(`
    CREATE VIEW v_org_hierarchy AS
    SELECT
      ou.id AS id,
      ou.unit_code AS unit_code,
      ou.unit_name AS unit_name,
      ou.unit_type AS unit_type,
      ou.office_type AS office_type,
      ou.parent_id AS parent_id,
      ou.level AS level,
      ou.path AS path,
      ou.sort_order AS sort_order,
      ou.owner_username AS owner_username,
      ou.direksi_username AS direksi_username,
      ou.manager_username AS manager_username,
      ou.description AS description,
      ou.color AS color,
      ou.icon AS icon,
      ou.is_active AS is_active,
      ou.staff_count AS staff_count,
      ou.created_at AS created_at,
      ou.updated_at AS updated_at,
      ou.created_by AS created_by,
      owner.full_name AS owner_name,
      owner.avatar AS owner_avatar,
      dir.full_name AS direksi_name,
      dir.avatar AS direksi_avatar,
      mgr.full_name AS manager_name,
      mgr.avatar AS manager_avatar,
      COUNT(DISTINCT u.username) AS member_count,
      COUNT(DISTINCT p.project_id) AS project_count,
      COUNT(DISTINCT t.task_id) AS task_count
    FROM organizational_units ou
    LEFT JOIN users owner ON owner.username = ou.owner_username
    LEFT JOIN users dir ON dir.username = ou.direksi_username
    LEFT JOIN users mgr ON mgr.username = ou.manager_username
    LEFT JOIN users u ON u.org_unit_id = ou.id AND u.is_active = 1
    LEFT JOIN projects p ON p.org_unit_id = ou.id
    LEFT JOIN tasks t ON t.org_unit_id = ou.id
    GROUP BY ou.id
  `);
}

async function importRows(connection) {
  console.log('Importing organizational_units from source DB...');
  await connection.execute(`
    INSERT INTO organizational_units (
      id, unit_code, unit_name, unit_type, office_type, parent_id, level, path, sort_order,
      owner_username, direksi_username, manager_username, description, color, icon,
      is_active, staff_count, created_at, updated_at, created_by
    )
    SELECT
      id, unit_code, unit_name, unit_type, office_type, parent_id, level, path, sort_order,
      owner_username, direksi_username, manager_username, description, color, icon,
      is_active, staff_count, created_at, updated_at, created_by
    FROM \`${SOURCE_DB}\`.organizational_units
    ON DUPLICATE KEY UPDATE
      unit_code = VALUES(unit_code),
      unit_name = VALUES(unit_name),
      unit_type = VALUES(unit_type),
      office_type = VALUES(office_type),
      parent_id = VALUES(parent_id),
      level = VALUES(level),
      path = VALUES(path),
      sort_order = VALUES(sort_order),
      owner_username = VALUES(owner_username),
      direksi_username = VALUES(direksi_username),
      manager_username = VALUES(manager_username),
      description = VALUES(description),
      color = VALUES(color),
      icon = VALUES(icon),
      is_active = VALUES(is_active),
      staff_count = VALUES(staff_count),
      created_at = VALUES(created_at),
      updated_at = VALUES(updated_at),
      created_by = VALUES(created_by)
  `);

  console.log('Importing users from source DB...');
  await connection.execute(`
    INSERT INTO users (
      id, username, password, full_name, email, job_position, organization, avatar, bio, phone,
      employee_id, role, is_active, created_at, updated_at, last_login, hierarchy_level,
      direktur_level, division, manager_username, direksi_username, org_unit_id
    )
    SELECT
      id, username, password, full_name, email, job_position, organization, avatar, bio, phone,
      employee_id, role, is_active, created_at, updated_at, last_login, hierarchy_level,
      direktur_level, division, manager_username, direksi_username, org_unit_id
    FROM \`${SOURCE_DB}\`.users
    ON DUPLICATE KEY UPDATE
      password = VALUES(password),
      full_name = VALUES(full_name),
      email = VALUES(email),
      job_position = VALUES(job_position),
      organization = VALUES(organization),
      avatar = VALUES(avatar),
      bio = VALUES(bio),
      phone = VALUES(phone),
      employee_id = VALUES(employee_id),
      role = VALUES(role),
      is_active = VALUES(is_active),
      created_at = VALUES(created_at),
      updated_at = VALUES(updated_at),
      last_login = VALUES(last_login),
      hierarchy_level = VALUES(hierarchy_level),
      direktur_level = VALUES(direktur_level),
      division = VALUES(division),
      manager_username = VALUES(manager_username),
      direksi_username = VALUES(direksi_username),
      org_unit_id = VALUES(org_unit_id)
  `);

  console.log('Importing user_roles from source DB...');
  await connection.execute(`
    INSERT INTO user_roles (
      id, username, role_name, assigned_by, created_at
    )
    SELECT
      id, username, role_name, assigned_by, created_at
    FROM \`${SOURCE_DB}\`.user_roles
    ON DUPLICATE KEY UPDATE
      username = VALUES(username),
      role_name = VALUES(role_name),
      assigned_by = VALUES(assigned_by),
      created_at = VALUES(created_at)
  `);
}

async function main() {
  const connection = await mysql.createConnection({
    host: process.env.DB_HOST || '127.0.0.1',
    port: Number(process.env.DB_PORT || 3306),
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: TARGET_DB,
    multipleStatements: true,
  });

  try {
    const [sourceExists] = await connection.execute(
      `SELECT COUNT(*) AS cnt FROM information_schema.schemata WHERE schema_name = ?`,
      [SOURCE_DB]
    );
    if (!sourceExists[0].cnt) {
      throw new Error(`Source database "${SOURCE_DB}" not found on this server`);
    }

    await ensureUsersSchema(connection);
    await ensureOrgRelationColumns(connection);
    await importRows(connection);
    await createOrReplaceHierarchyView(connection);

    const [summary] = await connection.query(`
      SELECT
        (SELECT COUNT(*) FROM users) AS users_count,
        (SELECT COUNT(*) FROM user_roles) AS user_roles_count,
        (SELECT COUNT(*) FROM organizational_units) AS org_units_count
    `);

    console.log('Migration complete:', summary[0]);
  } finally {
    await connection.end();
  }
}

main().catch((error) => {
  console.error('Migration failed:', error.message);
  process.exit(1);
});

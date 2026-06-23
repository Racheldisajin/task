-- Add unified documentation / asset storage for projects and tasks
-- This keeps URLs, credentials, and revision notes in one editable field.

SET @exist_projects_asset_bundle := (
  SELECT COUNT(*)
  FROM INFORMATION_SCHEMA.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'projects'
    AND COLUMN_NAME = 'asset_bundle'
);
SET @sqlstmt_projects_asset_bundle := IF(
  @exist_projects_asset_bundle = 0,
  'ALTER TABLE projects ADD COLUMN asset_bundle LONGTEXT NULL AFTER brief',
  'SELECT "Column asset_bundle already exists on projects" AS message'
);
PREPARE stmt_projects_asset_bundle FROM @sqlstmt_projects_asset_bundle;
EXECUTE stmt_projects_asset_bundle;
DEALLOCATE PREPARE stmt_projects_asset_bundle;

SET @exist_tasks_asset_bundle := (
  SELECT COUNT(*)
  FROM INFORMATION_SCHEMA.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'tasks'
    AND COLUMN_NAME = 'asset_bundle'
);
SET @sqlstmt_tasks_asset_bundle := IF(
  @exist_tasks_asset_bundle = 0,
  'ALTER TABLE tasks ADD COLUMN asset_bundle LONGTEXT NULL AFTER brief',
  'SELECT "Column asset_bundle already exists on tasks" AS message'
);
PREPARE stmt_tasks_asset_bundle FROM @sqlstmt_tasks_asset_bundle;
EXECUTE stmt_tasks_asset_bundle;
DEALLOCATE PREPARE stmt_tasks_asset_bundle;

UPDATE projects
SET asset_bundle = COALESCE(
  NULLIF(asset_bundle, ''),
  NULLIF(CONCAT_WS('\n\n',
    NULLIF(notes, ''),
    NULLIF(url, ''),
    NULLIF(brief, '')
  ), '')
)
WHERE asset_bundle IS NULL OR asset_bundle = '';

UPDATE tasks
SET asset_bundle = COALESCE(
  NULLIF(asset_bundle, ''),
  NULLIF(CONCAT_WS('\n\n',
    NULLIF(notes, ''),
    NULLIF(url, ''),
    NULLIF(brief, '')
  ), '')
)
WHERE asset_bundle IS NULL OR asset_bundle = '';

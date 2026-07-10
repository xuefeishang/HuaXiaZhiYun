-- User department ownership for organization-aware permission management.

SET @sys_user_dept_id_exists = (
    SELECT COUNT(*)
    FROM information_schema.columns
    WHERE table_schema = DATABASE()
      AND table_name = 'sys_user'
      AND column_name = 'dept_id'
);

SET @sys_user_dept_id_sql = IF(
    @sys_user_dept_id_exists = 0,
    'ALTER TABLE sys_user ADD COLUMN dept_id BIGINT COMMENT ''所属部门'' AFTER department',
    'SELECT 1'
);

PREPARE sys_user_dept_id_stmt FROM @sys_user_dept_id_sql;
EXECUTE sys_user_dept_id_stmt;
DEALLOCATE PREPARE sys_user_dept_id_stmt;

SET @idx_sys_user_dept_exists = (
    SELECT COUNT(*)
    FROM information_schema.statistics
    WHERE table_schema = DATABASE()
      AND table_name = 'sys_user'
      AND index_name = 'idx_user_dept'
);

SET @idx_sys_user_dept_sql = IF(
    @idx_sys_user_dept_exists = 0,
    'CREATE INDEX idx_user_dept ON sys_user(dept_id)',
    'SELECT 1'
);

PREPARE idx_sys_user_dept_stmt FROM @idx_sys_user_dept_sql;
EXECUTE idx_sys_user_dept_stmt;
DEALLOCATE PREPARE idx_sys_user_dept_stmt;

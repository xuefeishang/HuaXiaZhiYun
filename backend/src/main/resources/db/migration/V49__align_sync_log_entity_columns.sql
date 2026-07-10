-- Align legacy sync_log table with the current SyncLog entity.
-- Keep legacy columns in place for compatibility, and add the entity-owned columns.

SET @sync_log_sync_time_exists = (
    SELECT COUNT(*)
    FROM information_schema.columns
    WHERE table_schema = DATABASE()
      AND table_name = 'sync_log'
      AND column_name = 'sync_time'
);

SET @sync_log_sync_time_sql = IF(
    @sync_log_sync_time_exists = 0,
    'ALTER TABLE sync_log ADD COLUMN sync_time DATETIME DEFAULT CURRENT_TIMESTAMP',
    'SELECT 1'
);

PREPARE sync_log_sync_time_stmt FROM @sync_log_sync_time_sql;
EXECUTE sync_log_sync_time_stmt;
DEALLOCATE PREPARE sync_log_sync_time_stmt;

SET @sync_log_total_count_exists = (
    SELECT COUNT(*)
    FROM information_schema.columns
    WHERE table_schema = DATABASE()
      AND table_name = 'sync_log'
      AND column_name = 'total_count'
);

SET @sync_log_total_count_sql = IF(
    @sync_log_total_count_exists = 0,
    'ALTER TABLE sync_log ADD COLUMN total_count INT',
    'SELECT 1'
);

PREPARE sync_log_total_count_stmt FROM @sync_log_total_count_sql;
EXECUTE sync_log_total_count_stmt;
DEALLOCATE PREPARE sync_log_total_count_stmt;

SET @sync_log_error_count_exists = (
    SELECT COUNT(*)
    FROM information_schema.columns
    WHERE table_schema = DATABASE()
      AND table_name = 'sync_log'
      AND column_name = 'error_count'
);

SET @sync_log_error_count_sql = IF(
    @sync_log_error_count_exists = 0,
    'ALTER TABLE sync_log ADD COLUMN error_count INT',
    'SELECT 1'
);

PREPARE sync_log_error_count_stmt FROM @sync_log_error_count_sql;
EXECUTE sync_log_error_count_stmt;
DEALLOCATE PREPARE sync_log_error_count_stmt;

SET @sync_log_sync_desc_exists = (
    SELECT COUNT(*)
    FROM information_schema.columns
    WHERE table_schema = DATABASE()
      AND table_name = 'sync_log'
      AND column_name = 'sync_desc'
);

SET @sync_log_sync_desc_sql = IF(
    @sync_log_sync_desc_exists = 0,
    'ALTER TABLE sync_log ADD COLUMN sync_desc VARCHAR(200)',
    'SELECT 1'
);

PREPARE sync_log_sync_desc_stmt FROM @sync_log_sync_desc_sql;
EXECUTE sync_log_sync_desc_stmt;
DEALLOCATE PREPARE sync_log_sync_desc_stmt;

UPDATE sync_log
SET sync_time = COALESCE(sync_time, started_time),
    total_count = COALESCE(total_count, sync_count),
    error_count = COALESCE(error_count, failed_count)
WHERE started_time IS NOT NULL
   OR sync_count IS NOT NULL
   OR failed_count IS NOT NULL;

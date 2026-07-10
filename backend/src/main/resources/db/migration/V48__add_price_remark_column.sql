SET @price_remark_exists = (
    SELECT COUNT(*)
    FROM information_schema.columns
    WHERE table_schema = DATABASE()
      AND table_name = 'price'
      AND column_name = 'remark'
);

SET @price_remark_sql = IF(
    @price_remark_exists = 0,
    'ALTER TABLE price ADD COLUMN remark VARCHAR(500) COMMENT ''备注''',
    'SELECT 1'
);

PREPARE price_remark_stmt FROM @price_remark_sql;
EXECUTE price_remark_stmt;
DEALLOCATE PREPARE price_remark_stmt;

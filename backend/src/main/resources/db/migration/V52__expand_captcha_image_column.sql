-- Captcha images are stored as Base64 data URLs and exceed the legacy 500-char limit.

SET @captcha_image_needs_expand = (
    SELECT COUNT(*)
    FROM information_schema.columns
    WHERE table_schema = DATABASE()
      AND table_name = 'sys_captcha'
      AND column_name = 'captcha_image'
      AND data_type NOT IN ('text', 'mediumtext', 'longtext')
);

SET @captcha_image_expand_sql = IF(
    @captcha_image_needs_expand > 0,
    'ALTER TABLE sys_captcha MODIFY COLUMN captcha_image TEXT COMMENT ''验证码图片Base64''',
    'SELECT 1'
);

PREPARE captcha_image_expand_stmt FROM @captcha_image_expand_sql;
EXECUTE captcha_image_expand_stmt;
DEALLOCATE PREPARE captcha_image_expand_stmt;

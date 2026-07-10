CREATE TABLE IF NOT EXISTS platform_event_outbox (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    event_id VARCHAR(64) NOT NULL,
    event_type VARCHAR(120) NOT NULL,
    event_version INT NOT NULL DEFAULT 1,
    aggregate_type VARCHAR(120) NOT NULL,
    aggregate_id VARCHAR(120) NOT NULL,
    tenant_id VARCHAR(64) NULL,
    organization_id VARCHAR(64) NULL,
    source_service VARCHAR(120) NOT NULL,
    source_module VARCHAR(120) NULL,
    destination_exchange VARCHAR(120) NOT NULL,
    routing_key VARCHAR(160) NOT NULL,
    payload_json TEXT NOT NULL,
    headers_json TEXT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
    retry_count INT NOT NULL DEFAULT 0,
    max_retry_count INT NOT NULL DEFAULT 5,
    next_retry_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    locked_by VARCHAR(120) NULL,
    locked_until DATETIME NULL,
    published_time DATETIME NULL,
    failed_time DATETIME NULL,
    dead_letter_time DATETIME NULL,
    last_error_code VARCHAR(120) NULL,
    last_error_message VARCHAR(1000) NULL,
    trace_id VARCHAR(100) NULL,
    idempotency_key VARCHAR(180) NOT NULL,
    created_by VARCHAR(100) NULL,
    created_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT uk_platform_event_outbox_event_id UNIQUE (event_id),
    CONSTRAINT uk_platform_event_outbox_idempotency UNIQUE (idempotency_key),
    INDEX idx_platform_event_outbox_status_retry (status, next_retry_time),
    INDEX idx_platform_event_outbox_lock (locked_by, locked_until),
    INDEX idx_platform_event_outbox_aggregate (aggregate_type, aggregate_id),
    INDEX idx_platform_event_outbox_event_type (event_type),
    INDEX idx_platform_event_outbox_trace_id (trace_id)
);

INSERT INTO sys_dict (category, dict_key, dict_value, extra_value, sort_order, status, remark, created_time, updated_time)
SELECT * FROM (
    SELECT 'platform_event_outbox_status' AS category, 'PENDING' AS dict_key, '待发布' AS dict_value, '#64748B' AS extra_value, 1 AS sort_order, 'ACTIVE' AS status, '平台事件Outbox状态' AS remark, NOW() AS created_time, NOW() AS updated_time
    UNION ALL SELECT 'platform_event_outbox_status', 'PROCESSING', '处理中', '#3B82F6', 2, 'ACTIVE', '平台事件Outbox状态', NOW(), NOW()
    UNION ALL SELECT 'platform_event_outbox_status', 'PUBLISHED', '已发布', '#10B981', 3, 'ACTIVE', '平台事件Outbox状态', NOW(), NOW()
    UNION ALL SELECT 'platform_event_outbox_status', 'RETRYING', '待重试', '#F59E0B', 4, 'ACTIVE', '平台事件Outbox状态', NOW(), NOW()
    UNION ALL SELECT 'platform_event_outbox_status', 'FAILED', '发布失败', '#EF4444', 5, 'ACTIVE', '平台事件Outbox状态', NOW(), NOW()
    UNION ALL SELECT 'platform_event_outbox_status', 'DEAD_LETTER', '死信', '#7F1D1D', 6, 'ACTIVE', '平台事件Outbox状态', NOW(), NOW()
) AS new_dicts
WHERE NOT EXISTS (
    SELECT 1 FROM sys_dict d
    WHERE d.category = new_dicts.category AND d.dict_key = new_dicts.dict_key
);

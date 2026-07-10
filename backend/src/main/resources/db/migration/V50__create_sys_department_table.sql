-- Department table used by organization and role management.

CREATE TABLE IF NOT EXISTS sys_department (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    parent_id BIGINT,
    dept_code VARCHAR(50) NOT NULL,
    dept_name VARCHAR(100) NOT NULL,
    dept_type VARCHAR(20) NOT NULL DEFAULT 'DEPARTMENT',
    leader_id BIGINT,
    sort_order INT DEFAULT 0,
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    path VARCHAR(500),
    level INT DEFAULT 1,
    created_time DATETIME DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uk_sys_department_dept_code (dept_code),
    INDEX idx_sys_department_parent (parent_id),
    INDEX idx_sys_department_status (status),
    INDEX idx_sys_department_sort (sort_order)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

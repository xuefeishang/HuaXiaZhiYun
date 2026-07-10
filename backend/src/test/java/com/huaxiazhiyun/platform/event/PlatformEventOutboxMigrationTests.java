package com.huaxiazhiyun.platform.event;

import static org.assertj.core.api.Assertions.assertThat;

import java.nio.charset.StandardCharsets;
import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import javax.sql.DataSource;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.ClassPathResource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.embedded.EmbeddedDatabaseBuilder;
import org.springframework.jdbc.datasource.embedded.EmbeddedDatabaseType;
import org.springframework.jdbc.datasource.init.ResourceDatabasePopulator;

class PlatformEventOutboxMigrationTests {

    @Test
    void platformEventOutboxMigrationCreatesContractColumnsIndexesAndStatusDictionary() throws SQLException {
        DataSource dataSource = new EmbeddedDatabaseBuilder()
                .setType(EmbeddedDatabaseType.H2)
                .setName("platform-event-outbox;MODE=MySQL;DATABASE_TO_UPPER=false")
                .build();
        JdbcTemplate jdbcTemplate = new JdbcTemplate(dataSource);

        jdbcTemplate.execute("""
                CREATE TABLE sys_dict (
                    id BIGINT AUTO_INCREMENT PRIMARY KEY,
                    category VARCHAR(100) NOT NULL,
                    dict_key VARCHAR(100) NOT NULL,
                    dict_value VARCHAR(100) NOT NULL,
                    extra_value VARCHAR(255),
                    sort_order INT,
                    status VARCHAR(20),
                    remark VARCHAR(255),
                    created_time DATETIME,
                    updated_time DATETIME
                )
                """);

        ResourceDatabasePopulator populator = new ResourceDatabasePopulator();
        populator.setSqlScriptEncoding(StandardCharsets.UTF_8.name());
        populator.addScript(new ClassPathResource("db/migration/V53__create_platform_event_outbox.sql"));
        populator.execute(dataSource);

        List<String> columns = columnNames(dataSource, "platform_event_outbox");

        assertThat(columns).contains(
                "event_id",
                "event_type",
                "aggregate_type",
                "aggregate_id",
                "destination_exchange",
                "routing_key",
                "payload_json",
                "status",
                "retry_count",
                "max_retry_count",
                "locked_by",
                "locked_until",
                "idempotency_key",
                "trace_id"
        );

        List<String> indexNames = indexNames(dataSource, "platform_event_outbox");

        assertThat(indexNames)
                .anyMatch(name -> name.startsWith("uk_platform_event_outbox_event_id"))
                .anyMatch(name -> name.startsWith("uk_platform_event_outbox_idempotency"))
                .contains(
                        "idx_platform_event_outbox_status_retry",
                        "idx_platform_event_outbox_lock"
                );

        List<String> statuses = jdbcTemplate.queryForList("""
                SELECT dict_key
                FROM sys_dict
                WHERE category = 'platform_event_outbox_status'
                ORDER BY sort_order
                """, String.class);

        assertThat(statuses).containsExactly(
                "PENDING",
                "PROCESSING",
                "PUBLISHED",
                "RETRYING",
                "FAILED",
                "DEAD_LETTER"
        );

        jdbcTemplate.update("""
                INSERT INTO platform_event_outbox (
                    event_id,
                    event_type,
                    aggregate_type,
                    aggregate_id,
                    source_service,
                    destination_exchange,
                    routing_key,
                    payload_json,
                    idempotency_key
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                "evt-test-001",
                "platform.outbox.smoke",
                "SMOKE",
                "1",
                "platform-event-smoke",
                "platform.event.topic",
                "platform.outbox.smoke",
                "{\"ok\":true}",
                "SMOKE:1:platform.outbox.smoke"
        );

        Map<String, Object> saved = jdbcTemplate.queryForMap("""
                SELECT status, retry_count, max_retry_count
                FROM platform_event_outbox
                WHERE event_id = ?
                """, "evt-test-001");

        assertThat(saved)
                .containsEntry("status", "PENDING")
                .containsEntry("retry_count", 0)
                .containsEntry("max_retry_count", 5);
    }

    private static List<String> columnNames(DataSource dataSource, String tableName) throws SQLException {
        List<String> names = new ArrayList<>();
        try (Connection connection = dataSource.getConnection();
             ResultSet columns = connection.getMetaData().getColumns(null, null, tableName, null)) {
            while (columns.next()) {
                names.add(columns.getString("COLUMN_NAME"));
            }
        }
        return names;
    }

    private static List<String> indexNames(DataSource dataSource, String tableName) throws SQLException {
        List<String> names = new ArrayList<>();
        try (Connection connection = dataSource.getConnection();
             ResultSet indexes = connection.getMetaData().getIndexInfo(null, null, tableName, false, false)) {
            while (indexes.next()) {
                String indexName = indexes.getString("INDEX_NAME");
                if (indexName != null) {
                    names.add(indexName);
                }
            }
        }
        return names;
    }
}

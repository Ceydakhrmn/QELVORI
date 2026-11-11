package com.qelvori;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.Map;
import org.junit.jupiter.api.Test;

class DatabaseUrlTest {

    @Test
    void turnsAHostedDatabaseAddressIntoDataSourceSettings() {
        Map<String, String> properties = DatabaseUrl.toDataSourceProperties(
                "postgresql://neondb_owner:p%40ss@ep-cool-name.eu-central-1.aws.neon.tech/neondb"
                        + "?sslmode=require&channel_binding=require");

        assertThat(properties).containsExactly(
                Map.entry("spring.datasource.url",
                        "jdbc:postgresql://ep-cool-name.eu-central-1.aws.neon.tech/neondb?sslmode=require"),
                Map.entry("spring.datasource.username", "neondb_owner"),
                Map.entry("spring.datasource.password", "p@ss"));
    }

    @Test
    void keepsThePortAndAcceptsThePostgresScheme() {
        assertThat(DatabaseUrl.toDataSourceProperties("postgres://me:secret@localhost:5433/qelvori"))
                .containsEntry("spring.datasource.url", "jdbc:postgresql://localhost:5433/qelvori")
                .containsEntry("spring.datasource.username", "me")
                .containsEntry("spring.datasource.password", "secret");
    }

    @Test
    void leavesJdbcUrlsAndMissingValuesAlone() {
        assertThat(DatabaseUrl.toDataSourceProperties("jdbc:postgresql://localhost:5433/qelvori")).isEmpty();
        assertThat(DatabaseUrl.toDataSourceProperties(null)).isEmpty();
    }
}

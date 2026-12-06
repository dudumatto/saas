package com.businesserp;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.UUID;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DataSourceTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;
import com.businesserp.foundation.tenant.TenantTransactionRunner;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.postgresql.PostgreSQLContainer;

@Testcontainers(disabledWithoutDocker = true)
class RlsIntegrationTest {
    private static final UUID TENANT_A = UUID.fromString("00000000-0000-4000-8000-000000000001");
    private static final UUID TENANT_B = UUID.fromString("00000000-0000-4000-8000-000000000002");
    @Container
    static final PostgreSQLContainer postgres = new PostgreSQLContainer("postgres:17.11-alpine");
    static HikariDataSource runtime;
    static JdbcTemplate jdbc;
    static TenantTransactionRunner tenantTransactions;

    @BeforeAll
    static void initializeDatabase() throws Exception {
        try (Connection connection = admin(); Statement statement = connection.createStatement()) {
            statement.execute("CREATE ROLE erp_owner NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS");
            statement.execute("CREATE ROLE erp_migrator LOGIN NOINHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD 'migrator-test'");
            statement.execute("CREATE ROLE erp_runtime LOGIN NOINHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD 'runtime-test'");
            statement.execute("GRANT erp_owner TO erp_migrator");
            statement.execute("CREATE SCHEMA app AUTHORIZATION erp_owner");
            statement.execute("GRANT USAGE ON SCHEMA app TO erp_runtime");
            statement.execute("GRANT USAGE ON SCHEMA app TO erp_migrator");
            statement.execute("ALTER DEFAULT PRIVILEGES FOR ROLE erp_owner IN SCHEMA app GRANT SELECT, INSERT, UPDATE ON TABLES TO erp_runtime");
        }
        Flyway.configure().dataSource(postgres.getJdbcUrl(), "erp_migrator", "migrator-test")
                .defaultSchema("app").schemas("app").initSql("SET ROLE erp_owner")
                .locations("classpath:db/migration").load().migrate();

        HikariConfig config = new HikariConfig();
        config.setJdbcUrl(postgres.getJdbcUrl());
        config.setUsername("erp_runtime");
        config.setPassword("runtime-test");
        config.setMaximumPoolSize(1);
        config.setMinimumIdle(1);
        config.setConnectionTimeout(5_000);
        runtime = new HikariDataSource(config);
        jdbc = new JdbcTemplate(runtime);
        tenantTransactions = new TenantTransactionRunner(new TransactionTemplate(new DataSourceTransactionManager(runtime)), jdbc);

        try (Connection connection = admin(); Statement statement = connection.createStatement()) {
            statement.execute("INSERT INTO app.organizations(id,name) VALUES ('" + TENANT_A + "','Fictional A'),('" + TENANT_B + "','Fictional B')");
        }
    }

    @AfterAll
    static void closePool() { if (runtime != null) runtime.close(); }

    @Test
    void rolesAndTablesAreLeastPrivilegeAndForcedRls() {
        assertEquals(Boolean.FALSE, jdbc.queryForObject("SELECT rolsuper FROM pg_roles WHERE rolname='erp_runtime'", Boolean.class));
        assertEquals(Boolean.FALSE, jdbc.queryForObject("SELECT rolcreatedb FROM pg_roles WHERE rolname='erp_runtime'", Boolean.class));
        assertEquals(Boolean.FALSE, jdbc.queryForObject("SELECT rolcreaterole FROM pg_roles WHERE rolname='erp_runtime'", Boolean.class));
        assertEquals(Boolean.FALSE, jdbc.queryForObject("SELECT rolreplication FROM pg_roles WHERE rolname='erp_runtime'", Boolean.class));
        assertEquals(Boolean.FALSE, jdbc.queryForObject("SELECT rolbypassrls FROM pg_roles WHERE rolname='erp_runtime'", Boolean.class));
        assertEquals(Boolean.FALSE, jdbc.queryForObject("SELECT pg_has_role('erp_runtime','erp_owner','MEMBER')", Boolean.class));
        assertEquals(Boolean.FALSE, jdbc.queryForObject("SELECT has_schema_privilege('erp_runtime','app','CREATE')", Boolean.class));
        assertEquals(Boolean.FALSE, jdbc.queryForObject("SELECT has_table_privilege('erp_runtime','app.organizations','DELETE')", Boolean.class));
        // Runtime cannot own tables; owner is erp_owner and FORCE RLS is enforced.
        assertEquals("erp_owner", jdbc.queryForObject("SELECT r.rolname FROM pg_class c JOIN pg_roles r ON r.oid=c.relowner WHERE c.oid='app.organizations'::regclass", String.class));
        assertTrue(jdbc.queryForObject("SELECT relforcerowsecurity FROM pg_class WHERE oid='app.organizations'::regclass", Boolean.class));
    }

    @Test
    void missingContextIsClosedAndPooledConnectionDoesNotLeakAfterCommitOrRollback() {
        assertEquals(0, jdbc.queryForObject("SELECT count(*) FROM app.organizations", Integer.class));
        assertThrows(RuntimeException.class, () -> jdbc.update("INSERT INTO app.organizations(id,name) VALUES (?,?)", UUID.fromString("00000000-0000-4000-8000-000000000004"), "No tenant context"));
        assertEquals(1, tenantTransactions.inTenant(TENANT_A, () -> jdbc.queryForObject("SELECT count(*) FROM app.organizations", Integer.class)));
        assertEquals(0, jdbc.queryForObject("SELECT count(*) FROM app.organizations", Integer.class));
        assertThrows(RuntimeException.class, () -> tenantTransactions.inTenant(TENANT_B, () -> {
            assertEquals(1, jdbc.queryForObject("SELECT count(*) FROM app.organizations", Integer.class));
            throw new IllegalStateException("rollback test");
        }));
        assertEquals(0, jdbc.queryForObject("SELECT count(*) FROM app.organizations", Integer.class));
    }

    @Test
    void tenantCannotInsertAnotherTenantsOrganization() {
        assertThrows(RuntimeException.class, () -> tenantTransactions.inTenant(TENANT_A, () -> {
            jdbc.update("INSERT INTO app.organizations(id,name) VALUES (?,?)", UUID.fromString("00000000-0000-4000-8000-000000000003"), "Cross tenant");
            return null;
        }));
        assertEquals(0, jdbc.queryForObject("SELECT count(*) FROM app.organizations WHERE id='00000000-0000-4000-8000-000000000003'", Integer.class));
    }

    @Test
    void companyAndBranchReferencesCannotCrossOrganizations() throws Exception {
        try (Connection connection = runtime.getConnection(); Statement statement = connection.createStatement()) {
            statement.execute("BEGIN");
            statement.execute("SELECT set_config('app.organization_id','" + TENANT_A + "',true)");
            statement.execute("INSERT INTO app.companies(id,organization_id,legal_name) VALUES ('00000000-0000-4000-8000-000000000010','" + TENANT_A + "','Company A')");
            statement.execute("COMMIT");
        }
        assertThrows(SQLException.class, () -> {
            try (Connection connection = admin(); Statement statement = connection.createStatement()) {
                statement.execute("INSERT INTO app.branches(id,organization_id,company_id,name) VALUES ('00000000-0000-4000-8000-000000000011','" + TENANT_B + "','00000000-0000-4000-8000-000000000010','Cross tenant')");
            }
        });
    }

    private static Connection admin() throws SQLException {
        return DriverManager.getConnection(postgres.getJdbcUrl(), postgres.getUsername(), postgres.getPassword());
    }
}

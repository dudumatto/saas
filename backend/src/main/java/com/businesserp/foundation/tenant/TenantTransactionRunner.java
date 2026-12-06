package com.businesserp.foundation.tenant;
import java.util.UUID;
import java.util.function.Supplier;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;
@Component
public class TenantTransactionRunner {
    private final TransactionTemplate transactions;
    private final JdbcTemplate jdbc;
    public TenantTransactionRunner(TransactionTemplate transactions, JdbcTemplate jdbc) { this.transactions = transactions; this.jdbc = jdbc; }
    public <T> T inTenant(UUID organizationId, Supplier<T> work) {
        if (organizationId == null) throw new IllegalArgumentException("organizationId is required");
        if (work == null) throw new IllegalArgumentException("work is required");
        if (TransactionSynchronizationManager.isActualTransactionActive()) {
            throw new IllegalStateException("Tenant transaction cannot be nested in an existing transaction");
        }
        return transactions.execute(status -> {
            jdbc.queryForObject("select set_config('app.organization_id', ?, true)", String.class, organizationId.toString());
            return work.get();
        });
    }
}

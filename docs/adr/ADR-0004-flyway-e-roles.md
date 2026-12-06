# ADR-0004 — Flyway, propriedade do schema e rollout

- **Status:** aceita e aplicada na migration inicial (06/12/2026); testes Testcontainers confirmam Flyway sob `erp_owner` e runtime sem DDL.
- **Decisão aprovada:** Flyway é fonte do schema; Hibernate `ddl-auto=validate`; migração aplicada não é reescrita.

## Decisão recomendada

- SQL versionado e explícito em `backend/src/main/resources/db/migration`, prefixo sequencial `V...__descricao.sql`; migrations forward-only. Nunca usar `clean`, Hibernate `update/create/create-drop` em ambiente compartilhado.
- Ambiente local/CI pode recriar banco efêmero por meio de fixture controlada; staging/prod fazem backup quando aplicável, backup pré-mudança crítica, migration review, checksum, compatibilidade e health check antes de liberar deploy.
- Usuário de runtime é distinto do migrator e não tem DDL nem ownership; credencial `erp_migrator` é usada somente em pipeline/deployment controlado. Não conceder login de owner a serviço web. Flyway não roda automaticamente na inicialização do runtime de produção.
- Mudanças de coluna usam expand-contract: adicionar coluna compatível → deploy código de leitura/escrita dual ou nova → backfill limitado/idempotente → validar → retirar antiga em deploy posterior. Índices grandes criam com estratégia PostgreSQL segura (`CONCURRENTLY` quando necessário e migration transacional adaptada).
- Cada migration especifica impacto de lock/tempo, idempotência, RLS/policies, constraints e plano de rollback operacional. Alterações de dados devem ser reiniciáveis. Rollback preferido por migration corretiva; restore completo é último recurso.
- Boot `ddl-auto=validate` detecta drift sem alterá-lo. CI testa banco vazio e caminho de upgrade sobre a migration anterior suportada.

## Gate

Provar que role runtime não consegue CREATE/ALTER/DROP, que scripts aplicados mantêm checksum e que deploy separa credenciais/runtime. RLS/policy deve ser instalada junto com a tabela tenant-owned, sem janela aberta para tráfego.

## Detalhe da fundação aplicado

`erp_migrator` recebe apenas `CONNECT` e `USAGE` no schema, mais membership `SET` para `erp_owner`; não recebe `CREATE`. Flyway executa `SET ROLE erp_owner` via `spring.flyway.init-sqls` antes de criar `app.flyway_schema_history` e de processar DDL. Flyway 12.11 marca a API `initSql` como depreciada e sugere callback `AFTER_CONNECT`; a substituição só deve ocorrer após provar em Testcontainers que a conexão Flyway já assume owner antes de qualquer acesso ao schema. Por enquanto o aviso de depreciação é conhecido, registrado e preferível a conceder DDL ao migrator.

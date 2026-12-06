# ADR-0001 — Isolamento multi-tenant no PostgreSQL e HikariCP

- **Status:** aceita para a fundação (06/12/2026); parte aplicada em V1 e TenantTransactionRunner; autorização de memberships ainda bloqueia endpoints empresariais.
- **Decisores:** responsável pelo produto e implementação.
- **Data:** 06/12/2026.

## Contexto

PostgreSQL compartilhado precisa prevenir leitura/escrita cross-tenant apesar de erro de filtro do repositório, conexão reutilizada ou relação malformada. RLS não substitui autorização no serviço. O runtime não pode ser proprietário nem administrador do banco.

## Decisão recomendada

1. Papéis sem login/privilégios administrativos para ownership e migração: `erp_owner` NOLOGIN dono do schema; `erp_migrator` LOGIN usado apenas pelo pipeline/ação de migração, membro de `erp_owner`, sem SUPERUSER, CREATEDB, CREATEROLE, REPLICATION ou BYPASSRLS; `erp_runtime` LOGIN, NÃO proprietário, sem membership de owner/migrator, sem atributos administrativos e sem `BYPASSRLS`. Runtime recebe somente `CONNECT`, `USAGE` no schema, DML necessário em tabelas e sequence usage/select; nunca `CREATE`, `ALTER`, `DROP` ou grants amplos futuros. Restringir `PUBLIC` e `default privileges`.
2. `FORCE ROW LEVEL SECURITY` em cada tabela tenant-owned, mais policies `USING` e `WITH CHECK`. Confirmar com catálogo `pg_roles`, `pg_class.relowner`, `relforcerowsecurity`, grants efetivos e testes de SQL que `erp_runtime` não é owner nem bypass. Superuser continua capaz de bypassar; credencial superuser não existe no app.
3. Política compara `organization_id` com `NULLIF(current_setting('app.organization_id', true), '')::uuid`. Contexto ausente/empty resulta NULL, e predicado não é TRUE: deny-by-default. Contexto malformado falha em erro de cast, nunca autoriza. `WITH CHECK` bloqueia insert/update para tenant diferente. Não definir policy permissiva com condição `OR` que permita valor nulo.
4. Spring Security resolve token → usuário → membership ativa → escopos e entitlement atuais. Autorizar operação por recurso/ação/empresa/filial antes de usar tenant context como defesa no banco. Não derivar tenant confiável do payload/JWT claims antigos. IDs UUID nunca substituem autorização.
5. Cada transação empresarial inicia com contexto tenant **local à transação**: via interceptor transacional Spring e `SET LOCAL app.organization_id = '<UUID validado>'` ou `select set_config('app.organization_id', ?, true)`. O terceiro argumento `true` exige escopo transaction-local. Nenhum acesso a tabela tenant-owned antes de setar contexto. Não usar `connectionInitSql`, `SET` de sessão, campo estático/thread-local sem limpeza, nem tenant-global no pool.
6. HikariCP empresta conexões; não é fronteira de tenant. Toda transação tem `SET LOCAL`; commit/rollback devolve conexão com contexto eliminado. Contexto ausente é fail-closed. Async/jobs criam contexto explícito por tenant, uma transação por unidade de trabalho, e limpam via transaction boundary; não carregam contexto de thread. Não contornar transação com `REQUIRES_NEW` sem reaplicar contexto.
7. Migrations executam com `erp_migrator` em etapa controlada antes do runtime. Runtime não roda Flyway nem possui DDL. Tabelas/policies criadas pelo migrator/owner continuam sob `FORCE RLS`; seeds administrativos usam contexto/fluxo explícito.
8. FKs tenant-aware: pai expõe `UNIQUE(organization_id,id)`; filho referencia `(organization_id,parent_id)`. Filial expõe `UNIQUE(organization_id,company_id,id)` e referencia company `(organization_id,id)`. Linhas filhos com company + branch referenciam a chave tripla. Produto, depósito, contas e documentos garantem mesma empresa/tenant por FK composta, incluindo a cadeia quando aplicável.

## HikariCP — política inicial

HikariCP gerenciado pelo Spring Boot BOM; sem configuração `connectionInitSql` para tenant. Pool dimensionado por `max_connections`, réplicas e conexões reservadas; não escolher tamanho sem ambiente. Ativar leak detection apenas de forma diagnóstica e com limiar fundamentado, timeouts finitos, validação JDBC apropriada e métricas de active/idle/pending/timeouts. Adquirir conexão dentro do limite; não abrir conexões por tenant. Configuração transacional precisa ser ativada no mesmo connection/session que executa queries JPA.

## Verificações obrigatórias

- Role runtime não é owner, não tem `rolsuper`, `rolbypassrls`, `rolcreatedb`, `rolcreaterole`, `rolreplication`, nem membership de role privilegiada; grants conferidos em `information_schema`/catálogos.
- Sem contexto: SELECT retorna zero; INSERT/UPDATE falha RLS; contexto de tenant A não lê nem escreve B.
- Contexto vazio/malformado não abre acesso.
- Testar mesma conexão física reciclada após A commit, A rollback, exceção, transação sem tenant e job; último caso não pode herdar A.
- Testar entidade company/branch inconsistente com organization, mesmo se IDs são válidos.
- Testar owner com FORCE, migration e runtime; testar prepared statement/ORM, pool e transações aninhadas.

## Consequências e limites

RLS protege contra omissões acidentais no código se contexto correto é instalado. Um invasor com execução SQL arbitrária sob runtime pode tentar alterar GUC; RLS não protege de comprometimento completo da aplicação. Queries administrativas cross-tenant não devem reutilizar runtime com policy bypass; rotina restrita, audível e separada precisa de desenho específico.

## Alternativas rejeitadas

- Tenant só em filtro Java: proteção insuficiente contra omissão/BOLA.
- `SET app.organization_id` de sessão/conexão: vazamento em Hikari após conexão reciclada.
- Runtime owner/SUPERUSER/BYPASSRLS: remove barreira de banco.
- Schema/database por cliente ou microserviços: contradiz PostgreSQL compartilhado e custo/arquitetura aprovados.

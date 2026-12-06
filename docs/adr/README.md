# Registro de decisões de arquitetura

Este índice separa bloqueios da fundação e decisões que podem esperar o módulo. Nenhum ADR altera decisão consolidada do produto. Toda aprovação registra data, responsável, contexto e consequências.

## Bloqueantes da fundação

| ADR | Tema | Gate |
|---|---|---|
| [0001](ADR-0001-isolamento-postgresql.md) | Role PostgreSQL, RLS/FORCE, contexto transacional, HikariCP, FKs compostas e autorização multi-tenant | Antes de qualquer tabela/endpoint empresarial |
| [0002](ADR-0002-sessoes-jwt.md) | JWT, refresh, cookies/CSRF, sessões por plataforma, MFA | Antes de identidade |
| [0003](ADR-0003-contratos-rest.md) | REST/OpenAPI, erros, paginação, idempotência e versionamento | Antes de controllers da fundação |
| [0004](ADR-0004-flyway-e-roles.md) | Flyway, migração separada, ownership e rollout expand-contract | Antes de primeira migration |
| [0005](ADR-0005-fronteiras-modulith.md) | Spring Modulith, API/internal, eventos e regras de dependência | Antes do primeiro módulo backend |
| [0006](ADR-0006-segredos-backups-admin.md) | Criptografia, segredos, endpoints admin, backups/restore | Mínimo local na fundação; completo antes de sandbox/prod |

## Bloqueantes por módulo (não bloqueiam a fundação)

| ADR | Tema | Gate |
|---|---|---|
| [0007](ADR-0007-integridade-financeira.md) | Saldo financeiro negativo, precisão, liquidações concorrentes e ledger | Antes do financeiro |
| [0008](ADR-0008-integridade-estoque.md) | APIs restritas, invariantes e concorrência do estoque | Antes do estoque/comercial/compras |
| [0009](ADR-0009-webhooks-cotas-automacoes.md) | Webhooks, entitlements/cotas, outbox e automações | Billing antes da comercialização; automações antes do módulo |
| [0010](ADR-0010-dominios-operacionais.md) | Esquema adicional de sessões, convites, vendas, compras parciais, aprovações, campos, notificações, arquivos e exceções | Resolver incrementalmente antes de cada módulo |
| [0011](ADR-0011-toolchain-ci.md) | Toolchain pinada, build reprodutível e CI sem deployment | Aplicado; execução remota depende de envio autorizado |
| [0012](ADR-0012-observabilidade-otel.md) | Instrumentação OpenTelemetry sem collector local automático | Aplicado com sampling padrão zero |

## Itens ainda não detalhados por ADR

Conciliação N:N/tolerância, fechamento/retroatividade, recebimento de compra e geração de obrigação, custom-field em dados antigos, limites de importação, contratos/produtores, regiões RPO/RTO e metas operacionais permanecem em `PENDENCIAS.md` e serão convertidos em ADR no gate listado. Ver [inventário local e toolchain](../architecture/TOOLCHAIN.md).

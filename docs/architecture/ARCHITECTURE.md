# Arquitetura

**Status:** fundação local implementada; módulos empresariais e autenticação continuam fora do escopo. Decisões aprovadas estão em `DECISOES_DO_PROJETO.md` e nos ADRs aceitos.

## Limites e componentes

ERP B2B multi-tenant para operações internas. Organização é tenant e unidade de assinatura; empresas/filiais refinam escopo. Registro de vendas de canais externos, sem marketplace/checkout. Não é banco, iniciador de pagamentos, sistema fiscal/contábil completo nem produto com IA.

```mermaid
flowchart LR
  U[Usuário empresarial] --> WEB[ERP Web React]
  V[Visitante] --> LAND[Landing pública]
  O[Responsável SaaS] --> ADM[Admin Electron privado]
  WEB --> API[API REST /api/v1 — Spring Boot/Modulith]
  ADM --> API
  API --> DOM[Módulos de domínio]
  API --> OPS[Identidade, auditoria, outbox, billing]
  DOM --> DB[(PostgreSQL compartilhado)]
  OPS --> DB
  API --> ST[Storage privado via adaptador]
  API --> EXT[Adaptadores externos]
  EXT --> MOCK[Mocks/Mailpit]
  EXT --> SANDBOX[Pluggy Sandbox / Stripe Test]
  FUT[Expo/Electron empresarial futuros] -. HTTPS .-> API
```

## Decisões aprovadas

- Backend único Java 21/Spring Boot/Spring Modulith, REST versionada; PostgreSQL relacional compartilhado.
- React/TypeScript/Vite, pnpm, Tailwind v4, shadcn/ui customizado, Radix, Lucide, Storybook.
- Spring Security, JWT + refresh rotativo, Argon2id, RBAC e TOTP; Flyway fonte do schema, Hibernate `ddl-auto=validate`.
- Docker Compose local e GitHub Actions. Sem microserviços, Redis ou RabbitMQ inicialmente.
- Admin desktop Electron privado; aplicações desktop/mobile empresariais futuras. Clientes nunca substituem autorização server-side.

## Fronteiras do monólito

Pacotes iniciais: `identity`, `organization`, `authorization`, `finance`, `banking`, `inventory`, `sales`, `purchasing`, `pricing`, `billing`, `notification`, `audit`, `automation`, `reporting`, `files`, `shared`. Criar só o mínimo na fundação. Cada módulo possui API pública e package `internal`; nenhuma dependência a entities/repositories internos ou ciclos. `shared` não contém regras de domínio. `ApplicationModules.verify()` em CI. Transação pertence ao módulo dono; evento durável usa outbox. Ver [ADR-0005](../adr/ADR-0005-fronteiras-modulith.md).

## Fluxos críticos

Comando: autenticar → resolver membership/contexto no servidor → autorizar recurso/ação/empresa/filial → validar invariantes → transação → gravar histórico e evento outbox na mesma transação → responder. Consumidores processam pelo menos uma vez e precisam ser idempotentes. E-mail/webhook não repete efeito financeiro.

Estoque negativo é proibido e operações usam comandos restritos aos fluxos de Vendas, Compras e Ajustes autorizados; não há endpoint genérico para contornar estado de origem. Saldo financeiro pode ficar negativo por situação real: alertar sem rejeitar a movimentação válida. Liquidações, reservas, cotas, webhooks e automações usam atomicidade, lock/versão e idempotência conforme ADR por módulo. Financeiro lança partidas balanceadas; estorno é compensatório. Saldos materializados são projeções reconciliáveis.

## Isolamento multi-tenant

Todas as linhas empresariais carregam `organization_id`; company/branch conforme escopo. FKs compostas incluem tenant/empresa; branch FK é `(organization_id,company_id)` e filhos usam a chave tripla. Contexto deriva de membership validada; payload não é autoridade. RLS com `FORCE ROW LEVEL SECURITY` é defesa adicional. Runtime é não-owner, sem `BYPASSRLS`, atributos administrativos ou DDL; owner NOLOGIN, migrator separado. Contexto é `SET LOCAL` transacional e ausente/vazio falha fechado. HikariCP não recebe tenant via `connectionInitSql` ou `SET` de sessão; rollback/commit limpa contexto. Jobs criam transação por tenant. Ver [ADR-0001](../adr/ADR-0001-isolamento-postgresql.md).

## Estrutura do monorepo

Estrutura implementada; apps futuras só entram quando suas fases forem iniciadas:

```text
business-erp/
  apps/web/                           # React/Vite
  packages/{ui,design-tokens}/        # tokens oficiais e primitivas
  backend/                            # Maven Wrapper e Spring Modulith
  infrastructure/docker/postgres/    # bootstrap de roles local
  scripts/                            # start local, run e verificações
  .github/workflows/ci.yml            # CI; sem deployment
  docs/{architecture,business-rules,database,security,testing,integrations,api,legal,roadmap,adr}/
  .github/workflows/  AGENTS.md  CLAUDE.md  README.md  PENDENCIAS.md
  pnpm-workspace.yaml  pnpm-lock.yaml  docker-compose.yml  .env.example  .gitignore
```

Compartilhar contratos, tokens, validações de formulário e utilitários quando surgirem consumidores. Cálculos, autorização e integridade são backend. Mobile terá interface nativa própria (sem DOM/Radix/shadcn). Codinome `business-erp`; versões fixadas no lockfile pnpm e BOM Maven após builds de compatibilidade.

## Ambientes, operação e escala

Local executa apenas PostgreSQL 17.11 (limite Compose 768 MiB), suficiente para a fundação; Mailpit e adaptadores entram quando identidade/integrações começarem. Testes usam PostgreSQL efêmero em Testcontainers. CI roda build/teste e não faz deploy. OpenTelemetry fica instrumentado, sampling zero e sem collector até ativação explícita. Produção e retenção não são executadas nesta etapa.

Paginar coleções com limites; exportações grandes via job; usar índices medidos, timeout, limites de upload, evitar N+1 e filtros em memória. Relatórios pesados podem usar projeções. Scheduler multi-instância requer lock persistente. Não introduzir cache/fila/particionamento sem métricas e ADR.

## Riscos arquiteturais

- Contexto RLS mal limpo no pool pode vazar tenant.
- FKs simples, relatórios consolidados, arquivos, jobs e eventos podem cruzar tenants.
- Outbox em memória perde eventos em crash; efeitos relevantes precisam persistência.
- Conciliação, custo médio, saldo, trial e cotas sofrem corrida; usar locks/versão e idempotência.
- Webhooks duplicados ou fora de ordem podem regredir assinatura; inbox deduplicada e estado autoritativo.

# Instruções para agentes

## Antes de alterar
Leia integralmente `DECISOES_DO_PROJETO.md`, `PENDENCIAS.md` e `docs/design-system/DESIGN_SYSTEM.md`; consulte documentação e ADRs do módulo. Inspecione e preserve o conteúdo existente.

## Limites
- ERP B2B; sem marketplace, checkout de mercadorias, iniciação de pagamentos, fiscal/contábil completo ou IA no produto.
- Não contratar serviços, provisionar produção ou usar dados reais sem autorização explícita. Use mocks, seeds fictícios determinísticos e sandboxes.
- Não altere decisões aprovadas ou a fonte do Design System silenciosamente. Registre proposta e impacto em ADR e pendências.
- Dinheiro em `BigDecimal`/`NUMERIC`; estoque negativo é proibido; lançamentos efetivados são estornados, nunca apagados.

## Arquitetura e segurança
- Java 21/Spring Boot/Spring Modulith, monólito modular, REST versionada, PostgreSQL compartilhado e multi-tenant.
- React/TypeScript/Vite, pnpm. Flyway é fonte do schema; Hibernate usa `ddl-auto=validate`.
- Autorização e validação crítica são server-side. Toda consulta, mutação, job, evento, exportação e arquivo respeita tenant, empresa e filial.
- FKs tenant-aware, idempotência e auditoria para operações críticas. Não cruzar módulos acessando repositórios internos; não criar ciclos.
- Role PostgreSQL runtime não é owner, não tem `BYPASSRLS` nem DDL; RLS usa contexto `SET LOCAL` transaction-local e falha fechado sem tenant.
- Saldo financeiro pode ser negativo e deve gerar alerta; não bloquear o registro correto. Estoque negativo segue sempre proibido. Estoque só muda por comandos de domínio de vendas, compras, inventário/ajuste ou transferência autorizados.
- Segredos, tokens, dados bancários e PII não entram em Git, logs ou seeds.

## Interface
`docs/design-system/DESIGN_SYSTEM.md` é a fonte visual. Interface pt-BR, BRL, tema claro e tokens centralizados. Não invente cores, espaçamentos ou sombras; respeite acessibilidade e estados de UI.

## Mudanças
Faça incrementos pequenos e atualize documentação/pendências. Não declare testes sem executá-los. Mudanças de domínio precisam de testes de tenant e invariantes. Migrações compartilhadas aplicadas nunca são editadas retroativamente. Não execute ações destrutivas ou envie dados a terceiros sem autorização explícita.

## Skills e agentes do Codex
- Skills do projeto ficam em `.agents/skills/<nome>/SKILL.md`; carregue a skill aplicável ao tipo de tarefa antes de agir. Skills disponíveis: `design-taste-frontend`, `electron-best-practices`, `orkestrai`, `playwright-best-practices`, `playwright-e2e`, `redesign-existing-projects`, `supabase-postgres-best-practices`, `systematic-debugging`, `vercel-react-best-practices` e `verification-before-completion`.
- Agentes especializados ficam em `.codex/agents/*.toml`. Use-os quando uma tarefa se beneficiar de uma função especializada, especialmente arquiteto para mudanças entre módulos, bugfix para causa raiz difícil, revisores antes da entrega e grafo após alterações de código. Delegar é opcional e não substitui as regras deste arquivo.
- As cópias em `.claude/` são mantidas para Claude Code. Para este projeto, prefira as definições nativas de `.agents/` e `.codex/`.

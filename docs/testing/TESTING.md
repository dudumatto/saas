# Estratégia de testes

Stack aprovada: JUnit, Testcontainers, Vitest, Playwright. Segurança: Semgrep, OWASP ZAP, Trivy, Gitleaks, Dependabot, em ambiente autorizado. A fundação já tem JUnit/Testcontainers, Vitest, teste HTTP/OpenAPI e validação manual automatizada de roles/RLS local.

## Validação executada da fundação

| Verificação | Resultado observado |
|---|---|
| `backend/mvnw.cmd -B verify` | Maven BUILD SUCCESS; 5 testes, 0 falhas, 0 erros, incluindo 4 Testcontainers PostgreSQL 17.11 e 1 `ApplicationModules.verify()`. |
| `pnpm -r build` | UI TypeScript e web Vite 8.4.1 concluídos. |
| `pnpm -r test` | 2 arquivos, 2 testes aprovados (UI e página). |
| `pnpm --filter @business-erp/ui build-storybook` | Storybook 11.0.2 concluído; Vite avisa chunks do Storybook maiores que 500 kB, limitados ao catálogo de desenvolvimento. |
| `scripts/verify-http.ps1` | status/health/OpenAPI HTTP 200; admin e rotas não implementadas negadas. |
| `scripts/verify-postgres.ps1` | roles sem admin/BYPASS, ownership, FORCE RLS, contexto ausente, conexão reciclada, alternância tenant e FK composta. |

Comandos de build/teste podem ser repetidos com os comandos da tabela. PostgreSQL local: `scripts/start-local.ps1`; aplicação com Flyway: `scripts/run-backend.ps1`. A workflow GitHub foi adicionada, mas não executada remotamente.

## Camadas

| Camada | Ferramenta | Escopo |
|---|---|---|
| Unitário backend | JUnit | regras, estados, precisão, política de autorização |
| Integração | JUnit + Testcontainers PostgreSQL | Flyway, constraints/FKs/RLS, transações, locks, repositórios |
| Fronteiras | Spring Modulith | dependências, ciclos, eventos e serviços expostos |
| Contrato | OpenAPI validator/testes API | schema, exemplos, erros, compatibilidade |
| Frontend | Vitest | BRL/pt-BR, validação, estados, acessibilidade básica |
| E2E | Playwright | login, tenant, financeiro, estoque, importação, assinatura fake |
| Segurança | Semgrep/Trivy/Gitleaks/ZAP | SAST, dependências/imagem, segredo, DAST autorizado |
| Resiliência | Testes dirigidos | retry, idempotência, falha de provedor, outbox e restore |

## Isolamento e domínio

Fixtures criam tenants A/B, empresas/filiais permitidas e negadas, usuário multi-org, papel delegado, admin plataforma e usuário suspenso. Para cada endpoint/arquivo/export/job: permitir no escopo, negar tenant B por UUID, negar filial não concedida, negar membership revogada e filtrar corretamente consolidação. Repetir no banco/RLS e em conexão reciclada após commit, rollback, exceção e job.

Financeiro: journal posted balanceado; falha em linha reverte tudo; liquidação parcial concorrente não excede obrigação; replay não duplica; estorno vincula original; transferência não vira receita/despesa; período fechado bloqueia retroatividade. Uma movimentação real pode fazer saldo de conta negativo: deve persistir e alertar, não ser rejeitada por `CHECK(balance >= 0)`. Estoque: duas vendas concorrentes disputam última unidade e somente uma conclui; saldo/reserva jamais negativos. Testar concorrência de custo médio/cotas. Import repetido não duplica; fuzzy match ambíguo exige confirmação.

Webhooks: assinatura falsa negada, ID repetido ack sem efeito duplo, eventos concorrentes/fora de ordem serializados sem regredir estado, retry após falha. Reservas: venda disputa expiry/release e fulfillment; apenas uma transição válida consome. Cotas: últimas unidades são disputadas transacionalmente; alteração de entitlement em paralelo não ultrapassa limite nem apaga dados. Automação: worker cai após efeito antes do ack, lease expira e replay idempotente não repete efeito.

## Integrações, dados e UI

Fake adapters para Resend/Pluggy/Stripe/storage; testar timeout, 429/5xx, assinatura inválida, repetição, ordem invertida, retry, consentimento revogado e ID externo ausente. Nenhuma chamada real em suite padrão.

Seeds fictícios determinísticos; banco PostgreSQL efêmero por Testcontainers com migrações reais (não H2 substituto). Relógio/zona controlados. Vitest/Playwright verificam teclado, foco, labels, erros, vazio/loading/falha, responsividade e tokens do Design System.

## CI e gates

Lint/formatação e compilação; unitário, Testcontainers, fronteiras, Vitest e OpenAPI; SAST/segredos/dependências; E2E local efêmero; DAST apenas alvo autorizado. Release crítico requer evidência de isolamento, concorrência financeira/estoque e migração limpa/upgrade. Comandos dependem das versões escolhidas na fundação.

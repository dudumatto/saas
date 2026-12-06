# Modelo físico do banco, DER e dicionário

O schema de fundação V1 abaixo está aplicado por Flyway. O restante do dicionário é modelo progressivo proposto; implementar migrações de domínio somente quando cada fase começar.

## Convenções

- Schema de aplicação `app`; histórico Flyway em `app`; `snake_case`; PK UUID (ou composta quando o escopo exigir); negócio `DATE`, evento `TIMESTAMPTZ`; estado `VARCHAR + CHECK`.
- Toda linha empresarial inclui `organization_id`; `company_id`/`branch_id` quando aplicável. FKs compostas incluem tenant e empresa quando necessário.
- Configuração/documento mutável: `created_at/by`, `updated_at/by`, `version BIGINT`. Histórico imutável registra ator/instante.
- Dinheiro `NUMERIC(19,4)`, quantidade `NUMERIC(19,6)`, percentuais `NUMERIC(9,6)`. Exibição BRL 2 casas; rounding pendente.
- Soft archive apenas cadastro não financeiro. Histórico não sofre cascade delete. Unicidade/idempotência usa escopo tenant/provedor.
- Constraint não proíbe saldo de conta financeira abaixo de zero. Restrição de não-negativo aplica-se apenas a quantidades de estoque/reserva.

## DDL aplicado — V1 fundação

Schema `app`, versionado em `backend/src/main/resources/db/migration/V1__tenant_foundation.sql`. O bootstrap Compose provisiona ownership/roles/schema antes do Flyway; `erp_owner` não faz login, `erp_migrator` só executa migrações assumindo `erp_owner` na conexão Flyway e `erp_runtime` tem DML sem `DELETE`/DDL.

| Tabela | Colunas e constraints aplicadas |
|---|---|
| `organizations` | `id UUID PK`, `name TEXT NOT NULL` com comprimento 1–160, `created_at TIMESTAMPTZ`; `id` é também a chave do tenant. |
| `companies` | `organization_id UUID NOT NULL`, `id UUID`, `legal_name TEXT NOT NULL` 1–200, `created_at`; PK `(organization_id,id)`, FK tenant-aware a `organizations(id)`. |
| `branches` | `organization_id`, `company_id`, `id`, `name` 1–160, `created_at`; PK `(organization_id,company_id,id)`, FK `(organization_id,company_id)` para `companies`. |
| `flyway_schema_history` | Metadados de migração não empresariais, em `app`, criada e controlada pela role `erp_owner`; não recebe policy tenant. |

As três tabelas empresariais usam `ENABLE ROW LEVEL SECURITY` e `FORCE ROW LEVEL SECURITY`. `organizations` filtra pelo `id`; `companies` e `branches`, por `organization_id`. `USING` e `WITH CHECK` comparam a `NULLIF(current_setting('app.organization_id',true),'')::uuid`. Ausente/vazio retorna zero linhas e impede escrita; UUID malformado gera erro. O runtime não é owner, não tem BYPASSRLS, atributos administrativos, membership owner, DDL ou `DELETE`. RLS é defesa adicional; a role ainda pode definir GUC por SQL, portanto a autorização server-side é obrigatória contra entrada não confiável.

`TenantTransactionRunner` abre uma transação, define contexto por `set_config(..., true)` e rejeita uso dentro de uma transação já ativa. HikariCP não usa inicialização/estado de sessão por tenant. Testes Testcontainers exercitam ausência de contexto, alternância A/B, conexão de pool única após commit/rollback, roles, FORCE RLS e FK composta.

```mermaid
erDiagram
  ORGANIZATIONS ||--o{ COMPANIES : owns
  COMPANIES ||--o{ BRANCHES : contains
  ORGANIZATIONS ||--o{ BRANCHES : scopes
```

## DER

```mermaid
flowchart LR
  U[users] --> M[memberships]
  O[organizations tenant] --> M
  O --> C[companies] --> B[branches]
  M --> MS[membership role scopes]
  R[roles] --> MS
  R --> RP[role permissions] --> P[permissions]
  O --> FA[financial accounts]
  JE[journal entries] --> JL[journal lines] --> FA
  OB[obligations] --> I[installments] --> SA[settlement allocations] --> S[settlements]
  C --> W[warehouses] --> SB[stock balances]
  PR[products] --> SB
  PR --> SM[stock movements]
  W --> SM
  CU[customers] --> SALE[sales] --> SI[sales items]
  O --> AU[audit logs]
  O --> OUT[outbox events]
```

## Dicionário — fundação e autorização

| Tabela | Colunas e regras |
|---|---|
| `users` | `id PK`, `email CITEXT UNIQUE`, `password_hash`, `display_name`, `email_verified_at`, `status CHECK(active,locked,pending)`, timestamps. Sem senha em claro. |
| `organizations` | `id`, `name`, `status`, `default_currency CHAR(3)='BRL'`, `timezone`, timestamps. Raiz do tenant. |
| `memberships` | `id`, `organization_id`, `user_id`, `status`, `joined_at`, `UNIQUE(org,user)`. |
| `companies` | `id`, `organization_id`, `legal_name`, `trade_name`, `tax_id` nullable/protegido, `status`, `UNIQUE(organization_id,id)`. |
| `branches` | `id`, `organization_id`, `company_id`, `name`, `status`, `UNIQUE(organization_id,company_id,id)`, FK `(organization_id,company_id)` → `companies(organization_id,id)`. |
| `roles` | `id`, `organization_id NULL` para papel sistema ou tenant, `code`, `name`, `is_system`; unique parcial por escopo/código. |
| `permissions` | `id`, `code UNIQUE`, `resource`, `action`; catálogo global. |
| `role_permissions` | `role_id`, `permission_id`, PK composta. Permissão não substitui escopo. |
| `membership_role_scopes` | tenant, membership, role, `company_id/branch_id NULL`; FKs compostas, escopo amplo somente se delegado. |
| `refresh_tokens` | user, `family_id`, `token_hash UNIQUE`, issue/expiry/revocation, `replaced_by_id`; detectar replay por família. |
| `audit_logs` | tenant, actor nullable, action/resource/type/id, company/branch scope, time, correlation, reason, metadata allowlisted. Append-only sem secrets. |

## Dicionário — identidade, sessões, MFA e convites

| Tabela | Colunas e constraints propostas |
|---|---|
| `user_sessions` | `id`, `user_id`, `created_at`, `last_seen_at`, `expires_at`, `revoked_at`, `device_label` limitado, `ip_prefix_hash` opcional; lista/revogação por user, sem endereço completo por padrão. |
| `refresh_token_families` | `id`, `user_id`, `created_at`, `absolute_expires_at`, `revoked_at`, `reuse_detected_at`; rotação transacional por família. |
| `refresh_tokens` (detalhamento) | `id`, `family_id`, `token_digest`, `issued_at`, `expires_at`, `used_at`, `revoked_at`, `replaced_by_id`; digest único, nunca token bruto. |
| `user_mfa_methods` | `id`, `user_id`, `kind CHECK(TOTP)`, `secret_ciphertext`, `key_id`, `enabled_at`, `revoked_at`, `last_accepted_step`; replay TOTP bloqueado por step monotônico. Secret envelope encrypted. |
| `mfa_recovery_codes` | `id`, `mfa_method_id`, `code_digest`, `consumed_at`; digest único; um uso transacional. |
| `email_verification_tokens`, `password_reset_tokens` | `id`, user, token digest unique, created/expiry/consumed, request correlation; uso único e índice por digest/expiry; resposta anti-enumeração. |
| `organization_invitations` | `id`, `organization_id`, `email_normalized`, `token_digest`, `invited_by_membership_id`, status pending/accepted/expired/revoked, expiry, accepted user/time; unique de convite pendente por org/email via índice parcial. |
| `invitation_role_scopes` | convite + tenant + role + company/branch escopo; FKs compostas. Ao aceitar, copiar apenas grants que inviter ainda pode delegar e consumir convite atomicamente. |

## Dicionário — financeiro

| Tabela | Colunas e invariantes |
|---|---|
| `financial_accounts` | tenant/company/branch, name, kind bank/cash/digital_wallet/clearing, currency, status, version. Sem credenciais bancárias. |
| `financial_categories` | tenant/company, name, direction, parent nullable, archived; FK tenant-aware. |
| `cost_centers` | tenant/company, code, name, archived, unique no escopo. |
| `ledger_accounts` | tenant, code, name, kind, normal side; catálogo gerencial, não fiscal. |
| `journal_entries` | tenant/company/branch, `entry_date DATE`, occurred time, status draft/posted/reversed, source, idempotency key, `reversal_of_id`; posted imutável. |
| `journal_lines` | tenant, entry, line no, ledger/financial account, `debit`,`credit NUMERIC`; CHECK um lado positivo e outro zero; total balanceado transacionalmente. |
| `obligations` | tenant/company/branch, payable/receivable, counterparty, category, competence date, description, status, source. AP/AR unificado. |
| `installments` | tenant, obligation, number, due date, original/outstanding amount, status; saldo reconciliável e limitado entre 0/original. |
| `settlements` | tenant/company, financial account, settled time, kind, amount, idempotency key, journal entry, reversal link; sem edição destrutiva. |
| `settlement_allocations` | tenant, settlement, installment, amount; soma não excede saldo sob lock. |
| `financial_periods` | tenant/company, start/end, status, close/reopen actor/time/reason; sem sobreposição. |

`financial_accounts` não recebe `CHECK(balance >= 0)`: saldo negativo pode refletir descoberto ou fato já ocorrido. O saldo é derivado de lançamentos; saldo negativo notifica e aparece como condição, mas não impede registrar/reconciliar movimentação real. Stock tem política diferente.

## Dicionário — estoque, comercial e compras

| Tabela | Colunas e invariantes |
|---|---|
| `products` | tenant/company, SKU, name, kind product/service, base unit, active; unique `(org,company,sku)`. Serviço não tem saldo. |
| `warehouses` | tenant/company/branch, name, active; FKs compatíveis. |
| `stock_balances` | PK `(org,warehouse,product)`, physical/reserved qty, average cost, version; `physical>=0`, `reserved>=0`, `reserved<=physical`. Projeção reconciliável. |
| `stock_movements` | tenant/company, warehouse/product, type enum allowlisted, qty>0, unit cost, time, idempotency, reversal link; append-only. Não aceitar source polimórfico sem integridade. Usar vínculos de origem tipados (`stock_sales_sources`, `stock_receipt_sources`, `stock_adjustment_sources`, `stock_transfer_pairs`) com FKs compostas para item e tenant; cada movimento só pode ter a origem permitida pelo tipo. Constraint/trigger deferred ou serviço transacional garante exatamente uma origem; decidir no ADR de estoque. |
| `stock_reservations` | tenant, order/item, product/warehouse, quantity>0, active/consumed/released; operações idempotentes. |
| `customers`, `suppliers` | tenant/company, identidade/contato, archived; identificadores sensíveis protegidos. |
| `sales`, `sales_items` | tenant/company/branch, customer, state, source channel; item guarda qty/preço/desconto/custo snapshot. Venda efetivada imutável. |
| `purchase_orders`, `goods_receipts` | pedido/recebimento separados; recebido não excede pedido; obrigação criada em um gatilho, nunca em ambos. |

## Dicionário — compras parciais, aprovações e extensões

| Tabela | Colunas/regras propostas |
|---|---|
| `quotes`, `quote_items` | tenant/company/branch, customer, status, expiry, total derivável; itens snapshot de descrição, quantidade/preço/desconto. Quote não cria movimento de estoque/ledger. |
| `sales_orders`, `sales_order_items` | tenant/company/branch, quote opcional, estado, source; item conserva ordered/reserved/fulfilled/cancelled qty com CHECK e limite; idempotência por transição. |
| `purchase_order_items` | `ordered_qty`, `received_qty`, `cancelled_qty`, unit cost, status/version; CHECK >= 0 e recebido + cancelado <= pedido; update condicional sob lock. |
| `goods_receipts`, `goods_receipt_items` | receipt header e linha por order item, qty, unit cost, accepted/rejected; unique idempotency; total recebido, inclusive receipts anteriores, nunca supera autorizado. |
| `approval_rules` | tenant/company, resource/action, version, critérios estruturados allowlisted, active; vigência e precedência sem expressão de código arbitrário. |
| `approval_requests` | tenant, resource type/id + versão snapshot, requested_by, status, expires_at, reason, rule snapshot; unique para request ativo e versão do agregado. |
| `approval_steps`, `approval_decisions` | request, ordem, approver scope, decision, reason, acted_at; decisão imutável; autoaprovação/delegação conforme ADR de módulo. |
| `custom_field_definitions` | tenant, entity_type/code, kind enum, required, options schema, version, archived_at; unique `(org,entity_type,code)`. |
| `custom_field_options` | definition + option code/label/order/active; unique `(org,definition,code)`, FK composta. |
| `custom_field_values` | tenant, definition, entity ID/type, `value_text/number/date/boolean/amount` tipados; CHECK exatamente um campo compatível com tipo; unique `(org,definition,entity)`. Referência polimórfica ao recurso deve ser validada no serviço e auditada. |
| `notifications` | tenant, recipient user, kind, resource ref, template/version, status, created/read time, dedupe key unique; sem payload financeiro sensível. |
| `notification_preferences` | user/tenant, channel, kind, enabled, quiet hours/timezone; unique pelo escopo. |
| `notification_deliveries` | notification, channel, status/attempts, provider message ID, sanitized error, timestamps; entrega não é estado do negócio. |
| `attachments` | tenant, resource type/id, object key aleatória, detected MIME, byte size, checksum, uploader, scan status, created/deleted; chave privada e FK/validação de tenant; Storage bucket privado. |
| `automation_rules`, `automation_rule_versions` | tenant, event trigger, condition/action schema versionado e tipado (sem execução de código); status, criador, validação. |
| `automation_runs`, `automation_run_steps` | tenant, rule version, trigger ID, dedupe key, status, attempt, lease, sanitized error, timestamps; unique `(org,rule,trigger,dedupe_key)`. |
| `scheduled_jobs` | tenant nullable global, job key unique por ocorrência, `available_at`, lease, attempts, state; worker claim atômico. |
| `entitlement_overrides` | tenant, feature/limit, value, starts/ends, reason, authorized platform actor, revoked_at; histórico append-only e independente de subscription/admin block. |
| `billing_adjustments` | tenant/subscription, kind, amount/feature, external provider ref, reason/actor/time; não alterar preço/plano aprovado sem decisão comercial. |
| `admin_actions` | actor platform, target tenant/resource, action, reason, before/after allowlisted, requested/approved/expiry, correlation; append-only, sem dados de cliente desnecessários. |

Observação: IDs de recurso em `custom_field_values`, `notifications` e `attachments` não permitem FK polimórfica nativa. Alternativas a decidir no módulo: tabela associativa por tipo, attachment join por agregado ou validação transacional com constraint específica; jamais confiar em `resource_id` sem checagem tenant.

Vínculos de origem de estoque também não devem ser strings livres. Tabelas específicas guardam FK composta para linha de venda, recebimento, ajuste de inventário ou transferência. Vendas/Compras chamam comandos do módulo Inventory; nenhum controller genérico cria saída/entrada apenas com `product_id`, `quantity` e tipo indicado pelo cliente.

## Outbox e integrações

| Tabela | Colunas e regras |
|---|---|
| `outbox_events` | tenant nullable global, event type, aggregate, payload allowlisted, occurred/available, lease, attempts, processed, sanitized error, idempotency unique. Persistido com comando. |
| `webhook_inbox` | provider, event ID, received, signature verified, payload hash, status, processed; unique `(provider,event_id)`. |
| `bank_connections` | tenant/company, provider, external ID não secreto, status, consent expiry, last sync, sanitized error; token cifrado e nunca logado. |
| `bank_transactions` | tenant/account, external ID/hash, date, signed amount, description, batch, reconciliation status; unique conexão + ID. |
| `reconciliations`, `reconciliation_matches` | cabeçalho e alocações N:N auditáveis entre extrato e settlement; limites/tolerâncias via ADR. |
| `plans`, `subscriptions`, `entitlements`, `billing_events` | cobrança separada de acesso; webhook idempotente, IDs externos únicos. |

## Índices e isolamento

Unique em email, membership `(org,user)`, SKU `(org,company,sku)`, externo `(connection,external_id)`. Índices por `(org,company,status,created_at)`, vencimento `(org,company,due_date,status)`, estoque `(org,warehouse,product)`, outbox pendente. Toda FK tenant-owned referencia chave composta. Checks cobrem status, quantidade, saldo e moeda; regras agregadas usam transação/lock ou trigger documentada.

RLS recomendada: `FORCE ROW LEVEL SECURITY`, `USING` e `WITH CHECK`, context `SET LOCAL app.organization_id`, ausente/vazio fail-closed. `erp_runtime` não é owner, não tem `BYPASSRLS` ou atributo administrativo e não possui DDL; owner NOLOGIN e migrator separado. Ver [ADR-0001](../adr/ADR-0001-isolamento-postgresql.md). Testar conexão Hikari reciclada, rollback, exceção e job.

## Pendências da modelagem

Precisão/rounding; trigger ou serviço para balanceamento; escopo do custo médio; intercompany; conciliação N:N/tolerância; fechamento/retroatividade; recebimentos parciais; RLS/pool; tamanho/particionamento; criptografia/rotação de tokens. DDL não implementado.

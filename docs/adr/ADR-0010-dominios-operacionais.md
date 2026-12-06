# ADR-0010 — Extensões do modelo físico dos módulos

- **Status:** diretrizes de esquema aprovadas apenas como proposta; resolver individualmente na implementação de cada módulo. Não bloqueia monorepo/fundação.

## Entidades adicionais

| Área | Entidades/tabelas propostas | Invariantes e decisão pré-código |
|---|---|---|
| MFA/sessões | `user_mfa_methods`, `mfa_recovery_codes`, `user_sessions`, `refresh_token_families`, `email_verification_tokens`, `password_reset_tokens` | TOTP cifrado por envelope; recovery hashed; token de uso único apenas digest; revogação por família/device; definir timeouts e recovery. |
| Convites | `organization_invitations`, `invitation_role_scopes` | digest token, email normalizado, tenant, expirado/aceito/revogado, inviter; papel não excede inviter; unique convite ativo por org/email; aceitar consome atomicamente. |
| Comercial | `quotes`, `quote_items`, `sales_orders`, `sales_order_items`, `sales`, `sales_items`, `sales_returns`, `sales_return_items` | FK composta tenant/company; snapshot de descrição, quantidade, preço, desconto/custo; state machine; orçamento não movimenta stock/ledger. |
| Compras | `purchase_quotes`, `purchase_quote_items`, `purchase_orders`, `purchase_order_items`, `goods_receipts`, `goods_receipt_items` | `ordered_qty`, `received_qty`, `cancelled_qty` não negativos; recebido ≤ saldo pedido; cada receipt parcial tem idempotency key e movement/obligation reference única. Gatilho AP (pedido vs recebimento) é ADR de compras. |
| Aprovações | `approval_rules`, `approval_requests`, `approval_steps`, `approval_decisions` | regra versionada/snapshot no pedido; tenant/company/branch; solicitante≠aprovador quando regra exigir; delegação não escala privilégios; decisão/audit append-only; decisão não substitui revalidação no comando. |
| Campos personalizados | `custom_field_definitions`, `custom_field_options`, `custom_field_values` | tenant/entity type/field code únicos; tipo whitelisted; values tipados/normalizados; FK definition inclui tenant; versão e soft archive; obrigatório novo precisa plano para registros existentes; JSONB só quando tipo/validação explícitos. |
| Notificações | `notifications`, `notification_preferences`, `notification_deliveries` | tenant/user, canal, template/event ref, estado lido/delivered/failed, dedupe key; conteúdo financeiro mínimo; status da entrega separado do negócio. |
| Arquivos | `attachments`, `attachment_access_events` | tenant/resource key, object key aleatória, mime detectado, bytes, hash, uploader, scan state; private bucket, autorização em cada download; não cascade em auditoria. |
| Automação | `automation_rules`, `automation_rule_versions`, `automation_runs`, `automation_run_steps`, `scheduled_jobs`, `outbox_events` | definição versionada e validada; tenant; lease/attempt/status; dedupe por trigger window; efeito por action idempotente; escopo autorizado na execução. |
| Exceção comercial | `entitlement_overrides`, `billing_adjustments`, `admin_actions` | tenant, tipo/valor, motivo, autor plataforma, início/fim, revogação; append-only para concessão/revogação; separada de plano/invoice e bloqueio administrativo. |

Todas as tabelas tenant-owned carregam `organization_id` e possuem unique/FKs compostas necessárias. Cada nova coluna/índice deve ser justificada por leitura/consulta real; blobs, token bruto, webhook completo e arquivos não ficam em JSONB sem política de retenção/PII. Revisar RLS e role grants para cada tabela nova.

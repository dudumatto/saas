# Contratos REST

Contrato base ativo: `GET /api/v1/system/status` retorna `{"status":"available","stage":"foundation"}`; `/v3/api-docs` e Swagger UI estão disponíveis localmente. Perfil `production` desativa ambos. Rotas empresariais/admin ainda não existem e terminam em deny-all. As seções abaixo descrevem contratos planejados, não funcionalidades implementadas. Prefixo `/api/v1`; JSON UTF-8, propriedades camelCase, UUID textual, datas ISO-8601, instante RFC3339 UTC. Dinheiro é string decimal para preservar precisão em JavaScript.

## Convenções

- Empresarial: Bearer access token. `X-Organization-Id` pode selecionar contexto, nunca autorizar; backend revalida membership e escopos. Company/branch do payload também são validados.
- Paginação proposta: `page` zero-based, `size` default 25/max 100, `sort=campo,asc|desc`; filtros allowlisted.
- Liquidação, estorno, efetivação, transferência, import e comandos críticos exigem `Idempotency-Key`; vinculada a ator/tenant/rota/hash do payload. Payload divergente com mesma chave retorna conflito.
- DTO explícito, sem expor entidade JPA nem permitir atribuição de tenant, saldo, estado protegido, custo snapshot, papel ou auditoria.
- Erros `application/problem+json`; textos apresentados ao usuário em pt-BR.

## Erro

```json
{
  "type": "https://example.invalid/problems/validation",
  "title": "Dados inválidos",
  "status": 422,
  "code": "VALIDATION_FAILED",
  "detail": "Revise os campos indicados.",
  "instance": "/api/v1/financial-accounts",
  "traceId": "0194f0c0-0000-7000-8000-000000000001",
  "fieldErrors": [{"field": "name", "code": "REQUIRED"}]
}
```

Status propostos: 400 formato inválido; 401 não autenticado; 403 sem permissão/entitlement; 404 recurso inexistente ou oculto fora do escopo; 409 conflito de estado/idempotência; 422 validação de domínio; 429 limite; 5xx falha. Não revelar existência cross-tenant.

## Recursos previstos

| Domínio | Rotas propostas |
|---|---|
| Auth | `POST /auth/register`, `/login`, `/refresh`, `/logout`; `/auth/password-resets`, `/auth/email-verifications`; `GET /auth/sessions`; `DELETE /auth/sessions/{id}` |
| Organização | `/organizations`, `/{id}/members`, `/{id}/invitations`, `/members/{id}`, empresas e filiais; operações autorizadas |
| Financeiro | `/financial-accounts`, `/obligations`, `/{id}/installments/{iid}/settlements`, `/settlements/{id}/reversals`, `/transfers`, `/financial-periods/{id}/close|reopen` |
| Extrato | `/imports`, `/imports/{id}`, `/bank-transactions`, `/reconciliations`, `/reconciliations/{id}/reverse` |
| Estoque | `/products`, `/stock-balances`, comandos tipados `/stock-adjustments`, `/stock-transfers`; reserva/baixa só via pedido/venda, entrada só via compra/receipt |
| Comercial | `/customers`, `/quotes`, `/sales-orders`, `/sales`; ações `/sales/{id}/fulfill`, `/cancel`, `/returns` |
| Billing | `/subscription`, `/subscription/checkout-sessions`, `/subscription/cancel-renewal`; webhook `/webhooks/stripe` |
| Admin | `/admin/...` sob principal/role de plataforma e MFA; API protegida, sem painel web público/acesso operacional implícito |

## Exemplos

### Criar conta a pagar

`POST /api/v1/obligations` — permission `finance.obligation.create`, empresa autorizada.

```json
{
  "companyId": "0194f0c0-0000-7000-8000-000000000010",
  "branchId": "0194f0c0-0000-7000-8000-000000000011",
  "kind": "PAYABLE",
  "description": "Compra de materiais",
  "competenceDate": "2026-12-06",
  "currency": "BRL",
  "categoryId": "0194f0c0-0000-7000-8000-000000000012",
  "installments": [{"number": 1, "dueDate": "2026-12-20", "amount": "1250.00"}]
}
```

`201 Created` retorna IDs, estado OPEN, soma/saldo e Location. Backend confirma tenant de empresa/filial/categoria. Não movimenta caixa.

### Liquidar parcialmente

`POST /api/v1/obligations/{id}/installments/{installmentId}/settlements`, header Idempotency-Key:

```json
{"financialAccountId":"0194f0c0-0000-7000-8000-000000000020","settledAt":"2026-12-06T15:00:00Z","amount":"400.00","method":"MANUAL","note":"Pagamento parcial"}
```

Resposta inclui settlement, valor, saldo restante e status. Allocation e journal são atômicos; período fechado, saldo insuficiente, conta fora do escopo ou chave conflitante rejeitam sem efeito parcial.

### Saída de estoque

`POST /api/v1/stock-movements`, com chave de idempotência:

```json
{"warehouseId":"0194f0c0-0000-7000-8000-000000000030","productId":"0194f0c0-0000-7000-8000-000000000031","type":"OUT","quantity":"2.000000","source":{"type":"SALE","id":"0194f0c0-0000-7000-8000-000000000032"}}
```

Não há endpoint que aceite `OUT` ou `source` arbitrário. Saída comercial ocorre pela transição da venda; entrada pela confirmação do recebimento. Ajuste manual exige permissão e justificativa/approval conforme regra. Custo snapshot é server-side; cliente não fornece saldo resultante. Comando é atômico, idempotente e auditável.

### Stripe webhook

Receber raw body e validar assinatura antes de parsear. Responder 2xx após gravação durável na inbox; repetição não duplica efeito. Erro transitório permite retry do provedor.

## OpenAPI e compatibilidade

OpenAPI é a fonte do contrato; Swagger UI protegida conforme ambiente. Alteração incompatível requer versão major ou migração documentada; preferir adicionar campo opcional. Validar contratos no pipeline. Import/export longo usa job paginado e download reautorizado.

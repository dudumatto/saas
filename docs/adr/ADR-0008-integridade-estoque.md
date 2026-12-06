# ADR-0008 — APIs de estoque, invariantes e concorrência

- **Status:** proposta complementar; bloqueante para módulo de estoque/comercial/compras.
- **Decisão aprovada:** estoque negativo sempre proibido, inclusive para gestor e aprovação.

## Decisão recomendada

- Não expor API CRUD genérica que aceite qualquer `movement_type`, `source_type`, custo ou saldo. Inventory publica comandos limitados e porta interna com caller/command tipado. `Sales` solicita `reserve/fulfill/release/return` com ordem/item tenant-owned; `Purchasing` solicita `receive` com receipt/item; `Inventory` permite somente ajustes de inventário/manual autorizados e transferências por fluxo específico. Caller não escolhe source arbitrário.
- API valida estado e propriedade do agregado de origem; uma venda não baixa estoque chamando `OUT` livre, compras não criam entrada sem GoodsReceipt aprovado. A autorização e integridade são de domínio no backend. Banco aplica checks e FKs compostas source/tenant/company quando viável; origem não é JSON livre.
- Reserva, consumo, liberação, entrada e transferência são comandos transacionais idempotentes com eventos de movimento imutáveis. Na mesma transação que muda status da ordem/receipt grava movimento + saldo materializado + outbox/audit. Cross-module API é síncrona explícita nessa unidade; se houver fronteira assíncrona futura, state machine/outbox evita status final falso.
- Estratégia de concorrência: `stock_balances` row lock (`SELECT ... FOR UPDATE`) por chave `(org, warehouse, product)` em ordem determinística para operações multi-item; validar `physical_qty - reserved_qty >= request` sob lock; depois atualizar movements/reservations/version atomicamente. Alternativa optimistic version só após prova de retry correto. Constraint `CHECK(physical_qty >= 0 AND reserved_qty >= 0 AND reserved_qty <= physical_qty)` impede estado inválido, mas não substitui lock.
- Venda multi-item é all-or-nothing por default para impedir baixa parcial invisível; expedição parcial precisa de estado explícito separado e decisão de módulo. Reserva expirando usa lease/worker e update condicional, sem corrida com fulfillment.
- Idempotency key única por operação origem + item/versão; mesma venda não gera baixa duplicada. Reversal é movimento compensatório auditado; movimento não é apagado.
- Custo médio e snapshot do custo da venda são atualizados sob o mesmo lock; ajuste manual exige razão, ator e possível aprovação, sem permissão para furar saldo.

## Testes de corrida

Concorrência de duas vendas pela última unidade; duas reservas; venda contra expiração/liberação; entrada de compra junto a venda; transferência concorrente nas duas pontas; retry simultâneo da mesma chave; deadlock multi-item (lock order estável); rollback entre movimento e origem. Só uma decisão compatível com a ordem serial pode confirmar.

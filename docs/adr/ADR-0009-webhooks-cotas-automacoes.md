# ADR-0009 — Webhooks, cotas e automações idempotentes

- **Status:** proposta complementar; partes de cobrança bloqueiam comercialização, automações bloqueiam módulo de automação.

## Webhooks

Raw body → validar assinatura/timestamp antes de confiar/parsing → gravar inbox com unique `(provider,event_id)` numa transação → reconhecer duplicata com sucesso sem reprocessar → mapear external customer/subscription a registro local conhecido; ignorar tenant informado pelo payload. Processo consulta estado do provedor se a ordem/evento é ambígua, verifica transição monotônica e registra billing event/audit/outbox. Nunca libera acesso pelo return URL do checkout. Manter separação entre cobrança, entitlement e suspensão admin.

Eventos de uma mesma assinatura podem competir. Serializar por subscription local (`FOR UPDATE`/version) e rejeitar regressões; teste com `invoice.paid` após cancelamento/suspensão e eventos fora de ordem. API handler responde rápido após inbox durable; worker tem retry exponencial limitado, erro sanitizado e reprocessamento auditado.

## Cotas

Contar registros não é enforcement atômico. Para recurso limitado, transação bloqueia linha entitlement/counter ou usa `UPDATE ... WHERE used < limit RETURNING`; reserva de cota tem idempotency key e fica no mesmo commit do registro criado. Atualização simultânea de plano/override serializa com consumo. Quando redução deixa usage acima do novo limite, não apagar registros: impedir novas criações daquele recurso e exibir excesso até regularizar. Cortesia/override inclui autor, motivo, início/fim e histórico. Trial por org impede abertura concorrente de dois trials.

## Outbox/automação

Gravar evento na transação do estado originador. Worker reivindica com lease e `FOR UPDATE SKIP LOCKED`; lease expira em crash, attempt/backoff limitado e estado terminal reprocessável. Consumer tem idempotency key por evento + ação. Scheduler multi-instância usa lock/lease DB e chave única da janela/ocorrência para não criar a mesma despesa/tarefa várias vezes. Não segurar transação de domínio durante chamada externa. Evento/automação nunca autoriza por si só pagamento externo nem duplica financeiro/estoque.

## Gates e provas

Testar webhook assinatura errada/replay/corrida/fora de ordem; two writers no último entitlement; trial criado simultaneamente; quota reduzida em corrida com criação; worker crash depois do efeito e antes de marcar concluído; lease expirado e reprocessamento. Repetir evento nunca repete efeito observável.

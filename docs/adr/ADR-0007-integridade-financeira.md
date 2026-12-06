# ADR-0007 — Integridade financeira e corridas de liquidação

- **Status:** proposta complementar; decisões de detalhe ficam bloqueantes para fase financeira.
- **Decisões de produto preservadas:** livro balanceado, `BigDecimal`/`NUMERIC`, caixa separado de competência, estornos, sem edição destrutiva; pagamento externo é apenas registrado.

## Decisão recomendada

- Não aplicar constraint `saldo_financeiro >= 0` a conta financeira ou movimentação. Saldo negativo pode representar descoberto/overdraft, lançamento real/importado ou diferença de timing. Persistir movimentação válida, recalcular saldo e emitir alerta/auditoria de discrepância conforme regra. Não permitir UI/administrador inventar movimento nem editar saldo de forma direta.
- Regras de estoque não se aplicam a caixa. Estoque físico/reservado nunca negativo; financeiro pode ficar negativo sem impedir registro de fato existente. Transferência entre contas deve ter par atômico, mas pode expor saldo negativo conforme origem/configuração, alertando conforme política ainda a aprovar.
- Para liquidação parcial: em uma transação, bloquear parcela (`SELECT FOR UPDATE`) ou atualização condicional versionada `WHERE outstanding >= valor`; verificar período aberto, currency/tenant/conta, idempotência; inserir settlement + allocation + journal entry/lines balanceados + atualizar projeção/ledger. Qualquer falha reverte tudo.
- Idempotency key única por tenant/ator/operação; guardar hash do request. Repetição idêntica devolve resposta original; payload diferente gera conflito. Não confiar só em lock para retry de rede.
- Valores mantêm escala de cálculo compatível com unidades; derivar saldo da sequência de eventos ou materializar com reconciliação. Não usar float. Rounding e representação de taxas continuam a exigir decisão de produto técnico antes de módulo.
- Registros importados são fontes distintas de liquidações: conciliar sem gerar novo evento de caixa. Reversão compensa e preserva settlement original.

## Testes necessários

Concorrem dois pagamentos parciais contra saldo de 100: soma não passa 100. Requests repetidos não duplicam. Falha após inserir linhas não deixa entrada desequilibrada. Saldo conta pode ir a negativo se movimentação real o causar, gera alerta, enquanto estoque -1 é rejeitado no banco e domínio. Período fechado nega a operação sem mutação.

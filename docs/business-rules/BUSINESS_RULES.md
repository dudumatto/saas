# Regras de negócio

Este documento transforma decisões conceituais em invariantes. Itens em aberto exigem ADR antes da implementação do módulo.

## Tenant, pessoas e autoridade

1. Organização é tenant e unidade de assinatura; empresa e filial são escopos. Consolidação exige grant para cada unidade incluída.
2. Usuário pode integrar várias organizações. Contexto selecionado não concede acesso; membership ativa é revalidada pelo backend.
3. Proprietário controla somente sua organização. Admin de plataforma é independente; suporte não tem acesso operacional implícito.
4. Delegante atribui somente permissões que possui e no escopo concedido. Não administra senha/e-mail de subordinado. Revogação/bloqueio invalida autorizações futuras.
5. Convites, cargos, MFA e exceções privilegiadas são auditáveis.

## Financeiro

1. Moeda inicial BRL. `BigDecimal`/`NUMERIC`; nunca float/double. Escala e arredondamento por operação requerem ADR.
2. Caixa reconhece recebimento/pagamento efetivo; competência reconhece período econômico atribuído. Relatórios explicitam regime e período.
3. Venda a prazo cria recebível; compra a prazo cria obrigação. Nenhum cria caixa antes da liquidação.
4. Parcelas têm vencimento, valor original e saldo. Liquidação parcial reduz saldo sem quitar parcela enquanto houver saldo conforme arredondamento aprovado.
5. Lançamento interno efetivado tem débitos = créditos. DRE/razão são gerenciais, não contabilidade fiscal.
6. Transferência entre contas da mesma empresa gera movimentos vinculados, não receita/despesa. Intercompany indisponível até regra aprovada.
7. Movimento efetivado é imutável. Correção por lançamento compensatório vinculado; rascunho pode ser editado conforme permissão.
8. Liquidação, estorno, efetivação, baixa, recebimento e webhook têm idempotência.
9. Saldo financeiro negativo pode representar descoberto, timing ou fato importado/ocorrido. Não aplicar regra genérica `balance >= 0`; registrar a movimentação válida, reconciliar e alertar. Esta regra não se aplica ao estoque.

### Períodos

Fechar período por empresa e intervalo, manual ou automático, com lock e auditoria. Fechamento impede efeito retroativo. Reabertura requer permissão, motivo e auditoria. Critérios de pendências, fuso/corte e correções retroativas ficam em ADR.

## Estoque

1. Disponível = físico − reservado; quantidades na unidade-base convertida por regra explícita.
2. Toda saída/transferência valida e consome saldo na mesma transação. Estoque negativo é proibido, inclusive para gestores; aprovação não cria exceção.
3. Reserva de pedido confirmado aloca disponível. Cancelamento libera somente saldo não consumido; efetivação consome uma vez.
4. Transferência cria movimentos de origem/destino vinculados e rastreáveis.
5. Custo médio ponderado: `(qtd anterior × custo anterior + qtd recebida × custo de entrada) / qtd total`. Escopo exato e precisão intermediária exigem ADR.
6. Venda preserva snapshot do custo no instante de efetivação. Recalcular custo não reescreve margem histórica.
7. Inventário ajusta por movimento auditável, nunca por edição direta de saldo.
8. Lock/versão evita duas vendas consumirem a última unidade; concorrência testada.
9. Inventory não expõe movimento arbitrário: Vendas consome via transição válida da venda; Compras entra via receipt; ajuste manual usa permissão/justificativa/approval. Movimento, origem, saldo, auditoria e outbox são atômicos e idempotentes.

## Vendas, compras e devoluções

- Orçamento não cria movimento financeiro nem estoque. Pedido confirmado reserva disponibilidade quando houver; indisponibilidade pode aguardar, sem saldo negativo.
- ERP registra venda ocorrida fora do produto. Sem checkout de consumidor final. Efetivação/expedição baixa estoque uma vez, grava snapshot de preço/custo/desconto e gera recebível ou liquidação conforme pagamento informado. Serviço não movimenta estoque.
- Cancelamento anterior libera reserva. Após efetivada, reversão/estorno preserva original; retorno físico após recebimento confirmado. Devolução parcial respeita saldo devolvível e efeitos proporcionais.
- Pedido/recebimento de compra não criam contas a pagar duplicadas. Recebimento como gatilho é proposta; parciais e gatilho final exigem ADR.
- Estados sugeridos no documento decisório são referência; transições, expedição parcial e edição por estado precisam de máquina aprovada.

## Conciliação e importação

Extrato externo difere do lançamento gerencial. Importar não cria despesa/receita por correspondência simples. Deduplicar por conexão + external ID estável; fallback fuzzy é sugestão, não identidade. Match ambíguo exige confirmação humana. Conciliação parcial/N:N e tolerâncias precisam de ADR. Desfazer mantém histórico. Lote guarda linhas, erros e política explícita de processamento parcial.

## Assinatura e acesso

Trial 7 dias por organização, sem cartão inicialmente. Pagamento, direito de uso e bloqueio administrativo são estados distintos. Atraso tolera 5 dias e avisos; depois bloqueia operações server-side, sem apagar dados. Cancelamento mantém acesso até fim do período pago. Pagamento não limpa bloqueio de segurança. Eventos duplicados/fora de ordem não regridem estado. Redução de cota não exclui dados; prorrata, excesso, reembolso e valores ficam pendentes.

## Aprovações, campos, automações e privacidade

Aprovação não substitui autorização nem integridade; registrar solicitante, decisão, motivo e instante. Autoaprovação, delegação e escalonamento requerem ADR. Campos customizados só em entidades/tipos permitidos; validação backend e tenant scope; nunca alteram cálculo, estoque ou segurança. Outbox persiste junto ao comando; consumidor idempotente, retry limitado e histórico recuperável. Lembretes não efetuam pagamento de clientes.

Arquivo sempre autorizado no backend e tenant-owned; URL obscura/assinada não substitui autorização. Encerramento interrompe sincronização bancária. Retenção proposta de 90 dias é provisória e depende de finalidade/base legal/revisão jurídica.

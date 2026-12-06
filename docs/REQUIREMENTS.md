# Requisitos funcionais e não funcionais

Escopo derivado das decisões consolidadas. “Evolução” não autoriza implementação na fundação.

## Funcionais

| ID | Requisito | Prioridade |
|---|---|---|
| FR-01 | Cadastro, verificação de e-mail, login, reset, logout e revogação/listagem de sessões. | MVP |
| FR-02 | Trial de sete dias por organização; cadastrar empresas, filiais e configurações. | MVP |
| FR-03 | Membership, convite, papéis e escopo por organização/empresa/filial; delegação não superior ao grantor. | MVP |
| FR-04 | Contas, categorias, centros de custo, obrigações, parcelas, liquidações parciais, transferências e estornos. | MVP |
| FR-05 | Livro interno balanceado, saldos derivados, caixa vs competência e períodos fechados auditáveis. | MVP |
| FR-06 | Importação CSV/XLSX/OFX e conciliação sem duplicar movimentos; mock bancário. | MVP |
| FR-07 | Produtos/serviços, depósitos, movimentos, reservas, inventário e transferências; bloquear saldo negativo. | MVP |
| FR-08 | Clientes, fornecedores, orçamento, pedido, venda registrada fora do ERP e devolução. | MVP progressivo |
| FR-09 | Recebimento de compra integra estoque/obrigação sem duplicidade. | MVP progressivo |
| FR-10 | Dashboard, relatórios e exportações respeitam escopo e diferenciam realizado/previsto. | MVP progressivo |
| FR-11 | Aprovações registram solicitante, decisão, justificativa e horário; não ignoram invariantes. | MVP progressivo |
| FR-12 | Notificações internas e e-mail por adaptador mock; Resend futuro. | MVP progressivo |
| FR-13 | Entitlements, trial, tolerância de 5 dias, cancelamento ao fim do período e suspensão independente. | Comercialização |
| FR-14 | Stripe Billing via checkout hospedado e webhook assinado, primeiro em modo teste. | Comercialização |
| FR-15 | Arquivos privados com autorização backend e metadados tenant-scoped. | Progressivo |
| FR-16 | Campos customizados permitidos, validados server-side e isolados por tenant. | Evolução |
| FR-17 | Automações convencionais via outbox, deduplicação, retry limitado e histórico. | Evolução |
| FR-18 | Admin Electron privado com MFA; acesso excepcional mínimo/auditado. | Comercialização |
| FR-19 | Landing pública institucional, planos quando definidos, FAQ, contato, termos e acesso. | Comercialização |

## Não funcionais

| ID | Requisito verificável |
|---|---|
| NFR-01 Isolamento | Toda consulta, mutação, job, evento, arquivo e export valida tenant e escopo. Testes cross-tenant negativos. |
| NFR-02 Segurança | Spring Security, Argon2id, access JWT curto, refresh rotativo/revogável, TOTP opcional e obrigatório admin, rate limit e TLS em produção. Detalhes de transporte em ADR. |
| NFR-03 Integridade | `BigDecimal`/`NUMERIC`, partidas balanceadas, estoque não negativo mesmo em concorrência, atomicidade e idempotência. |
| NFR-03a Saldo financeiro | Contas financeiras podem apresentar saldo negativo real; o sistema registra/reconcilia o fato e alerta. Não aplicar regra de estoque a caixa. |
| NFR-04 Privacidade | Minimização, finalidade, exportação/exclusão conforme base legal, revisão LGPD antes de dados reais. |
| NFR-05 Execução local | Núcleo roda localmente com ferramentas gratuitas, mocks e sem dependência paga. |
| NFR-06 Manutenibilidade | Fronteiras Spring Modulith sem ciclos; contratos OpenAPI; migrações versionadas. |
| NFR-07 Escala | API paginada/limitada, índices medidos, jobs para exportações grandes; metas de latência pendentes. |
| NFR-08 Resiliência | Integrações têm timeout, retry limitado, idempotência e falha visível; sem efeito duplicado. |
| NFR-09 Acessibilidade | Teclado/foco visível, contraste 4,5:1, estado textual e alvos mobile >= 40px. |
| NFR-10 Localização | UI pt-BR, BRL, datas de negócio distintas de instante UTC. |
| NFR-11 Auditoria | Operações financeiras, permissões, aprovação e administração registram ator, escopo, ação, horário e motivo aplicável. |
| NFR-12 Recuperação | Backup de banco e objetos; restauração mensal; RPO/RTO pendentes antes de produção. |
| NFR-13 Observabilidade | OpenTelemetry sem segredos/PII desnecessária; destino e alertas pendentes. |

## Critérios globais

Usuário sem membership não acessa recurso por UUID; revogação afeta autorização. Retries não duplicam baixa/liquidação. Concorrência não excede saldo, estoque ou cota. Transferência não é receita/despesa; estorno preserva original. Ambiente local usa apenas dados fictícios. UI respeita Design System.

# Roadmap detalhado

Fases são dependências, não prazos. Local, ferramentas gratuitas, mocks, sandbox e dados fictícios são padrão. Design System evolui em paralelo.

| Fase | Entregas | Gate de saída |
|---|---|---|
| 0 Documentação | arquitetura, requisitos, regras, DER/dicionário, ameaças, testes, integrações, API, ADRs e pendências | concluída; decisões aprovadas separadas das pendentes |
| 1 Fundação | monorepo mínimo, React/Vite, Java/Maven Wrapper, Compose/Postgres, Flyway, OpenAPI, CI, tokens/Storybook, RLS e fronteiras | implementada e verificada localmente; CI remoto ainda não executado |
| 2 Identidade/tenant | login, JWT/refresh, e-mail local, MFA, organização, empresa, filial, convite, RBAC, auditoria | testes cross-tenant, escopo, revogação, MFA e pool/RLS |
| 3 Financeiro | contas, categorias, centros de custo, livro, lançamentos | partidas balanceadas, saldos reconciliáveis, precisão/atomicidade |
| 4 Obrigações | pagar/receber, parcelas, parciais, estornos, fechamento, caixa/competência | idempotência, períodos, estados e parciais aprovados |
| 5 Bancos | CSV/XLSX/OFX, mock, conciliação, depois Pluggy Sandbox | sem duplicidade; ambiguidade confirmada; retry/revogação |
| 6 Estoque | produtos/serviços, depósitos, movimentos, reservas, inventário, transferências | não negativo sob corrida; custo médio/trilha aprovados |
| 7 Comercial | clientes, orçamento, pedido, venda, expedição, cancelamento/devolução | sem checkout; efeitos financeiro/estoque exatamente uma vez |
| 8 Compras/custos | fornecedores, pedido/recebimento, obrigação, custo, preço/margem | parciais sem duplicidade; snapshot histórico |
| 9 Gestão | dashboard, relatórios, aprovações, custom fields, automações, notificações | isolamento, acessibilidade, retry e auditoria revisados |
| 10 Comercialização | trial/entitlements, Stripe Test, admin Electron, landing, termos | bloqueio, tolerância 5d, cancelamento, webhook e admin seguros |
| 11 Piloto | homologação, pentest autorizado, E2E/carga, restore, Duhelo com aprovação | autorização, privacidade, segurança, suporte e incidente |
| 12 Expansão | mobile Expo, desktop ERP, nichos, fiscal/WhatsApp/PDF conforme validação | priorização com evidência e ADR |

## Fundação entregue e próximo passo

1. Revisar e aprovar os documentos da fundação já aplicados; ADRs 0001–0006, 0011 e 0012 estão aceitos. ADRs 0007–0010 continuam gates de seus módulos.
2. Para a etapa de identidade: implementar sessões JWT/refresh, Argon2id, MFA, convites, memberships/escopos e auditoria; habilitar autorização real antes de qualquer rota empresarial e CSRF antes de sessão via cookie.
3. Expandir migrações tenant-aware por módulo e adicionar suites de concorrência/ledger/estoque/reservas antes de expor os comandos.
4. Quando iniciar integrações, usar mocks locais; sandbox somente após confirmar termos/credenciais não reais. Manter produção e ferramentas pagas fora do escopo.
5. Executar workflow CI apenas depois de envio remoto aprovado; nunca configurar job de deployment nesta fase.

## Fora da fundação

IA, checkout, iniciação de pagamento, fiscal completo, microserviços, Redis/RabbitMQ, banco real, cobrança real, storage/observabilidade pagos, dados reais Duhelo e apps mobile/desktop futuras.

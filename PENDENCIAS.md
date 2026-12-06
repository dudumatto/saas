# Registro separado de decisões pendentes

Consolidado em 06/12/2026. Esta lista contém apenas decisões de produto e detalhes de módulos que continuam pendentes após a fundação. Não altera decisões aprovadas; registrar data, responsável e motivação quando cada item for resolvido.

| Pendência | Quando resolver | Observação |
|---|---|---|
| Nome, domínio, logomarca e disponibilidade INPI | Final / antes de lançamento | Codinome provisório business-erp |
| Preços, nomes dos planos e limites numéricos | Validação comercial | Entitlements configuráveis já definidos |
| Política de mudança de plano, prorrata e excesso de cotas | Antes de Stripe produção | Não excluir registros ao reduzir limite; definir comportamento |
| Política de reembolso e condições contratuais | Antes da comercialização | Stripe escolhido; validar meios, taxas, reembolso e regras aplicáveis |
| Contrato e custo comercial Pluggy, cobertura PJ, frequência e consentimentos | Antes de contas reais | Sandbox/mock primeiro; Belvo alternativa |
| Revisão jurídica LGPD, termos, cookies, retenção e exclusão | Antes de dados reais/lançamento | 90 dias propostos, logs conforme lei; verificar base legal, incidentes, exportação e backups |
| CNPJ/estrutura jurídica e obrigações do próprio SaaS | Antes de cobrar | Distinto da emissão fiscal para clientes |
| Critérios do piloto, autorização e escopo de dados Duhelo | Antes de dados reais | Dados fictícios primeiro; não pressupor consentimento |
| Planos de hospedagem, região, limites e custo real | Antes de produção | Render, Vercel e Supabase escolhidos; verificar condições comerciais |
| RPO/RTO, retenção por classe de backup, destino independente | Antes de produção | Frequências aprovadas; definir recuperação e custos |
| Backend de observabilidade e alertas | Fundação/produção | OpenTelemetry escolhido, armazenamento/visualização pendentes |
| Acesso privado à API admin, atualização/assinatura Electron | Antes de distribuir admin | MFA obrigatório, autorização server-side |
| Ajustes finos do Design System | Em paralelo | Fonte fornecida preservada; validar contraste, densidade, telas adicionais |
| Versões exatas de dependências e ferramentas locais | Fundação | Resolvida; versões compatíveis fixadas e builds locais comprovados em `docs/architecture/TOOLCHAIN.md` |
| Modelo físico, DER, DDL, RLS e isolamento de pool | Fundação e por módulo | Fundação V1 aplicada; restantes entidades/constraints serão adicionadas por migração antes de cada módulo |
| Fluxos JWT, cookies, refresh, revogação e MFA por plataforma | Identidade | Requisitos aprovados; detalhes de transporte/tempo e recuperação pendentes |
| Regras de arredondamento, competência, pagamentos parciais, conciliação N:N, operações interempresa | Financeiro | Precisão e partidas dobradas definidas; especificar invariantes |
| Fechamento com pendências e correções retroativas | Financeiro | Manual/automático aprovados; definir impedimentos e reabertura |
| Transições comerciais, expedição parcial e reservas futuras | Comercial/estoque | Nunca permitir estoque negativo; definir momento preciso da baixa |
| Fluxos de aprovação, delegação e limites | Por módulo | Evitar autoaprovação e escalação; especificar exceções |
| Campos personalizados: tipos, limites, indexação, versão e histórico | Personalização | Configuração pela empresa aprovada; sem código por cliente |
| Layouts de importação, detecção de duplicidade e limites | Importação | CSV/Excel/OFX; PDF posterior |
| Suporte, SLA, políticas de chamado e recuperação de dados | Antes da comercialização | Eduardo como suporte inicial |
| Emissão fiscal, provedor e documentos | Pós-MVP | Não confundir registro gerencial com nota fiscal |
| Mobile/desktop empresarial, distribuição e prioridade | Após web | React Native + Expo (mobile) e Electron (desktop) aprovados; definir distribuição, versões compatíveis, navegação e testes mobile na fase correspondente |
| Voz e IA | Pós-MVP | Não implementar agora; avaliar custo, privacidade e confirmação |
| White Label completo e módulos específicos | Após validação do núcleo | Personalização funcional aprovada; White Label não aprovado no MVP |

Nenhuma pendência comercial acima precisa ser resolvida para criar a documentação e configurar o ambiente local. As decisões de segurança, modelagem e invariantes necessárias a cada módulo devem ser resolvidas antes da respectiva implementação. Não tomar decisões irreversíveis ou contratar serviços sem aprovação.

## Decisões detalhadas pendentes por módulo (06/12/2026)

ADRs 0001–0006, 0011 e 0012 estão aceitos para a fundação. Os itens abaixo são decisões de detalhe deliberadamente deixadas para o módulo correspondente; resolver no gate e atualizar o ADR antes de implementar.

| Pendência técnica | Gate | Proposta documentada |
|---|---|---|
| Resolução e autorização de membership/empresa/filial antes do contexto RLS | Identidade | GUC PostgreSQL é contexto, não credencial; membership revogada bloqueia o request seguinte. |
| Transporte de sessão web/nativo, cookies, CSRF, CORS, refresh/revogação e recuperação MFA | Identidade | JWT access curto/refresh rotativo aprovados; definir transporte, duração, recuperação e recovery codes. |
| Taxonomia de erros, paginação, filtros e idempotência por comando | Antes de cada API de domínio | Prefixo `/api/v1` e OpenAPI já ativos; `application/problem+json`, limites e headers precisam de contrato final. |
| Precisão, escala e arredondamento por operação; balanceamento contábil | Financeiro | `NUMERIC(19,4)` para valores e `BigDecimal`; aprovar escala de cálculo e ponto de arredondamento. |
| Restrições transacionais para partidas balanceadas | Financeiro | Definir validação de serviço versus trigger/constraint diferida no PostgreSQL. |
| Intercompany e escopo do custo médio (empresa/depósito) | Financeiro/estoque | Operação intercompany bloqueada até decisão; definir agregação de custo. |
| Lock otimista/pessimista para saldo, reserva, cotas e jobs | Financeiro/estoque/billing | Requisito de consistência aprovado; estratégia e retries medidos antes do módulo. |
| Máquina de estados de vendas, expedição parcial, reservas e devoluções | Comercial/estoque | Transições propostas; formalizar estados, gatilhos e reversões. |
| Gatilho de reconhecimento de obrigação em compra e recebimento parcial | Compras | Evitar duplicidade; definir momento e tratamento de divergências. |
| Conciliação parcial N:N, tolerância, matching e reversão | Bancos/financeiro | Chave externa forte; ambiguidade exige confirmação humana. |
| Fechamento: impedimentos, fuso/corte, automático e lançamentos retroativos | Financeiro | Bloqueio após fechamento e reabertura auditada aprovados; detalhar fluxo. |
| Outbox, retry, dead-letter e coordenação de scheduler em mais de uma instância | Automações | Persistir evento junto à transação; estabelecer lease, backoff e recuperação. |
| Custom fields obrigatórios em registros existentes, archive, filtro e índice | Personalização | Validação backend aprovada; definir migração de dados e busca. |
| Política de importação parcialmente válida, colisão e limites máximos | Importação | Upload/prévia/confirmação aprovados; limites e atomicidade do lote pendentes. |
| Cifragem/rotação de credenciais de provedores e retenção de inbox payload | Integrações/segurança | Backend-only e redaction aprovados; KMS/chave e retenção pendentes. |
| Substituir `spring.flyway.init-sqls` depreciado por callback Flyway seguro | Atualização de Flyway | `initSql` funciona e preserva owner não login; só substituir depois de provar role antes do schema history em Testcontainers. Não conceder DDL ao migrator. |
| Metas de desempenho, navegadores suportados, RPO/RTO, alertas e retenção de observabilidade | Antes de produção | OpenTelemetry opcional está implementado; decidir metas/destino com cenário de carga, privacidade e custo. |

Documentos de referência: `docs/architecture/ARCHITECTURE.md`, `docs/REQUIREMENTS.md`, `docs/business-rules/BUSINESS_RULES.md`, `docs/database/DATABASE.md`, `docs/security/SECURITY.md`, `docs/testing/TESTING.md`, `docs/integrations/INTEGRATIONS.md`, `docs/api/API.md`, `docs/roadmap/ROADMAP.md` e `docs/adr/README.md`.

## Revisão arquitetural 2 — resultado (06/12/2026)

ADRs 0001–0006, 0011 e 0012 foram aprovados e aplicados na medida da fundação. **Continuam gates:** ADR-0002 bloqueia identidade/autenticação; ADR-0006 exige KMS/backup/retention antes de dados reais ou produção. ADRs 0007–0010 são gates progressivos dos módulos financeiro, estoque, billing/automação e operações. Ver `docs/adr/README.md`.

**Bloqueiam somente o módulo correspondente:** ADR-0007 financeiro (saldo financeiro pode ser negativo; alertar, não rejeitar fato real; precisão e corrida nas liquidações), ADR-0008 estoque (negativo proibido e só comandos válidos de Vendas/Compras/Ajustes), ADR-0009 billing/automação (webhooks, cotas e outbox), ADR-0010 modelo de dados progressivo. Conciliação, fechamento, compras parciais, approvals e campos customizados mantêm decisões específicas em aberto.

Toolchain local atualizada e verificada em `docs/architecture/TOOLCHAIN.md`. A combinação Spring Boot 4.2.0 + Modulith 2.2.0 passou Maven `verify` com Testcontainers PostgreSQL.

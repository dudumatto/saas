# SaaS de gestão empresarial — decisões consolidadas

**Data de consolidação:** 06/12/2026
**Status:** planejamento conceitual aprovado; implementação ainda não iniciada.
**Destinatários:** desenvolvedor responsável, Codex e Claude Code.

Este documento registra as decisões da conversa e as recomendações técnicas aceitas em linhas gerais. Detalhes de implementação ainda não validados devem ser registrados em ADRs, sem serem tratados como decisões comerciais definitivas. O arquivo `docs/design-system/DESIGN_SYSTEM.md` é a fonte de verdade visual, preservado integralmente. `PENDENCIAS.md` é separado deste documento e não autoriza implementação antecipada.

## 1. Visão e limites do produto

ERP SaaS B2B modular, multissetorial, para pequenas e médias empresas. Centraliza operações financeiras, comerciais e de estoque, reduz digitação repetitiva, melhora controle de custos, margens, fluxo de caixa e tomada de decisão. Atende inicialmente necessidades comuns a comércio, distribuidoras, lojas, franquias, prestadores de serviços, usinagem e energia solar. Extensões por nicho serão desenvolvidas depois de validar o núcleo. Duhelo Usinagem é a empresa piloto pretendida, condicionada à autorização para uso de dados reais.

O produto NÃO é marketplace, e-commerce, banco, gateway de pagamentos, frente de caixa completa ou sistema contábil/fiscal completo. Consumidores finais não compram pelo ERP nem precisam de conta. Vendas realizadas por WhatsApp, presencialmente, telefone ou outros canais são registradas internamente. O único processamento de pagamento externo aprovado é a cobrança da assinatura do próprio SaaS. Open Finance é somente para consulta autorizada e conciliação, não iniciação de pagamentos. Não há IA no MVP, nem dependência de LLM. White Label completo, domínio por cliente e código personalizado por empresa não fazem parte do escopo inicial.

## 2. Aplicações e arquitetura

- Landing page pública para apresentação comercial, pitch, demonstração, módulos, planos quando definidos, FAQ, contato, termos, privacidade, cadastro e login.
- ERP web responsivo: aplicação principal, completa, com autenticação compartilhada pelo backend.
- ERP desktop futuro: Electron, reutilizando o frontend e pacotes comuns.
- ERP mobile futuro: React Native + Expo, com TypeScript, interface nativa própria e reutilização dos pacotes compartilhados (tipos, cliente API, validações, utilitários e tokens visuais); foco em consultas, registros rápidos, indicadores, notificações e aprovações. Não comprimir tabelas de desktop indiscriminadamente.
- Admin desktop privado: Electron, distribuição separada para o proprietário do SaaS, antes da comercialização. Não publicar painel administrativo na web. O acesso empresarial e o administrativo têm papéis distintos; o empacotamento separado não substitui autorização da API.
- Backend único em Java/Spring Boot, monólito modular multi-tenant, API REST versionada, documentada com OpenAPI/Swagger. Módulos com fronteiras claras, serviços públicos explícitos e transações consistentes; evitar dependências circulares e acesso indiscriminado a repositórios de outros módulos.
- PostgreSQL relacional compartilhado com isolamento por organização, empresa e filial, quando aplicável. Spring Modulith como ferramenta de organização e teste das fronteiras. Não adotar microserviços, Redis ou RabbitMQ no início; reavaliar conforme demanda real.

## 3. Stack consolidada

| Camada | Tecnologia |
|---|---|
| Frontend | React, TypeScript, Vite, pnpm (npm também seria aceitável; pnpm é a escolha inicial) |
| Mobile (futuro) | React Native + Expo + TypeScript; interface nativa própria |
| UI | Tailwind CSS v4, shadcn/ui customizado, Radix UI, Lucide, Storybook |
| Dados e formulários | TanStack Table, TanStack Query, React Hook Form, Zod |
| Backend | Java 21 LTS, Spring Boot, Spring Modulith, Maven |
| Persistência | Spring Data JPA, Hibernate, PostgreSQL, Flyway |
| Segurança | Spring Security, JWT, refresh tokens rotativos, Argon2id, RBAC, MFA TOTP |
| API | REST, OpenAPI e Swagger UI |
| Testes | JUnit, Testcontainers, Vitest, Playwright |
| Infraestrutura | Docker Compose local, Dockerfile backend, GitHub Actions |
| Produção | Vercel (frontend), Render (backend), Supabase (PostgreSQL e Storage) |
| E-mail | Resend em produção; Mailpit local |
| Bancos | Mock local, Pluggy Sandbox; produção mediante contratação adequada |
| Assinaturas | Stripe Billing em modo de testes e depois produção |
| Observabilidade | OpenTelemetry; destino de telemetria a definir |
| Automação | Spring Events, Scheduler, outbox persistente e processamento idempotente |

Fixar versões compatíveis no momento da inicialização do projeto; não escolher versões arbitrárias. Hibernate mapeia e persiste entidades; Flyway é a fonte de verdade das alterações estruturais. Usar `spring.jpa.hibernate.ddl-auto=validate`, nunca `update`, `create` ou `create-drop` em produção. Migrações SQL versionadas, revisadas, testadas e não alteradas retroativamente após aplicação em ambientes compartilhados.

## 4. Monorepo

Estrutura de referência (não criar aplicações futuras vazias desnecessariamente):

```text
business-erp/
  apps/
    landing/
    web/
    mobile/                # futuro: React Native + Expo
    desktop/               # futuro
    admin/                 # Electron privado
  packages/
    ui/
    design-tokens/
    api-client/
    types/
    validation/
    utils/
  backend/
    pom.xml
    Dockerfile
    src/main/java/.../
      identity/ organization/ finance/ banking/
      sales/ inventory/ purchase/ crm/ pricing/
      automation/ reporting/ billing/ notification/
      audit/ shared/
    src/main/resources/db/migration/
    src/test/
  infrastructure/
    docker/ monitoring/ backups/ deployment/
  docs/
    architecture/ business-rules/ database/ security/
    design-system/ integrations/ api/ legal/ roadmap/ adr/
  .github/workflows/
  AGENTS.md
  CLAUDE.md
  pnpm-workspace.yaml
  docker-compose.yml
  .env.example
  .gitignore
  README.md
```

Usar codinome provisório `business-erp`, sem antecipar marca final. Pacotes comuns compartilham componentes, tokens, contratos e cliente de API; autorização, cálculos e validações críticas são responsabilidade do backend. Gerar/validar contratos de API para minimizar divergências entre plataformas.

## 5. Organizações, empresas e permissões

Organização é o tenant e a unidade de assinatura. Uma organização contém várias empresas; cada empresa contém matriz/filiais, depósitos e contas financeiras. Usuários podem pertencer a várias organizações com memberships independentes. Seleção de contexto deve respeitar permissões no servidor, inclusive consultas consolidadas.

Proprietário tem controle sobre a própria organização, não sobre outras. Supervisores/administradores têm acesso conforme o escopo delegado; cargos de financeiro, comercial, estoque e outros são configuráveis. Cada pessoa usa e-mail e conta próprios. Convite por e-mail, aceitação, verificação, alteração de cargo, revogação e bloqueio de acesso. Superior autorizado administra os usuários subordinados, não suas caixas de e-mail ou senhas. Não pode conceder privilégios que não possui. Permissões por recurso, ação, empresa e filial. Separar administrador da plataforma dos cargos empresariais.

Aprovações internas configuráveis pela empresa para despesas, compras, vendas, descontos, ajustes e transferências de estoque, cancelamentos e reabertura financeira. Limites por cargo/funcionário conforme delegação; notificações internas e e-mail opcional. Registrar solicitante, aprovador, decisão, justificativa e horário. Aprovação não pode contornar integridade de estoque nem autorização. Detalhar fluxos e estados na especificação técnica antes de implementar.

## 6. Módulos funcionais e regras

### 6.1 Financeiro

Receitas, despesas, contas a pagar e receber, parcelamentos, pagamentos parciais, transferências, categorias, centros de custo, contas financeiras, conciliação, despesas recorrentes, orçamento de gastos, fluxo de caixa realizado e projetado, DRE gerencial, relatórios e alertas. Suportar múltiplas contas bancárias, carteiras digitais e caixa físico por empresa, consulta individual e consolidada autorizada. Moeda inicial BRL.

Regime de caixa reconhece recebimentos/pagamentos efetivos; competência reconhece receitas/custos no período econômico adequado, não necessariamente na data do pagamento. Venda a prazo gera recebível, não saldo bancário imediato. Compra a prazo gera obrigação. Parcelas têm vencimentos e saldos próprios; baixa parcial não liquida o restante. Transferência entre contas da mesma entidade não é receita nem despesa; movimentações entre empresas distintas precisam de tratamento próprio, a especificar. Saldo derivado do livro financeiro, não editado arbitrariamente. Utilizar partidas dobradas como mecanismo interno de consistência, sem prometer contabilidade fiscal completa. Operações efetivadas não são apagadas: estornos/lançamentos compensatórios preservam histórico. Duplicidades proibidas; mudanças críticas transacionais e auditadas.

Fechamento mensal manual ou automático, configurável pela empresa quanto ao dia. Alertar pendências de conciliação e inconsistências; bloquear alterações em período fechado; reabertura somente por autorizado, com auditoria. Definir critérios técnicos de fechamento e arredondamento antes de codificar. BigDecimal no Java, NUMERIC no PostgreSQL; nunca float/double para dinheiro.

### 6.2 Bancos e conciliação

Lançamento manual, importação OFX/CSV e Excel quando pertinente, sincronização bancária via provedor. Cada conta tem saldo, extrato, histórico, origem e estado de sincronização. Separar transação externa importada de lançamento gerencial; conciliar por valor, data, descrição e identificador, sem duplicar receitas/despesas. Correspondências ambíguas exigem confirmação. Identificar transferências internas. Prever consentimentos, expiração, reconexão, falhas e histórico de sincronização. Encerrar sincronizações ao fim do serviço. Não guardar senhas bancárias, não iniciar pagamentos. Atraso de sincronização deve aparecer na interface.

### 6.3 Comercial e CRM

Cadastro de clientes, contatos, histórico, orçamentos, pedidos, registro de vendas de produtos/serviços, descontos, comissões, cancelamentos e devoluções; funil, oportunidades, follow-up e clientes inativos como expansão. Não existe checkout de mercadorias para consumidor final. Orçamento não movimenta financeiro/estoque. Pedido confirmado reserva estoque quando disponível; pedidos futuros podem aguardar disponibilidade sem criar estoque negativo. Efetivação/expedição da venda realiza baixa uma única vez, gera recebível ou baixa financeira conforme pagamento, registra custo histórico e atualiza indicadores/histórico do cliente. Serviços não exigem saída de estoque. Cancelamento/devolução reverte efeitos aplicáveis com rastreabilidade. Estados sugeridos: orçamento rascunho/enviado/aprovado/rejeitado/expirado; pedido pendente/confirmado/em execução/concluído/cancelado; venda efetivada/parcialmente devolvida/devolvida/cancelada; pagamento pendente/parcial/pago/estornado. Refinar transições antes da implementação.

### 6.4 Estoque

Produtos e serviços, categorias, SKU, códigos de barras, unidades de medida, depósitos por filial, entradas/saídas, reservas, inventários, ajustes, transferências, estoque mínimo e alertas de reposição. Estoque disponível = físico menos reservado. **Estoque negativo sempre bloqueado no MVP**, inclusive para gestores; não permitir exceção por aprovação. Verificação no backend e dentro da transação com controle de concorrência; testar vendas simultâneas. Custo médio ponderado; preservar custo vigente no momento da venda. Exemplo: 100 unidades a R$20 + 50 a R$26 = 150 a R$22. Lotes, validade, curva ABC, giro, estoque parado e previsões de demanda podem ser desenvolvidos progressivamente; não atrasar núcleo.

### 6.5 Compras e fornecedores

Cadastros, cotações, pedidos de compra, condições e histórico de preços, recebimentos, atualização de estoque e geração de obrigações financeiras; comparar preço, frete, prazo e qualidade quando dados disponíveis. Não duplicar contas a pagar no pedido e recebimento; especificar gatilho de reconhecimento. Aprovações configuráveis e rastreáveis.

### 6.6 Custos e precificação

Custo unitário, custos indiretos/rateio quando implementado, markup, margem bruta e de contribuição, simulador de descontos, impostos/taxas/comissões informados, ponto de equilíbrio e lucratividade por venda, produto, cliente, filial. Não chamar contribuição de lucro líquido; explicitar premissas. Cálculos centralizados no backend. Histórico de preços e custos; mudanças de custo sinalizam revisão de margem.

### 6.7 Funcionários e gestão interna

Cadastro e vínculo de funcionários, cargos, permissões, tarefas, metas, comissões, solicitações e aprovações. Escalas e indicadores de produtividade como evolução. Não implementar folha de pagamento ou obrigações trabalhistas completas inicialmente.

### 6.8 Indicadores, relatórios e automações

Dashboard com saldos, faturamento, despesas, resultado, margens, contas a vencer, inadimplência, vendas, estoque crítico, desempenho por unidade e projeção de caixa. Separar realizado de previsto e indicar data/fonte. Relatórios com filtros e exportação CSV/Excel/PDF, observando escopo de acesso. DRE é gerencial, não documento contábil oficial.

Automações convencionais por gatilho, condição e ação; templates iniciais e configurador posterior. Exemplos: estoque abaixo do mínimo gera alerta/solicitação de compra; vencimento gera lembrete; atraso notifica financeiro; margem baixa sinaliza gestor; saldo projetado negativo gera alerta; despesa recorrente cria obrigação; cliente inativo gera tarefa; fechamento gera relatório; compra recebida atualiza estoque; venda efetivada atualiza financeiro e estoque. Lembretes não processam pagamentos de clientes da empresa. Usar outbox persistente, retries limitados, deduplicação, histórico de execução e scheduler com controle de concorrência. Operações críticas mantêm atomicidade; eventos auxiliares não duplicam lançamentos. Sem IA.

### 6.9 Personalização

Desenvolver mecanismo de campos personalizados; a própria empresa, por proprietário/supervisor autorizado, configura seus campos em Configurações > Personalização. Tipos iniciais: texto, número, data, lista de opções, booleano, valor monetário. Módulos possíveis: produtos, clientes, fornecedores, vendas, compras, financeiro. Exemplo Duhelo: material, máquina, desenho técnico, prazo. Campos renderizados dinamicamente e validados no backend; isolamento por tenant, escopo por entidade, obrigatoriedade, opções e controle de alterações. Campos não alteram cálculos, estoque ou regras de segurança. Permitir logomarca da empresa sem transformar o ERP em White Label. Não criar forks ou editar código por cliente. Detalhar comportamento de campos obrigatórios em registros antigos, arquivamento, filtros e exportação antes de implementar.

### 6.10 Importação e arquivos

CSV e Excel para cadastros e dados compatíveis; OFX para extratos; JSON para integrações técnicas quando necessário. Fluxo: upload, parsing, normalização, validação, prévia, deduplicação, confirmação, persistência e relatório de erros. PDF fica pós-MVP: PDFBox para documentos digitais de layouts conhecidos; OCR apenas se necessário, com conferência. Supabase Storage privado para comprovantes, documentos, contratos, imagens de produtos e logomarcas. Autorização pelo backend, URLs temporárias, limites de tamanho/tipo, validação de conteúdo e proteção contra acesso entre tenants.

## 7. Integrações externas

### Open Finance

Criar interface `BankingProvider` com implementação Mock local e adaptador Pluggy. Avaliar Belvo como alternativa caso custo, cobertura PJ ou contrato sejam mais adequados. Fase inicial: dados fictícios por seeds e sandbox da Pluggy, sem contratar plano comercial. MeuPluggy é alternativa de uso pessoal para dados próprios, não autorização comercial para coletar contas de clientes. Confirmar condições atuais e consentimento antes de qualquer teste real; não usar dados reais de terceiros em sandbox. Produção depende de contrato adequado, autorização do titular e requisitos regulatórios. Documentação: https://docs.pluggy.ai/ e https://developers.belvo.com/.

A integração consulta extratos e saldos; não inicia pagamentos nem recebe credenciais bancárias diretamente. Credenciais do provedor ficam somente no backend. Webhooks autenticados conforme documentação do fornecedor, tratamento idempotente, retries, limites e monitoramento; não confiar em parâmetros de organização enviados por terceiros sem mapeamento interno.

### Stripe Billing

Escolha inicial aprovada: Stripe para assinatura do ERP, com SDK Java e checkout hospedado. Usar modo de testes, simular pagamento, falha, atraso, cancelamento, mudança de plano e reembolso. Backend cria e vincula clientes/assinaturas do provedor à organização e verifica webhooks assinados; nunca liberar acesso com base apenas no redirecionamento do checkout. Não armazenar dados de cartão. Eventos duplicados e fora de ordem não devem regredir estado indevidamente; conciliar com estado confirmado no provedor. Asaas foi considerado, mas não será integrado simultaneamente. Política final de reembolso, valores e condições comerciais ficam pendentes. Documentação: https://docs.stripe.com/billing e https://docs.stripe.com/webhooks.

### Resend e outras integrações

Resend para convites, verificação de e-mail, recuperação de conta, avisos financeiros, aprovações e avisos de assinatura. Mailpit ou adaptador simulado para ambiente local. Não enviar dados financeiros sensíveis desnecessários por e-mail; preferir link autenticado para detalhes. Notificações internas e preferências por organização/usuário. WhatsApp e integrações fiscais ficam para depois; avaliar provedor fiscal especializado, por exemplo Focus NFe, sem prometer emissão no MVP. O registro gerencial de venda não substitui documento fiscal obrigatório; o cliente continua emitindo por meios próprios até integração adequada.

## 8. Assinaturas e controle comercial

Teste gratuito de sete dias, sem cartão inicialmente. Vinculado à organização, não renovável indefinidamente criando usuários; prevenir abuso de forma proporcional. Ao terminar, bloquear acesso operacional no backend em todas as plataformas. Usuário mantém acesso restrito a contratação, suporte e procedimento seguro de exportação quando aplicável. Não apagar dados no bloqueio. Assinatura ativa libera funcionalidades e cotas contratadas; inadimplência tem tolerância inicial de cinco dias e avisos, seguida de bloqueio operacional. Pagamento confirmado pode reativar, respeitando bloqueios administrativos e outras restrições independentes.

Cancelamento de renovação self-service: manter acesso até o término do período pago, interromper cobrança futura e depois bloquear operações. Reativação e consulta de histórico de pagamentos/comprovantes. Reembolsos via provedor conforme política e legislação. Alterações de plano suportadas; regras de prorrata e redução de cotas ainda pendentes.

Planos parametrizados no banco, com limites de usuários, empresas, filiais, conexões bancárias, armazenamento, módulos, automações, frequência de sincronização e relatórios. Sem preços/limites numéricos finais. Limites aplicados no servidor, inclusive em operações concorrentes; não depender da interface. Entitlements e exceções por organização permitem cortesia, extensão de trial, aumento de limite, liberação de módulo, desconto e condições especiais sem alterar código. Separar estado de cobrança, direito de uso e bloqueio administrativo; registrar motivo, autor, validade e histórico. Um pagamento não deve automaticamente remover bloqueio de segurança.

## 9. Administração privada do SaaS

Admin Desktop Electron, separado do ERP dos clientes, reutilizando design tokens e componentes quando conveniente. Acesso exclusivo do responsável pelo produto, MFA obrigatório, autorização de plataforma específica e auditoria. Não oferecer painel admin público na web. APIs administrativas continuam exigindo controles de segurança; empacotar o cliente não torna endpoint privado. Avaliar rede privada ou restrição adicional antes de produção.

Funcionalidades: organizações cadastradas, status e histórico de assinaturas, testes, cortesias, suspensão e reativação manual, planos, limites, exceções, descontos, reembolsos, módulos, feature flags, monitoramento de serviços e integrações, falhas de backups, eventos de segurança, chamados de suporte, receita recorrente, auditoria e versões. Acesso aos dados operacionais de clientes não é inerente ao papel de suporte. Qualquer acesso excepcional deve ser autorizado, mínimo, temporário, justificado e auditado. Não expor credenciais ou extratos completos no painel global.

## 10. Segurança e privacidade (requisitos de primeira ordem)

### Identidade e autorização

Spring Security; hash Argon2id, política de senha e proteção contra abuso. Access JWT de curta duração, validação de assinatura, expiração, emissor e audiência; refresh tokens rotativos com revogação e detecção de reutilização. Listagem e revogação de sessões por dispositivo, logout, recuperação de senha e verificação de e-mail com tokens de uso único e expiração. MFA TOTP opcional para usuários empresariais e obrigatório para administrador da plataforma; códigos de recuperação tratados como segredos. Recomendar MFA a proprietários/gestores. Web: evitar credenciais duradouras no localStorage; definir cookies HttpOnly/Secure/SameSite, CSRF e política de origem conforme fluxo. Mobile e desktop: armazenamento seguro nativo, não persistir segredos em texto simples. Não confiar em claims antigos para decisões de acesso que dependam de permissão, suspensão ou assinatura atual.

### Isolamento e integridade

Toda consulta, mutação, exportação, arquivo, job e evento deve respeitar tenant e escopo. Autorizar no servidor a cada acesso a recurso (BOLA/IDOR). Usar chaves estrangeiras compostas/restrições quando apropriado para impedir associações cross-tenant; RLS como defesa adicional, com testes do contexto de tenant, pool de conexões e usuário de aplicação sem bypass indevido. Não confiar em organization_id informado pelo cliente sem validar membership. Usuário de migração separado do usuário runtime. Transações, constraints, controle de concorrência, idempotência e auditoria para valores, estoque, aprovações e assinatura. Evitar mass assignment, SQL injection (parâmetros), XSS (escaping e CSP), CSRF, SSRF em integrações, upload malicioso e escalação de privilégios. Rate limiting em login, recuperação, endpoints caros e integrações. CORS restrito a origens autorizadas; TLS em produção.

### Segredos, arquivos e operação

Segredos em variáveis de ambiente/gerenciador apropriado, nunca Git, frontend ou logs. Criptografia de dados sensíveis em trânsito e armazenamento conforme ameaça; rotação de chaves e acessos mínimos. Storage privado, URLs assinadas curtas, validação de tipo/tamanho e conteúdo. Segregar credenciais e dados por ambiente. Logs sem senhas, tokens, dados de cartão ou extratos sensíveis; auditar alterações críticas sem armazenar segredos. Backups criptografados e restauração testada. Proteger Swagger, endpoints de diagnóstico e métricas em produção. Electron com context isolation, sandbox, nodeIntegration desabilitado, IPC com validação e allowlist; revisar carregamento de conteúdo externo, atualização e assinatura de distribuição. Não embutir segredo privilegiado no binário.

### Validação de segurança

Semgrep (SAST), OWASP ZAP (DAST), Strix em ambientes autorizados, Trivy, Gitleaks, Dependabot e testes automatizados. Testar isolamento de organizações, escopo de filial, acesso direto por IDs, escalação, JWT inválido/expirado, refresh revogado/reutilizado, reset, MFA, SQLi, XSS, CSRF, uploads, webhooks, concorrência de estoque e cotas, falhas de integração, estorno e backup/restauração. Prioridade máxima: nenhum tenant acessa outro; nenhum usuário comum usa endpoints administrativos. Revisar ameaças por módulo e não publicar com falhas críticas abertas.

## 11. LGPD, retenção e cancelamento

Privacidade desde a concepção: inventário de dados e finalidades, minimização, bases legais adequadas, transparência, registros de consentimento quando aplicável, direitos de titulares, acesso/exportação, correção, eliminação quando cabível, processo de incidentes, revisão de contratos e fornecedores. Distinguir papel de controlador/operador em cada tratamento. Termos de uso, política de privacidade, cookies, condições comerciais, suporte, cancelamento e reembolso antes da comercialização, com revisão jurídica.

Retenção operacional proposta: 90 dias após encerramento, com acesso ao ERP bloqueado, possibilidade de reativação ou exportação segura mediante solicitação, e eliminação ao final quando legalmente cabível. Não tratar 90 dias como exigência ou autorização automática da LGPD; depende de finalidade, base legal, contratos, direitos e obrigações. Interromper sincronizações bancárias no encerramento; revogar consentimentos/conexões conforme fluxo do provedor. Segregar backups, dados de cobrança, registros de segurança e dados sujeitos a obrigações legais. Definir expiração e tratamento de restauração de backups para não reintroduzir indevidamente dados eliminados. Marco Civil prevê guarda de registros de acesso à aplicação por seis meses quando aplicável (art. 15); isso não equivale a guardar todas as operações financeiras por seis meses. Referências de revisão: LGPD arts. 15 e 16, Lei 13.709/2018, https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm; Marco Civil, Lei 12.965/2014, https://www.planalto.gov.br/ccivil_03/_ato2011-2014/2014/lei/l12965.htm. A política é provisória e precisa de validação jurídica, não constitui parecer jurídico.

## 12. Design System e experiência

Preservar integralmente o arquivo fornecido em `docs/design-system/DESIGN_SYSTEM.md`. Fonte única visual: Manrope, tema claro inicial, tokens centralizados, Tailwind v4, shadcn/ui personalizado, menu lateral 256px, layout responsivo, interface pt-BR, BRL, valores tabulares, acessibilidade. Referências visuais do próprio documento: Apple, Stripe, Ramp, Linear; preservar organização funcional de ERP. Sem gradientes, glassmorphism, emojis ou animações decorativas. Usar Storybook e componentes compartilhados na web e no desktop. No mobile, preservar os tokens e princípios do Design System, implementando componentes próprios de React Native; não reutilizar diretamente componentes DOM, Radix UI, shadcn/ui ou CSS web. Compartilhar lógica independente de plataforma, não regras de autorização ou integridade que pertencem ao backend. O documento visual não autoriza alterar regras de negócio: exemplos como “pagar” significam registrar pagamento externo quando aplicável, não iniciar transferência bancária. Validar contraste, foco, responsividade e tokens; documentar propostas de ajuste em vez de modificar silenciosamente a fonte.

Telas: autenticação (cadastro, login, recuperação, verificação, MFA, convite); onboarding (organização, empresas, filiais, contas, preferências); visão geral; financeiro (movimentações, contas a pagar/receber, extratos, transferências, conciliação, categorias, centros de custo, fluxo de caixa, DRE); estoque (produtos/serviços, depósitos, movimentos, reservas, inventário, transferências); comercial (orçamentos, pedidos, vendas, devoluções, comissões); compras e fornecedores; clientes e CRM; custos e precificação; automações; relatórios; configurações (permissões, personalização, integração, assinatura, segurança, auditoria); suporte; administração privada. Implementar progressivamente. Pesquisa global, seletor de contexto, notificações, filtros, paginação, estados vazio/erro/carregamento, ações em lote, atalhos, cadastros rápidos, duplicação de registros, importação de planilhas, preenchimento automático convencional e códigos de barras são recursos de produtividade planejados; priorizar conforme fase. Landing page e admin precisam de especificações de tela próprias respeitando os tokens.

## 13. Banco de dados — diretrizes e modelo conceitual inicial

Este inventário não é DDL definitivo. O Codex deve produzir DER, dicionário, constraints, índices, migrações, máquinas de estado e casos de teste antes de implementar os módulos correspondentes. Consolidar nomes e relações redundantes em ADR. Não implementar dezenas de tabelas futuras sem dependência real.

| Domínio | Entidades/tabelas sugeridas |
|---|---|
| Identidade | users, sessions, refresh_tokens, email_verifications, password_resets, mfa_credentials |
| Organização | organizations, companies, branches, memberships, membership_scopes, roles, permissions, role_permissions, membership_roles, organization_settings |
| Financeiro | financial_accounts, financial_categories, cost_centers, payables, receivables, installments, settlements, ledger_accounts, journal_entries, journal_lines, financial_periods |
| Bancos | bank_connections, bank_consents, bank_transactions, reconciliations, import_batches, import_rows |
| Comercial | customers, customer_contacts, quotes, quote_items, sales_orders, sales_order_items, sales, sales_items, returns, return_items |
| Estoque | products, product_categories, units_of_measure, product_prices, warehouses, stock_balances, stock_movements, stock_reservations, inventories, inventory_items |
| Compras | suppliers, purchase_quotes, purchase_orders, purchase_items, goods_receipts, goods_receipt_items |
| CRM | leads, opportunities, customer_interactions, tasks |
| Aprovações | approval_rules, approval_requests, approval_decisions |
| Personalização | custom_field_definitions, custom_field_options, custom_field_values |
| Automações | automation_rules, automation_runs, scheduled_jobs, outbox_events |
| Relatórios | saved_reports |
| Assinaturas | plans, plan_features, subscriptions, entitlements, entitlement_overrides, billing_events, webhook_events |
| Arquivos | attachments (metadados e chave de storage) |
| Notificações | notifications, notification_preferences |
| Segurança/admin | audit_logs, security_events, admin_actions, support_tickets, feature_flags |

Relações: organização 1:N empresas, memberships e assinatura/histórico; empresa 1:N filiais, contas financeiras, documentos comerciais; filial 1:N depósitos; depósito + produto identifica saldo de estoque; usuários N:N organizações via memberships; roles e permissions N:N; orçamento/pedido/venda têm itens 1:N e vínculos de origem; compra e recebimento têm itens 1:N; obrigações possuem parcelas e liquidações; journal_entry 1:N journal_lines balanceadas; transações bancárias e liquidações vinculadas por conciliação, admitindo cenários parciais a detalhar; campos personalizados pertencem a organização e tipo de entidade; arquivos e auditoria vinculados a tenant e recurso.

Tipos sugeridos: UUID para IDs, NUMERIC(19,4) para dinheiro, NUMERIC(19,6) para quantidades, NUMERIC(9,6) para percentuais, DATE para datas de negócio, TIMESTAMPTZ para eventos, status com constraints, JSONB para configurações flexíveis validadas, version para controle otimista quando adequado. Definir escala e arredondamento por operação e BRL; não presumir que todos os valores de custo intermediário cabem em duas casas. Chaves únicas com escopo correto (SKU por empresa, referência externa por provedor/conexão, chave de idempotência por operação). Índices para tenant, empresa, filial, datas, vencimentos, status e chaves estrangeiras conforme consultas reais. Não usar exclusão em cascata para histórico financeiro. Tabelas de saldo, quando materializadas, reconciliáveis com movimentos; invariantes transacionais para livro financeiro e estoque. Não colocar toda a modelagem em JSONB.

## 14. API e contratos

REST versionada (proposta `/api/v1`), OpenAPI/Swagger estruturado por módulo; documentar DTOs, autenticação, escopos, paginação, filtros, erros, status, exemplos e idempotência. DTOs específicos, não expor entidades JPA diretamente. Validar payloads e limitar tamanhos. Usar códigos HTTP coerentes e mensagens pt-BR no cliente. Recursos de exportação e importação grandes podem usar jobs; proteger downloads. Diferenciar endpoints públicos (landing/auth), empresariais (escopo e assinatura), webhooks (autenticidade própria) e administrativos (autorização de plataforma). Definir formato de erro e versionamento detalhado em ADR. Testes de contrato e integração para fluxos críticos.

## 15. Ambientes, infraestrutura e custos

Desenvolvimento e homologação inicialmente locais, separados, com Docker Compose. Exemplo de portas: frontend 5173, backend 8080, Swagger em `/swagger-ui/index.html` se configurado. Bancos `erp_dev`, `erp_test`, `erp_staging` separados; Testcontainers pode criar bancos efêmeros independentes. Seeds determinísticos/fictícios e cenários de demonstração; jamais carregar seeds de demonstração em produção. Supabase local ou adaptador de storage simulado para reduzir recursos; Mailpit; mock bancário; Pluggy Sandbox e Stripe Test Mode conforme disponibilidade. Não misturar credenciais sandbox e produção. Homologação reproduz configurações/migrações de produção sem dados reais; poderá migrar para ambiente isolado remoto quando houver necessidade. Dados reais da Duhelo apenas em ambiente controlado, com autorização, finalidade e acesso restrito, após validação de segurança; não publicar dados em GitHub, logs ou seeds.

Produção: Vercel para web/landing, Render para Spring Boot em container (Maven build), Supabase PostgreSQL e Storage. Mobile/desktop consomem API HTTPS diretamente; não dependem da Vercel para autenticar. GitHub Actions para lint, testes, build, migrações verificadas, scans e deploy controlado. Perfis/segredos separados, health/readiness, estratégia de migração e rollback de aplicação. OpenTelemetry para métricas, logs e traces sem PII desnecessária; definir coletor/backend de visualização depois. Monitorar latência, erros, disponibilidade, jobs, webhooks e falhas de integração. Backups automáticos diários do banco e arquivos, cópia independente semanal, retenção de longo prazo mensal, teste de restauração mensal e backup antes de mudanças críticas. Não pressupor backup mensal suficiente. Backups do banco não cobrem automaticamente objetos do Storage; planejar ambos. RPO/RTO e custos a validar.

Meta de desenvolvimento: custo adicional próximo de R$0, usando ferramentas gratuitas, mocks e sandboxes, sem contar mão de obra, equipamento, energia ou assistência de código. Não prometer gratuidade de produção, disponibilidade de planos ou franquias. Estimativa preliminar histórica de infraestrutura pequena R$100–300/mês é apenas orçamento indicativo, exclui Open Finance comercial, taxas Stripe, e-mail, suporte, backups e impostos. Verificar termos de uso comercial da Vercel e demais provedores antes de vender; planos grátis podem não ser adequados. Não contratar serviços agora sem decisão do responsável.

## 16. Plano de implementação e critérios de entrega

| Fase | Entregas | Critério de saída |
|---|---|---|
| 0 — Documentação | requisitos, ADRs, ameaças, DER, dicionário, estados e contratos | escopo e invariantes revisados, pendências separadas |
| 1 — Fundação | monorepo, React/Vite, Java/Maven, Docker/Postgres, Flyway, Swagger, CI, tokens/Storybook | build local reproduzível, migração limpa e testes básicos |
| 2 — Identidade | cadastro/login, JWT/refresh, e-mail, MFA, organizações, empresas, filiais, convites, RBAC, auditoria | testes negativos de isolamento, revogação e escopo aprovados |
| 3 — Financeiro | contas, categorias, centros de custo, livro, lançamentos, transferências | saldos reconciliáveis, atomicidade e precisão comprovadas |
| 4 — Obrigações | pagar/receber, parcelas, liquidações, estornos, fechamento, fluxo de caixa | cenários parciais, caixa/competência e períodos fechados testados |
| 5 — Bancos | importação CSV/Excel/OFX, mock, Pluggy Sandbox, conciliação, consentimentos | sem duplicidades, falhas recuperáveis, dados fictícios |
| 6 — Operações | cadastros, produtos/serviços, depósitos, movimentos, reservas | estoque negativo bloqueado inclusive em concorrência |
| 7 — Comercial | orçamentos, pedidos, vendas e devoluções | registro integrado, sem checkout, sem baixa duplicada |
| 8 — Compras e custos | pedidos, recebimento, fornecedores, custo médio, precificação e margens | histórico de custos e obrigações consistentes |
| 9 — Gestão | dashboard, relatórios, aprovações, campos personalizados, automações, notificações | isolamento, acessibilidade, retries e auditoria testados |
| 10 — Comercialização | Stripe Test Mode, trial, entitlements, admin desktop, landing | cancelamento, 5 dias de tolerância, bloqueios, cortesias e webhooks testados |
| 11 — Piloto | homologação, pentest, testes E2E/desempenho, restauração, produção controlada, Duhelo | revisão de segurança e privacidade, autorização da empresa, plano de suporte |
| 12 — Expansão | mobile React Native + Expo, desktop ERP Electron, módulos por nicho | priorizar após validar web e núcleo |

Fases são dependências, não prazos fixos. Aprovações e assinatura podem exigir infraestrutura mínima mais cedo para proteger fluxos; não implementar integrações pagas antes do núcleo. Design System desenvolvido em paralelo. Piloto começa com dados fictícios representativos de usinagem; dados reais somente após autorização e critérios de segurança. O proprietário do projeto prestará suporte inicialmente.

## 17. Evolução pós-MVP (não implementar agora)

Mobile React Native + Expo e desktop empresarial Electron; recursos específicos para distribuidoras (atacado, expedição, depósitos, tabelas de preço), lojas/franquias (comparação de unidades, royalties, PDV quando justificado), energia solar (projetos, instalações, equipamentos, agenda técnica), usinagem conforme piloto; integrações fiscais, PDF, previsões estatísticas mais avançadas, WhatsApp, conectores de canais externos, White Label se validado. Não adicionar checkout para vendas dos clientes sem nova decisão explícita.

IA apenas depois do núcleo. Primeira proposta: registro por voz, captura de microfone sob ação e consentimento, speech-to-text, extração de dados em formulário estruturado, validação por backend e confirmação explícita do usuário antes da gravação. Exemplo: “ontem gastei R$850 com materiais do fornecedor Silva pelo Itaú”. Não escutar continuamente, não dar acesso direto ao banco de dados, não permitir execução financeira autônoma. Posterior: consultas em linguagem natural, interpretação de indicadores, agentes especializados e RAG se fizer sentido. Cálculos e autorização continuam no backend. Nenhuma API de IA, dependência, chave ou cobrança de tokens no MVP. Uso de Codex e Claude Code para desenvolvimento é distinto de IA incorporada ao produto.

## 18. Instruções para iniciar o trabalho com Codex

1. Ler este documento e o Design System integralmente. Consultar PENDENCIAS.md apenas para identificar decisões não fechadas.
2. Inspecionar o repositório local antes de criar arquivos; se vazio, iniciar documentação técnica e propor estrutura sem apagar conteúdo existente. Não presumir que ferramentas estão instaladas.
3. Produzir documentação detalhada em Markdown: PRODUCT, REQUIREMENTS, ARCHITECTURE, BUSINESS_RULES, DATABASE (DER/dicionário/constraints), SECURITY (ameaças/controles), API, INTEGRATIONS, ADMIN_PANEL, SUBSCRIPTIONS, LGPD, TESTING e ROADMAP; registrar ADRs para escolhas técnicas. Criar AGENTS.md e CLAUDE.md com regras de desenvolvimento.
4. Começar fases 0 e 1, não gerar ERP inteiro de uma vez. Para cada módulo: especificação, migração, implementação, testes de autorização/integração, revisão de segurança, documentação, integração visual. Não introduzir IA, marketplace, pagamentos de clientes ou dependências pagas.
5. Validar alterações via lint, testes e build; informar comandos executados, resultados e bloqueios reais. Não declarar testes aprovados se não executados. Manter mudanças pequenas e revisáveis.
6. Usar mocks/seeds e sandboxes. Nunca solicitar nem gravar senhas de banco, extratos reais ou tokens no repositório. Solicitar confirmação antes de provisionar produção, contratar serviços, enviar dados reais a terceiros ou executar mudanças destrutivas.
7. Se houver conflito, decisões explícitas mais recentes prevalecem sobre propostas anteriores. Não alterar o Design System por conta própria. Questões abertas ficam em ADR/pendências, com impacto e proposta, sem inventar requisito aprovado.

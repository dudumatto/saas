# Integrações

Portas do domínio desacoplam provedores. Mock é padrão local. Integrações têm timeout, retry limitado/backoff, idempotência, redaction, correlation ID e estado visível. Não contratar serviços nesta fase.

## Bancos / Open Finance

`BankingProvider` propõe `createConsent`, `getConnectionStatus`, `listAccounts`, `fetchTransactions(cursor,period)`, `revokeConsent`. Uso aprovado: consulta autorizada de saldo/extrato para conciliação; não inicia pagamento nem recebe senha bancária.

- `MockBankingProvider`: seeds fictícios, falhas configuráveis e repetição sem rede.
- `PluggyAdapter`: futuro sandbox. Produção só após contrato, cobertura PJ, consentimento, requisitos regulatórios e autorização. Belvo alternativa a avaliar, não integração simultânea.
- MeuPluggy não autoriza coletar contas de terceiros; nunca usar dados reais de terceiros em sandbox.
- Consentimento guarda escopos, expiry, vínculo interno e histórico; estados pending/active/expired/revoked/failed. Desconectar encerra sync e solicita revogação.
- Webhook autentica assinatura conforme fornecedor, deduplica evento e mapeia resource ID conhecido; ignora tenant declarado sem vínculo confiável.
- Deduplicar por conexão + ID externo. Fuzzy matching sugere, não é chave. Atraso/falha expostos na UI; import não duplica movimento gerencial.

## Stripe Billing

Escolha aprovada para assinatura SaaS: SDK Java e checkout hospedado; Stripe Test Mode antes de produção; nunca armazenar cartão.

Fluxo: API autoriza ator/organização → cria checkout com metadata interna controlada → redirecionamento mostra pendente → webhook em raw body valida assinatura → inbox unique `(provider,event_id)` → consulta estado autoritativo se evento fora de ordem → atualiza cobrança/entitlement preservando bloqueio admin → outbox. Redirecionamento não prova pagamento. Testar duplicidade, atraso, falha, cancelamento, reembolso e retry. Asaas não integra simultaneamente. Plano/preço/prorrata/reembolso/contrato/produção seguem pendentes.

## E-mail

Porta `EmailSender`: fake ou Mailpit local; futuro Resend para convites, verificação, recuperação, avisos/aprovações. Enviar dados mínimos e link autenticado. Token único nunca aparece em log. Estado de envio separado do estado de negócio.

## Storage privado

Porta `PrivateObjectStorage`: mock local ou Supabase privado futuro. Banco guarda key aleatória e metadados tenant/recurso/tamanho/MIME detectado/checksum/ator, nunca URL pública. Autorização pré-upload e download, limite e inspeção; URL curta após autorização. Backup/retention inclui objetos.

## Importação e observabilidade

CSV/XLSX para cadastros, OFX para extratos. Limitar bytes/linhas/tempo; parsing, validação e prévia antes de confirmação. Neutralizar fórmulas CSV iniciadas por `=`, `+`, `-`, `@`. PDF/OCR são posteriores. OpenTelemetry está instrumentado com sampling zero por padrão; perfil opcional `otel` usa endpoint configurável. Nenhum collector/serviço é iniciado por padrão. Propagar trace ID sem PII/secrets nem label de alta cardinalidade.

| Integração | Local | Sandbox/teste | Produção futura |
|---|---|---|---|
| Banking | mock/seeds | Pluggy Sandbox, quando disponível | Pluggy contratado ou alternativa decidida |
| Billing | fake opcional | Stripe Test Mode | após decisão comercial/jurídica |
| E-mail | Mailpit/fake | não necessário | Resend após configuração |
| Storage | mock/local | Supabase local se viável | privado, após revisar termos/custo |

Nenhuma integração externa é necessária para testes ou execução do núcleo.

# Arquitetura de segurança e análise de ameaças

## Ativos e fronteiras

Ativos: credenciais/sessões; dados financeiros, comerciais, bancários e pessoais; arquivos; segredos de provedores; autorização/entitlement; integridade de ledger/estoque; disponibilidade e backups. Fronteiras: cliente/API; tenant/tenant; empresa/filial; runtime/banco/storage; app/provedor/webhook; usuário empresarial/admin plataforma; produção/sandbox.

## Autorização

- Autenticar; derivar membership ativa e escopo no servidor; autorizar recurso + ação + organização + empresa/filial em cada requisição.
- UUID não é autorização (BOLA/IDOR). DTOs com allowlist impedem mass assignment de tenant, estado, preço, papel e saldo.
- Consolidação recebe conjunto explícito de escopos autorizados. Papel admin plataforma é principal distinto, MFA obrigatório, endpoint específico e auditado. Suporte não tem acesso operacional implícito.
- Acesso excepcional: justificativa, tempo mínimo, privilégio mínimo e auditoria. Entitlement/suspensão atual não depende de claim JWT obsoleto.

## Identidade e sessões

Aceitos em ADR-0002: Spring Security, Argon2id, access JWT curto, refresh rotativo com revogação/detecção de reuso, sessões por dispositivo, tokens únicos de verificação/reset, TOTP opcional e obrigatório para admin. Login/sessões ainda não implementados. Transporte de cookie web (`HttpOnly`, `Secure`, `SameSite`), CSRF/origens, armazenamento nativo seguro e recuperação MFA têm detalhamento pendente antes da identidade. Reautenticação/alerta para trocar e-mail ou recuperar conta.

## Isolamento multi-tenant

Na fundação aplicada, `erp_runtime` não tem `SUPERUSER`, `CREATEDB`, `CREATEROLE`, `REPLICATION`, `BYPASSRLS`, ownership, membership de owner, `CREATE` no schema nem `DELETE` nas tabelas base. O Flyway assume `erp_owner` apenas em sua conexão; app usa HikariCP max 4/min 1 e não instala GUC ao emprestar conexão. `TenantTransactionRunner` configura o GUC transacional e rejeita contexto aninhado. Rotas empresariais permanecem negadas até identidade/membership/autorizações reais.

1. Tenant é resolvido por membership validada, nunca por `organization_id` arbitrário.
2. FKs/uniqueness compostas e filtros tenant-first; testar acesso direto por ID.
3. `FORCE ROW LEVEL SECURITY` como segunda barreira; runtime não owner, sem `BYPASSRLS`, sem atributos/membership admin e sem DDL; owner NOLOGIN e migration role separada. Contexto ausente falha fechado. Ver [ADR-0001](../adr/ADR-0001-isolamento-postgresql.md).
4. Jobs, exportações, storage e eventos têm tenant explícito. Webhook mapeia ID externo conhecido; não confia em tenant do payload.
5. Admin não tem consulta casual global a extratos; acesso excepcional mínimo/auditado.

## Análise de ameaças

| Ameaça | Impacto | Controle/teste necessário |
|---|---|---|
| BOLA/IDOR cross-tenant | vazamento/alteração | autorização por recurso, FKs compostas, RLS e testes negativos com dois tenants |
| Contexto vazado no pool | tenant anterior acessado | `SET LOCAL`, transação obrigatória, limpeza e teste com conexão reciclada/rollback |
| Escalação RBAC | abuso empresarial/admin | grant <= autoridade do delegante, matriz de permissão, MFA admin |
| Replay/roubo refresh | tomada de conta | hash, rotação por família, detecção, revogação, cookie seguro |
| Corrida financeiro/estoque/cota | saldo incorreto/negativo | locks/versão, constraints, chave idempotente e testes concorrentes |
| Webhook/evento duplicado ou fora de ordem | cobrança duplicada/regressão | inbox/outbox, unique event ID e reconciliação com fonte autoritativa |
| Importação/upload malicioso | DoS, execução, exposição | limites bytes/linhas/tempo, MIME real, parsing seguro, quarentena e autorização |
| Arquivo cross-tenant | vazamento | storage privado, autorização por metadados, URL curta; chave aleatória não é autorização |
| SSRF | acesso à rede interna | destino allowlist, bloquear IP privado/redirecionamentos, egress; sem URL livre |
| XSS/CSRF/CORS | roubo de sessão/ação | escaping, CSP, decisão de cookie/CSRF, origem estrita |
| segredo em log/telemetria | acesso a provedor | redaction allowlist, teste de logs, rotação e segregação |
| abuso/DoS login e APIs | indisponibilidade/tomada conta | rate limit, timeout, limites de payload/paginação, erro sem enumeração |
| abuso de suporte | dados de cliente expostos | MFA, mínimo privilégio, acesso temporário justificado e auditoria |
| restore reintroduz exclusão | quebra de retenção | replay de tombstones/expurgo e teste de restauração |

## Criptografia e segredos

- TLS em produção e criptografia em repouso fornecida pelo host para banco/disco/storage.
- Segredos de provedores, TOTP e credenciais cifráveis usam envelope encryption autenticada (proposta AES-256-GCM ou primitive de biblioteca revisada): DEK/nonce únicos, `key_id` e versão; KEK fora do banco, container e frontend. Não criar criptografia própria nem depender só de `pgcrypto`.
- Produção usa secret manager/KMS; local usa secret store do SO ou `.env` fora do Git com ACL restrita. `.env.example` contém placeholders. Segredos separados por ambiente, menor privilégio, rotação e auditoria. Nada em Vite/Electron/logs/CI artifacts.
- Rotação mantém `key_id`; job idempotente re-encripta, mede cobertura e só revoga chave antiga após restore/backup e cobertura verificados. Plano de emergência para KEK comprometida.
- Minimizar PII e aplicar acesso por necessidade. Não armazenar senhas bancárias nem dados de cartão.

## Endpoints administrativos

Admin UI será Electron privado, mas o binário não é fronteira de segurança. A API `/api/v1/admin/**` ainda não existe e é negada no filtro atual. Sua futura implementação exige filtro/principal/audience próprios, role de plataforma distinta das roles de organização, MFA TOTP obrigatório e autorização atual por operação. CORS/Origin não concedem acesso. O perfil `production` desativa Swagger/OpenAPI; somente health é exposto no Actuator.

Suporte não tem acesso operacional padrão. Break-glass requer motivo, escopo mínimo, validade curta, MFA, aprovação quando possível e auditoria append-only com ator, ação, tenant, resultado e correlation. Dashboard global não expõe extratos ou segredos. VPN/allowlist podem ser defesa adicional, nunca substituto da autorização.

## Upload, rede e aplicação

Storage privado; autorização antes de upload/download, limites e tipos allowlist, MIME detectado, nome de objeto aleatório, checksum, quarentena/scan quando viável e URL assinada curta. Egress allowlisted; barrar SSRF para loopback, rede privada, metadata endpoints e redirecionamentos. SQL parametrizado, CSP, headers, CORS restrito, timeouts e rate limits.

## Backups, restauração e retenção

- Backup criptografado cobre DB e objetos, com versões compatíveis e credencial separada do runtime. Cópia independente semanal, acesso restrito e proteção contra exclusão pelo app. A premissa existente de backup diário/restauração mensal é mantida; definir RPO/RTO, região e retenção por classe antes de produção.
- Runbook restore inicia em ambiente isolado, com workers, e-mails e webhooks desligados; confere versão de migrations, owners/grants, `FORCE RLS`/policies, checksums e cobertura de objetos. Reaplica tombstones/expurgos ocorridos após o snapshot, reconcilia dados e executa smoke tests com tenants fictícios antes de liberar. Restore não reativa billing, sync bancária ou jobs sozinho.
- Expurgos persistem em registro protegido fora da cópia restaurada até expirar a retenção de backups. A retenção operacional proposta de 90 dias pós-encerramento não é conclusão legal; validar base, obrigação e contrato.

Processo de incidente LGPD/contratual e contatos definidos antes de dados reais/produção.

## Verificação e gates

Usar Semgrep, OWASP ZAP, Trivy, Gitleaks e Dependabot; Strix somente em ambiente autorizado. Fase identidade: JWT inválido/expirado/revogado/reutilizado, reset e MFA. Cada módulo: testes tenant/escopo, pool/job/arquivo/export. Financeiro/estoque: replay, rollback parcial, corrida e estorno. Produção: revisão de privacidade, restore, MFA admin, segredos/rotação, HTTPS e alertas. Scans não substituem revisão/pentest.

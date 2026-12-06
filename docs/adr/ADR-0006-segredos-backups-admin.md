# ADR-0006 — Criptografia, segredos, admin e recuperação

- **Status:** controles mínimos aceitos (06/12/2026); `.env` local ignorado, APIs administrativas negadas e OpenAPI desativado no perfil production; chave/KMS, backup e retenção continuam bloqueando dados reais/produção.

## Decisão recomendada

- Transporte HTTPS/TLS em produção. Banco/storage usam criptografia em repouso provida pela plataforma. Segredos de provedores e TOTP são cifrados pela aplicação com envelope encryption: DEK por ambiente/escopo cifrada por KEK fora do banco; algoritmo autenticado moderno (AES-256-GCM ou equivalente da biblioteca revisada), nonce único, `key_id`, rotação e versão. Nunca inventar criptografia; usar biblioteca/secret manager com revisão. Master/KEK não fica no banco, container image, `.env` versionado ou frontend.
- Segredos de runtime injetados por environment/secret manager local de desenvolvedor em ACL adequada; `.env` somente local, ignorado pelo Git e com permissões restritas. `.env.example` contém nomes e valores placeholder. Produção usa secret manager do host; acesso/rotação auditados, credenciais distintas por ambiente e princípio do menor privilégio. Nenhum segredo privilegiado em Vite, Electron, logs, crash dumps ou CI output.
- Dados pessoais/financeiros minimizados. Criptografia em repouso do provedor não substitui autorização; criptografar somente campos sensíveis conforme ameaça e suportar busca/rotação por envelope, sem guardar credencial bancária/cartão.
- Admin API separada logicamente (`/api/v1/admin`) e security filter chain/principal próprios, role de plataforma independente e MFA TOTP obrigatório. UI Electron privada, distribuição controlada, acesso por TLS e sessão curta. Electron não é barreira: endpoint protegido server-side. Produção deve avaliar restrição de rede/IP/VPN/IdP como camada extra, sem tratá-la como autorização. Logs de admin append-only com ator, motivo, objeto, resultado e correlation ID; sem leitura operacional global inerente a suporte.
- Backup DB e Storage em conjuntos consistentes, criptografados, cópia independente e acesso separado do runtime. Definir retenção por classe (db, objetos, auditoria/segurança, cobrança), RPO/RTO e região antes de produção. Backups diários, cópia independente semanal, retenção mensal de longo prazo e restauração mensal são premissas do plano já aprovado; adequar frequência/custo após RPO/RTO.
- Restore ocorre primeiro em ambiente isolado/quarentenado com workers, webhooks e e-mails desativados. Verificar integridade, versão de migrations, owners/RLS/FORCE/policies, checksums de objetos e escopo tenant. Reprocessar registro de exclusões/expurgos posterior ao snapshot para não reintroduzir dados apagados; depois de validado, liberar promoção segundo runbook. Registrar evidência e duração sem exportar PII.
- Rotação de chave mantém `key_id`/versões: chave antiga permanece temporariamente para decrypt controlado; reencrypt em job idempotente; revogação após cobertura verificada e backup. Incidente/comprometimento exige rota de rekey e resposta documentada.

## Requisitos de Git e segurança local

`.gitignore` cobre `.env`, `.env.*` exceto `.env.example`, credenciais, chaves privadas, dumps, imports e dados reais. Secret scanning (Gitleaks) no CI e antes de release. `.gitignore` não protege contra `git add -f`; revisão/scan e revogação imediata são necessárias. Proibir secrets nos seeds e issue/log.

## Gates

Fundação: role runtime mínima, `.gitignore`, exemplos sem segredo, nenhuma chave no frontend e endpoints admin negados a user comum. Antes de sandbox: chave separada e fake local padrão. Antes de produção: KEK/manager escolhidos, TLS, rotação, RPO/RTO, runbook testado, política de retenção/exclusão, MFA/admin e backup-restore de DB + Storage.

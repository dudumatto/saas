# ADR-0002 — JWT, refresh tokens e sessão por plataforma

- **Status:** aceita como arquitetura-alvo (06/12/2026); não implementada; bloqueia identidade e endpoints empresariais autenticados.
- **Base aprovada:** Spring Security, JWT access curto, refresh rotativo, Argon2id, TOTP, revogação por sessão; sem armazenamento de cartão.

## Decisão recomendada

- Access JWT assinado assimetricamente (ES256 ou EdDSA somente após suporte comprovado da stack) com `iss`, `aud`, `sub`, `iat`, `exp`, `jti`, `typ`; TTL inicial recomendado 5–10 min. Não carregar lista de permissões, tenant atual, entitlement ou cargo imutável como autoridade. Revalidar status e membership atuais em cada operação sensível.
- Refresh token opaco aleatório ≥256 bits, transportado apenas ao endpoint de refresh, armazenado no servidor como digest com pepper/chave fora do DB; rotação a cada uso dentro de transação; família e `replaced_by`; reutilização revoga a família e gera evento de segurança. Expiração absoluta e inatividade devem ser fixadas antes de release.
- Web: access token em memória, refresh em cookie `__Host-` Secure + HttpOnly + Path `/` + SameSite Lax/Strict conforme fluxo. CSRF token sincronizado/Double Submit seguro para comandos mutantes quando autenticação via cookie; Origin/Referer estritos; CORS allowlist. Nunca `localStorage` para segredo duradouro.
- Clientes mobile/desktop futuros: OAuth-like PKCE/Authorization Code se houver fluxo de identidade nativo adequado; refresh protegido no Keychain/Keystore/credential vault do SO; sem token em arquivo/IPC desprotegido. Desktop Electron não embute client secret.
- Login, refresh, reset e verificação têm rate limit, resposta que não enumera contas, expiração e consumo único. Senha Argon2id com parâmetros calibrados/benchmark no hardware alvo; rehash ao login quando parâmetros atualizados.
- MFA TOTP opcional para usuários e obrigatório para admin plataforma. Segredo TOTP cifrado com envelope key; códigos recovery exibidos uma vez, armazenados como hashes; recovery/revogar MFA exige reautenticação, prova adicional e auditoria.
- Endpoints de autorização usam principal, membership e escopo atual; membership revogada/bloqueada corta acesso no próximo request mesmo com access JWT válido. Logout revoga refresh; allowlist de `jti` para access revocation só se threat/UX justificar, evitando estado global desnecessário.

## Transações e corrida de refresh

`refresh_tokens` tem `family_id`, digest único, hash chain e estado. Fazer `SELECT ... FOR UPDATE` na família/token, conferir token ainda vigente/não usado, marcar usado e criar successor atomicamente. Duas requisições simultâneas com token antigo: só uma pode rotacionar; a segunda classifica como reuse e aplica política de revogação sem deixar bifurcação. Idempotência/UX de double submit precisa ser testada.

## Critérios de aceite

JWT inválido/aud/iss incorretos, expiração, refresh repetido/concurrent, sessão revogada, membership removida, troca/reset de senha, MFA/recovery, CSRF, cookie flags, logout, multi-org selecionada e CORS malicioso são casos de integração. Chaves privadas com `kid`, rotação com janela de validação e revogação documentadas; nunca expor chave no frontend/log.

## Consequências

Requer armazenamento de sessão/refresh e lookup de autorização (ou cache somente após medição). Cookies melhoram proteção contra extração JS, mas exigem CSRF bem implementado; token Bearer web evita CSRF mas aumenta risco de XSS. Manter access em memória e CSP reduz ambos sem alterar JWT aprovado.

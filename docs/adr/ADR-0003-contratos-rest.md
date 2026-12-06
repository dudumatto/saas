# ADR-0003 — Contratos REST e OpenAPI

- **Status:** aceita para a fundação (06/12/2026); `/api/v1`, OpenAPI e status estão ativos; taxonomia completa de erros/idempotência permanece gate dos módulos.
- **Decisão de produto preservada:** API REST versionada, DTOs, OpenAPI/Swagger.

## Decisão recomendada

- Prefixo `/api/v1`; JSON UTF-8, nomes camelCase, UUID textual em formato canônico, instante UTC RFC3339 (`TIMESTAMPTZ`), datas econômicas `YYYY-MM-DD` (`DATE`). Dinheiro decimal em string JSON para não perder precisão em clientes JS.
- Schemas OpenAPI gerados/verificados no build e publicados por ambiente; Swagger UI disponível localmente e protegida/desligada em produção conforme exposição aprovada. Contrato não serializa entidades JPA.
- Envelope de erro inspirado em RFC 9457 `application/problem+json`, com `code`, `traceId`, `fieldErrors`; detalhe não expõe existência cross-tenant nem SQL.
- Paginação offset bounded para listas comuns (proposta default 25, max 100); keyset/cursor para streams e grandes volumes. Ordenação e filtros allowlisted. Limites não substituem rate limit/timeouts.
- Endpoints de comando explícitos para transições irreversíveis: `/settlements`, `/reversals`, `/fulfill`, `/close`, não `PATCH status` genérico. Idempotency-Key obrigatória para comandos com retry/rede/side effects; registro persiste payload hash e resultado.
- Recursos públicos, empresariais, admin e webhook têm grupos de segurança diferentes. Empresa/filial selecionadas são validadas no backend. `X-Organization-Id` é apenas seletor de contexto.
- Compatibilidade: adição opcional compatível; remoção/renomeação/quebra semântica exige nova versão ou janela de depreciação documentada. OpenAPI diff e contract tests no CI.

## Gates

Especificar auth/cookies, codes de erro e taxonomy 4xx/5xx, request limits, filtros, paginação e policy de idempotência antes de criar controllers. Exemplos só com UUID/dados fictícios. Erro 404 pode ocultar recurso fora de escopo; nunca confiar no 404 como única autorização.

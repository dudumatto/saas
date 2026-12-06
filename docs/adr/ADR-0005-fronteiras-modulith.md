# ADR-0005 — Fronteiras do monólito modular Spring Modulith

- **Status:** aceita e aplicada na fundação (06/12/2026); `ApplicationModules.verify()` é executado no Maven `verify`.
- **Decisão aprovada:** monólito modular Java/Spring Boot/Spring Modulith, sem microserviços inicialmente.

## Estrutura recomendada

Pacotes de domínio são filhos diretos do package raiz da aplicação: `identity`, `organization`, `authorization`, `finance`, `banking`, `inventory`, `sales`, `purchasing`, `pricing`, `billing`, `notification`, `audit`, `automation`, `reporting`, `files`. Criar somente identity/organization/authorization e shared mínimo na fundação; demais entram com seus módulos. `shared` só contratos/utilidades neutras.

Cada módulo tem `api` (serviços/interfaces/eventos públicos), `internal` (casos de uso, modelo, persistência). Outros módulos dependem apenas de API exportada; nenhum importa package interno, repository, entity ou migration internamente. Tipos públicos são minimizados. Evitar dependência circular; shared não pode depender de domínio.

Módulo publicará evento de fato ocorrido após estado persistido; consumidor não é chamado por acesso a tabela do produtor. Para efeito que precisa sobreviver à falha, registrar evento/outbox na transação de domínio e entregar pelo menos uma vez. Consumidor idempotente. Não presumir `@Async`/Spring event em memória como durável.

Transações têm dono claro: serviço de aplicação do módulo proprietário do agregado. Chamadas para outro módulo dentro da transação só por API explícita e sem ciclo; efeitos externos ficam fora da transação DB e usam outbox/saga simples apenas se necessário.

## Verificação

Spring Modulith `ApplicationModules.verify()` no teste CI; convenção explícita de detecção; documentar módulos e dependências; falhar em cycle, acesso interno e módulos não nomeados. Integração test por módulo com banco real (Testcontainers) e API de módulo. Registrar imports permitidos como exceção mínima e temporária.

## Alternativas

Microserviços acrescentam deploy, fila e consistência distribuída sem escala comprovada. Pacote único sem boundary facilita acoplamento. Modulith mantém transação local e abre caminho futuro se métricas sustentarem extração.

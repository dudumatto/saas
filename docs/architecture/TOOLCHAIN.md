# Toolchain da fundação

Verificada localmente em 06/12/2026 no Windows. As versões abaixo foram instaladas ou fixadas no repositório e exercitadas nos builds; nenhum serviço pago foi contratado.

| Ferramenta/dependência | Versão aplicada | Evidência |
|---|---:|---|
| Git | 2.56.0 | repositório local `main` inicializado |
| Node.js | 24.21.0 | `pnpm install`, build e Vitest |
| pnpm | 11.25.0 | `packageManager`, lockfile e CI |
| React / React DOM | 19.3.1 | Vite build e renderização Vitest |
| Vite / plugin React | 8.4.1 / 6.3.1 | `pnpm -r build` |
| TypeScript | 6.0.3 | `tsc` do pacote UI e aplicação |
| Tailwind CSS / plugin Vite | 4.3.5 / 4.3.5 | build da aplicação e Storybook |
| Storybook / addon a11y | 11.0.2 / 11.0.2 | build estático concluído |
| Vitest | 5.1.2 | dois arquivos de teste frontend aprovados |
| Java Temurin | 21.0.13.1 LTS | compilação `--release 21` |
| Maven Wrapper / Maven | wrapper 3.3.4 / Maven 3.9.12 | `./mvnw verify` |
| Spring Boot / Spring Modulith | 4.2.0 / 2.2.0 | Maven `verify` |
| Springdoc | 3.2.1 | endpoint `/v3/api-docs` respondeu HTTP 200 |
| Flyway | versão via BOM Boot 4.2.0 | migration V1 executada em PostgreSQL/Testcontainers |
| Testcontainers | 2.0.2 | PostgreSQL efêmero 17.11 no teste RLS |
| PostgreSQL | 17.11 Alpine | Compose local e integração real |
| Docker Engine / Compose | 29.10.1 / 5.8.1 | engine acessível e container healthy |

Hibernate, HikariCP, Spring Security, pgJDBC, Micrometer e OpenTelemetry são gerenciados pelo BOM Spring Boot. pnpm mantém `pnpm-lock.yaml` congelado no CI. Não sobrescrever transitive versions sem bug reproduzível e ADR.

## Execução local no Windows

O Compose instalado está disponível como `docker-compose.exe`; se não estiver no PATH, os scripts verificam a localização padrão do Docker Desktop pelo `%LOCALAPPDATA%`. O `.env` é criado localmente por `scripts/start-local.ps1` com segredos aleatórios e permanece ignorado pelo Git.

```powershell
pnpm install --frozen-lockfile
.\scripts\start-local.ps1
$env:JAVA_HOME = '<caminho do JDK Temurin 21>'
.\scripts\run-backend.ps1
pnpm dev
```

Somente PostgreSQL inicia no Compose padrão (limite 768 MiB). Testcontainers inicia PostgreSQL temporário ao executar os testes de integração. Storybook desativa telemetria; OpenTelemetry não inicia collector e permanece sampling zero; o perfil opcional `otel` possui endpoint configurável por ambiente e não deve apontar para serviços sem gate de segurança/custo.

## Compatibilidade comprovada

Maven `verify` passou com Boot 4.2.0 + Modulith 2.2.0, Flyway e Testcontainers 2.0.2. Vite 8.4.1 com Node 24.21.0 e plugin React 6.3.1 passou `tsc` e build. Storybook 11.0.2 compilou com a mesma base Vite. Builds usam releases públicas; nenhuma dependência proprietária necessária.

Atualizações: corrigir versões diretas e lockfile juntas, repetir todo o CI local, revisar CVEs/licenças e consequências de migração. Major update exige ADR. A workflow de CI está versionada localmente, mas ainda não foi enviada/executada em serviço remoto.

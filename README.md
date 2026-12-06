# business-erp — fundação do monorepo

Codinome provisório para um ERP SaaS B2B modular. A fundação técnica local está implementada; módulos empresariais, autenticação de usuários e integrações externas continuam fora do escopo atual.

## Fontes

- [Decisões consolidadas](DECISOES_DO_PROJETO.md)
- [Pendências](PENDENCIAS.md)
- [Design System](docs/design-system/DESIGN_SYSTEM.md), preservado como fonte visual

## Documentação técnica

- [Arquitetura e monorepo](docs/architecture/ARCHITECTURE.md)
- [Toolchain fixada e verificada](docs/architecture/TOOLCHAIN.md)
- [Histórico da revisão de versões frontend](docs/architecture/TOOLCHAIN-UPDATE.md)
- [Requisitos](docs/REQUIREMENTS.md)
- [Regras de negócio](docs/business-rules/BUSINESS_RULES.md)
- [Banco, DER e dicionário](docs/database/DATABASE.md)
- [Segurança](docs/security/SECURITY.md)
- [Testes](docs/testing/TESTING.md)
- [Integrações](docs/integrations/INTEGRATIONS.md)
- [API REST](docs/api/API.md)
- [Roadmap](docs/roadmap/ROADMAP.md)
- [ADRs](docs/adr/README.md)

Veja também [AGENTS.md](AGENTS.md) e [CLAUDE.md](CLAUDE.md). Não contratar ou provisionar serviços, não usar dados reais e não fazer deploy.

## Executar localmente (Windows)

Requisitos: Node 24, pnpm 11.25, Temurin 21, Git e Docker Desktop/Compose. Nenhum segredo deve ser salvo no repositório.

```powershell
pnpm install --frozen-lockfile
.\scripts\start-local.ps1
$env:JAVA_HOME = '<caminho do JDK Temurin 21>'
.\scripts\run-backend.ps1
```

Em outro terminal, rode `pnpm dev` e `pnpm --filter @business-erp/ui storybook`. O Storybook está com telemetria desativada. O Compose inicia somente PostgreSQL 17.11, limitado a 768 MiB. Para encerrar a aplicação: `Ctrl+C`; para desligar o banco preservando o volume local: `scripts/stop-local.ps1`.

## Validar

```powershell
$env:CI = 'true'
pnpm -r build
pnpm -r test
pnpm --filter @business-erp/ui build-storybook
Push-Location backend
.\mvnw.cmd -B verify
Pop-Location
```

Com o banco e backend ativos, `scripts/verify-postgres.ps1` e `scripts/verify-http.ps1` verificam roles/RLS/FKs e HTTP/OpenAPI. Resultados conhecidos e limitações estão em [TESTING.md](docs/testing/TESTING.md).

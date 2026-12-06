# ADR-0011 — Toolchain reproduzível e CI sem deploy

- **Status:** aceita e aplicada para a fundação (06/12/2026).
- **Bloqueia:** build local reproduzível e merge de mudanças.
- **Pode esperar:** política de release, assinatura de artefatos, promoção de ambientes e deployment.

## Decisão

- Java Temurin 21, Maven 3.9.12 pelo Maven Wrapper; dependências Spring Boot 4.2.0 e Modulith 2.2.0 gerenciadas por BOM.
- Node 24.21, pnpm 11.25, lockfile obrigatório; React 19.3.1, Vite 8.4.1, plugin React 6.3.1, TypeScript 6.0.3, Tailwind 4.3.5, Storybook 11.0.2, Vitest 5.1.2.
- PostgreSQL 17.11 em Compose local. CI executa build, testes, Modulith, Testcontainers e Storybook; não publica artefato nem faz deploy.
- Dependências novas passam por revisão; scripts de instalação são aprovados pontualmente pelo pnpm. Atualizações usam lockfile e PR, não ranges sem lock.

## Evidência e consequências

Compatibilidade Java, Spring, Flyway, Testcontainers, Vite, React, Tailwind e Storybook foi exercitada neste workspace. CI usa runners Ubuntu e Docker disponível no runner. A workflow ainda não foi executada em remoto; não enviar repositório ou segredos como parte desta etapa.

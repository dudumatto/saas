# Registro da atualização de versões frontend

As recomendações de linha feitas antes da fundação foram fixadas e validadas; a lista exata vigente está em [TOOLCHAIN.md](TOOLCHAIN.md) e no `pnpm-lock.yaml`.

| Dependência | Versão fixada e comprovada |
|---|---:|
| React / React DOM | 19.3.1 |
| Vite / plugin React | 8.4.1 / 6.3.1 |
| TypeScript | 6.0.3 |
| Tailwind / plugin Vite | 4.3.5 / 4.3.5 |
| Storybook / addon a11y | 11.0.2 / 11.0.2 |
| Vitest | 5.1.2 |
| Manrope local | 5.3.2 |

As versões exatas passaram `pnpm -r build`, `pnpm -r test` e build estático do Storybook com Node 24.21.0/pnpm 11.25.0. Esta revisão não altera o Design System; `docs/design-system/DESIGN_SYSTEM.md` continua sendo a fonte visual oficial.

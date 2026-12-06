# Design System: plataforma de gestão para pequenas e médias empresas

Documento de referência para implementação. Stack: React, TypeScript, Tailwind CSS v4, shadcn/ui, Radix UI, Lucide, TanStack Table, Storybook.

## 0. Instruções para a IA que vai implementar

1. Este documento é a fonte de verdade visual. Não invente cores, tamanhos ou estilos fora dele.
2. Todo valor visual vem de token (variável CSS ou classe do Tailwind mapeada). Proibido escrever hex, px de espaçamento ou sombra direto nos componentes.
3. Use os componentes do shadcn/ui como base e sobrescreva o estilo para seguir as seções 3 e 5. O visual padrão do shadcn não deve aparecer.
4. Interface 100% em português do Brasil. Valores monetários sempre no formato `R$ 1.234,56`.
5. Apenas tema claro por enquanto. Os tokens já ficam separados para permitir tema escuro depois, mas não implementar agora.
6. Antes de criar um componente novo, verifique se existe um equivalente na seção 5.

## 1. Conceito

Sistema de gestão financeira, comercial e operacional para pequenas e médias empresas. O visual deve transmitir **confiança, refinamento e clareza**. O usuário é o dono ou gestor da empresa, não um técnico: a interface responde primeiro à pergunta "tenho dinheiro para pagar o que vence?".

Referências: Apple (acabamento e tipografia), Stripe (hierarquia e apresentação de dados), Ramp (simplicidade financeira), Linear (consistência).

## 2. Princípios e o que evitar

1. **O número é o protagonista.** Valores com destaque tipográfico, alinhados e precisos.
2. **Cor com função.** O neutro domina. Cor só para destaque de marca, estado ou alerta.
3. **Separação por espaço e sombra suave, não por caixas e bordas.**
4. **Poucos ícones, sempre úteis.** Ícone ajuda a reconhecer, não decora.
5. **Linguagem simples.** Sem jargão contábil sem explicação.

Evitar, porque entregam aparência genérica de IA:
- Gradientes, glassmorphism, brilho, partículas.
- Cards idênticos com ícone colorido em círculo.
- Texto em caixa alta com espaçamento largo acima de títulos.
- Uma palavra colorida no meio de um título.
- Animação em toda entrada de seção ou hover em tudo.
- Emojis na interface.

## 3. Tokens

### 3.1 Cores

| Token | Hex | Uso |
|---|---|---|
| `background` | `#F4F6F8` | Fundo da página e áreas rebaixadas (campos, abas) |
| `surface` | `#FFFFFF` | Painéis, tabelas, menu lateral, cabeçalho |
| `ink` | `#14202B` | Texto principal e botão primário |
| `ink-2` | `#667585` | Texto secundário, rótulos, legendas |
| `line` | `#EBEEF2` | Divisores internos (linhas de tabela, rodapé de painel) |
| `brand` | `#0A7F8C` | Item ativo do menu, foco, gráfico, links, avatar |
| `brand-soft` | `rgba(10,127,140,0.10)` | Fundo do item ativo e de seleções |
| `success` | `#12805C` | Valores positivos, sobra, recebido, conexão ativa |
| `success-soft` | `rgba(18,128,92,0.10)` | Fundo de selo positivo |
| `danger` | `#C2392F` | Atraso, erro, ação destrutiva |
| `danger-soft` | `rgba(194,57,47,0.10)` | Fundo de selo de erro |
| `warning` | `#B26A00` | Vencimento próximo, atenção |
| `warning-soft` | `rgba(178,106,0,0.12)` | Fundo de selo de atenção |

Regras:
- O botão primário é `ink` (quase preto), **não** `brand`. A cor `brand` fica para estados e destaques.
- Estado nunca é comunicado só por cor: sempre texto, e ícone quando fizer sentido.
- Manter contraste mínimo de 4,5:1 para texto.

### 3.2 Tipografia

Família única: **Manrope** (Google Fonts, pesos 400, 500, 600, 700). Fallback: `-apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Arial, sans-serif`.

Números sempre com `font-variant-numeric: tabular-nums` (classe `tabular-nums`) em tabelas, valores e KPIs.

| Estilo | Tamanho / altura de linha | Peso | Espaçamento entre letras | Uso |
|---|---|---|---|---|
| Título da página | 38px / 1,15 (30px no mobile) | 700 | -0,03em | Frase principal da tela |
| Número de destaque | 32px | 700 | -0,02em | Resultado principal |
| Número de indicador | 24px | 700 | -0,02em | KPIs |
| Título de seção | 18px | 700 | -0,015em | Cabeçalho de painel |
| Corpo | 15px / 1,6 | 400 a 500 | 0 | Texto geral e células |
| Apoio | 14px | 500 | 0 | Legendas, categoria, metadados |
| Cabeçalho de tabela e selo | 13px | 600 | 0 | Rótulos pequenos |

Nunca usar caixa alta para rótulos.

### 3.3 Espaçamento

Base de 4px. Valores usados: 4, 6, 8, 10, 12, 14, 16, 18, 20, 24, 28, 32, 40, 48, 72.

- Padding horizontal de painel e tabela: 28px (18px no mobile).
- Célula de tabela: 17px vertical, 28px horizontal.
- Espaço entre painéis: 28px.
- Área principal: 48px acima, 40px nas laterais, 72px abaixo (32 / 16 / 56 no mobile).
- Espaço entre itens do menu: 6px.

### 3.4 Forma, sombra e movimento

- Raio: `10px` em controles (botão, campo, item de menu, selo de aba), `14px` em painéis, `999px` em selos.
- Borda: evitada. Separação interna com `line` (1px). Campos não têm borda.
- Sombra de painel: `0 1px 2px rgba(20,32,43,0.04), 0 10px 30px rgba(20,32,43,0.06)`.
- Sombra de menu suspenso e modal: `0 12px 40px rgba(20,32,43,0.14)`.
- Sombra de botão primário: `0 2px 8px rgba(20,32,43,0.22)`.
- Movimento: apenas resposta a ação do usuário (hover, abrir, confirmar), 120 a 180ms, `ease-out`. Respeitar `prefers-reduced-motion`.

### 3.5 Ícones

Lucide. Traço de 1,6px, sem preenchimento, `stroke-linecap` e `stroke-linejoin` arredondados. Tamanhos: 20px no menu, 18px em botões e busca, 14px dentro de selos. Ícone herda a cor do texto (`currentColor`).

Mapa do menu: Visão geral `layout-dashboard`, Financeiro `wallet`, Estoque `package`, Vendas `trending-up`, Compras `shopping-cart`, Clientes `users`, Relatórios `chart-column`, Configurações `sliders-horizontal`. Busca `search`. Adicionar `plus`. Prazo `clock`.

### 3.6 Implementação dos tokens (Tailwind v4 + shadcn/ui)

```css
@import "tailwindcss";

:root {
  /* shadcn/ui */
  --background: #F4F6F8;
  --foreground: #14202B;
  --card: #FFFFFF;
  --card-foreground: #14202B;
  --popover: #FFFFFF;
  --popover-foreground: #14202B;
  --primary: #14202B;               /* botão primário = ink */
  --primary-foreground: #FFFFFF;
  --secondary: #F4F6F8;
  --secondary-foreground: #14202B;
  --muted: #F4F6F8;
  --muted-foreground: #667585;
  --accent: rgba(10, 127, 140, 0.10); /* seleção e item ativo */
  --accent-foreground: #0A7F8C;
  --destructive: #C2392F;
  --border: #EBEEF2;
  --input: transparent;               /* campos sem borda */
  --ring: #0A7F8C;
  --radius: 10px;

  /* tokens do produto */
  --brand: #0A7F8C;
  --success: #12805C;
  --success-soft: rgba(18, 128, 92, 0.10);
  --danger-soft: rgba(194, 57, 47, 0.10);
  --warning: #B26A00;
  --warning-soft: rgba(178, 106, 0, 0.12);
  --shadow-panel: 0 1px 2px rgba(20, 32, 43, 0.04), 0 10px 30px rgba(20, 32, 43, 0.06);
  --shadow-overlay: 0 12px 40px rgba(20, 32, 43, 0.14);
  --shadow-button: 0 2px 8px rgba(20, 32, 43, 0.22);
}

@theme inline {
  --color-background: var(--background);
  --color-foreground: var(--foreground);
  --color-card: var(--card);
  --color-card-foreground: var(--card-foreground);
  --color-popover: var(--popover);
  --color-popover-foreground: var(--popover-foreground);
  --color-primary: var(--primary);
  --color-primary-foreground: var(--primary-foreground);
  --color-secondary: var(--secondary);
  --color-secondary-foreground: var(--secondary-foreground);
  --color-muted: var(--muted);
  --color-muted-foreground: var(--muted-foreground);
  --color-accent: var(--accent);
  --color-accent-foreground: var(--accent-foreground);
  --color-destructive: var(--destructive);
  --color-border: var(--border);
  --color-input: var(--input);
  --color-ring: var(--ring);
  --color-brand: var(--brand);
  --color-success: var(--success);
  --color-success-soft: var(--success-soft);
  --color-danger-soft: var(--danger-soft);
  --color-warning: var(--warning);
  --color-warning-soft: var(--warning-soft);
  --radius-md: var(--radius);
  --radius-lg: 14px;
  --shadow-panel: var(--shadow-panel);
  --shadow-overlay: var(--shadow-overlay);
  --shadow-button: var(--shadow-button);
  --font-sans: "Manrope", -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Arial, sans-serif;
}

body {
  background: var(--background);
  color: var(--foreground);
  font: 15px/1.6 var(--font-sans);
  -webkit-font-smoothing: antialiased;
}
```

## 4. Estrutura global

- **Menu lateral:** 256px, fundo `surface`, sem borda (separação por sombra lateral sutil). Em telas até 820px vira uma barra horizontal rolável no topo.
- **Cabeçalho:** `surface`, altura natural com padding 18px 40px. Contém seletor de empresa e filial, busca global, notificações e perfil.
- **Área principal:** largura máxima de 1080px, sobre o fundo `background`.
- **Ponto de quebra principal:** 820px.
- **Padrão de tela:** indicador de conexão e atualização, frase principal da tela, resumo numérico, painéis.

## 5. Componentes

### Botão
- **Primário:** fundo `primary`, texto branco, 14px peso 700, padding 11px 18px, raio 10px, `shadow-button`, ícone opcional à esquerda. Um por área de ação.
- **Secundário:** fundo `background`, texto `ink`, peso 600, sem sombra.
- **Destrutivo:** mesmo formato do primário em `destructive`, sempre com confirmação.
- Estados: hover escurece levemente, foco com anel `ring` de 2px com 2px de afastamento, desabilitado com 50% de opacidade, carregando com indicador e texto mantido.

### Campo de texto e busca
Fundo `background`, sem borda, raio 10px, padding 11px 14px, texto 14px. Busca com ícone à esquerda (padding esquerdo 42px). Foco: anel `ring`. Erro: mensagem em `danger` abaixo do campo, dizendo o que corrigir.

### Item de menu
Linha com ícone 20px e texto 15px peso 500, `gap` 14px, padding 11px 14px, raio 10px, cor `ink-2`. Hover: fundo `background`, texto `ink`. **Ativo:** fundo `brand-soft`, texto e ícone `brand`, peso 700. Itens separados por 6px.

### Painel
Fundo `surface`, raio 14px, `shadow-panel`, sem borda, `overflow: hidden`. Cabeçalho com título de seção à esquerda e contexto (período, contagem) em `ink-2` à direita. Rodapé de ações separado por linha `line`.

### Tabela (TanStack Table)
- Cabeçalho: 13px, peso 600, `ink-2`.
- Linhas separadas por `line`, sem zebra e sem borda externa.
- Hover da linha: fundo `background`.
- Valores monetários alinhados à direita, peso 600, com `tabular-nums`.
- Categoria e metadados em `ink-2` 14px.
- Obrigatórios: ordenação, filtros, paginação, estado de carregamento (linhas esqueleto), vazio (texto que explica e oferece a ação) e erro.
- Em telas pequenas, rolagem horizontal dentro do painel.

### Selo de situação
Pílula (raio 999px), 13px peso 600, padding 4px 10px. Neutro: fundo `background`, texto `ink-2`. Atenção: `warning-soft` e `warning`, com ícone `clock`. Positivo: `success-soft` e `success`. Erro: `danger-soft` e `danger`. Sempre com texto legível ("Vence amanhã", "Pago", "Atrasado 3 dias").

### Seletor de período (controle segmentado)
Trilho `background` com padding 4px e raio 10px. Opção ativa: fundo `surface`, texto `brand`, sombra leve `0 1px 3px rgba(20,32,43,0.10)`. Opções em 13px peso 600.

### Resumo numérico (conta na tela)
Sequência horizontal de valores ligados por operadores (`−`, `+`, `=`), cada valor com rótulo de 14px em `ink-2` acima e número de 24px peso 700. O resultado final usa 32px na cor `success` (ou `danger` quando negativo). Quebra de linha no mobile.

### Indicador de conexão bancária
Ponto de 8px (`success`, `warning` ou `danger`) com texto de 14px em `ink-2`: quantidade de contas conectadas e horário da última atualização. Em falha, texto direto sobre o que aconteceu e ação "Reconectar".

### Gráfico
Linha única em `brand`, traço 2,5px com pontas arredondadas, área abaixo com 9% de opacidade, linhas de grade em `line`, legendas de 12px em `ink-2`, ponto de 5px no valor atual. Sem legendas decorativas, sem 3D. Todo gráfico tem descrição acessível.

### Seletor de empresa e filial
Botão com fundo `background`, nome da empresa em peso 700 e filial em `ink-2` peso 500, raio 10px.

### Avatar
Círculo de 36px, fundo `brand-soft`, inicial em `brand`, peso 700.

### Modal e painel lateral
`surface`, raio 14px, `shadow-overlay`, fundo escurecido com 40% de opacidade. Título de seção no topo, ações no rodapé com o primário à direita. Operações críticas (pagar, excluir, transferir) exigem confirmação que repete o valor e o destino.

### Notificações
Aviso curto no canto superior direito, `surface` com `shadow-overlay`. Mensagem na mesma palavra do botão que a gerou ("Pagamento registrado").

## 6. Texto da interface

- Frases em português simples, verbo ativo, sem jargão. Se um termo técnico for necessário (conciliação, DRE), acompanhar de explicação curta.
- Botões dizem exatamente o que fazem: "Registrar pagamento", não "Enviar".
- Erros dizem o que houve e como corrigir, sem pedir desculpa e sem ser vagos.
- Telas vazias convidam à ação ("Nenhuma conta a pagar nesta semana. Cadastre a primeira.").
- A mesma ação tem o mesmo nome em toda a interface.

## 7. Acessibilidade

- Foco visível em todo elemento interativo.
- Contraste mínimo de 4,5:1 em texto.
- Estado nunca só por cor.
- Navegação completa por teclado, com `aria-current` no item ativo do menu e `aria-pressed` nos controles segmentados.
- Alvos de toque com no mínimo 40px de altura no mobile.

## 8. Mobile

O aplicativo não reproduz as telas do desktop em tamanho menor. Foco em consulta rápida: saldo e resumo dos próximos 7 dias, vencimentos, estoque crítico, notificações e aprovações. Mesmos tokens, com navegação inferior e listas no lugar de tabelas largas.

## 9. Ordem de implementação

1. Tokens (seção 3.6), fonte e configuração do shadcn/ui.
2. Componentes base: botão, campo, painel, selo, item de menu, controle segmentado.
3. Estrutura global: menu lateral, cabeçalho, seletor de empresa e filial, busca.
4. Tela de Visão geral (painel financeiro).
5. Tela de Contas a pagar.
6. Tabela completa com TanStack Table (filtros, ordenação, paginação, estados).
7. Documentação dos componentes no Storybook.
8. Revisão de responsividade e acessibilidade.
9. Expandir para Estoque, Vendas, Compras e demais módulos.

Dados fictícios até as APIs estarem disponíveis.

## 10. Referência visual

Protótipo navegável da tela de Visão geral com estes tokens aplicados: https://claude.ai/artifact/C6aUp9GQHafLRKZSipbMLx

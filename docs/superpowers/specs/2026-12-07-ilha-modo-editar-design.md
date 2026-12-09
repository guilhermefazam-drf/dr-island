# Ilha: modo «Editar» com arrastar e largar: desenho

Estado: **rascunho para revisão** (2026-12-07).

## Porquê

Hoje a disposição dos cards muda-se em Definições › Layout, com um menu «Mover para» e setas ↑/↓. O utilizador quer arrumar os cards **na própria ilha**, arrastando-os. Para não arrastar nada sem querer no dia a dia, isto só acontece depois de carregar em «Editar».

## Decisões já tomadas (utilizador)

- O arrastar acontece na ilha, não nas Definições.
- Só funciona depois de carregar num botão «Editar».
- **Opção B:** durante a edição, os cards aparecem como um mosaico compacto, com um ícone e o nome de cada card, em vez dos cards reais.

## Decisões minhas (para confirmar)

- **Entrada:** um botão de lápis (`pencil`) no topo da ilha, ao lado de atualizar e das definições, com a dica «Editar layout». Só aparece na página de visão geral, não na «Gestão».
- **Saída:** um botão «Concluído» no lugar do lápis, ou voltar a carregar no lápis. Não há Esc: o painel da ilha não recebe teclado (`canBecomeKey` é `false`), e um monitor global de teclas obrigaria a pedir a permissão de Acessibilidade. O atalho global que abre e fecha a ilha também sai do modo de edição.
- **Cada largada fica gravada logo** em `SettingsKey.islandLayout`, a mesma chave que as Definições usam. Não há «Cancelar» nem «desfazer»: as Definições mostram a mudança na hora, e voltar atrás é arrastar outra vez. Assim nunca há um layout que esteja «por gravar».
- **Durante a edição:**
  - A ilha fica presa aberta (`pinned`), mesmo com o rato fora dela.
  - O deslize com dois dedos para a «Gestão» fica desligado.
  - Os cliques nas linhas não abrem PRs nem tasks, porque o mosaico não tem linhas.
  - Os avisos continuam a chegar à mini ilha e às notificações, como sempre. Só a ilha aberta muda.
- **O mosaico mostra todos os blocos** de `IslandLayoutConfig.columns`, incluindo os que hoje não ocupam espaço:
  - Um bloco **vazio** (por exemplo Git sem PRs, ou Avisos sem avisos) aparece normal, com a legenda «vazio».
  - Um bloco **desligado nas Definições** (Sprint, Backlog, Foco, Histórico, Linha do tempo, Avisos) aparece esbatido, com a legenda «desligado». Pode ser arrastado, mas ligá-lo continua a fazer-se nas Definições.

  A regra que decide qual destas legendas cada bloco recebe é uma função pura no Core, com testes.
- **Fica nas Definições, como hoje:** o número de colunas, a largura extra das colunas e ligar ou desligar blocos. O modo de edição só muda a ordem e a coluna de cada bloco.
- **Bento:** no estilo Bento a ilha reparte os blocos pelas colunas sozinha, mantendo a ordem. Por isso, no mosaico, a coluna onde se larga um bloco não manda. Em Bento, o mosaico aparece como **uma só lista**: a ordem pela qual a ilha reparte os blocos. Tem por cima a nota «No Bento a ilha reparte os cards pelas colunas; aqui só escolhes a ordem». Os blocos que o Bento leva para a faixa de números (`BentoLayout.isHeldOutside`) aparecem no fim, com a legenda «na faixa de números», e não se arrastam.

## Como fica

```
┌─────────────────────── ilha (2 colunas, a editar) ───────────── ✓ Concluído ┐
│ ┌──────────────────────┐   ┌──────────────────────┐                         │
│ │ ⠿ ☀ Resumo do dia    │   │ ⠿ ⇅ Git        vazio │                         │
│ ├──────────────────────┤   ├──────────────────────┤                         │
│ │ ⠿ ◔ Claude           │   │ ⠿ ⚑ Sprint atual     │                         │
│ ├──────────────────────┤   ├──────────────────────┤                         │
│ │ ⠿ ◷ Foco   desligado │   │ ⠿ ☰ Backlog          │                         │
│ └──────────────────────┘   └──────────────────────┘                         │
│        Arrasta os cards para mudar a ordem ou a coluna                       │
└──────────────────────────────────────────────────────────────────────────────┘
```

- Cada bloco é um *tile* de altura fixa (`IslandMetrics`, cerca de 28 pt em Normal e 24 em Compacto), com:
  - a pega `⠿`;
  - o tile colorido da fonte (as mesmas cores do cabeçalho dos cards);
  - o nome (`IslandBlock.title`);
  - a legenda à direita, quando houver.
- Uma coluna vazia mostra uma zona tracejada com «Larga aqui».
- **Ao arrastar:**
  - o tile segue o ponteiro, ligeiramente ampliado e com sombra;
  - no sítio onde vai cair aparece uma linha na cor do acento;
  - os outros tiles afastam-se com uma animação curta. Com «Reduzir movimento» ligado, não há animação e só aparece a linha.
- A altura da ilha passa a ser a da coluna mais alta do mosaico, com 11 blocos no máximo, cerca de 400 pt numa coluna. A faixa de KPIs, a faixa de eventos e a dock escondem-se durante a edição. Ao sair, a ilha volta ao tamanho normal com a animação de altura que já existe.

## Arquitetura

**Core (`DrIslandCore`, com testes):**

- `IslandLayoutConfig.inserting(_ block: IslandBlock, column: Int, at index: Int) -> IslandLayoutConfig`:
  - tira o bloco de onde está e insere-o na posição `index` da coluna (o índice é limitado ao intervalo válido);
  - uma coluna inválida devolve o layout igual;
  - mantém o `extraColumnWidth`;
  - `moving` e `shifting` continuam como estão.
- `IslandLayoutConfig.reordered(_ order: [IslandBlock])`, para o Bento: reparte a nova ordem pelas colunas existentes e mantém o número de blocos de cada coluna. Assim, se o utilizador voltar a Camadas, as colunas mantêm o tamanho.
- `LayoutEditing.dropIndex(y: Double, tileHeight: Double, gap: Double, count: Int) -> Int`: diz em que posição cai um tile a partir da posição vertical do ponteiro dentro da coluna. Os tiles têm altura fixa, por isso a conta é pura e testável.
- `LayoutEditing.tileState(_ block:, enabled:, empty:) -> TileState` (`.normal`, `.empty`, `.disabled`, `.heldOutside`).

**App (`DrIsland`):**

- `IslandState.editingLayout: Bool`, que vale só para a sessão.
- `IslandInstance` observa esse valor: enquanto for `true`, fica `pinned = true` e o deslize de página é ignorado (`scroll(_:at:)` devolve `false`). Ao sair, `pinned` volta ao que era.
- `IslandView`:
  - o botão de lápis no `overlay` do topo;
  - em `details`, quando se está a editar, as colunas reais são substituídas por um novo `LayoutEditor`.
- `LayoutEditor.swift` (num ficheiro próprio):
  - desenha o mosaico e trata o arrastar com `DragGesture` em coordenadas de um `coordinateSpace` comum às colunas;
  - a coluna de destino é aquela onde está o x do ponteiro, e a posição vem de `LayoutEditing.dropIndex`;
  - grava com `layout.inserting(...).encoded()` na mesma chave `@AppStorage`.

  Não usa `.draggable`/`.dropDestination`. Esses passam pelo pasteboard e por uma sessão de arrastar do AppKit, e num `NSPanel` que não ativa a app e alterna `ignoresMouseEvents` comportam-se mal. Um `DragGesture` fica todo dentro da view.
- Nada muda na mini ilha, nos alertas, nos stores nem nas Definições, para além de lerem o mesmo layout gravado.

## Erros e casos limite

- **A ilha fecha durante a edição** (ecrã cheio, troca de ecrã, atalho global): sai do modo de edição sem perder nada, porque cada largada já ficou gravada.
- **Vários ecrãs:** o modo de edição vale por ilha (`IslandState` de cada `IslandInstance`). O layout é partilhado, por isso as outras ilhas atualizam-se sozinhas pelo `@AppStorage`.
- **Largar fora das colunas** volta o tile ao sítio, sem gravar nada.
- **Uma coluna que fica vazia** continua a existir no layout, como hoje nas Definições.

## Testes

- **`IslandLayoutConfigTests`:**
  - `inserting` dentro da mesma coluna (para cima e para baixo);
  - `inserting` entre colunas;
  - índice fora do intervalo;
  - coluna inválida;
  - manter a largura extra;
  - `reordered` mantém o número de blocos de cada coluna.
- **`LayoutEditingTests`:**
  - `dropIndex` em cada fronteira: topo, meio de um tile, entre tiles e abaixo do último;
  - `tileState` em cada combinação.
- **À mão, com o snapshot:**
  - `DR_ISLAND_DEMO=1` e um novo `DR_ISLAND_EDIT=1` desenham o mosaico em 1, 2 e 3 colunas, em Camadas e em Bento, em Normal e em Compacto;
  - na app aberta: arrastar dentro de uma coluna e entre colunas, confirmar que as Definições › Layout mostram a mudança, e que a ilha não fecha com o rato fora.

## Documentação

- `docs/funcionalidades.md`:
  - na secção 9 (layout), acrescentar o modo «Editar» e as suas regras: o que fica nas Definições, o comportamento em Bento e os blocos vazios ou desligados no mosaico;
  - na descrição dos botões do topo, acrescentar o lápis.
- `CLAUDE.md`: acrescentar `DR_ISLAND_EDIT=1` à lista de variáveis de debug.

## Fora do âmbito

- Mudar o número de colunas ou a largura das colunas na ilha.
- Ligar ou desligar blocos na ilha.
- Arrastar na página «Gestão» ou na dock de atalhos.
- Desfazer com ⌘Z.

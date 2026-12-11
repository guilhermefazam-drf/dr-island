# Ilha arrastável em ecrãs sem notch — design


## Contexto e porquê

Em Macs (ou monitores) **sem notch**, a Dr Island é hoje uma pílula preta de 150 pt fixa no **centro da barra de menus** (`NotchGeometry.topCenteredFrame`). Aí pode atrapalhar, ou simplesmente não ser onde a pessoa a quer. Além disso, fechada, a pílula não mostra informação nenhuma: só a borda do uso do Claude e os pontos de aviso.

**Objetivo:** nesses ecrãs, a pessoa pode arrastar a ilha para onde preferir. Fora do centro, a ilha é mais útil e mais discreta: fechada, uma **barrinha com os números em linha**; aberta, uma **faixa horizontal baixa** com os cards lado a lado.

## Objetivos

- Arrastar a ilha fechada com o rato, diretamente. Ao largar, **encaixa na borda de cima ou de baixo** mais próxima, em qualquer posição horizontal.
- A posição **persiste por ecrã**: sobrevive a reiniciar a app e a ligar ou desligar monitores.
- **«Repor ao centro»**, no menu da barra e nas Definições, devolve a ilha ao comportamento de hoje. *(proposta minha)*
- **Barrinha fechada** com, por esta ordem: uso do Claude · PRs · Jira · música/foco.
- **Faixa aberta**: os cards ficam lado a lado e a faixa cresce para dentro do ecrã (para baixo se estiver em cima, para cima se estiver em baixo).
- Os avisos (mini ilha) e as animações (pulso, cometa, faíscas, confetti, nova sessão) saem da barrinha e crescem para dentro do ecrã.
- **Hover com atraso em todos os ecrãs sem notch** (também com a pílula no centro): a ilha só abre depois de ~0,4 s com o rato parado sobre ela, e a pílula do centro também se arrasta. É assim que se tira a ilha do centro pela primeira vez. Nos ecrãs com notch, nada muda.

## Não-objetivos

- Ecrãs **com notch**: a ilha continua presa ao notch, sem arrastar e sem barrinha. Num MacBook com notch ligado a um monitor externo, só o monitor externo permite arrastar.
- Deixar a ilha a flutuar no meio do ecrã.
- Mudar o aspeto da ilha no centro (posição por omissão): continua com a pílula e as colunas; só ganha o atraso no hover e a possibilidade de a arrastar, nos ecrãs sem notch.
- Passar a ilha de um ecrã para outro arrastando-a.
- Redimensionar a ilha à mão.

## Anti-objetivos (o que seria um falhanço mesmo a funcionar)

- Regressões na ilha com notch: animações cortadas, a vista recriada a cada definição (ver o bug do `isClose` no `funcionalidades.md`), o hover a abrir ou fechar fora de tempo.
- Abrir a ilha sem querer quando a pessoa só a queria arrastar, ou arrastá-la sem querer quando só queria abri-la.
- A ilha aberta ou a mini ilha cortadas pela borda do ecrã, ou a tapar a barra de menus de forma a impedir clicar nos menus quando está em baixo.
- Perder a posição ao trocar de monitor, ou a ilha ficar fora do ecrã depois de mudar a resolução.

## Restrições

- macOS 14+, SwiftPM, construído com `scripts/bundle.sh`. A lógica testável vai para **`DrIslandCore`** (Swift Testing).
- O painel (`IslandPanel`) tem sempre o tamanho máximo, com `lockedFrame`. Deixa passar os cliques (`ignoresMouseEvents`), exceto com a ilha aberta.
- O hover vem do monitor global de rato: `IslandInstance.mouseMoved`, com `hotRect` e `expandedRect`, ambos calculados hoje a partir do "centro do topo".
- Tudo o que hoje é desenhado mede a partir da borda de cima: `IslandShape` (com `outlineOnly`), `miniIsland`/`miniHeight`, `ConfettiBurst`, `ApprovalCelebration`, os sparkles, os pontos e o anel.
- As definições não secretas são chaves em `SettingsKey`, com valores por omissão em `Settings.registerDefaults()`. A posição é por máquina, por isso fica fora da sincronização por gist (`SyncedSettings.excluded`), como os ecrãs.
- Respeitar «Reduzir movimento» (o encaixe faz-se sem mola), e os modos de teste `DR_ISLAND_*` (snapshot e demo) têm de cobrir o modo barra.
- Texto para o utilizador em português europeu; `docs/funcionalidades.md` e o README atualizados.

## Abordagens consideradas

| | Abordagem | Ganha | Perde |
|---|---|---|---|
| **A (escolhida)** | **Uma só ilha que sabe a sua posição.** Um `IslandPlacement` no Core substitui o centro do topo fixo. A `IslandView` ganha o modo barra: a barrinha em vez da pílula, uma faixa em vez das colunas, com os mesmos `…Block`. A forma, a mini ilha e as animações aprendem a crescer para cima. | Avisos, celebrações e cards novos funcionam logo nos dois modos; um só sítio para manter. | Mais trabalho na `IslandView` (1400 linhas); o caso "em baixo" toca em tudo o que mede a partir do topo. |
| B | Janela "barra" separada, só para quando não está no centro. | A ilha atual fica intocada. | Mini ilha e animações refeitas; cada aviso ou animação futura feita duas vezes. |
| C | A em duas fases (primeiro só o topo, depois em baixo). | Entrega mais cedo. | Encaixar em baixo, que foi escolhido, fica para depois. |

**Escolha do utilizador: A**, porque quer que tudo funcione igual nos dois modos sem duplicar trabalho.

## O que foi decidido (pelo utilizador)

1. A barrinha e a faixa horizontal aparecem as duas ("as duas coisas").
2. Ao largar, a ilha encaixa na borda de cima ou de baixo; a ilha aberta cresce sempre para dentro do ecrã. O arrasto não passa de um ecrã para outro.
3. Na barrinha: uso do Claude, PRs, Jira, música/foco.
4. Arrasta-se diretamente, e o hover passa a abrir com atraso.
5. Abordagem A.
6. Em ecrãs sem notch, o atraso no hover e o arrasto valem também com a pílula no centro.
7. Em ecrã completo, a barrinha esconde-se só quando está em baixo.

## Adenda (10/12): laterais

Pedido do utilizador durante a implementação: a ilha também encaixa na **lateral esquerda ou direita**.
- **Snap**: ao largar, vai para a borda mais próxima das quatro (cima, baixo, esquerda, direita), pela distância do ponto onde se larga a cada borda.
- **Fechada na lateral** *(decisão do utilizador)*: uma **barrinha vertical** colada à borda (44 × 220 pt), com os mesmos números empilhados (ícone + valor). Fica dentro da área visível, entre a barra de menus e o Dock, à altura onde foi largada.
- **Aberta na lateral** *(decisão do utilizador)*: um **painel vertical** ao lado da barrinha, para dentro do ecrã, com os cards numa só coluna (as colunas do «Editar» lidas por ordem) e scroll vertical. A altura vai até à da área visível, e o painel desloca-se na vertical para caber. Aparece a crescer a partir da barrinha (na horizontal), em vez de descer do topo.
- **Avisos na lateral**: a mini ilha aparece ao lado da barrinha, para dentro, centrada na sua altura; as celebrações seguem-na.
- **Borda de uso do Claude na lateral**: enche à volta da barrinha vertical.
- Ecrã completo: na lateral, a barrinha esconde-se como em baixo (taparia o conteúdo da app). *(decisão minha)*

## Desenho

### Posição (Core, testável)

- `IslandPlacement { edge: .top | .bottom; x: CGFloat }`, com `x` como **fração 0…1** da largura útil do ecrã (o centro da ilha), para sobreviver a mudanças de resolução. Sem posição guardada, ou com «Repor ao centro», a ilha está no **centro**: modo de hoje, com a pílula.
- Guardada por ecrã (`NSScreen.stableID`, já usado em `disabledScreens`), num JSON numa chave nova `islandPlacements` em `SettingsKey`, excluída da sincronização.
- Funções puras:
  - `frame(for:screen:visibleFrame:size:)`: a moldura do painel. Em cima, encosta ao topo do ecrã, como hoje (a barra de menus fica por baixo da ilha). Em baixo, encosta ao fundo da área visível (`visibleFrame`), acima do Dock.
  - `snap(dropPoint:screen:)`: ao largar, escolhe a borda mais próxima (cima ou baixo) e fixa o `x` limitado (*clamp*) de forma a que a ilha **aberta** caiba no ecrã. Se a faixa não couber com o centro da ilha no `x`, desloca-se para dentro (ver "Faixa aberta").
  - `isCentered`: tolerância para considerar que voltou ao centro (por exemplo, ±2 % da largura). Nesse caso, volta ao modo de hoje.
- Testes: snap para cima ou para baixo, clamp nos cantos, conversão fração ↔ pontos, ecrã que mudou de tamanho, ecrã desconhecido.

### Painel e hover (`IslandInstance`, `IslandPanel`)

- `update(screen:metrics:)` usa `IslandPlacement.frame` em vez de `topCenteredFrame`. O `hotRect` e o `expandedRect` passam a derivar da mesma âncora (borda e x) e da direção de crescimento.
- A comparação de molduras mantém a tolerância (`CGRect.isClose`), para não recriar a vista.
- **Arrastar:** com a ilha fechada e o rato sobre a barrinha, o painel aceita eventos só nessa zona (o mesmo truque do `ignoresMouseEvents` que já existe para a ilha aberta). Ao carregar e mover mais de ~4 pt, entra em modo arrasto: o painel acompanha o rato (atualizando o `lockedFrame`), o hover fica suspenso e a mini ilha esconde-se. Ao largar, `snap`, a ilha encaixa com uma pequena animação (com «Reduzir movimento», sem mola) e a posição é guardada. Um clique sem movimento abre a ilha.
- **Hover com atraso:** em ecrãs sem notch (no centro ou fora dele), a ilha só abre depois de ~0,4 s com o rato parado sobre ela. Nos ecrãs com notch, mantém o comportamento de hoje (abre logo). *(decisão do utilizador)*
- **O arrasto fica no ecrã onde começou:** a ilha não passa para outro ecrã. Ao largar, encaixa na borda mais próxima do próprio ecrã, mesmo com o rato noutro monitor. *(decisão do utilizador)*
- **Ecrã completo:** com uma app em ecrã completo, a barrinha em **baixo** esconde-se toda (e volta ao sair). Em **cima**, faz como hoje: esconde a borda e os pontos, e os avisos continuam. *(decisão do utilizador)*

### Barrinha fechada (modo barra)

- Substitui a pílula. A altura é a da barra de menus (a do `NotchMetrics` atual) e a largura ajusta-se ao conteúdo, com um mínimo de 150 pt.
  ```
  ╭────────────────────────────────────────────────────╮
  │ ◔ 42%  ·  ⑂ 3 ●  ·  ◫ 5 · ✓2  ·  ♪ Artista – Faixa │
  ╰────────────────────────────────────────────────────╯
  ```
- Ordem: Claude (% da sessão de 5h) · PRs (teus + a rever, com a cor do pior estado: `PullRequest.attention`) · Jira (tasks · aprovações) · música (faixa, com marquee curto) **ou** foco (tempo restante) quando estiverem ativos.
- Partes sem dados ou desligadas nas Definições escondem-se. *(proposta minha)*
- A borda que enche com o uso do Claude, os pontos de novidade e o pulso de aviso desenham-se à volta da barrinha.
- Em baixo, a barrinha tem os cantos todos arredondados (é uma "ilha" a flutuar). Em cima, encosta ao topo como a pílula atual. *(proposta minha)*

### Faixa aberta (modo barra)

- Os cards ativos (`IslandLayoutConfig`, pela ordem do «Editar») ficam **numa só linha**, cada um com a largura de uma coluna Normal ou Compacta (`IslandColumnWidth`, densidade), e a faixa tem altura limitada a **~40 % da altura do ecrã**, com scroll vertical dentro de cada card. *(proposta minha)*
- Se a faixa for mais larga do que o ecrã, rola na horizontal (com o fade de coluna que já existe, `ColumnFade`). *(proposta minha)*
- A faixa cresce a partir da barrinha, para dentro do ecrã, e desloca-se na horizontal para caber (não fica obrigatoriamente centrada na barrinha).
- O dock de atalhos continua centrado no lado oposto à barrinha (por baixo se estiver em cima, por cima se estiver em baixo).
- A página «Gestão» (swipe) mantém-se, com a mesma altura máxima.
- Bento, no modo barra: a faixa de números grandes fica à esquerda e as listas à direita, na mesma linha. *(decisão minha)*

### Crescer para cima (em baixo)

- `IslandShape` ganha uma âncora (`top`/`bottom`): em baixo, a forma é espelhada na vertical (cantos arredondados em cima, `outlineOnly` sem o lado de baixo… ou totalmente fechada, por ser uma ilha a flutuar).
- Mini ilha, `ConfettiBurst`, `ApprovalCelebration` (cometa, faíscas, avatares), sparkles e pontos: em baixo, sobem a partir da barrinha. O confetti "rebenta" para cima e cai. A gravidade das faíscas mantém-se para baixo.
- Abordagem sugerida: um valor `\.islandAnchor` no ambiente, e cada efeito trata o seu `offset`/alinhamento. Não usar `scaleEffect(y: -1)` no conteúdo (inverteria o texto).

### Definições, menu e documentação

- Definições → Aparência (secção "Notch e ecrãs"): na lista de ecrãs que já existe, cada ecrã sem notch mostra a sua posição («Centro», «Em cima, à direita», «Em baixo, à esquerda»…) com um botão «Repor ao centro» para esse ecrã, e uma linha a explicar que a ilha se arrasta. Não há escolha «Personalizada»: personaliza-se arrastando. *(decisão minha)*
- No menu da barra, «Repor ilha ao centro» repõe **todos** os ecrãs; só aparece quando algum não está no centro. *(decisão minha)*
- **«Editar» no modo barra:** abre o mesmo editor de colunas de hoje. A faixa lê os cards das colunas da esquerda para a direita e, dentro de cada coluna, de cima para baixo, sem um modelo de ordem novo. No Bento, os números grandes continuam a depender das colunas como hoje. *(decisão minha)*
- Variáveis de depuração: `DR_ISLAND_PLACEMENT=top:0.8` ou `bottom:0.2` força a posição nessa execução (snapshot e demo), sem gravar.
- `scripts/screenshots.sh`: duas imagens novas (barrinha em cima à direita; faixa aberta a partir de baixo). README e `docs/funcionalidades.md` atualizados.

## Para o construtor

- Detalhe do gesto de arrasto (`mouseDown` no painel com `nextEvent` ou `NSEvent` local; limiar exato) e a animação de encaixe.
- Ícones e tipografia da barrinha, desde que leiam bem a 24 pt de altura nos 4 temas (sobre preto, como hoje).
- Como reorganizar os efeitos para a âncora (ambiente vs. parâmetro), desde que nenhum efeito do modo centro mude visualmente.
- Quebrar a `IslandView` em ficheiros novos (`IslandBar…`, `IslandStrip…`) conforme a regra "um tipo por ficheiro".

## Verificação

- `swift test` (com `DEVELOPER_DIR` do Xcode): testes novos de `IslandPlacement` (snap, clamp, persistência, centro).
- `scripts/bundle.sh release`, depois snapshots com `DR_ISLAND_DEMO=1`, `DR_ISLAND_PLACEMENT=top:0.85` e `bottom:0.15`: fechada (`DR_ISLAND_COLLAPSED=1`), aberta, e com avisos (`DR_ISLAND_PEEK=reviewApproved`, `approved`, `claudeSession`), com `DR_ISLAND_SNAPSHOT_DELAY=12` para evitar o splash. Repetir nos 4 temas e nas 2 densidades.
- Regressão do notch: os mesmos snapshots sem `DR_ISLAND_PLACEMENT` têm de ficar iguais aos atuais em `docs/imagens/`.
- Manual num monitor sem notch: tirar a pílula do centro arrastando, arrastar até outro monitor (fica no ecrã de origem), app em ecrã completo com a barrinha em baixo (esconde) e em cima (não esconde), arrastar, largar em cima e em baixo, reiniciar a app (a posição mantém-se), desligar e voltar a ligar o monitor, «Repor ao centro», hover com atraso vs. clique, avisos em baixo.

## Adenda (2026-12-11): também nos ecrãs com notch

A pedido do utilizador, a ilha passa a poder sair do notch. No notch o hover continua a abrir logo, por isso só se arrasta com **⌘** carregado (com ⌘ o hover não abre); fora do notch arrasta-se e abre como num ecrã sem notch, medida como num ecrã sem notch. Largar em cima com a barrinha a tocar no recorte da câmara devolve-a ao notch. Nas Definições aparecem todos os ecrãs, com «Repor no notch» nos que o têm. *(decisão do utilizador: ⌘)*

# Ilha arrastável em ecrãs sem notch — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Em ecrãs sem notch, a ilha pode ser arrastada e encaixa na borda de cima ou de baixo, com a posição guardada por ecrã. Fora do centro, mostra uma barrinha com os números quando está fechada e uma faixa horizontal quando está aberta.

**Architecture:** O `IslandPlacement` (Core, puro e testado) decide a moldura do painel, o snap e o deslocamento da faixa. Com uma posição guardada, a "pílula" passa a ter a largura da barrinha (`IslandPlacement.barWidth`, como a mini ilha), por isso a borda, os pontos, a mini ilha e as celebrações seguem-na sem mudanças. O painel fica com a largura do ecrã, e a `IslandView` desloca a ilha na horizontal. Em baixo, a vista inteira é espelhada na vertical e cada peça com texto volta a ficar direita (`islandUpright`).

**Tech Stack:** Swift 6, SwiftUI + AppKit (`NSPanel`), Swift Testing, SwiftPM (`scripts/bundle.sh`).

**Spec:** `docs/superpowers/specs/2026-12-10-ilha-arrastavel-design.md`

## Global Constraints

- macOS 14+. Construir sempre com `scripts/bundle.sh release`; testes com `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test`.
- A lógica testável vai para `DrIslandCore`, com `@Suite`/`@Test`/`#expect`. Um tipo por ficheiro.
- Texto para o utilizador em português europeu. Código e comentários em inglês.
- Ecrãs **com notch**: nenhum comportamento muda. A posição só é consultada quando `NotchMetrics.hasNotch == false`.
- A chave nova `islandPlacements` fica fora da sincronização (`SyncedSettings.excluded`).
- «Reduzir movimento»: o encaixe faz-se sem animação e os efeitos seguem as regras atuais.
- Commits sem a linha `Co-Authored-By` (preferência do utilizador). `docs/funcionalidades.md` tem de ficar em dia.
- Valores do spec: atraso do hover **0,4 s**; limiar de arrasto **4 pt**; faixa com altura máxima de **40 %** do ecrã; centro com tolerância de **±2 %**; margem da faixa à borda do ecrã **12 pt** *(decisão do plano)*.

## Review Focus

1. **Largar com o rato noutro monitor** → a ilha encaixa no próprio ecrã, limitada às bordas (Task 1: `snapOutsideScreenClampsToOwnScreen`).
2. **Posição guardada num ecrã que ficou mais estreito do que a barrinha, ou mais pequeno** → a barrinha fica toda visível (Task 1: `barCentreClampsWhenScreenShrinks`).
3. **Posição guardada para um ecrã que agora tem notch** (o mesmo `stableID`, por exemplo o portátil em modo fechado e depois aberto) → é ignorada (Task 1: `notchScreenIgnoresStoredPlacement`).
4. **Tremor do rato abaixo de 4 pt** → conta como clique e abre a ilha, não arrasta (Task 1: `smallMovesAreClicks`).
5. **Rato a entrar na barrinha com o botão já carregado** (início de um arrasto) → o hover com atraso não abre a ilha (Task 4, verificação manual e `ErrorLog` "abre motivo=hover" ausente).

---

### Task 1: `IslandPlacement` no Core (geometria, snap, persistência)

**Files:**
- Create: `Sources/DrIslandCore/IslandPlacement.swift`
- Create: `Sources/DrIslandCore/IslandPlacements.swift`
- Test: `Tests/DrIslandCoreTests/IslandPlacementTests.swift`

**Interfaces:**
- Produces:
  ```swift
  public struct IslandPlacement: Codable, Equatable, Sendable {
      public enum Edge: String, Codable, Sendable { case top, bottom }
      public var edge: Edge
      public var x: Double                       // centre of the bar, 0…1 across the screen width
      public init(edge: Edge, x: Double)
      public static let barWidth: CGFloat = 320 // = IslandLayout.peekWidth
      public static let dragThreshold: CGFloat = 4
      public static let stripMargin: CGFloat = 12
      public var isCentred: Bool                 // top and |x − 0.5| ≤ 0.02
      public var label: String                   // «Em cima, à esquerda» / «… ao centro» / «… à direita»; «Em baixo, …» (terços)
      public static func snap(dropCentre: CGPoint, screen: CGRect) -> IslandPlacement?   // nil = back to centre
      public func barCentreX(in screen: CGRect) -> CGFloat                               // clamped so the bar fits
      public func panelFrame(screen: CGRect, visible: CGRect, height: CGFloat) -> CGRect // full screen width; top flush with screen.maxY, bottom on visible.minY
      public func barRect(screen: CGRect, visible: CGRect, barHeight: CGFloat) -> CGRect
      public static func stripCentreX(stripWidth: CGFloat, barCentreX: CGFloat, screen: CGRect) -> CGFloat
      public static func effective(stored: IslandPlacement?, hasNotch: Bool, override: IslandPlacement?) -> IslandPlacement?
      public static func isDrag(from: CGPoint, to: CGPoint) -> Bool
      public static func parse(_ text: String) -> IslandPlacement?  // "top:0.85" / "bottom:0.2"
  }
  public enum IslandPlacements {
      public static func decode(_ json: String?) -> [String: IslandPlacement]   // garbage → [:]
      public static func encode(_ map: [String: IslandPlacement]) -> String
      public static func setting(_ placement: IslandPlacement?, for screenID: String, in map: [String: IslandPlacement]) -> [String: IslandPlacement] // nil or centred removes
  }
  ```

- [ ] **Step 1: Write the failing tests** (ecrã de referência `CGRect(x: 0, y: 0, width: 1440, height: 900)`, `visible` com `minY = 70` para o Dock)

```swift
@Suite struct IslandPlacementTests {
    let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
    let visible = CGRect(x: 0, y: 70, width: 1440, height: 805)

    @Test func dropInUpperHalfSnapsToTop() {
        #expect(IslandPlacement.snap(dropCentre: CGPoint(x: 1200, y: 700), screen: screen) == IslandPlacement(edge: .top, x: 1200.0 / 1440))
    }
    @Test func dropInLowerHalfSnapsToBottom() {
        #expect(IslandPlacement.snap(dropCentre: CGPoint(x: 300, y: 100), screen: screen)?.edge == .bottom)
    }
    @Test func dropNearTopCentreIsCentre() {
        #expect(IslandPlacement.snap(dropCentre: CGPoint(x: 730, y: 880), screen: screen) == nil)
    }
    @Test func bottomCentreIsNotCentre() {
        #expect(IslandPlacement.snap(dropCentre: CGPoint(x: 720, y: 20), screen: screen)?.isCentred == false)
    }
    @Test func snapOutsideScreenClampsToOwnScreen() {
        let p = IslandPlacement.snap(dropCentre: CGPoint(x: 2000, y: 1200), screen: screen)
        #expect(p == IslandPlacement(edge: .top, x: (1440 - 160) / 1440.0))
    }
    @Test func barCentreFollowsFractionAcrossResolutions() {
        let p = IslandPlacement(edge: .top, x: 0.75)
        #expect(p.barCentreX(in: screen) == 1080)
        #expect(p.barCentreX(in: CGRect(x: 1440, y: 0, width: 1920, height: 1080)) == 1440 + 1440)
    }
    @Test func barCentreClampsWhenScreenShrinks() {
        #expect(IslandPlacement(edge: .top, x: 0.99).barCentreX(in: CGRect(x: 0, y: 0, width: 800, height: 600)) == 800 - 160)
        #expect(IslandPlacement(edge: .top, x: 0.3).barCentreX(in: CGRect(x: 0, y: 0, width: 300, height: 600)) == 150)
    }
    @Test func panelFrameIsFullWidthAtTheChosenEdge() {
        #expect(IslandPlacement(edge: .top, x: 0.8).panelFrame(screen: screen, visible: visible, height: 500) == CGRect(x: 0, y: 400, width: 1440, height: 500))
        #expect(IslandPlacement(edge: .bottom, x: 0.8).panelFrame(screen: screen, visible: visible, height: 500) == CGRect(x: 0, y: 70, width: 1440, height: 500))
    }
    @Test func barRectSitsOnItsEdge() {
        #expect(IslandPlacement(edge: .bottom, x: 0.5).barRect(screen: screen, visible: visible, barHeight: 24) == CGRect(x: 560, y: 70, width: 320, height: 24))
    }
    @Test func stripShiftsInsideTheScreen() {
        #expect(IslandPlacement.stripCentreX(stripWidth: 1200, barCentreX: 1300, screen: screen) == 1440 - 12 - 600)
        #expect(IslandPlacement.stripCentreX(stripWidth: 400, barCentreX: 1000, screen: screen) == 1000)
        #expect(IslandPlacement.stripCentreX(stripWidth: 3000, barCentreX: 100, screen: screen) == 720)
    }
    @Test func notchScreenIgnoresStoredPlacement() {
        let p = IslandPlacement(edge: .bottom, x: 0.2)
        #expect(IslandPlacement.effective(stored: p, hasNotch: true, override: nil) == nil)
        #expect(IslandPlacement.effective(stored: p, hasNotch: false, override: nil) == p)
        #expect(IslandPlacement.effective(stored: nil, hasNotch: true, override: p) == p)   // snapshots force it everywhere
    }
    @Test func smallMovesAreClicks() {
        #expect(!IslandPlacement.isDrag(from: .zero, to: CGPoint(x: 3, y: 2)))
        #expect(IslandPlacement.isDrag(from: .zero, to: CGPoint(x: 4, y: 0)))
    }
    @Test func labelsByThirds() {
        #expect(IslandPlacement(edge: .top, x: 0.1).label == "Em cima, à esquerda")
        #expect(IslandPlacement(edge: .bottom, x: 0.5).label == "Em baixo, ao centro")
        #expect(IslandPlacement(edge: .top, x: 0.9).label == "Em cima, à direita")
    }
    @Test func parsesTheDebugOverride() {
        #expect(IslandPlacement.parse("bottom:0.2") == IslandPlacement(edge: .bottom, x: 0.2))
        #expect(IslandPlacement.parse("lado:2") == nil)
    }
    @Test func placementsRoundTripAndCentreRemoves() {
        let map = IslandPlacements.setting(IslandPlacement(edge: .top, x: 0.9), for: "A", in: [:])
        #expect(IslandPlacements.decode(IslandPlacements.encode(map)) == map)
        #expect(IslandPlacements.setting(IslandPlacement(edge: .top, x: 0.5), for: "A", in: map).isEmpty)
        #expect(IslandPlacements.setting(nil, for: "A", in: map).isEmpty)
        #expect(IslandPlacements.decode("{oops").isEmpty)
    }
}
```

- [ ] **Step 2: Run** `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --filter IslandPlacementTests` → falha a compilar (`IslandPlacement` não existe).
- [ ] **Step 3: Implement** os dois ficheiros com as assinaturas acima. `snap`: a borda é `.top` se `dropCentre.y >= screen.midY` (coordenadas AppKit, com y para cima), e o x é limitado a `[barWidth/2, width − barWidth/2]` dentro do ecrã. Devolve `nil` se o resultado for `isCentred`. `barCentreX`: `minX + x·width`, limitado da mesma forma; num ecrã mais estreito do que a barrinha, `screen.midX`. `stripCentreX`: limita o centro a `[minX + margin + w/2, maxX − margin − w/2]`; se a faixa for mais larga do que o ecrã menos as margens, devolve `screen.midX`.
- [ ] **Step 4: Run** o mesmo comando → PASS.
- [ ] **Step 5: Commit** `git commit -m "IslandPlacement: posição, snap e persistência da ilha arrastável"`

---

### Task 2: Definições e posição aplicada ao painel (só a borda de cima)

**Files:**
- Modify: `Sources/DrIsland/SettingsKey.swift`, `Sources/DrIsland/Settings.swift` (default `"{}"`, acessores), `Sources/DrIsland/SyncedSettings.swift` (excluded), `Sources/DrIsland/IslandOverrides.swift`
- Modify: `Sources/DrIsland/IslandController.swift` (`currentMetrics`, `sync`), `Sources/DrIsland/IslandInstance.swift` (`update`, `panelSize`, `hotRect`, `expandedRect`), `Sources/DrIsland/IslandLayout.swift` (`panelSize`)
- Modify: `Sources/DrIsland/IslandView.swift` (novos parâmetros e deslocamento horizontal)

**Interfaces:**
- Consumes: `IslandPlacement`, `IslandPlacements` (Task 1).
- Produces:
  - `SettingsKey.islandPlacements = "islandPlacements"`.
  - `Settings.placement(forScreen id: String) -> IslandPlacement?`, `Settings.setPlacement(_ p: IslandPlacement?, forScreen id: String)`, `Settings.resetAllPlacements()`, `Settings.hasCustomPlacement: Bool`.
  - `IslandOverrides.placement: IslandPlacement?` (de `DR_ISLAND_PLACEMENT`). Com o override ativo, `currentMetrics` trata todos os ecrãs como sem notch (`NotchGeometry.metrics(…, safeAreaTop: 0, …)`), para as capturas funcionarem num MacBook com notch.
  - `IslandInstance.update(screen: NSScreen, metrics: NotchMetrics, placement: IslandPlacement?)`. `nil` = modo de hoje. Com uma posição, `metrics.width = IslandPlacement.barWidth` (aplicado em `IslandController.currentMetrics`).
  - `IslandLayout.panelSize(_ metrics: NotchMetrics, screenWidth: CGFloat?) -> CGSize`: com `screenWidth`, a largura é a do ecrã.
  - `IslandView` ganha `placement: IslandPlacement?` e `barOffset: CGFloat` (o centro da barrinha menos o centro do painel). Todas as camadas que hoje assumem o centro (island, ring, miniIsland, ConfettiBurst, alertRing, attentionDot, newsDot, newSessionSparkles, syncIndicator) ficam num grupo com `.offset(x: barOffset)`. A ilha aberta junta-lhe `(stripCentre − barCentre) × min(max(widthProgress, 0), 1)` (Task 5).

- [ ] **Step 1: Implement** as definições e o override. A chave fica em `SyncedSettings.excluded`.
- [ ] **Step 2: Implement** o `update`: a moldura vem de `placement?.panelFrame(screen:visible:height:)`, ou do `topCenteredFrame` de hoje quando não há posição. O `hotRect` e o `expandedRect` derivam de `barRect` (centro da barrinha) e do centro da faixa, quando há posição. A comparação continua com `isClose`.
- [ ] **Step 3: Build** `scripts/bundle.sh release` → «Built DrIsland.app», sem avisos novos.
- [ ] **Step 4: Verify** — `DR_ISLAND_DEMO=1 DR_ISLAND_COLLAPSED=1 DR_ISLAND_PLACEMENT=top:0.85 DR_ISLAND_SNAPSHOT_DELAY=12 DR_ISLAND_SNAPSHOT=<scratch>/top.png ./DrIsland.app/Contents/MacOS/DrIsland`: a pílula preta de 320 pt aparece encostada ao topo, a ~85 % da largura. Sem `DR_ISLAND_PLACEMENT`, a imagem fica igual a `docs/imagens/` (comparar `aviso-ciFailed` gerado com `DR_ISLAND_PEEK=ciFailed`).
- [ ] **Step 5: Commit** `git commit -m "Posição guardada por ecrã aplicada ao painel da ilha"`

---

### Task 3: Barrinha fechada com os números

**Files:**
- Create: `Sources/DrIslandCore/IslandBarSummary.swift`, `Sources/DrIsland/IslandBar.swift`
- Test: `Tests/DrIslandCoreTests/IslandBarSummaryTests.swift`
- Modify: `Sources/DrIsland/IslandView.swift` (mostra `IslandBar` dentro da forma fechada quando `placement != nil`, `!state.expanded` e sem mini ilha)

**Interfaces:**
- Produces:
  ```swift
  public enum IslandBarPart: Equatable, Sendable {
      case claude(percent: Int)
      case pullRequests(count: Int, attention: PullRequest.Attention)
      case jira(tasks: Int, approvals: Int)
      case focus(remaining: TimeInterval)
      case music(title: String)
  }
  public enum IslandBarSummary {
      public static func parts(claudeFraction: Double?, prCount: Int, prAttention: PullRequest.Attention,
                               jira: (tasks: Int, approvals: Int)?, focusRemaining: TimeInterval?, nowPlaying: String?) -> [IslandBarPart]
  }
  ```
  `IslandBar(parts: [IslandBarPart], palette: IslandPalette)`: um `HStack` com os separadores «·», sobre preto, com a altura `metrics.height`. A cor do Claude segue `statusColor` (os mesmos limiares `amber`/`red`), e a dos PRs `attention` (crítico vermelho, aviso âmbar). A música usa o `MarqueeText` que já existe.

- [ ] **Step 1: Write the failing tests**

```swift
@Suite struct IslandBarSummaryTests {
    @Test func orderIsClaudePRsJiraThenFocusOrMusic() {
        let parts = IslandBarSummary.parts(claudeFraction: 0.42, prCount: 3, prAttention: .critical, jira: (5, 2), focusRemaining: nil, nowPlaying: "A – B")
        #expect(parts == [.claude(percent: 42), .pullRequests(count: 3, attention: .critical), .jira(tasks: 5, approvals: 2), .music(title: "A – B")])
    }
    @Test func emptyPartsAreLeftOut() {
        #expect(IslandBarSummary.parts(claudeFraction: nil, prCount: 0, prAttention: .none, jira: nil, focusRemaining: nil, nowPlaying: nil).isEmpty)
        #expect(IslandBarSummary.parts(claudeFraction: nil, prCount: 0, prAttention: .none, jira: (0, 0), focusRemaining: nil, nowPlaying: nil).isEmpty)
    }
    @Test func runningFocusWinsOverMusic() {
        #expect(IslandBarSummary.parts(claudeFraction: nil, prCount: 0, prAttention: .none, jira: nil, focusRemaining: 600, nowPlaying: "X") == [.focus(remaining: 600)])
    }
    @Test func percentIsRoundedAndClamped() {
        #expect(IslandBarSummary.parts(claudeFraction: 1.3, prCount: 0, prAttention: .none, jira: nil, focusRemaining: nil, nowPlaying: nil) == [.claude(percent: 100)])
    }
}
```

- [ ] **Step 2: Run** `swift test --filter IslandBarSummaryTests` → falha a compilar.
- [ ] **Step 3: Implement** `IslandBarSummary.parts` e a vista `IslandBar`. Na `IslandView`: `jira` é `nil` quando o Jira não está configurado; `focusRemaining` só com `focusStore.timer.isRunning`. Com a barrinha, o anel de hoje (`ring`) continua à volta dela.
- [ ] **Step 4: Run** os testes → PASS. Build e captura com `DR_ISLAND_PLACEMENT=top:0.85 DR_ISLAND_COLLAPSED=1`: a barrinha mostra «◔ xx% · ⑂ n · ◫ n · ✓n · ♪ …» com os dados de demonstração, legível nos 4 temas (`DR_ISLAND_THEME`).
- [ ] **Step 5: Commit** `git commit -m "Barrinha com os números quando a ilha está fora do centro"`

---

### Task 4: Arrastar, clicar e hover com atraso

**Files:**
- Modify: `Sources/DrIsland/IslandPanel.swift`, `Sources/DrIsland/IslandInstance.swift`

**Interfaces:**
- Consumes: `IslandPlacement.snap`, `isDrag`, `barRect`; `Settings.setPlacement` (Tasks 1–2).
- Produces:
  ```swift
  enum IslandDragEvent { case moved(CGVector), ended(dropCentre: CGPoint), click }
  // IslandPanel
  var dragZone: (() -> CGRect?)?        // screen coords of the bar/pill; nil = no drag
  var onDrag: ((IslandDragEvent) -> Void)?
  override func sendEvent(_ event: NSEvent)   // leftMouseDown inside dragZone → tracking loop (nextEvent matching .leftMouseDragged/.leftMouseUp)
  ```
  Em `IslandInstance`: `screenID: String` (guardado em `update`), `hoverWork: DispatchWorkItem?`, `dragging: Bool`.

- [ ] **Step 1: Implement** o loop de arrasto no painel. Abaixo de `isDrag`, mandar `.click`. Acima, `.moved` com o delta total (o `IslandInstance` move o `lockedFrame`) e, ao largar, `.ended` com o centro da barrinha em coordenadas de ecrã.
- [ ] **Step 2: Implement** em `IslandInstance`:
  - Só em ecrãs sem notch (`!metrics.hasNotch`, no centro ou fora dele). Com a ilha fechada e o rato sobre a `dragZone`, `ignoresMouseEvents = false`; fora dela, `true`.
  - `.ended`: `IslandPlacement.snap(dropCentre:screen: screenFrame)` → `Settings.setPlacement(_, forScreen: screenID)`. O `sync` do controller recoloca o painel. Animação de encaixe com `NSAnimationContext` de 0,18 s, desligada com «Reduzir movimento».
  - `.click`: `setExpanded(true, reason: "clique")`.
  - Durante o arrasto: suspender o hover e limpar `state.peek`.
- [ ] **Step 3: Implement** o hover com atraso em ecrãs sem notch. Ao entrar no `hotRect`, agenda `hoverWork` para 0,4 s. Abre só se o rato ainda estiver no `hotRect`, `NSEvent.pressedMouseButtons == 0` e `!dragging`. Sair cancela. Com notch, o caminho de hoje fica tal e qual.
- [ ] **Step 4: Verify (manual, monitor sem notch, ou `DR_ISLAND_PLACEMENT` não definido num Mac sem notch)**:
  1. Arrastar a pílula do centro para cima à direita: fica lá.
  2. Reiniciar: continua lá.
  3. Largar com o rato noutro monitor: fica no próprio ecrã.
  4. Clique simples: abre.
  5. Passar o rato e parar 0,4 s: abre. Passar de raspão: não abre.
  6. Em `registo de erros`, só aparecem «abre motivo=hover» depois de parar.
- [ ] **Step 5: Commit** `git commit -m "Arrastar a ilha, clicar para abrir e hover com atraso sem notch"`

---

### Task 5: Faixa horizontal aberta

**Files:**
- Modify: `Sources/DrIsland/IslandView.swift` (`overviewContent`, `layoutWidth`, `maxColumnHeight`, `columnsHeight`, offset da ilha); Create: `Sources/DrIsland/IslandStrip.swift` se o bloco da faixa passar das ~60 linhas

**Interfaces:**
- Consumes: `IslandPlacement.stripCentreX` (Task 1); `barOffset` (Task 2).
- Produces (na `IslandView`, todas só com `placement != nil`):
  - `stripBlocks: [IslandBlock]`: as colunas lidas da esquerda para a direita e, em cada coluna, de cima para baixo (`visibleColumns.flatMap { $0 }`).
  - `stripColumnWidth = IslandLayoutConfig.width(columns: 1, density:style:) − 2 × sidePadding`.
  - `stripWidth = min(2 × sidePadding + n × stripColumnWidth + (n − 1) × columnGap, screenWidth − 2 × IslandPlacement.stripMargin)`.
  - `maxColumnHeight = screenHeight × 0.4`.
  - Com o «Editar» ligado: o mesmo `LayoutEditor` e a mesma largura de colunas de hoje.

- [ ] **Step 1: Implement** a linha única. Um `HStack` de cards, cada um com o `ScrollView` vertical, o `columnFade` e a altura de hoje (`min(natural, maxColumnHeight)`). Se `n × largura` passar o `stripWidth`, fica dentro de um `ScrollView(.horizontal)`. No Bento, a primeira "coluna" são os `KPITile` empilhados (`BentoLayout.kpiRows(count:columns: 1)`); a faixa de eventos e o dock ficam como hoje.
- [ ] **Step 2: Implement** o deslocamento. A ilha aberta centra-se em `stripCentreX(stripWidth:barCentreX:screen:)`, interpolada a partir da barrinha com `widthProgress`. Pôr o `state.visibleWidth = stripWidth`, para o `expandedRect` da Task 2 acertar.
- [ ] **Step 3: Verify** — capturas sem `DR_ISLAND_COLLAPSED` com `DR_ISLAND_PLACEMENT=top:0.85`, nos estilos `camadas`/`bento` e nas densidades `regular`/`compact`. Os cards aparecem lado a lado, encostados à margem direita de 12 pt, com altura ≤ 40 % do ecrã. Sem `DR_ISLAND_PLACEMENT`, `ilha-camadas` e `ilha-bento` ficam iguais às atuais.
- [ ] **Step 4: Commit** `git commit -m "Faixa horizontal com os cards lado a lado fora do centro"`

---

### Task 6: Encaixe em baixo (crescer para cima) e ecrã completo

**Files:**
- Modify: `Sources/DrIsland/IslandEnvironment.swift` (`IslandAnchor`, `\.islandAnchor`, `View.islandUpright()`), `Sources/DrIsland/IslandView.swift`, `Sources/DrIsland/ConfettiBurst.swift`, `Sources/DrIsland/ApprovalCelebration.swift`, `Sources/DrIsland/IslandShape.swift`, `Sources/DrIsland/IslandInstance.swift`

**Interfaces:**
- Consumes: `IslandPlacement.Edge`, `panelFrame` (Task 1).
- Produces:
  ```swift
  enum IslandAnchor { case top, bottom }            // .bottom when placement?.edge == .bottom
  extension EnvironmentValues { var islandAnchor: IslandAnchor }
  extension View { func islandUpright() -> some View }   // scaleEffect(y: -1) only when anchor == .bottom
  ```
  `IslandShape` ganha `closedTop: Bool = false`: cantos de cima arredondados com o `collapsedRadius`, para a barrinha a flutuar em baixo.

- [ ] **Step 1: Implement** o espelho. Na `IslandView`, o `ZStack` raiz (sem o `IslandTipLayer`, que passa para fora) leva `.scaleEffect(y: anchor == .bottom ? -1 : 1)`. Voltam a ficar direitos, com `islandUpright()`: o `IslandPager` (detalhes/gestão), o grupo de botões do cabeçalho, a marca de água, os pontos da página, as linhas da mini ilha, a `IslandBar` e os avatares da `ApprovalCelebration`. Nessas peças, o espaço da "coleira" (`metrics.height + 6`) passa de `.top` para `.bottom` quando a âncora é `.bottom`. O dock vai para o lado oposto à barrinha (primeiro na pilha em `.bottom`).
- [ ] **Step 2: Implement** a gravidade. Em `ConfettiBurst` e nas faíscas da `ApprovalCelebration`, o termo da gravidade (`90·t²` e `70·k²`) é multiplicado por `-1` em `.bottom`, para cair fisicamente para baixo dentro do espaço espelhado.
- [ ] **Step 3: Implement** o ecrã completo. Em `IslandInstance.refreshFullscreen`, com a âncora `.bottom` e uma app em ecrã completo, `panel.alphaValue = 0`, `ignoresMouseEvents = true` e sem hover. Volta ao sair. Em cima, tudo como hoje.
- [ ] **Step 4: Verify** — capturas com `DR_ISLAND_PLACEMENT=bottom:0.15` e `DR_ISLAND_SNAPSHOT_DELAY=12`:
  - fechada;
  - aberta;
  - `DR_ISLAND_PEEK=reviewApproved`;
  - `DR_ISLAND_PEEK=approved`;
  - `DR_ISLAND_PEEK=claudeSession`.

  Esperado: a barrinha encostada acima do Dock, a ilha, a mini ilha e as celebrações a subir, o texto direito e o confetti a cair. Manualmente: uma app em ecrã completo esconde a barrinha em baixo.
- [ ] **Step 5: Commit** `git commit -m "Ilha encaixada em baixo cresce para cima e esconde-se em ecrã completo"`

---

### Task 6b: Laterais (barrinha vertical e painel vertical)

Adenda ao spec (secção «Adenda (10/12): laterais»).

**Files:**
- Modify: `Sources/DrIslandCore/IslandPlacement.swift`, `Tests/DrIslandCoreTests/IslandPlacementTests.swift`
- Create: `Sources/DrIsland/IslandSideBar.swift`
- Modify: `Sources/DrIsland/IslandView.swift`, `Sources/DrIsland/IslandInstance.swift`, `Sources/DrIsland/IslandController.swift`

**Interfaces:**
- `IslandPlacement.Edge` ganha `.left`, `.right`; `isSide: Bool`. Para as laterais, `x` é a fração **vertical** (0 = fundo da área visível, 1 = topo), com o nome do campo mantido para não mudar o formato guardado. `label`: «À esquerda, em cima/ao meio/em baixo».
- `IslandPlacement.sideBarSize = CGSize(width: 44, height: 220)`.
- `snap(dropCentre:screen:visible:)` (novo parâmetro `visible`): escolhe a borda mais próxima das quatro.
- `barRect(screen:visible:barHeight:)` nas laterais: colado a `screen.minX`/`maxX`, com o y limitado à `visible`.
- `panelFrame(screen:visible:height:)` nas laterais: largura `sidePanelWidth` (largura de 1 coluna da densidade + 44 + 3 × 12), altura `visible.height`, encostado à borda.
- `static func sideCardY(cardHeight:barCentreY:visible:) -> CGFloat`: o centro vertical do painel aberto, limitado à `visible` com margem de 12.

- [ ] **Step 1: Testes que falham** — `dropNearLeftEdgeSnapsLeft`, `sideBarClampsInsideVisibleFrame`, `sidePanelFrameHugsTheEdge`, `sideCardShiftsInsideVisibleFrame`, `sideLabels`.
- [ ] **Step 2: Implement** o Core. Correr os testes → PASS.
- [ ] **Step 3: Implement** a vista: com `isSide`, a `IslandView` usa um layout `topLeading`/`topTrailing`. Desenha a `IslandSideBar` (números empilhados, borda de uso numa `RoundedRectangle` com `trim`), a mini ilha e as celebrações ao lado da barrinha, e o painel aberto como cartão arredondado (1 coluna, scroll vertical) que cresce na horizontal (`scaleEffect(x:anchor:)` a partir da borda) junto à barrinha. O espelho da Task 6 não se aplica às laterais.
- [ ] **Step 4: Implement** o `IslandInstance`: o `hotRect`, o `expandedRect` e o `dragRect` para as laterais, e o ecrã completo esconde a barrinha na lateral.
- [ ] **Step 5: Verify** — capturas com `DR_ISLAND_PLACEMENT=left:0.5` e `right:0.7`: fechada, aberta e `DR_ISLAND_PEEK=reviewApproved`.
- [ ] **Step 6: Commit** `git commit -m "Ilha encaixada nas laterais: barrinha e painel verticais"`

---

### Task 7: Definições, menu, documentação e imagens

**Files:**
- Create: `Sources/DrIsland/ScreenPlacementRows.swift`
- Modify: `Sources/DrIsland/GeneralPage.swift` (secção dos ecrãs), `Sources/DrIsland/AppDelegate.swift` (menu), `scripts/screenshots.sh`, `README.md`, `docs/funcionalidades.md`, `CLAUDE.md` (variável `DR_ISLAND_PLACEMENT`)

**Interfaces:**
- Consumes: `Settings.placement(forScreen:)`, `setPlacement`, `resetAllPlacements`, `hasCustomPlacement`, `IslandPlacement.label` (Tasks 1–2).
- Produces:
  - `ScreenPlacementRows`: uma linha por ecrã sem notch com o `label` (ou «Centro») e o botão «Repor ao centro», mais o texto «Arrasta a ilha para a mudar de sítio (ecrãs sem notch).». Aparece na `GeneralPage` por baixo dos ecrãs, com ou sem «todos os ecrãs».
  - Menu: «Repor ilha ao centro» (tag `102`) chama `Settings.resetAllPlacements()`. Em `menuNeedsUpdate`, fica com `isHidden = !Settings.hasCustomPlacement`.

- [ ] **Step 1: Implement** as linhas nas Definições e o item do menu.
- [ ] **Step 2: Update** a documentação:
  - `docs/funcionalidades.md`: uma secção nova «Ilha arrastável (sem notch)» com as regras do spec (posição, snap, atraso de 0,4 s, limiar de 4 pt, 40 %, margem de 12 pt, ecrã completo em baixo, reposição).
  - README: em «A ilha» e «Problemas comuns», como repor.
  - `CLAUDE.md`: `DR_ISLAND_PLACEMENT`.
- [ ] **Step 3: Update** o `scripts/screenshots.sh` com duas capturas novas:
  - `shot barra-em-cima 14 DR_ISLAND_COLLAPSED=1 DR_ISLAND_PLACEMENT=top:0.85`;
  - `shot faixa-em-baixo 14 DR_ISLAND_PLACEMENT=bottom:0.5`.

  Gerar só essas duas e pô-las no README.
- [ ] **Step 4: Verify** — `swift test` (todos passam), `scripts/bundle.sh release`, e abrir as Definições → Geral: as linhas mostram a posição e «Repor ao centro» devolve a pílula ao centro. O item do menu só aparece com uma posição guardada.
- [ ] **Step 5: Commit** `git commit -m "Definições, menu e documentação da ilha arrastável"`

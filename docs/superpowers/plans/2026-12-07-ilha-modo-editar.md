# Ilha: modo «Editar» com arrastar e largar — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A pencil button on the expanded island enters an edit mode where every block is shown as a compact tile (icon + name). Tiles can be dragged within a column and between columns, and each drop is saved straight to the island layout.

**Architecture:**
- **Core:** pure layout operations (`inserting`, `reordered`) and the editor geometry and rules (`LayoutEditing`), all with tests.
- **App:** an `editingLayout` flag in `IslandState`. While it is set, `IslandInstance` keeps the island open and ignores page swipes, and `IslandView` swaps its columns for a new `LayoutEditor` view.
- **Drag:** done with a plain SwiftUI `DragGesture`, without `.draggable` and the pasteboard.

**Tech Stack:** Swift 6 / SwiftUI / AppKit, SwiftPM, Swift Testing.

**Spec:** `docs/superpowers/specs/2026-12-07-ilha-modo-editar-design.md`

## Global Constraints

- **Language:** user-facing text in European Portuguese; code and comments in English.
- **Testable logic lives in `DrIslandCore`.** Tests use Swift Testing (`import Testing`, `@Suite`/`@Test`/`#expect`).
- **One type per file.** The new view goes in `Sources/DrIsland/LayoutEditor.swift`.
- **Tests:** `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test`.
- **App build:** `scripts/bundle.sh release`. Plain `swift build` fails.
- **Layout storage:** `SettingsKey.islandLayout`, the same key the settings `LayoutPage` uses. No new key.
- **Saving:** every drop saves immediately. There is no cancel and no undo.
- **Leaving edit mode:** «Concluído», the pencil again, the global hotkey, or the island closing. There is no Esc, because the panel's `canBecomeKey` is `false`.
- **Out of scope:** changing the column count or width from the island, and turning blocks on or off.
- **Commits:** do not commit. The user commits when they ask. If asked, add no Co-Authored-By trailer. The working tree already holds an uncommitted refresh-button change in `IslandView.swift` and `docs/funcionalidades.md`; keep it.
- **Jira is read-only.** This feature touches no Jira code.
- **Docs:** keep `docs/funcionalidades.md` in sync with the new behaviour.

## Review Focus

1. **Dragging a tile onto its own position**, or back into the same column, must leave the layout unchanged. It must not jump to the end of the column. Covered by `insertingAtOwnPlaceIsNoOp` in Task 1.
2. **Dropping outside every column**: the tile snaps back and nothing is saved. Covered in Task 3, Step 4: `targetColumn` returns nil, and the manual check repeats it.
3. **The pointer leaving the island mid-drag or mid-edit**: the island must stay open. Covered in Task 3 by the `pinned` check in `mouseMoved` and `scheduleCollapse`, plus a manual step.
4. **Bento reordering after a switch back to Camadas**: each column keeps its block count. Covered by `reorderedKeepsColumnSizes` in Task 1.
5. **An empty column in a 2–3 column layout**: it must accept drops at index 0 and show «Larga aqui». Covered by `columnHeightOfEmptyColumnIsOneTile` and `dropIndexIntoEmptyColumn` in Task 2.

---

### Task 1: Layout operations `inserting` and `reordered`

**Files:**
- Modify: `Sources/DrIslandCore/IslandLayoutConfig.swift` (after `shifting(_:by:)`)
- Test: `Tests/DrIslandCoreTests/IslandLayoutConfigTests.swift`

**Interfaces:**
- Produces:
  - `public func inserting(_ block: IslandBlock, column: Int, at index: Int) -> IslandLayoutConfig`. It removes `block` from wherever it is, then inserts it at `index` of `column`. `index` counts positions in the target column *after the removal*, and is clamped to `0...count`. An invalid `column` returns `self` unchanged. `extraColumnWidth` is kept.
  - `public func reordered(_ order: [IslandBlock]) -> IslandLayoutConfig`. It refills the existing columns, in order, with `order`, keeping each column's block count. Blocks missing from `order` are dealt with by the normalising init: they go to the end of the first column. `extraColumnWidth` is kept.

- [ ] **Step 1: Write the failing tests** in `IslandLayoutConfigTests`:

```swift
@Test func insertingWithinColumn() {
    let l = IslandLayoutConfig(columns: [[.claude, .pullRequests, .sprint], IslandBlock.allCases.filter { ![.claude, .pullRequests, .sprint].contains($0) }])
    #expect(l.inserting(.claude, column: 0, at: 2).columns[0] == [.pullRequests, .sprint, .claude])
    #expect(l.inserting(.sprint, column: 0, at: 0).columns[0] == [.sprint, .claude, .pullRequests])
}
@Test func insertingAtOwnPlaceIsNoOp() {
    let l = IslandLayoutConfig.twoColumns
    let block = l.columns[0][2]
    #expect(l.inserting(block, column: 0, at: 2) == l)
}
@Test func insertingAcrossColumns() {
    let l = IslandLayoutConfig.twoColumns.withExtraColumnWidth(40)
    let moved = l.inserting(.music, column: 1, at: 1)
    #expect(moved.columns[1][1] == .music)
    #expect(!moved.columns[0].contains(.music))
    #expect(moved.extraColumnWidth == 40)
}
@Test func insertingClampsIndexAndRejectsBadColumn() {
    let l = IslandLayoutConfig.twoColumns
    #expect(l.inserting(.claude, column: 1, at: 99).columns[1].last == .claude)
    #expect(l.inserting(.claude, column: 1, at: -5).columns[1].first == .claude)
    #expect(l.inserting(.claude, column: 2, at: 0) == l)
}
@Test func reorderedKeepsColumnSizes() {
    let l = IslandLayoutConfig.twoColumns.withExtraColumnWidth(-20)
    let order = Array(l.columns.flatMap { $0 }.reversed())
    let r = l.reordered(order)
    #expect(r.columns.map(\.count) == l.columns.map(\.count))
    #expect(r.columns.flatMap { $0 } == order)
    #expect(r.extraColumnWidth == -20)
}
```

- [ ] **Step 2: Run the tests to verify they fail.**

  Run: `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --filter IslandLayoutConfigTests`

  Expected: compile failure, because `inserting` and `reordered` are not defined.

- [ ] **Step 3: Implement both methods** in `IslandLayoutConfig.swift`, with a short doc comment on each.
  - Both return a new value through `IslandLayoutConfig(columns:extraColumnWidth:)`, so normalisation still applies.
  - `reordered` walks `columns.map(\.count)` and slices `order`. Blocks left over after the last column go to the last column.

- [ ] **Step 4: Run the tests to verify they pass.**

  Run: `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --filter IslandLayoutConfigTests`

  Expected: all pass, the existing tests included.

---

### Task 2: `LayoutEditing`, the editor's geometry and rules

**Files:**
- Create: `Sources/DrIslandCore/LayoutEditing.swift`
- Test: `Tests/DrIslandCoreTests/LayoutEditingTests.swift`

**Interfaces:**
- Consumes:
  - `IslandMetrics` (`tile`, `sectionSpacing`);
  - `BentoLayout.isHeldOutside(_:columns:)`;
  - `IslandLayoutConfig.columns` and `columnCount`.
- Produces (`public enum LayoutEditing`):
  - `static func tileHeight(_ m: IslandMetrics) -> Double`, which returns `m.tile + 6`: 30 pt Normal, 24 pt Compacto.
  - `static let tileGap: Double = 6`.
  - `static func columnHeight(count: Int, tileHeight: Double) -> Double`. An empty column is one tile tall (the «Larga aqui» zone). Otherwise it is `count * tileHeight + (count - 1) * tileGap`.
  - `static func dropIndex(y: Double, tileHeight: Double, count: Int) -> Int`. It returns the insertion point for a pointer at `y`, measured from the column's top, in a column of `count` tiles that excludes the dragged one: the number of tiles whose midpoint is above `y`. Tile `i`'s midpoint is `i * (tileHeight + tileGap) + tileHeight / 2`. The result is `ceil((y - tileHeight/2) / (tileHeight + tileGap))` clamped to `0...count`.
  - `static func bentoOrder(_ layout: IslandLayoutConfig) -> (movable: [IslandBlock], held: [IslandBlock])`. Both lists are in reading order, column by column. `held` holds the blocks for which `BentoLayout.isHeldOutside(_, columns: layout.columnCount)` is true.
  - `public enum TileState: Equatable, Sendable { case normal, empty, disabled, heldOutside }`.
  - `static func tileState(enabled: Bool, shown: Bool, heldOutside: Bool) -> TileState`. The order of precedence is `heldOutside`, then `!enabled` → `.disabled`, then `!shown` → `.empty`, then `.normal`.
  - `static func caption(_ state: TileState, block: IslandBlock) -> String?`. The captions are exact copy:
    - `.normal` → `nil`;
    - `.empty` → `"vazio"`;
    - `.disabled` → `"desligado"`;
    - `.heldOutside` depends on the block: `.music` → `"na dock"`, `.alerts` → `"na faixa de eventos"`, any other → `"na faixa de números"`.

- [ ] **Step 1: Write the failing tests** (`@Suite struct LayoutEditingTests`):

```swift
@Test func tileHeights() {
    #expect(LayoutEditing.tileHeight(.regular) == 30)
    #expect(LayoutEditing.tileHeight(.compact) == 24)
}
@Test func columnHeightOfEmptyColumnIsOneTile() {
    #expect(LayoutEditing.columnHeight(count: 0, tileHeight: 30) == 30)
    #expect(LayoutEditing.columnHeight(count: 3, tileHeight: 30) == 102)
}
@Test func dropIndexBoundaries() {   // h 30, gap 6: midpoints 15, 51, 87
    #expect(LayoutEditing.dropIndex(y: -10, tileHeight: 30, count: 3) == 0)
    #expect(LayoutEditing.dropIndex(y: 14, tileHeight: 30, count: 3) == 0)
    #expect(LayoutEditing.dropIndex(y: 16, tileHeight: 30, count: 3) == 1)
    #expect(LayoutEditing.dropIndex(y: 51, tileHeight: 30, count: 3) == 1)
    #expect(LayoutEditing.dropIndex(y: 52, tileHeight: 30, count: 3) == 2)
    #expect(LayoutEditing.dropIndex(y: 1000, tileHeight: 30, count: 3) == 3)
}
@Test func dropIndexIntoEmptyColumn() {
    #expect(LayoutEditing.dropIndex(y: 200, tileHeight: 30, count: 0) == 0)
}
@Test func bentoOrderSplitsHeldBlocks() {
    let (movable, held) = LayoutEditing.bentoOrder(.twoColumns)
    #expect(held == [.claude, .focus, .music, .alerts])
    #expect(movable == [.briefing, .history, .pullRequests, .sprint, .backlog, .jira, .timeline])
    #expect(!LayoutEditing.bentoOrder(.threeColumns).held.contains(.alerts))
}
@Test func tileStatePrecedence() {
    #expect(LayoutEditing.tileState(enabled: false, shown: false, heldOutside: true) == .heldOutside)
    #expect(LayoutEditing.tileState(enabled: false, shown: false, heldOutside: false) == .disabled)
    #expect(LayoutEditing.tileState(enabled: true, shown: false, heldOutside: false) == .empty)
    #expect(LayoutEditing.tileState(enabled: true, shown: true, heldOutside: false) == .normal)
}
@Test func captions() {
    #expect(LayoutEditing.caption(.normal, block: .jira) == nil)
    #expect(LayoutEditing.caption(.empty, block: .jira) == "vazio")
    #expect(LayoutEditing.caption(.disabled, block: .focus) == "desligado")
    #expect(LayoutEditing.caption(.heldOutside, block: .music) == "na dock")
    #expect(LayoutEditing.caption(.heldOutside, block: .alerts) == "na faixa de eventos")
    #expect(LayoutEditing.caption(.heldOutside, block: .claude) == "na faixa de números")
}
```

- [ ] **Step 2: Run the tests to verify they fail.**

  Run: `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --filter LayoutEditingTests`

  Expected: compile failure, because `LayoutEditing` is not defined.

- [ ] **Step 3: Implement `LayoutEditing.swift`** with the interfaces above, as a caseless `public enum` with static members. Put `TileState` in the same file as a nested type, `LayoutEditing.TileState`.

- [ ] **Step 4: Run the whole suite.**

  Run: `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test`

  Expected: all pass.

---

### Task 3: Edit mode in the app (state, pinning, editor view, header button, docs)

**Files:**
- Modify: `Sources/DrIsland/IslandState.swift`, to add the flag.
- Modify: `Sources/DrIsland/IslandInstance.swift`:
  - `mouseMoved` (~line 255);
  - `scheduleCollapse`;
  - `scroll(_:at:)` (~line 144);
  - `toggleFromHotKey` (~line 149);
  - `setExpanded` (~line 293);
  - `writeSnapshot` (~line 113).
- Create: `Sources/DrIsland/LayoutEditor.swift`
- Modify: `Sources/DrIsland/IslandView.swift`:
  - the header overlay (~line 1018);
  - a new `editButton` next to `refreshButton`;
  - `details` (~line 1203);
  - `overviewHeight` (~line 620);
  - a new `isEnabled(_:)` near `isVisible(_:)` (~line 550).
- Modify: `docs/funcionalidades.md`, section 9 «Colunas e blocos» (~line 366) and the header-buttons line (~line 430).
- Modify: `CLAUDE.md`, the debug env var list.

**Interfaces:**
- Consumes:
  - Task 1: `IslandLayoutConfig.inserting(_:column:at:)` and `reordered(_:)`;
  - Task 2: `LayoutEditing.tileHeight`, `tileGap`, `columnHeight`, `dropIndex`, `bentoOrder`, `tileState`, `caption` and `TileState`.
- Produces:
  - `IslandState.editingLayout: Bool`, `false` by default;
  - `LayoutEditor`, a SwiftUI view:
    - `init(layout: IslandLayoutConfig, isBento: Bool, columnWidth: CGFloat, columnGap: CGFloat, state: (IslandBlock) -> LayoutEditing.TileState, save: (IslandLayoutConfig) -> Void)`;
    - `static func height(layout: IslandLayoutConfig, isBento: Bool, metrics: IslandMetrics) -> CGFloat`.

- [ ] **Step 1: Add `var editingLayout = false` to `IslandState`.** Give it a doc comment saying it holds for the session and that `IslandInstance` keeps the island pinned while it is set.

- [ ] **Step 2: Keep the island open and the swipe off while editing,** in `IslandInstance`:
  - In `mouseMoved`, treat `state.editingLayout` like `pinned`: `if pinned || state.editingLayout || …`.
  - In `scheduleCollapse`'s work item, do not collapse while `state.editingLayout` is set.
  - In `scroll(_:at:)`, add `!state.editingLayout` to the `guard`, so the swipe does not turn the page. Vertical scroll keeps reaching the views.
  - In `toggleFromHotKey`, clear the flag before collapsing.
  - In `setExpanded(false…)`, set `state.editingLayout = false` alongside the `pinned` reset. This covers fullscreen and screen changes too.
  - In `writeSnapshot`, after expanding: when `ProcessInfo.processInfo.environment["DR_ISLAND_EDIT"] == "1"`, set `state.editingLayout = true`.

- [ ] **Step 3: Add `private func isEnabled(_ block: IslandBlock) -> Bool` to `IslandView`.** It reports whether the block is switched on in Settings or is otherwise available:
  - `.sprint` → `showSprint && jiraStore.status != .disabled`;
  - `.backlog` → `showBacklog && jiraStore.status != .disabled`;
  - `.jira` → `jiraStore.status != .disabled`;
  - `.focus` → `showFocus`;
  - `.history` → `showHistory`;
  - `.timeline` → `showTimeline`;
  - `.alerts` → `showAlertsBlock`;
  - every other block → `true`.

  Then add `private func tileState(_ block: IslandBlock) -> LayoutEditing.TileState`, which is `LayoutEditing.tileState(enabled: isEnabled(block), shown: isVisible(block), heldOutside: isBento && BentoLayout.isHeldOutside(block, columns: layout.columnCount))`.

- [ ] **Step 4: Write `LayoutEditor.swift`.**

  **Layout:**
  - **Camadas:** an `HStack(spacing: columnGap)` of `layout.columnCount` columns, each `columnWidth` wide.
  - **Bento:**
    - one column with `bentoOrder(layout).movable`, `columnWidth` wide and centred;
    - under it, the `held` tiles, shown with `.heldOutside` and not draggable;
    - above it, the note «No Bento a ilha reparte os cards pelas colunas; aqui só escolhes a ordem.» in `metaSize` and `textSecondary`.
  - **Under the columns:** the hint «Arrasta os cards para mudar a ordem ou a coluna», in `metaSize` and `textSecondary`, centred.

  **Each tile:**
  - an `HStack` with `Image(systemName: "line.3.horizontal")` as the grip, `SourceTile(icon: block.icon, source: block)`, `Text(block.title)` in `bodySize`, then a `Spacer` and the caption from `LayoutEditing.caption`, if any, in `metaSize`;
  - `LayoutEditing.tileHeight(metrics)` tall, on a rounded card background in the palette's card colour;
  - `opacity(0.45)` when `.disabled`.

  **Empty column:** a dashed `RoundedRectangle` with the text «Larga aqui», one tile tall.

  **Dragging:**
  - **Gesture:**
    - one `.coordinateSpace(name: "layoutEditor")` on the container;
    - each draggable tile gets `DragGesture(minimumDistance: 3, coordinateSpace: .named("layoutEditor"))`;
    - `@State` holds `dragging: IslandBlock?` and `location: CGPoint`;
    - the dragged tile is drawn at the pointer with `scaleEffect(1.04)` and a shadow, while its slot is removed from its column.
  - **Choosing the drop slot:**
    - `targetColumn(x:)` returns the column whose x range, `i * (columnWidth + columnGap) ..< i * (columnWidth + columnGap) + columnWidth`, contains the pointer, or `nil`. In Bento it is always `0` while the x is inside the single column, and `nil` outside it.
    - The target index is `LayoutEditing.dropIndex(y: location.y - columnsTop, tileHeight:, count: column without the dragged block)`.
    - While dragging over a valid slot, draw a 2 pt accent line at that slot.
    - Animate the other tiles with `.spring(response: 0.25, dampingFraction: 0.85)`, or with no animation when `accessibilityReduceMotion` is on.
  - **On end:**
    - **Camadas:** `save(layout.inserting(block, column:, at:))`.
    - **Bento:** rebuild `movable` with the block moved to the index, then `save(layout.reordered(newMovable + held))`.
    - **No target column:** save nothing; the tile snaps back.

  **`static func height`:** the tallest `LayoutEditing.columnHeight` over the editor's columns (in Bento, the movable list plus the held tiles, joined by `tileGap`), plus the hint line, plus the Bento note when shown. Use `metrics.metaSize + 6` per text line and `metrics.sectionSpacing` between parts.

- [ ] **Step 5: Wire `LayoutEditor` into `IslandView`.**
  - **`editButton`:**
    - Copy `refreshButton`'s styling.
    - The icon is `pencil`, with the tip «Editar layout». While `state.editingLayout` is set it shows `Text("Concluído")` in `metaSize`, semibold, in the accent colour, instead.
    - The action toggles `state.editingLayout` `withAnimation`.
    - Show it only when `state.page == .overview`. Place it before `refreshButton` in the header `HStack`.
    - While editing, hide `managementButton`.
  - **`details`, while `state.editingLayout` is set:**
    - Render `LayoutEditor(layout:isBento:columnWidth:columnGap:state: tileState, save: { layoutJSON = $0.encoded() })` in place of the `kpiGrid`, the columns `HStack`, the `BentoEventStrip` and the bottom row.
    - Turn off row taps inside it; there are no rows.
  - **`overviewHeight`:** while editing, use `metrics.height + 6 + LayoutEditor.height(…) + 10`, so the existing height animation glides in and out.

- [ ] **Step 6: Build, then check the editor in snapshots.**

  Run: `scripts/bundle.sh release`

  Expected: the build succeeds.

  Then render one snapshot per layout:

  ```bash
  for s in camadas bento; do for c in 1 2 3; do DR_ISLAND_DEMO=1 DR_ISLAND_EDIT=1 DR_ISLAND_STYLE=$s DR_ISLAND_COLUMNS=$c DR_ISLAND_SNAPSHOT=/private/tmp/claude-501/s/181743532411/scratchpad/edit-$s-$c.png DR_ISLAND_SNAPSHOT_DELAY=2 DrIsland.app/Contents/MacOS/DrIsland; done; done
  ```

  Then one more with `DR_ISLAND_DENSITY=compact DR_ISLAND_COLUMNS=2`.

  Expected:
  - every block appears exactly once as a tile;
  - every caption is correct;
  - the «Concluído» button is in the header;
  - nothing is clipped;
  - Bento shows the single list, the note and the held tiles at the end.

- [ ] **Step 7: Check the behaviour by hand in the running app** (`open DrIsland.app`). Each of these should hold:
  - The pencil enters edit mode.
  - Moving the pointer outside the island does not close it.
  - A horizontal two-finger swipe does not turn to «Gestão».
  - Dragging a tile within a column, and into another column, works, and Definições › Layout reflects the change at once.
  - Dropping outside the columns changes nothing.
  - Dropping a tile on its own place changes nothing.
  - «Concluído» returns to the normal cards in the new order.
  - The global hotkey closes the island and leaves edit mode.

- [ ] **Step 8: Update the docs.**
  - In `docs/funcionalidades.md`, section 9 «Colunas e blocos», add these bullets (exact copy):
    - «Modo «Editar»: o lápis no topo da ilha mostra os blocos como uma lista compacta (ícone e nome) que se arrasta dentro da coluna ou para outra coluna. Cada largada fica gravada logo, na mesma configuração das Definições; sai-se com «Concluído», com o lápis ou com o atalho global. Enquanto se edita a ilha não fecha com o rato fora e o deslize para a «Gestão» fica desligado.»
    - «No modo «Editar» aparecem todos os blocos: os vazios com a legenda «vazio» e os desligados esbatidos com «desligado». O número e a largura das colunas e ligar/desligar blocos continuam nas Definições.»
    - «Em Bento o modo «Editar» mostra uma só lista, porque a ilha reparte os blocos pelas colunas sozinha; só se escolhe a ordem. Os blocos mostrados noutro sítio (números, dock, faixa de eventos) aparecem no fim e não se arrastam.»
  - In the header-buttons sentence (~line 430), add the pencil «editar layout» before atualizar.
  - In `CLAUDE.md`'s debug env var paragraph, add: «`DR_ISLAND_EDIT=1` renders the island in its «Editar» layout mode.»

- [ ] **Step 9: Run the full verification.**

  Run: `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test && scripts/bundle.sh release`

  Expected: all tests pass and the build succeeds. Do not commit.

#!/bin/bash
# Renders the island in several configurations into docs/images/ for the README.
# Uses the app's snapshot mode (DR_ISLAND_SNAPSHOT): no screen-recording permission needed.
# DR_ISLAND_DEMO=1 fills every card with made-up data (DemoData.swift), so no real PR, task or name ends up in the images.
# Usage: scripts/screenshots.sh [--no-build]   (APP_OVERRIDE=<path.app> builds and renders there, leaving DrIsland.app alone)
set -euo pipefail
cd "$(dirname "$0")/.."

[[ "${1:-}" == "--no-build" ]] || scripts/bundle.sh release
OUT="docs/images"
mkdir -p "$OUT"
BIN="${APP_OVERRIDE:-DrIsland.app}/Contents/MacOS/DrIsland"

# shot <name> <seconds to wait> [VAR=value ...]
shot() {
    local name="$1" wait="$2"; shift 2
    echo "→ $name"
    rm -f "$OUT/$name.png"
    # Clássico (the default theme) unless the shot says otherwise, whatever this Mac has saved.
    env DR_ISLAND_THEME=classico DR_ISLAND_NO_SPLASH=1 DR_ISLAND_SNAPSHOT="$PWD/$OUT/$name.png" DR_ISLAND_DEMO=1 "$@" "$BIN" >/dev/null 2>&1 &
    local pid=$!
    sleep "$wait"
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
    [[ -f "$OUT/$name.png" ]] || { echo "  falhou: $name" >&2; return 1; }
}

shot island-layers       10 DR_ISLAND_STYLE=camadas DR_ISLAND_THEME=neutro DR_ISLAND_COLUMNS=3
shot island-bento         8 DR_ISLAND_STYLE=bento DR_ISLAND_THEME=neutro
shot island-compact       8 DR_ISLAND_STYLE=camadas DR_ISLAND_DENSITY=compact DR_ISLAND_COLUMNS=2
# Alerts in the mini island: the same tests as Definições → Avisos («Testar avisos»/«Testar confetti») and
# Definições → Claude.
for kind in ciFailed ciPassed approved reviewApproved changesRequested conflicts reviewRequested newComment claudeSession; do
    shot "alert-$kind" 7 DR_ISLAND_COLLAPSED=1 DR_ISLAND_PEEK="$kind"
done
shot management             26 DR_ISLAND_PAGE=management DR_ISLAND_FAKE_MANAGEMENT=1
# Off-centre, as on a screen without a notch: the bar at the top right, and the strip open from the bottom.
shot bar-top                8 DR_ISLAND_COLLAPSED=1 DR_ISLAND_PLACEMENT=top:0.85
shot strip-bottom           8 DR_ISLAND_PLACEMENT=bottom:0.5

# The menu bar button is written next to the first render.
mv -f "$OUT/island-layers.png.menubar.png" "$OUT/menu-bar.png" 2>/dev/null || true
rm -f "$OUT"/*.png.menubar.png

# The panel covers the whole screen: keep only the island.
xcrun swift scripts/tools/crop-transparent.swift "$OUT"/*.png
# Retina renders are twice the size a README needs.
for f in "$OUT"/*.png; do
    w=$(sips -g pixelWidth "$f" | awk '/pixelWidth/{print $2}')
    (( w > 1400 )) && sips --resampleWidth 1400 "$f" >/dev/null
done
echo "Imagens em $OUT/"

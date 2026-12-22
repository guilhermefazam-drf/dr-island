#!/usr/bin/env bash
# Development loop: builds a debug copy of the app, runs it, and rebuilds and relaunches it whenever a file under
# Sources/ or Packaging/ changes. Usage: scripts/dev.sh [--real] [ENV=value …]
#
# By default it runs with made-up data (DR_ISLAND_DEMO=1: no network, settings only for that run), so it can sit
# next to your everyday Dr Island without touching it, and without the launch splash (DR_ISLAND_NO_SPLASH=0 brings
# it back). Extra arguments are environment variables for the app,
# e.g. `scripts/dev.sh DR_ISLAND_PAGE=management DR_ISLAND_FAKE_MANAGEMENT=1`. `--real` drops the made-up data
# (quit the everyday app first: they share the same settings). Ctrl-C stops it.
set -euo pipefail
cd "$(dirname "$0")/.."

APP=".build/DrIsland-dev.app"
STAMP="$(mktemp)"
PID=""
ENVS=(DR_ISLAND_DEMO=1 DR_ISLAND_NO_SPLASH=1)
if [ "${1:-}" = "--real" ]; then ENVS=(); shift; fi
ENVS+=("$@")

stop() { [ -n "$PID" ] && kill "$PID" 2>/dev/null; PID=""; }
trap 'stop; rm -f "$STAMP"; exit 0' INT TERM

launch() {
  stop
  if APP_OVERRIDE="$APP" scripts/bundle.sh debug >/dev/null; then
    env ${ENVS[@]+"${ENVS[@]}"} "$APP/Contents/MacOS/DrIsland" &
    PID=$!
    echo "▶ $(date +%H:%M:%S) a correr (pid $PID)"
  else
    echo "✗ $(date +%H:%M:%S) build falhou; à espera da próxima alteração"
  fi
}

if pgrep -xq DrIsland; then echo "Nota: o Dr Island normal está aberto; vão aparecer duas ilhas."; fi
touch "$STAMP"
launch
while true; do
  sleep 1
  if [ -n "$(find Sources Packaging -newer "$STAMP" -type f 2>/dev/null | head -1)" ]; then
    touch "$STAMP"
    echo "↻ $(date +%H:%M:%S) alteração detetada, a reconstruir…"
    launch
  fi
done

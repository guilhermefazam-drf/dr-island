#!/bin/bash
# Builds Dr Island and installs it in /Applications (or $INSTALL_DIR), replacing and reopening any running copy.
# Usage: scripts/install.sh            (also used to update: git pull && scripts/install.sh)
set -euo pipefail
cd "$(dirname "$0")/.."

INSTALL_DIR="${INSTALL_DIR:-/Applications}"
APP="DrIsland.app"

XCODE_DEV="/Applications/Xcode.app/Contents/Developer"
if [[ -z "${DEVELOPER_DIR:-}" && -d "$XCODE_DEV" ]]; then
    export DEVELOPER_DIR="$XCODE_DEV"
fi
if [[ -z "${DEVELOPER_DIR:-}" && ! -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk ]]; then
    echo "Faltam as Command Line Tools com o SDK do macOS 26. Instala-as com «xcode-select --install» e volta a correr: scripts/install.sh"
    exit 1
fi

echo "→ A compilar (pode demorar um ou dois minutos na primeira vez)…"
scripts/bundle.sh release

if pgrep -x DrIsland >/dev/null; then
    echo "→ A fechar a versão que está a correr…"
    osascript -e 'tell application id "pt.doutorfinancas.dr-island" to quit' >/dev/null 2>&1 || true
    for _ in 1 2 3 4 5; do pgrep -x DrIsland >/dev/null || break; sleep 1; done
    pkill -x DrIsland 2>/dev/null || true
fi

echo "→ A instalar em $INSTALL_DIR…"
if [[ -w "$INSTALL_DIR" ]]; then
    rm -rf "$INSTALL_DIR/$APP"
    cp -R "$APP" "$INSTALL_DIR/"
else
    sudo rm -rf "$INSTALL_DIR/$APP"
    sudo cp -R "$APP" "$INSTALL_DIR/"
fi

open "$INSTALL_DIR/$APP"
echo "✓ Dr Island $(cat VERSION) instalado em $INSTALL_DIR/$APP e aberto."
echo "  Se o botão de pausa da música deixar de funcionar, volta a dar a permissão de Acessibilidade."

#!/bin/bash
# Runs the Core tests with the Command Line Tools alone (no Xcode): the same SDK 26 as bundle.sh, plus the CLT's
# Swift Testing macro plugin, which `swift test` does not find on its own. Extra arguments go to `swift test`.
# Usage: scripts/test.sh                       scripts/test.sh --filter SprintTests
set -euo pipefail
cd "$(dirname "$0")/.."
CLT=/Library/Developer/CommandLineTools
SDK="${SDKROOT_OVERRIDE:-$CLT/SDKs/MacOSX26.sdk}"
if [[ -n "${DEVELOPER_DIR:-}" ]]; then exec swift test "$@"; fi
exec swift test --sdk "$SDK" -Xswiftc -plugin-path -Xswiftc "$CLT/usr/lib/swift/host/plugins/testing" "$@"

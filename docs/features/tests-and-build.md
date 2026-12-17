# Testes e build

*[← Índice das funcionalidades](../features.md)*

- Testes em `Tests/DrIslandCoreTests/<Domínio>/` (Swift Testing, uma suite por ficheiro, pastas a espelhar `Sources/DrIslandCore`).
- `scripts/bundle.sh`: gera `DrIsland.app` (ad-hoc); `APP_OVERRIDE` muda o caminho do bundle.
- `scripts/dev.sh`: cópia de desenvolvimento em `.build/DrIsland-dev.app` com `DR_ISLAND_DEMO=1` (ou `--real`), reconstruída e relançada quando muda um ficheiro em `Sources/` ou `Packaging/` (verifica a cada segundo, sem dependências).
- `Sources/DrIsland/Island/IslandPreviews.swift` (só em debug): previews do Xcode da ilha aberta e fechada com `DemoData`.
- `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer scripts/dmg.sh`: gera `release/<VERSION>/DrIsland-<VERSION>.dmg` (versão em `VERSION`); com `CODESIGN_IDENTITY` + `NOTARY_PROFILE` assina e notariza.
- `scripts/tools/make-icon.swift`: ícone com a cor da marca `#00A6E5`.
- `swift test` só corre com o toolchain do Xcode: `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test` (com as Command Line Tools falta o plugin `TestingMacros`).
- A build da app usa `scripts/bundle.sh release` (SDK 26); `swift build` simples com o SDK 27 falha por falta de `SwiftUIMacros`.

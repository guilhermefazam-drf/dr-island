# Testes e build

*[← Índice das funcionalidades](../features.md)*

- Testes em `Tests/DrIslandCoreTests/<Domínio>/` (Swift Testing, uma suite por ficheiro, pastas a espelhar `Sources/DrIslandCore`).
- `scripts/bundle.sh`: gera `DrIsland.app` (ad-hoc); `APP_OVERRIDE` muda o caminho do bundle.
- `scripts/dev.sh`: cópia de desenvolvimento em `.build/DrIsland-dev.app` com `DR_ISLAND_DEMO=1` (ou `--real`), reconstruída e relançada quando muda um ficheiro em `Sources/` ou `Packaging/` (verifica a cada segundo, sem dependências).
- `Sources/DrIsland/Island/IslandPreviews.swift` (só em debug e com `-DENABLE_PREVIEWS`, porque `#Preview` precisa do plugin do Xcode): previews da ilha aberta e fechada com `DemoData`.
- `scripts/dmg.sh`: gera `release/<VERSION>/DrIsland-<VERSION>.dmg` (versão em `VERSION`); com `CODESIGN_IDENTITY` + `NOTARY_PROFILE` assina e notariza.
- `scripts/tools/make-icon.swift`: ícone com a cor da marca `#00A6E5`.
- Testes: `scripts/test.sh` (aceita `--filter`). Usa o SDK 26 das Command Line Tools e dá ao `swift test` o caminho do plugin `TestingMacros`, que ele não encontra sozinho; não é preciso o Xcode.
- A build da app usa `scripts/bundle.sh release` (SDK 26); `swift build` simples com o SDK 27 falha por falta de `SwiftUIMacros`.

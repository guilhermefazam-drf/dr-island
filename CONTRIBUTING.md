# Contribuir

Obrigado por ajudares a melhorar a Dr Island. Este guia é curto de propósito.

## Preparar o ambiente

- macOS 14+ e o Xcode completo em `/Applications/Xcode.app` (as Command Line Tools não chegam: falta o plugin de macros do SwiftUI).
- Usa sempre o Xcode como toolchain nos comandos:

```bash
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
```

## Fluxo de trabalho

1. Cria uma branch a partir de `develop`: `feature/<tema>`, `fix/<tema>` ou `chore/<tema>`.
2. Faz alterações pequenas e focadas, com commits que expliquem o motivo.
3. Antes de abrir o pull request, confirma que tudo passa (ver abaixo).
4. Abre o PR para `develop`. A `main` só recebe versões a publicar.

## Antes de submeter

```bash
xcrun swift-format format -i -r Sources Tests Package.swift   # formata
xcrun swift-format lint -r Sources Tests Package.swift        # tem de sair sem avisos
swift test                                                    # testes do DrIslandCore
scripts/bundle.sh debug                                       # a app tem de compilar sem avisos
```

O estilo está em `.swift-format` (4 espaços, linhas até 140 caracteres).

## Onde pôr o código

A organização das pastas e as convenções estão no [CLAUDE.md](CLAUDE.md), na secção «Project layout». Em resumo:

- Lógica sem UI vai para `Sources/DrIslandCore/<Domínio>`, com um teste em `Tests/DrIslandCoreTests/<Domínio>`.
- UI e código de sistema vão para `Sources/DrIsland`; cada funcionalidade tem a sua pasta em `Features/`.
- Um tipo principal por ficheiro, com o nome do tipo.

## Regras do projeto

- **O Jira é só de leitura.** Nunca cries, edites, transites, comentes nem apagues nada no Jira; só consultas (`GET`). O cliente recusa qualquer outro método e há testes a garantir isso.
- Texto visível ao utilizador, README e `docs/` estão em português europeu; código e comentários em inglês.
- Ao mudar comportamento, atualiza a página respetiva em `docs/features/` (índice em [docs/features.md](docs/features.md)) e acrescenta uma linha ao [CHANGELOG.md](CHANGELOG.md).

## Publicar uma versão

1. Atualiza o `VERSION` e o `CHANGELOG.md`.
2. Gera o DMG: `scripts/dmg.sh` (sai em `release/<versão>/`).
3. Cria a release no GitHub com o DMG anexado: `gh release create v<versão> release/<versão>/DrIsland-<versão>.dmg --generate-notes`.

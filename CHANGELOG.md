# Changelog

Todas as alterações relevantes. O formato segue o [Keep a Changelog](https://keepachangelog.com/pt-PT/1.1.0/) e as versões seguem o `VERSION`. O detalhe por funcionalidade está em [docs/features/changelog.md](docs/features/changelog.md).

## [Por publicar]

### Alterado
- Código formatado com `swift-format` (configuração em `.swift-format`).
- Licença MIT (`LICENSE`).

## [1.0.0] — 2026-12-17

### Adicionado
- Primeira versão distribuída como DMG, pelas Releases do GitHub.
- Gestão da sprint, story points e modelos de linha, PRs ligados às tasks e regra de aprovação com o CodeRabbit.
- Avisos do CodeRabbit e de reviews, ordenação das tasks do Jira e dos PRs, PRs numa só linha.
- Documentação por funcionalidade em `docs/features/`.

### Alterado
- Código organizado em pastas por domínio e funcionalidade; recursos do pacote em `Packaging/`.
- `.claude/`, `.agents/` e `docs/superpowers/` deixam de ser versionados.

## [0.2.0] — 2026-12-11

### Alterado
- Desempenho com a ilha fechada: leituras espaçadas, fontes paradas com o Mac a dormir, token do Claude em memória e transcripts lidos só na parte nova.
- Avisos: a mini ilha desce só no ecrã do rato e fica retida sobre apps em ecrã inteiro; «CI a correr» tem interruptor próprio, desligado.

# Changelog

Todas as alterações relevantes. O formato segue o [Keep a Changelog](https://keepachangelog.com/pt-PT/1.1.0/) e as versões seguem o `VERSION`. O detalhe por funcionalidade está em [docs/features/changelog.md](docs/features/changelog.md).

## [Por publicar]

## [1.1.2] — 2026-12-22

### Alterado
- A ilha ocupa no máximo 70% da altura do ecrã; acima disso as colunas fazem scroll.
- No Neutro, cards e linhas têm menos espaço à volta, para caber mais.
- Os azuis partem do azul da Doutor Finanças (`#0099CC`), mais fosco no Neutro.
- Os avisos estão no sino do cabeçalho nos dois temas, com as linhas do histórico; saem o bloco «Avisos recentes», a faixa de eventos e o número «Avisos».

## [1.1.1] — 2026-12-22

### Corrigido
- As colunas cortavam o fundo do último card; agora crescem com o conteúdo e só fazem scroll quando não cabem no ecrã.

## [1.1.0] — 2026-12-22

### Adicionado
- Ocultar e voltar a mostrar blocos da ilha: o olho em cada card no modo «Editar» e um interruptor por bloco em Definições → Layout, com o mesmo estado (guardado no layout e no gist). O bloco oculto mantém o lugar.
- Interruptor **Liquid Glass** (macOS 26+) em Aparência.
- Sino de avisos no cabeçalho do tema Neutro.
- Bloco Claude: etiquetas «redefinida» e «promoção», semana por produto e créditos de uso na dica.
- `scripts/test.sh`: compila e testa só com as Command Line Tools, sem o Xcode.
- O sino conta os avisos de hoje por ler, destaca-se e dá um salto; a lista fecha ao clicar fora e fechá-la marca-os como lidos.

### Alterado
- «A rever» mantém os PRs onde te pediram review até os aprovares; os aprovados saem.
- Cabeçalho em três grupos (estado, sino, ações).
- Só dois temas: **Clássico** (padrão) e **Neutro**; saem Meia-noite, Aurora e Claro.
- Atalhos no rodapé; sai o dock centrado.
- Bloco «Avisos recentes» e gráfico de eventos do dia desligados por omissão.
- O resumo do dia espera por leituras bem-sucedidas do GitHub e do Jira.
- O Jira não faz pedidos quando nada na ilha o usa.
- Splash de arranque e ícone da app novos.
- Registo de erros com menos ruído.

## [1.0.1] — 2026-12-18

### Alterado
- GitHub só de leitura: todas as chamadas ao `gh` passam pelo `GitHubReadOnlyGuard` (só `gh api`, `GET`/`HEAD` e GraphQL `query`); a única escrita permitida é o gist de backup da própria app.
- Jira só de leitura mais estrito: recusa também pedidos com corpo em stream e cabeçalhos que mudam o método.
- Código formatado com `swift-format` (configuração em `.swift-format`).
- Licença MIT (`LICENSE`), `CONTRIBUTING.md` e este `CHANGELOG.md`.

### Corrigido
- O `gh` podia ficar à espera para sempre com várias leituras ao mesmo tempo; já não herda o stdin da app nem um `GH_TOKEN` do ambiente.

### Testes
- Mais testes do Core (cliente do Jira, BoardParser, avisos, OneDriveBackup, GistSyncClient, guarda do GitHub e fronteira só de leitura): 399 → 482.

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

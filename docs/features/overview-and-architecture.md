# Visão geral e arquitetura

*[← Índice das funcionalidades](../features.md)*

Levantamento factual, a partir do código, de todas as features e regras da app Dr Island (antes "Token Island"): central de controlo do dia de trabalho da equipa de dev da Doutor Finanças, apresentada como "Dynamic Island" no notch do MacBook.

## Visão geral

- App nativa macOS que reúne: Claude (uso e custo), PRs GitHub, tasks Jira, música, temporizador de foco e atalhos de apps.
- Uma borda à volta do notch enche conforme se gasta a sessão de 5h do Claude; com o rato por cima, a ilha expande.
- Ecrãs sem notch usam uma pílula (150pt) ao centro do topo. Em qualquer ecrã a ilha pode ser arrastada para outra borda (no notch, com ⌘; ver [Ilha arrastável](./draggable-island.md)).
- Migração: na 1ª execução migra as definições do bundle antigo `com.fazam.token-island`. O arranque no login tem de ser religado.
- Registo de erros em ficheiro (`ErrorLog`): erros das fontes, exceções, crashes, UI bloqueada. Acessível pelo menu da barra ou em Definições → Acerca e diagnóstico → «Registo de erros».
![A ilha aberta no tema Neutro, em três colunas: Claude, foco, pull requests, Jira, sprint, música e backlog](../images/island-layers.png)

## Arquitetura e stack

| Item | Detalhe |
|---|---|
| Linguagem/UI | Swift, SwiftUI, AppKit |
| Build | Swift Package, macOS 14+, sem Xcode |
| Módulos | `DrIsland` (UI/stores) e `DrIslandCore` (lógica pura testada) |
| Estrutura | Pastas por domínio em `Sources/DrIslandCore`, por funcionalidade em `Sources/DrIsland/Features` e testes a espelhar o Core; convenções em `CLAUDE.md` |
| Helper | `Packaging/NowPlayingHelper/nowplaying.c` e `.pl` (Now Playing do sistema) |
| SDK | 26 fixo: o SDK 27 das CLT não traz o plugin de macros do SwiftUI |
| Cor da marca | `#00A6E5`; o ícone da app usa um degradé de azuis (`scripts/tools/make-icon.swift`) |
| Debug | `DR_ISLAND_SNAPSHOT=<png>` grava o render; `DR_ISLAND_FAKE=0..1` força a %; `DR_ISLAND_THEME`, `DR_ISLAND_DENSITY`, `DR_ISLAND_STYLE`, `DR_ISLAND_COLUMNS` (1–3) e `DR_ISLAND_SNAPSHOT_DELAY` (segundos, default 3) forçam tema, tamanho, colunas e o atraso do render; `DR_ISLAND_NO_SPLASH=1` salta o splash |
| Processo | Mantido acordado (`beginActivity`), pois o painel transparente click-through pode ser limitado pelo macOS |
## Pedidos por fonte e o que os corta

| Fonte | O que pede | Quando deixa de pedir |
|---|---|---|
| Claude | API de uso (`api.anthropic.com`), de 120 em 120 s; transcripts locais | ecrã desligado, Mac a dormir ou bloqueado. A ilha fechada mostra sempre a percentagem |
| Custo | registos locais, de 5 em 5 min (sem rede) | `costEnabled` desligado; ecrã desligado ou bloqueado |
| GitHub | `gh api`, de 120 em 120 s (30 s com CI a correr num PR teu) | GitHub desligado; ecrã desligado ou bloqueado. Os avisos (review pedida, CI falhado, conflitos) não têm interruptor, por isso esconder blocos não o para |
| Jira | API REST, de 180 em 180 s | Jira desligado; ecrã desligado ou bloqueado; ou sem nada que o use (abaixo) |
| Música | AppleScript e Now Playing (local) | ecrã desligado ou bloqueado; com a ilha fechada lê de 30 em 30 s |
| Gist / OneDrive | histórico de avisos e definições | cópia em «Só neste Mac»; ecrã desligado ou bloqueado |

O Jira fica parado quando se juntam estas três condições (`JiraDemand`): os cards Jira, Sprint, Backlog e Git escondidos (ou Sprint e Backlog desligados nas Definições), o estilo Camadas e os avisos do Jira desligados. O card Git conta porque a barra de aprovação dos PRs usa a label `2nd_review` da task. Enquanto parado, guarda o que já leu e verifica a cada 15 s, sem rede, se algo passou a precisar dele; «Atualizar agora» faz sempre uma leitura.

## Features por bloco

1. **Claude (uso)** — medidor de sessão (5h) e semana, previsão de esgotamento, estimativa local, histórico.
2. **Custo e tokens** — hoje / 7 d / 14 d / total, por família de modelo.
3. **Pull requests (GitHub)** — meus, a rever, alterações detetadas, silenciar.
4. **Jira** (só leitura: a app nunca cria, edita, transita nem comenta nada no Jira; só faz consultas `GET`, e o cliente recusa qualquer outro método) — card "Sprint atual", card "Backlog" (backlog da equipa por sprint) e, abaixo deles, o card "Jira" com "As minhas tasks" e "Aprovações".
   - Com uma sprint ativa (e o card ligado em Definições → Cards) existe o card «Sprint atual» (`IslandBlock.sprint`), com fundo azul da marca e contorno fino (`blockCard(active:)`). Mostra a sprint ativa de cada **stream** (board scrum do Jira): `jiraSprintBoards` guarda os ids escolhidos nas Definições, que lista os boards pelo nome (`GET /rest/agile/1.0/board?type=scrum`, só leitura). Sem nenhum escolhido, usa as streams das sprints onde já tive tasks (`assignee was currentUser()`); um diretor escolhe todas as que quer ver. Com uma sprint, o título é «SPRINT - nome» com a barra de tempo; com várias, «Sprints atuais» e uma secção por sprint («nome · tempo restante», e «nome · Aprovações»). Uma sprint continua «ativa» até ser fechada no Jira, mesmo depois do fim planeado, e é essa que se mostra (por board, a que começou mais tarde). Lista as tasks dessas sprints (por id, `cf[N] in (…)`) que são ou **já foram minhas** (`assignee was currentUser()`), para seguir o estado até ao fim mesmo depois de passarem a outro responsável (teste, revisão); as concluídas (statusCategory Done) não aparecem; as minhas vêm primeiro, o dono atual aparece na tag. As aprovações de tasks de uma sprint mostrada ficam nesse card. Não gera alertas. O card «Jira» (minhas tasks + aprovações) já não tem o estilo da sprint. Não há secção «Fora da Sprint»: as tasks e os PRs ficam todos nas listas normais (o que não está na sprint ativa vê-se no card Backlog).
5. **Música** — Spotify, Música e Now Playing do sistema.
6. **Foco (Pomodoro)**.
7. **Atalhos de desenvolvimento** — atalhos de apps no rodapé.
8. **Avisos** — canais, não incomodar, histórico.
9. **Resumo do dia e gráfico de eventos do dia**.
10. **Layout e aparência**, barra de menu, atalho global.

Blocos disponíveis no layout: Claude, Pull requests, Sprint atual, Backlog, Jira, Foco, Histórico, Música, Avisos recentes, Resumo do dia, Gráfico de eventos do dia.

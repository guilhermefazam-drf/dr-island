# Jira

*[← Índice das funcionalidades](../features.md)*

**Ligação**
- API REST v3 `rest/api/3/search/jql`, Basic auth email:token. Site "empresa.atlassian.net" ou URL (só https; HTTP rejeitado).
- Token API no Keychain (serviço `com.fazam.token-island`, conta `jira-api-token`); nunca em UserDefaults, ficheiros ou logs. Token em memória (cache) para não bater no Keychain; lido fora da main thread.
- Botão "Testar" (`/myself`). Desligado por defeito.

**Tasks**
- JQL (editável): `assignee = currentUser() AND statusCategory != Done ORDER BY priority DESC, updated DESC`.
- Máx. tasks 1–20 (default 20; a API suporta até 50).
- Refresh default 180s (60–900); backoff até 900s; mantém a última lista em erro.
- Sem nada que use o Jira, não há leituras (`JiraDemand`): com os cards Jira, Sprint, Backlog e Git escondidos (ou Sprint/Backlog desligados), o estilo Camadas e os avisos do Jira desligados, a app guarda o que já leu e só volta a ver a cada 15 s se algo passou a precisar dele (sem pedido). «Atualizar agora» lê uma vez na mesma. O GitHub e o Claude leem sempre: os avisos de review pedida, CI falhado e conflitos não se desligam, e a ilha fechada mostra o Claude.
- Estados: disabled, notConfigured, loading, ok, unauthorized, invalidSite, offline, rateLimited, error(code).

**Ordenação**: as bloqueadas saem para a sua própria lista (no topo do card Jira, no fim do card da sprint; ver **Bloqueadas**); dentro de cada lista (Bloqueadas, Restantes, Aprovações; e, no card da sprint, primeiro as minhas e depois as que passei a outros), Sprint Goal primeiro (label `Sprint_Goal`, qualquer capitalização, tolera `-`/`_`/espaço; interruptor «Sprint Goal sempre primeiro», chave `jiraSprintGoalFirst`, default ligado) e depois a ordem escolhida em Definições → Jira → «Ordenar tasks por» (`JiraTaskSort`, chave `jiraSort`), mantendo a ordem do JQL nos empates:
- **Prioridade** (default): da mais alta para a mais baixa (Blocker/Urgente → Highest/Critical/Muito alta → High/Major/Alta → Medium/Média → Low/Minor/Baixa → Lowest/Trivial/Muito baixa; sem prioridade ou nome desconhecido conta como Medium); em empate, a última atualizada primeiro.
- **Ordem do board**: o rank do Jira (a ordem em que a equipa arrasta as tasks no board); o campo Rank (`gh-lexo-rank`) é descoberto na mesma leitura de `/rest/api/3/field` que dá o Sprint e os story points; sem rank, a task fica no fim.
- **Estado**: em curso, depois por fazer, depois as que esperam por outros (estado em curso cujo nome tem review, revis, test, QA, valida, aprov/aprova, homolog); em empate, pela prioridade.
- **Atualizadas recentemente**: o campo `updated`, a mais recente primeiro.
O Backlog não muda (fica na ordem do board). Sprint goal sem tag: a estrela amarela (★) fica no lugar do ícone do tipo (a dica diz «Sprint goal · <tipo>») e a linha tem fundo amarelo. O ícone de bloqueio ganha à estrela e a estrela ganha ao tipo.

**Tipo de issue**: cada task mostra um ícone do tipo antes da chave (`issuetype`): bug = joaninha vermelha (só o ícone; o fundo vermelho da linha é para tasks bloqueadas), feature/story/melhoria = faíscas verdes, task = quadrado azul, epic = raio roxo, subtask = seta cinzenta; tipos desconhecidos não levam ícone. Uma task bloqueada ou sprint goal mostra esse ícone em vez do do tipo. Tolera maiúsculas, acentos e nomes em português (`JiraIssueKind`).

**Sem tasks repetidas** (`SprintCardTasks`, DrIslandCore): com o card Sprint visível, as minhas tasks que ele lista (bloqueadas incluídas) não aparecem no card Jira, que mostra só as de fora da sprint; os números do card e das abas contam só essas. Se não sobrar nenhuma task, aprovação ou mensagem de erro, o card Jira não aparece. Conta o que o card Sprint leu e mostra mesmo: se a leitura da sprint falhar, ou com o card desligado ou escondido em «Editar», as tasks (e as aprovações da sprint) ficam no card Jira. O número «Jira» do Bento e o menu continuam a contar todas.

**Bloqueadas**: uma task está bloqueada (`JiraTask.isBlocked`) quando não está concluída e tem a flag do Jira (campo `customfield_10006`) ou um estado cujo nome contém «block», «bloque» ou «imped» (sem distinguir maiúsculas nem acentos: Blocked, Bloqueado/a, Impedido/a). No card Jira (lista «Tasks») e no card da sprint («As minhas»), as bloqueadas saem da lista normal para uma lista própria, «Bloqueadas · N», com título vermelho e ícone de aviso, separada por uma linha: no topo do card Jira e **no fim** do card da sprint (depois de «As minhas» e «Aprovações»); a lista de baixo passa a chamar-se «Restantes · N» no card Jira (sem bloqueadas, o card fica como antes, sem títulos). Cada lista tem o seu «+N mais». O fundo da linha segue esta ordem: alerta por ver, depois bloqueada (vermelho), depois sprint goal (amarelo). A linha bloqueada não leva tag de estado e, no lugar do ícone do tipo, tem o ícone de bloqueio (🚫 vermelho; a dica diz «Bloqueada · <estado> · <tipo>»).

**Bloco "Aprovações"** (`jiraApproverEnabled`, default ligado)
- Tasks onde sou approver, via campo custom "Approvers" `customfield_10127`. JQL default: `cf[10127] = currentUser() AND statusCategory != Done ORDER BY updated DESC`.
- O antigo `approver = currentUser()…` é migrado automaticamente (`approver` não é campo JQL neste Jira).
- Independente da leitura principal: se falhar, mantém a última lista e marca erro sem esconder as tasks próprias.
- Tasks já anunciadas na lista própria não são anunciadas duas vezes.
- Tasks bloqueadas (`isBlocked`) não aparecem em Aprovações nem contam nas aprovações (cards, KPI, menu): já foram aprovadas e só esperam por outra coisa. Passam para a lista «Bloqueadas», com o avatar do responsável: no card da sprint se forem de uma sprint mostrada, senão no card Jira.

**Card "Backlog"** (`jiraBacklogEnabled`, default ligado; bloco próprio no layout, `IslandBlock.backlog`)
- Backlog da equipa, como a vista Backlog do Jira: uma lista por cada sprint futura (ordenadas pela data de início; sem data vão para o fim, por id) e, no fim, "Backlog" com as tasks sem sprint futura. Grupos vazios não aparecem. A sprint ativa não entra (tem o seu próprio bloco).
- JQL default: `project = <PROJ> AND statusCategory != Done AND (sprint is EMPTY OR sprint in futureSprints()) ORDER BY rank`. Projeto em `jiraBacklogProject`; vazio = o prefixo de chave mais comum nas minhas tasks. `jiraBacklogJQL` preenchido substitui o default. Sem projeto: "Indica o projeto do backlog nas Definições".
- O grupo vem do campo Sprint (auto-descoberto): sprint com `state == future` (a mais cedo se houver várias). Ordem do JQL (rank) mantida dentro de cada grupo.
- Lê até 100 tasks (2 páginas de 50, `nextPageToken`); havendo mais, nota "Só as primeiras 100 tasks do backlog".
- Cada grupo mostra 4 tasks com "+N mais" / "mostrar menos" (até 8 expandidas). Título do grupo: "<sprint> · N".
- Lido no mesmo ciclo que o resto do Jira mas à parte: se falhar mantém os últimos grupos ("Jira: JQL do backlog inválido" se nunca leu). Não gera alertas.

**Linha**
- Em Normal, duas linhas: o ícone (bloqueio 🚫, senão sprint goal ★, senão o tipo) e o resumo; por baixo, a chave, os story points, o PR ligado, o ícone de prioridade, o estado (não nas bloqueadas) e o aviso por ver. No fim, a marca de dono (ver [Marca de dono nas linhas](./row-owner-badge.md)). Em Compacto, tudo numa linha: ícone, chave, resumo, prioridade, aviso, story points, PR ligado, estado e dono. Clique abre `/browse/<KEY>`. O tipo, a prioridade e o responsável não vão por extenso: os ícones e o avatar já os mostram, e as dicas dão os nomes.
- **PR ligado** (`LinkedPullRequests`, DrIslandCore; `LinkedPRBadge`): uma task cuja chave aparece no título de um PR aberto (meus ou a rever) mostra, antes da tag de estado, o ícone de PR e o número («#1482»; com vários, «2 PRs»). A cor é a do pior estado entre eles: CI falhou a vermelho, alterações pedidas ou CI a correr a âmbar, à espera de review em cinzento, aprovado (pela regra da equipa, ver Regra de aprovação) a verde. A dica lista cada PR com o estado e o título; clicar no ícone abre o PR (o primeiro, com vários), o resto da linha abre a task. Vale para todos os cards de tasks (Jira, Sprint, Backlog); no card Jira pode ser escondido nas opções da linha. Sem leitura nova ao Jira nem ao GitHub: usa os PRs já lidos.
- **O que a linha mostra nos cards Jira e Sprint** (Definições → Jira → «Linhas dos cards Jira e Sprint»): modelo «Simples» (ícone, chave, estado, responsável), «Completo» (tudo, com prioridade, story points e PR ligado; default) ou «Personalizado», com um interruptor por elemento (ícone, chave, prioridade, story points, PR ligado, estado, responsável); mudar um interruptor passa a «Personalizado», ou ao modelo que passe a coincidir (`JiraRowTemplate`, `JiraRowOptions`, DrIslandCore; chaves `jiraRowTemplate` e `jiraRowCustom`). Vale para todas as listas dos cards Jira (Bloqueadas, Restantes, Aprovações) e Sprint (As minhas, Aprovações, Bloqueadas); as tasks da sprint também trazem os story points. O Backlog fica sempre como está, sem story points (mas com o PR ligado).
- **Story points**: o campo descobre-se pelo nome («Story Points» ou «Story point estimate») na mesma leitura de `/rest/api/3/field` que dá o campo Sprint, uma vez por execução (e de novo quando o token muda), e é pedido nas leituras das tasks próprias e das aprovações. Aparece antes do estado, em texto discreto (em Compacto, numa pill): «3 pts», «1 pt», «0,5 pts» (`StoryPointsLabel`); tasks sem estimativa não mostram nada.
- Os campos pedidos à API passam a incluir `assignee`; `JiraTask.assignee` = displayName do responsável. O app lê o nome da própria conta uma vez (`/myself`, guardado em `JiraStore.myName`) e a task é "minha" quando coincide.
- Prioridade: Highest/Blocker/Critical vermelho (⌃⌃); High/Major laranja (⌃); Low/Minor e Lowest/Trivial azul-petróleo (⌄).

**Alertas Jira** (mesmos canais que os PRs; `alertJira` default ligado): task nova, mudança de estado ("passou a «X»"), novo comentário (só se for de outra pessoa), aprovadores alterados/removidos. A 1ª leitura é só baseline.
- Comentários próprios não avisam: `JiraTask.commentAuthors` (displayName dos autores em `fields.comment.comments`) é comparado com o nome da conta (`JiraStore.myName`, lido antes da comparação); guarda-se `JiraFingerprint.ownCommentCount` e a comparação é `JiraDiff.changes(from:to:me:)`.

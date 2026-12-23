# Pull Requests — GitHub

*[← Índice das funcionalidades](../features.md)*

**Fonte**
- CLI `gh` já autenticado (a app não usa tokens). Procura em `/opt/homebrew/bin`, `/usr/local/bin`, `/usr/bin` ou caminho manual; `gh api graphql` com PATH fixo.
- Erros: `notInstalled`, `notAuthenticated`, `failed(msg)`, `invalidResponse`.

**Listas**
- "Os meus PRs": `author:@me`.
- "A rever": `review-requested:@me` + `reviewed-by:@me -author:@me`. Um PR em que o utilizador foi marcado como revisor fica na lista **até ele aprovar**: mesmo que só tenha comentado, que a review tenha sido descartada ou que tenha pedido alterações. Depois de aprovado sai; volta se o review for pedido de novo. Quem só comenta sem ter sido pedido (ou é só mencionado) não o vê na lista. «Ter sido pedido» lê-se dos eventos `ReviewRequestedEvent` do PR (pedidos feitos à própria pessoa, não a uma equipa; últimos 30).
- Menções: `mentions:@me`, só para alertas, nunca listadas.
- Merged do utilizador: últimos 10, só para distinguir merged de fechado. Um PR meu que ainda venha na pesquisa de abertos já com o estado `MERGED` também conta como merged.
- Filtros: `is:pr is:open archived:false sort:updated-desc`. Âmbito opcional por org ou org/repo, separados por vírgula (caracteres válidos: letras, números, `.`, `_`, `-`).
- Limite 1–50 (default 20; 10 nas menções/merged).
- Só PRs com `state` OPEN (o índice de pesquisa atrasa-se).

**Campos**
- CI: SUCCESS → passing; FAILURE/ERROR → failing; PENDING/EXPECTED → pending; resto none.
- Review, rascunho, nº de comentários.
- Conflitos: `mergeable` CONFLICTING; se UNKNOWN mantém o último estado conhecido para não oscilar.
- Autor: a consulta GraphQL pede `author { login ... on User { name } }` em cada PR e `viewer{login}` sempre. `PullRequest.author` = nome (ou login se não houver nome); `PullRequest.isMine` = é PR meu (role authored ou login do autor == viewer).

> [!important] Regra de aprovação da equipa
> Um PR só conta como "aprovado" com uma aprovação do **CodeRabbit** (login a começar por "coderabbit") **e** **1 pessoa**, ou **2 pessoas** quando a task do Jira (pela chave no título do PR) tem a label **`2nd_review`** (`ApprovalRule`, DrIslandCore). O `reviewDecision` do GitHub (1 aprovação chega) não é fiável para isto.
> - O parser guarda as contagens de cada PR (`ApprovalTally`: pessoas que aprovaram, o utilizador incluído; CodeRabbit; decisão do GitHub) a partir da review mais recente de cada pessoa (`latestOpinionatedReviews`), contando pessoas distintas, e calcula com a barra por omissão (1).
> - As tasks com `2nd_review` vêm de uma leitura própria no ciclo do Jira (JQL `labels = "2nd_review"`, só leitura; são poucas, por isso lê-as todas em vez de uma lista de chaves). As chaves ficam guardadas (UserDefaults `jiraSecondReviewKeys`) para um PR lido antes do Jira não parecer aprovado com uma pessoa a menos; uma falha mantém as últimas. O `PullRequestStore` aplica a barra (`requiringApprovals`) antes de comparar com a leitura anterior, por isso o aviso «PR aprovado» já usa a barra certa; quando o Jira traz chaves novas, a lista é recalculada logo e o aviso sai na leitura seguinte. Com o Jira desligado, todas as tasks pedem 1 pessoa.
> - O CodeRabbit conta à parte e não entra nas aprovações de pessoas.
> - Na linha do PR, no início: o coelho do CodeRabbit na cor do CI (cheio quando aprovou, contorno quando falta; ver «Ícone de verificação»). O ícone da review e «N/M», pessoas que aprovaram sobre as necessárias (verde quando chega; vazio nos drafts), ficam por baixo do título, a seguir ao número; em Compacto vêm logo a seguir ao coelho, com largura fixa, para as chaves ficarem alinhadas. A dica diz quantas faltam, se é por `2nd_review` e quem aprovou.
> - `CHANGES_REQUESTED` do GitHub continua a ganhar (é a única dependência do `reviewDecision`).
> - Sem cumprir a barra → `reviewRequired`; cumprida, mesmo com `reviewDecision` vazio → aprovado.

**PRs "a rever"**
- O estado mostrado é o veredito do próprio utilizador (approved/changesRequested); `teamReview` guarda o estado global.
- Nas linhas de revisão, a etiqueta e o ícone refletem a barra da equipa, não só o veredito do utilizador: se o utilizador aprovou mas `teamReview` != approved, a linha mostra a etiqueta azul "aprovaste" e um visto cinzento (dica "Aprovaste; faltam aprovações"); "falta merge" verde e selo verde só quando `teamReview == approved`.
- **Falta merge**: um PR aprovado pela barra da equipa que ainda está aberto mostra a etiqueta verde «falta merge», nos meus (se não houver CI a falhar, conflitos ou alterações pedidas, que ganham; nunca nos drafts) e nos que reviso. Na linha da task do Jira, o PR ligado fica verde com a dica «aprovado, falta merge». Nas listas de PRs (meus e a rever) estes PRs vão para o fim, mantendo a ordem entre si (`PullRequestOrder.mergeLast`, regra em `PullRequest.awaitsMerge`), e o limite de linhas corta-os primeiro.
- **Ícone de verificação**: o primeiro ícone da linha junta o CI e o CodeRabbit (a review dele é um dos checks): um coelho na cor do CI (verde a passar, âmbar a correr, vermelho falhou, cinzento sem CI), cheio quando o CodeRabbit aprovou e só com contorno enquanto não aprovou; a dica diz os dois. O ícone da review e «N/M» das pessoas vêm depois do número, por baixo do título (em Compacto, logo a seguir ao coelho).
- **CodeRabbit com reparos**: quando a última review do CodeRabbit pede alterações (CHANGES_REQUESTED) ou há threads de review abertas por ele ainda por resolver (`ApprovalTally.codeRabbitFlagged`), o coelho fica vermelho e cheio, e a linha toda fica pintada de vermelho, à frente da cor de um aviso por ver (a tag do aviso mantém-se). A dica diz «CodeRabbit pediu alterações» e/ou «N comentários do CodeRabbit por resolver». Volta ao normal quando as threads são resolvidas e o CodeRabbit deixa de pedir alterações. Não se aplica a drafts.
- PRs já revistos e ainda sem aprovação do utilizador, sem pedido pendente, continuam listados (`reviewPending=false`) e não geram "novo review" até o review ser pedido de novo. Os aprovados saem sem aviso de fechado (`unlistedOpenIDs`) e deixam de gerar avisos («PR aprovado», «novos commits», comentários).

**Atenção (ponto/cor)**: só PRs próprios. Crítico se o CI falha; aviso se há alterações pedidas ou conflitos. PRs silenciados não acendem o ponto.

**Resposta truncada**: se a lista própria/a rever estava não-vazia e vem vazia (200 com lista vazia), repete até 3× com 2s de intervalo antes de acreditar. A pesquisa dos reviews pedidos é vista à parte da dos PRs já revistos: se havia pedidos pendentes e não vem nenhum, também repete.

**Refresh**: default 120s (60–600). Em erro mantém o último snapshot; problemas de setup repetem em ≤30s; enquanto um PR teu tem o CI a correr, lê de 30 em 30 s (`ciRunningRefresh`); outros com backoff até 900s. Desligar GitHub limpa a lista.

**UI**
- Linha por PR: ícone de CI, aviso de conflitos, ícone de review, `#n`, título, tag (alteração não vista ou motivo de atenção), "draft", e no fim a marca de dono (ver [Marca de dono nas linhas](./row-owner-badge.md)).
- Clique abre no navegador. Controlos "+N mais / mostrar menos" e "+N não listados".
- Botão direito: Abrir no navegador, Copiar link, Abrir o CI com falha (`/checks`), silenciar PR (1 hora / 1 dia / até eu reativar), silenciar repositório (1 dia / até reativar), Reativar avisos.

**Alterações detetadas**
- Baseline de "fingerprints" guardada em UserDefaults (apanha mudanças com a app fechada). A 1ª leitura é só baseline e não avisa; só leituras bem-sucedidas comparam.

| Evento | Regra |
|---|---|
| novo review | PR novo em "a rever" com pedido pendente; também quando o review é pedido **de novo** num PR que já reviste (o pedido volta a ficar pendente, `PRFingerprint.reviewPending`), e quando um PR onde só eras mencionado passa a pedir o teu review |
| novo PR (`prOpened`, «GIT - PR aberto: #123») | PR meu que não estava na leitura anterior e foi aberto depois dela (`createdAt`, com 10 min de folga para o atraso da pesquisa do GitHub); um PR mais antigo que só entrou na lista (outro filtro ou conta, ou estava além do limite) não avisa; na mesma leitura avisa também, se for o caso, «CI a correr» (com `alertCIStarted`), «CI falhou» e «Conflitos» |
| menção | PR onde fui mencionado |
| novo comentário | sobem os comentários dos OUTROS (total − meus); os meus não avisam; em todos os PRs (meus, a rever e menções). Num PR meu, quando a subida vem com threads novas do CodeRabbit, avisa só «CodeRabbit» (abaixo). Ver nota abaixo |
| CodeRabbit (`codeRabbit`, tag "CodeRabbit", vermelho) | só PRs próprios: a última review do CodeRabbit passa a CHANGES_REQUESTED («GIT - CodeRabbit pediu alterações: #123», em vez do «Alterações pedidas» genérico) ou sobem as threads abertas por ele por resolver («GIT - CodeRabbit deixou 2 comentários: #123», em vez do «Novo comentário»). Guardado em `PRFingerprint.codeRabbitRejected/codeRabbitThreads`; caches antigos não avisam na 1.ª leitura |
| novos commits (`newCommits`) | PRs a rever onde já deste o teu veredicto (pediste alterações, ou aprovaste e o review foi pedido de novo): muda o último commit (`commits(last:1){commit{oid}}`, `PRFingerprint.headCommit`). Antes do teu veredicto os pushes não avisam |
| aprovado (PR a rever) | PR a rever que fica aprovado pela barra da equipa («falta merge»): «PR aprovado: #123» (`PRFingerprint.teamReview`) |
| CI a correr / CI falhou / CI passou / aprovado / alterações pedidas / conflitos | só PRs próprios; «CI a correr» só com `alertCIStarted` (Definições → O que avisar, default desligado: dispara a cada push). Um push novo (muda o último commit) volta a avisar o estado do CI mesmo que seja igual ao anterior, para não perder um CI que começa e acaba entre duas leituras |
| review aprovou (`reviewApproved`, tag "aprovou") | só PRs próprios: cada nova aprovação de uma pessoa avisa com quem aprovou: "GIT - Ana Silva aprovou #123". A do CodeRabbit também avisa, como "GIT - CodeRabbit aprovou #123" (`PRFingerprint.codeRabbitApproved`), embora não entre na lista de aprovadores nem nos avatares (várias na mesma leitura juntam-se: "Ana Silva, Rui Costa aprovou #123"). Os nomes (ou o login, sem nome) vêm de `latestOpinionatedReviews` com estado APPROVED, sem o próprio utilizador (`PullRequest.approvers`, guardados em `PRFingerprint.approvers`). A aprovação que completa a barra (2 humanos + CodeRabbit) só mostra "PR aprovado". Cada pessoa só avisa **uma vez por PR**: a impressão digital guarda todos os que já foram anunciados e não os esquece enquanto o PR estiver na lista (`PullRequestDiff.fingerprints(of:keeping:)`), por isso uma aprovação descartada por um push novo, ou que falte numa leitura, e depois volte, não avisa de novo. Retirar uma aprovação não avisa; caches de versões antigas (sem aprovadores) não avisam na 1.ª leitura |
| merged | PR sai da lista, é meu e está nos merged recentes; a mensagem inclui o título do PR (guardado na fingerprint): "GIT - PR merged: #123 Título" |
| left (de outra pessoa) | a mensagem junta as iniciais de quem abriu o PR (guardadas na fingerprint): "GIT - PR #123 de LC foi aceito"; sem iniciais (PRs meus fechados sem merge, ou guardados por versões antigas): "GIT - PR #123 saiu da lista" |
| fechado/left | PR sai da lista; só reportado se `alertOnClose`; PRs revistos ou aprovados ainda abertos não contam como fechados; menções não reportam saída |

> [!info] Contagem de comentários (só de outros)
> - `totalCommentsCount` = comentários da conversa + comentários inline (review threads) + corpos de reviews não vazios (confirmado no PR 2493: 1+4+1=6).
> - A consulta pede os autores: `comments(last: 30)`, `reviews(last: 30){author body}`, `reviewThreads(last: 30){comments(first: 10)}`.
> - O app conta os do utilizador em `PullRequest.ownCommentCount` (função `ownComments`) e guarda-o na impressão digital (`PRFingerprint.ownCommentCount`). Só há "novo comentário" quando sobem os comentários dos outros (total − meus).
> - Caches antigos sem a contagem própria tratam-na como 0, sem alertas falsos.

**Silenciar**
- `PRMute` por PR (`pr:<url>`) ou repositório (`repo:owner/name`), com prazo ou permanente. Expirados são removidos. Geridos em Definições → Avisos.

**Tons/cores**

| Tom | Eventos |
|---|---|
| crítico | CI falhou, CodeRabbit, offline |
| aviso | alterações pedidas, conflitos |
| info | review pedido, CI a correr, comentário, menção, novos commits, Jira, resumo |
| sucesso | aprovado, review aprovou, CI passou, merged, online, nova sessão do Claude |
| neutro | fechado |

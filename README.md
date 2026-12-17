# Dr Island

Central de controlo do dia de trabalho, no notch do MacBook: mostra o uso do **Claude**, os teus **Pull Requests** (GitHub), as tasks e a sprint do **Jira**, música, temporizador de foco e atalhos de apps. Com o rato por cima do notch (ou com o atalho definido nas configurações Gerais), a ilha expande.

![A ilha aberta: Claude, foco, pull requests, sprint, música, eventos de hoje e avisos](docs/images/island-layers.png)

> As imagens deste guia usam dados fictícios. Para a lista completa de funcionalidades e regras, ver [docs/features.md](docs/features.md).

**Neste guia:** [Funcionalidades](#funcionalidades) · [Requisitos](#requisitos) · [Instalar](#instalar) · [Primeiros passos](#primeiros-passos) · [Configurar](#configurar) · [Usar a ilha](#a-ilha) · [Avisos](#avisos) · [Gestão da sprint](#gestão-da-sprint) · [Aparência](#aparência-e-movimento) · [Problemas comuns](#problemas-comuns)

## Funcionalidades

| Área | O que faz |
|---|---|
| [**Claude**](docs/features/claude-usage.md) | Uso da sessão (5 h) e da semana com previsão de quando esgota, histórico diário e custo estimado (hoje, 7 e 14 dias) por modelo, a partir dos registos locais do Claude Code. A borda do notch enche com o uso da sessão. |
| [**Custos e tokens**](docs/features/cost-and-tokens.md) | Estimativa por família de modelo, com tarifas configuráveis e intervalos de hoje, 7 dias, 14 dias e total. |
| [**Pull requests**](docs/features/github-pull-requests.md) | Os teus PRs e os que esperam o teu review, com estado do CI, aprovações, alterações pedidas, conflitos e comentários. Abrir, copiar o link ou silenciar um PR. |
| [**Jira**](docs/features/jira.md) (só leitura) | As tuas tasks, as que esperam a tua aprovação, a sprint ativa de cada stream com o tempo que falta e o backlog das próximas sprints. A app nunca cria, edita nem comenta nada no Jira. |
| [**Gestão da sprint**](docs/features/sprint-management.md) | Segunda página da ilha com % concluída, dias úteis, ritmo, bloqueadas, burndown com previsão, fluxo por estado, bugs das últimas 8 semanas e velocity. |
| [**Avisos**](docs/features/alerts.md) | Review pedido, CI passou/falhou, quem aprovou o teu PR, aprovado, alterações pedidas, conflitos, comentários, novidades no Jira e nova sessão do Claude, pela mini ilha, borda, animações, notificação do macOS e som. O aviso de CI a correr é opcional. Não incomodar, horário silencioso e histórico de 30 dias. |
| [**Resumo do dia**](docs/features/daily-summary-and-timeline.md) | Novidades desde o resumo anterior, anunciadas no máximo uma vez por dia depois da primeira leitura das fontes; resumo manual e linha do tempo dos eventos de hoje. |
| [**Música**](docs/features/music.md) | Spotify, Música e o que toca no browser, com capa, progresso e controlos. |
| [**Foco**](docs/features/focus-timer.md) | Temporizador Pomodoro com rondas, também visível na barra de menu. |
| [**Atalhos**](docs/features/shortcuts.md) | Dock de apps por baixo da ilha, com pasta opcional para abrir um projeto diretamente no editor. |
| [**Aparência**](docs/features/layout-and-appearance.md) | Estilos Camadas e Bento, quatro temas, tamanho Normal ou Compacto, 1 a 3 colunas, efeitos de abrir e fechar; respeita Reduzir movimento, Aumentar contraste e Reduzir transparência. |
| [**Sincronização**](docs/features/alerts.md) | Histórico de avisos no gist secreto do GitHub ou no OneDrive; as definições só são copiadas para o gist do GitHub. |

O [índice da documentação detalhada](docs/features.md) liga às páginas por funcionalidade, com regras, intervalos de leitura, valores por omissão e limitações conhecidas.

## Requisitos

- macOS 14 ou superior (funciona em ecrãs sem notch, com uma pílula no topo).
- Cada integração é opcional e só precisa do que está descrito abaixo.

| Integração | O que precisas |
|---|---|
| **Claude** | Claude Code instalado e com sessão iniciada neste Mac |
| **GitHub** | GitHub CLI (`gh`) instalado e autenticado |
| **Jira** | Site Jira Cloud, o teu email e um token de API |

## Instalar

Podes [descarregar o DMG da versão 1.0.0](https://github.com/guilhermefazam-drf/dr-island/raw/refs/heads/main/release/1.0.0/DrIsland-1.0.0.dmg) (se o repositório for privado, precisas de ter a sessão iniciada no GitHub) ou compilar a app a partir do código.

O DMG é ad-hoc assinado e não está notarizado. Na primeira abertura noutro Mac, clica com o botão direito na app e escolhe **Abrir**.

### Compilar a partir do código

Precisas do Git e do Xcode completo em `/Applications/Xcode.app` (as Command Line Tools, por si só, não incluem o plugin SwiftUI necessário):

```bash
git clone https://github.com/guilhermefazam-drf/dr-island.git
cd dr-island
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer scripts/install.sh
```

O script compila a app, fecha a versão que estiver aberta, instala-a em **Aplicações** e abre-a.

Para **atualizar**, dentro da pasta `dr-island`:

```bash
git pull && DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer scripts/install.sh
```

Em **Definições → Geral** podes ligar o arranque no login.

## Primeiros passos

Em cinco minutos, do zero à ilha a funcionar:

1. **Instala e abre** a app (ver acima). Aparece um ícone na barra de menu e uma borda fina à volta do notch.
2. **Passa o rato por cima do notch** (ou carrega em ⌃⌥I). A ilha abre; tira o rato e ela fecha.
3. **Claude:** se usas o Claude Code, o uso aparece logo. Se o Keychain pedir acesso, escolhe **Permitir sempre**.
4. **GitHub:** no terminal, `gh auth login`. Os teus PRs e os reviews pedidos aparecem depois da primeira leitura.
5. **Jira (opcional):** ícone da barra de menu → **Definições… → Jira**, cola o token e liga.
6. **Escolhe o que queres ver** em **Definições → Layout** (que cards, em quantas colunas) e **Definições → Aparência** (estilo e tema).

O ícone na barra de menu ![ícone na barra de menu](docs/images/menu-bar.png) dá acesso às Definições (⌘,), ao histórico de avisos, ao registo de erros e a sair da app.

## Configurar

Abre as **Definições** pelo ícone da barra de menu (⌘,).

### Claude

Não há nada a configurar. A app lê o token do Claude Code que já está no teu Keychain e mostra o uso da sessão (5 h) e da semana, com previsão de esgotamento. O custo estimado (hoje, 7 e 14 dias) vem dos registos locais do Claude Code.

- Se aparecer "sem credenciais", abre o Claude Code no terminal e faz `/login`.
- Se o Keychain pedir permissão, escolhe **Permitir sempre**.
- O custo é uma estimativa equivalente aos preços da API, não o valor real de uma subscrição do Claude.

### GitHub

A app usa o `gh`; não guarda tokens.

```bash
brew install gh
gh auth login
```

Em **Definições → GitHub** podes limitar a org/repositório (ex.: `doutorfinancas`). A app encontra o `gh` em `/opt/homebrew/bin`, `/usr/local/bin` ou `/usr/bin`; noutro sítio, indica o caminho nas Definições.

### Jira

Desligado por defeito. Em **Definições → Jira**:

1. Cria um token em <https://id.atlassian.com/manage-profile/security/api-tokens>.
2. Preenche **Site** (`empresa.atlassian.net`), **Email** (o da tua conta Atlassian) e cola o **token**. Fica guardado só no Keychain.
3. Carrega em **Testar** e liga o Jira.

As tasks vêm do JQL configurado (por omissão, as que estão atribuídas a ti e por concluir). A secção "Aprovações" usa o campo personalizado `customfield_10127` da instância da Doutor Finanças; noutra instância, ajusta o JQL nas Definições.

#### Sprint

Com o Jira ligado e **Sprint** ativa nas definições, aparece um bloco separado **Sprint atual** para cada stream escolhido. Mostra as tasks da sprint e o tempo restante; passa o rato sobre o indicador para ver as datas e o progresso. A app descobre sozinha o campo Sprint da tua instância. Uma sprint continua a ser considerada ativa até ser fechada no Jira, mesmo depois da data planeada.

- O bloco **Sprint atual** tem um fundo azul com contorno fino, para se distinguir dos outros cards.
- Em **Definições → Jira → Sprint** (ou **Conteúdo**) podes ligar ou desligar o bloco e escolher os streams. As listas normais de Jira e Git continuam disponíveis; o que está planeado para sprints futuras ou sem sprint aparece no card **Backlog**.

### Permissões do macOS

Nenhuma é obrigatória; sem elas, só a funcionalidade indicada fica de fora.

| Permissão | Para quê |
|---|---|
| **Automação** (Spotify, Música) | Ler e controlar o que está a tocar |
| **Acessibilidade** | Botões de play/pausa e faixa seguinte do leitor |
| **Acesso Total ao Disco** | Detetar o Focus do macOS e silenciar os avisos |
| **Notificações** | Avisos do macOS (só com a app instalada como `.app`) |

## A ilha

Uma borda à volta do notch enche à medida que gastas a sessão do Claude (fica vermelha sem internet). Com o rato por cima, ou com o atalho global (⌃⌥I por omissão, configurável em **Definições → Geral**), a ilha abre no ecrã onde está o rato.

No topo da ilha ficam a saudação e a data, o indicador **ao vivo** (verde com os dados a atualizar, vermelho «sem ligação» sem rede ou com o Claude offline) e três botões: **gráficos** (abre a página Gestão), **atualizar** e **definições**.

Cada bloco está num card próprio e pode ser organizado em 1 a 3 colunas em **Definições → Layout** ou arrastado no modo **Editar layout**:

![Ilha com tamanho Compacto, em duas colunas](docs/images/island-compact.png)

- **Claude** — uso da sessão e da semana, e histórico.
- **Git** — Os meus PRs e A rever; aparecem em abas quando ambas as listas estão ligadas e têm conteúdo. Menu de contexto para abrir, copiar o link ou silenciar um PR.
- **Jira** — As minhas tasks e Aprovações; aparecem em abas quando ambas as listas estão ligadas e têm conteúdo.
- **Música** — Spotify, Música e o que toca no browser.
- **Foco** — temporizador Pomodoro (também na barra de menu).
- **Avisos recentes**, **Resumo do dia** e **Linha do tempo** dos eventos de hoje.
- **Sprint** e **Backlog** — as tuas tasks da sprint ativa, as que esperam a tua aprovação e o que está planeado para a próxima sprint.

Exemplos de uso no dia a dia:

- **Antes de pedir review:** o PR mostra o estado do CI (✓, a correr ou falhou), conflitos e alterações pedidas. Clica numa linha para abrir no browser; botão direito para copiar o link ou silenciar o PR.
- **A meio da tarde:** o anel do Claude diz quanto da sessão de 5 h já gastaste e quando reinicia; a barra da semana tem um marcador do ritmo de utilização esperado até hoje.
- **Numa daily:** o card da sprint mostra as tuas tasks e o tempo que falta; as **bloqueadas** (flag do Jira ou estado «Blocked») aparecem separadas com o 🚫 — no fim do card da sprint e no topo do card Jira — incluindo as que esperavam a tua aprovação; o ⭐ marca as do *sprint goal* e o 🐞 os bugs.
- **Concentração:** inicia uma ronda de foco no card **Foco** (25 min por omissão); o tempo também aparece na barra de menu.

Por baixo das colunas fica o dock de **atalhos de apps** (Definições → Atalhos), com pasta opcional para abrir um projeto diretamente no editor.

### Avisos

Os avisos aparecem normalmente na **mini ilha**, por baixo do notch, durante alguns segundos. Se a ilha completa já estiver aberta, aparecem nela; sobre uma app em ecrã inteiro ficam retidos até o ecrã deixar de estar em ecrã inteiro (a menos que essa opção esteja ligada):

| | |
|---|---|
| ![CI falhou](docs/images/alert-ciFailed.png) | ![CI passou](docs/images/alert-ciPassed.png) |
| **CI falhou** no teu PR | **CI passou** |
| ![Alterações pedidas](docs/images/alert-changesRequested.png) | ![Conflitos](docs/images/alert-conflicts.png) |
| **Alterações pedidas** num review | **Conflitos** com a branch de destino |
| ![Novo review](docs/images/alert-reviewRequested.png) | ![Novo comentário](docs/images/alert-newComment.png) |
| Pediram o teu **review** | **Novo comentário** num PR teu |
| ![Review aprovou, com o avatar de quem aprovou](docs/images/alert-reviewApproved.png) | ![Aprovado, com confetti](docs/images/alert-approved.png) |
| Alguém **aprovou** o teu PR (cometa com faíscas e o avatar de quem aprovou) | PR **aprovado** por todos (com confetti) |
| ![Nova sessão do Claude](docs/images/alert-claudeSession.png) | |
| Começou uma **nova sessão** do Claude | |

Para ver cada aviso no teu Mac: **Definições → Avisos → Testar avisos** (cada clique mostra outro tipo), **Testar confetti** e **Testar aprovação de review**; **Definições → Claude → Testar animação de nova sessão**.

Quando algo muda (review pedido, CI, aprovação, comentário, conflito, nova task no Jira…), a ilha avisa pelos canais que escolheres em **Definições → Avisos**: pulso na borda, ponto azul, linha destacada, mini ilha, celebrações (confetti e o cometa da aprovação), notificação do macOS e som. Cada review que aprova um PR teu avisa com o nome de quem aprovou; quando o PR fica aprovado por todos (o CodeRabbit e 1 pessoa, ou 2 se a task do Jira tiver a label `2nd_review`), o aviso é «PR aprovado». Cada linha de PR começa por um coelho na cor do CI (cheio quando o CodeRabbit aprovou) e quantas pessoas já aprovaram das necessárias; aprovado e ainda aberto, diz «falta merge». O **Não incomodar** (manual, horário silencioso ou Focus do macOS) silencia o som e as notificações. O histórico dos últimos 30 dias está no menu da barra → **Histórico de avisos…** e em **Definições → Dia**, com cópia num gist secreto do GitHub (ou no OneDrive). Com o gist, as **definições** também vão para lá, sem o token do Jira: num Mac novo, basta ter o `gh` com a mesma conta para recuperar tudo.

O aviso **CI a correr** é opcional e vem desligado por omissão (**Definições → Avisos → O que avisar**). Quando ativado, avisa quando o CI de um PR teu começa; enquanto houver CI pendente num PR teu, a app consulta o GitHub até a cada 30 segundos para detetar quando passa ou falha.

O **resumo do dia** automático é verificado quando GitHub e Jira terminam a primeira leitura do dia, depois das 05:00. Se houver novidades desde o resumo anterior, a mini ilha anuncia-as; só é apresentado uma vez por dia. Também podes pedir um resumo manual do que mudou desde a última vez que viste a ilha.

### Gestão da sprint

Com o Jira ligado, passa para a segunda página da ilha (deslizar com dois dedos ou o ícone de gráfico no canto) para ver a **Gestão** da sprint de cada quadro: percentagem concluída, dias úteis que faltam, ritmo face ao ideal, tasks bloqueadas, burndown com previsão, fluxo por estado, bugs das últimas 8 semanas e velocity das últimas sprints. Muda entre **Pontos** e **Tasks** no canto superior direito.

![Página Gestão com burndown, fluxo, bugs e velocity](docs/images/management.png)

### Aparência e movimento

Em **Definições → Aparência** escolhes o estilo (**Camadas**, os teus blocos em colunas, ou **Bento**, com números grandes em cima (o do Claude mostra a sessão e a semana), as listas por baixo, os avisos numa faixa e a música no dock), o tema (Grafite, Meia-noite, Aurora ou Claro) e o tamanho: **Normal** ou **Compacto**, com cards mais pequenos e linhas de uma só linha. O tamanho também pode ter um atalho de teclado próprio. Também escolhes o efeito de abrir e fechar (Mola, Génio, Gota, Dissolver, Dobradiça, Fenda), a velocidade e a elasticidade, com pré-visualização.

![Estilo Bento: números grandes em cima e listas por baixo](docs/images/island-bento.png)

| Meia-noite | Aurora | Claro |
|---|---|---|
| ![Tema Meia-noite](docs/images/theme-midnight.png) | ![Tema Aurora](docs/images/theme-aurora.png) | ![Tema Claro](docs/images/theme-light.png) |

Com **Reduzir movimento** ligado no macOS (Definições do Sistema → Acessibilidade → Ecrã), a ilha usa um fade curto em vez dos efeitos, e o cometa, os brilhos, as faíscas, o confetti, o crescimento dos ícones do dock e o texto a deslizar ficam desligados. **Aumentar contraste** e **Reduzir transparência** também são respeitados.

## Problemas comuns

- **Os PRs não aparecem:** corre `gh auth status` no terminal.
- **Sem avisos do macOS:** a app tem de estar instalada como `.app` e com notificações permitidas.
- **Não incomodar com o Focus do macOS:** precisa de Acesso Total ao Disco.
- **O botão de pausa deixou de funcionar depois de uma build:** a assinatura ad-hoc mudou; volta a dar a permissão de Acessibilidade.
- **A sprint não aparece:** confirma que o Jira está ligado, que há uma sprint ativa e que **Definições → Jira → Sprint** está ligado; se falhar, o motivo fica no registo de erros.
- **Registo de erros:** menu da barra → **Registo de erros…**.

## Desenvolvimento

Swift Package sem projeto Xcode, com dois módulos:

- `DrIslandCore` — lógica pura e testada (clientes de API, deteção de alterações, custo, sprint, layout).
- `DrIsland` — a app em AppKit/SwiftUI (stores `@Observable`, painéis da ilha, Definições).

```bash
scripts/bundle.sh debug     # build de desenvolvimento (para se a compilação falhar)
scripts/dev.sh              # reconstrói e relança a app (dados demo) sempre que gravas um ficheiro
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test --filter SprintTests
```

- `swift build` simples falha por falta do plugin de macros do SwiftUI no SDK 27; o `scripts/bundle.sh` fixa o SDK 26 (muda com `SDKROOT_OVERRIDE`).
- A verificação estrita de concorrência está ligada: a build deve sair sem avisos.
- Para depurar: `DR_ISLAND_SNAPSHOT=<png>` grava um render da ilha, `DR_ISLAND_FAKE=0..1` força a % do Claude sem rede e `DR_ISLAND_COLLAPSED` mantém-na fechada; `DR_ISLAND_THEME`, `DR_ISLAND_DENSITY`, `DR_ISLAND_STYLE`, `DR_ISLAND_COLUMNS` e `DR_ISLAND_SNAPSHOT_DELAY` forçam o tema, o tamanho, o estilo, as colunas e o atraso do render.
- `DR_ISLAND_DEMO=1` preenche todos os cards com dados fictícios (sem rede, sem tocar nas tuas definições guardadas).
- **Iterar na interface:** `scripts/dev.sh` corre uma cópia de desenvolvimento (`.build/DrIsland-dev.app`, dados demo) e reconstrói-a e relança-a a cada alteração em `Sources/` ou `Packaging/`; aceita variáveis da app (`scripts/dev.sh DR_ISLAND_PAGE=management DR_ISLAND_FAKE_MANAGEMENT=1`) e `--real` para dados reais. Em alternativa, abre o `Package.swift` no Xcode: `Sources/DrIsland/Island/IslandPreviews.swift` tem previews da ilha aberta e fechada com dados demo.
- **Imagens deste README:** `scripts/screenshots.sh` faz a build, abre a app em modo demo em cada configuração (estilos, temas, cada tipo de aviso, Gestão), corta e guarda os PNG em `docs/images/`. Corre-o depois de mudar a interface.
- Cada tipo vive no seu ficheiro. Ao mudar comportamento, atualiza o [docs/features.md](docs/features.md).

# Dr Island

App nativa para macOS que transforma o notch do MacBook (ou uma pílula, em ecrãs sem notch) numa central de controlo do dia de trabalho: mostra o uso do **Claude**, os teus **Pull Requests** (GitHub), as tasks e a sprint do **Jira**, música, um temporizador de foco e atalhos de apps. Com o rato por cima do notch (ou com o atalho global, ⌃⌥I por omissão), a ilha expande.

Feita para a equipa de desenvolvimento da Doutor Finanças. A documentação detalhada de cada funcionalidade, com imagens, está em [docs/features.md](docs/features.md).

**Release atual: [1.3.0](https://github.com/guilhermefazam-drf/dr-island/releases/tag/v1.3.0)** (24 de dezembro de 2026) · [descarregar o DMG](https://github.com/guilhermefazam-drf/dr-island/releases/download/v1.3.0/DrIsland-1.3.0.dmg) · [o que mudou](CHANGELOG.md)

**Neste guia:** [Requisitos](#requisitos) · [Instalar](#instalar) · [Primeiros passos](#primeiros-passos) · [Funcionalidades](#funcionalidades) · [Configurar](#configurar) · [Usar a ilha](#usar-a-ilha) · [Problemas comuns](#problemas-comuns) · [Desenvolvimento](#desenvolvimento)

## Requisitos

- macOS 14 ou superior. Funciona em ecrãs sem notch, com uma pílula no topo. Em qualquer ecrã podes arrastar a ilha para outra borda.
- Para o DMG: um Mac com **Apple Silicon** (a app publicada não corre em Macs Intel).
- Cada integração é opcional:

| Integração | O que precisas |
|---|---|
| **Claude** | Claude Code instalado e com sessão iniciada neste Mac |
| **GitHub** | GitHub CLI (`gh`) instalado e autenticado |
| **Jira** | Site Jira Cloud, o teu email e um token de API |

## Instalar

### Com o DMG

1. Descarrega o DMG da [release mais recente](https://github.com/guilhermefazam-drf/dr-island/releases/latest).
2. Abre o DMG e arrasta a **DrIsland** para **Aplicações**.
3. A app não está notarizada pela Apple, por isso o macOS bloqueia a primeira abertura:
   - **macOS 15 ou superior:** tenta abrir, depois vai a **Definições do Sistema → Privacidade e segurança** e escolhe **Abrir mesmo assim**.
   - **macOS 14:** clica com o botão direito na app e escolhe **Abrir**.

### Compilar a partir do código

Traz o ramo `main`, que pode ter alterações ainda não publicadas (ver «Por publicar» no [CHANGELOG](CHANGELOG.md)).

Precisas do Git e das Command Line Tools (`xcode-select --install`) com o SDK do macOS 26; o Xcode completo não é preciso.

```bash
git clone https://github.com/guilhermefazam-drf/dr-island.git
cd dr-island
scripts/install.sh
```

O script compila a app, fecha a versão que estiver aberta, instala-a em **Aplicações** e abre-a.

Para **atualizar**, dentro da pasta `dr-island`:

```bash
git pull && scripts/install.sh
```

Depois de instalar, podes ligar **Definições → Geral → Abrir no login**.

## Primeiros passos

Em cinco minutos, do zero à ilha a funcionar:

1. **Instala e abre** a app (ver acima). Aparece um ícone na barra de menu e uma borda fina à volta do notch.
2. **Passa o rato por cima do notch** (ou carrega em ⌃⌥I). A ilha abre; tira o rato e ela fecha.
3. **Claude:** se usas o Claude Code, o uso aparece logo. Se o Keychain pedir acesso, escolhe **Permitir sempre**.
4. **GitHub:** no terminal, `gh auth login`. Os teus PRs e os reviews pedidos aparecem depois da primeira leitura.
5. **Jira (opcional):** ícone da barra de menu → **Definições… → Jira**, cola o token e liga.
6. **Escolhe o que queres ver** em **Definições → Cards** (que cards, em que ordem e em quantas colunas) e **Definições → Aparência** (estilo e tema).

O ícone na barra de menu dá acesso às Definições (⌘,), à atividade (o histórico de avisos), ao registo de erros e a sair da app.

## Funcionalidades

| Área | O que faz |
|---|---|
| [**Claude**](docs/features/claude-usage.md) | Uso da sessão (5 h) e da semana com previsão de quando esgota, histórico diário e custo estimado (hoje, 7 e 14 dias) por modelo, a partir dos registos locais do Claude Code. A borda do notch enche com o uso da sessão. |
| [**Custos e tokens**](docs/features/cost-and-tokens.md) | Estimativa por família de modelo, com tarifas configuráveis e intervalos de hoje, 7 dias, 14 dias e total. |
| [**Pull requests**](docs/features/github-pull-requests.md) | Os teus PRs e os que esperam o teu review (ficam na lista até aprovares), com estado do CI, aprovações, alterações pedidas, conflitos e comentários. Abrir, copiar o link ou silenciar um PR. |
| [**Jira**](docs/features/jira.md) (só leitura) | As tuas tasks, as que esperam a tua aprovação, a sprint ativa de cada stream com o tempo que falta e o backlog das próximas sprints. A app nunca cria, edita nem comenta nada no Jira. |
| [**Gestão da sprint**](docs/features/sprint-management.md) | Segunda página da ilha com % concluída, dias úteis, ritmo, bloqueadas, burndown com previsão, fluxo por estado, bugs das últimas 8 semanas e velocity. |
| [**Avisos**](docs/features/alerts.md) | Review pedido, CI passou/falhou, quem aprovou o teu PR, aprovado, alterações pedidas, conflitos, comentários, novidades no Jira e nova sessão do Claude, pela mini ilha, borda, animações, notificação do macOS e som. O aviso de CI a correr é opcional. Não incomodar, horário silencioso e histórico de 30 dias. |
| [**Resumo do dia**](docs/features/daily-summary-and-timeline.md) | Novidades desde o resumo anterior, anunciadas no máximo uma vez por dia depois da primeira leitura das fontes; resumo manual e gráfico dos eventos de hoje. |
| [**Música**](docs/features/music.md) | Spotify, Música e o que toca no browser, com capa, progresso e controlos. |
| [**Foco**](docs/features/focus-timer.md) | Temporizador Pomodoro com rondas, também visível na barra de menu. |
| [**Atalhos**](docs/features/shortcuts.md) | Atalhos de apps no rodapé da ilha, com pasta opcional para abrir um projeto diretamente no editor. |
| [**Aparência**](docs/features/layout-and-appearance.md) | Estilos Camadas e Bento, dois temas, tamanho Normal ou Compacto, 1 a 3 colunas, efeitos de abrir e fechar; respeita Reduzir movimento, Aumentar contraste e Reduzir transparência. |
| [**Sincronização**](docs/features/alerts.md) | Histórico de avisos no gist secreto do GitHub ou no OneDrive; as definições só são copiadas para o gist do GitHub. |

O [índice da documentação detalhada](docs/features.md) liga às páginas por funcionalidade, com regras, intervalos de leitura, valores por omissão e limitações conhecidas.

## Configurar

Abre as **Definições** pelo ícone da barra de menu (⌘,).

### Claude

Não há nada a configurar. A app lê o token do Claude Code que já está no teu Keychain e mostra o uso da sessão (5 h) e da semana, com previsão de esgotamento. O custo estimado (hoje, 7 e 14 dias) vem dos registos locais do Claude Code.

- Se aparecer "sem credenciais", abre o Claude Code no terminal e faz `/login`.
- Se o Keychain pedir permissão, escolhe **Permitir sempre**.
- O custo é uma estimativa equivalente aos preços da API, não o valor real de uma subscrição do Claude.

### GitHub

A app usa o `gh` com a tua sessão, só para leitura; não guarda tokens. A única escrita é o gist com o histórico e as definições, se a sincronização por gist estiver ligada.

```bash
brew install gh
gh auth login
```

Em **Definições → GitHub** podes limitar a org/repositório (ex.: `doutorfinancas`). A app encontra o `gh` em `/opt/homebrew/bin`, `/usr/local/bin` ou `/usr/bin`; noutro sítio, indica o caminho em **Avançado**, no fim da mesma página. Se faltar alguma coisa, o **Estado** diz o quê e dá o comando a correr.

### Jira

Desligado por defeito. Em **Definições → Jira**, ativa **Ligar ao Jira** e depois:

1. Cria um token em <https://id.atlassian.com/manage-profile/security/api-tokens>.
2. Preenche **Site** (`empresa.atlassian.net`), **Email** (o da tua conta Atlassian) e cola o **token**. Fica guardado só no Keychain.
3. Carrega em **Testar ligação**: o **Estado** passa a «Ligado».

As tasks vêm do JQL configurado (por omissão, as que estão atribuídas a ti e por concluir). A secção "Aprovações" usa o campo personalizado `customfield_10127` da instância da Doutor Finanças; noutra instância, ajusta o JQL em **Definições → Jira → Avançado**.

#### Sprint

Com o Jira ligado e o card **Sprint atual** ligado, aparece um bloco separado **Sprint atual** para cada stream escolhido. Mostra as tasks da sprint e o tempo restante; passa o rato sobre o indicador para ver as datas e o progresso. A app descobre sozinha o campo Sprint da tua instância. Uma sprint continua a ser considerada ativa até ser fechada no Jira, mesmo depois da data planeada.

- O bloco **Sprint atual** tem um fundo azul com contorno fino, para se distinguir dos outros cards.
- Em **Definições → Cards** ligas ou desligas o card; em **Definições → Jira → Sprints** escolhes os streams. Com ele desligado, as tasks da sprint voltam ao card Jira; o que está planeado para sprints futuras ou sem sprint aparece no card **Backlog**.

### Permissões do macOS

Nenhuma é obrigatória; sem elas, só a funcionalidade indicada fica de fora.

| Permissão | Para quê |
|---|---|
| **Automação** (Spotify, Música) | Ler e controlar o que está a tocar |
| **Acessibilidade** | Botões de play/pausa e faixa seguinte do leitor |
| **Acesso Total ao Disco** | Detetar o Focus do macOS e silenciar os avisos |
| **Notificações** | Avisos do macOS (só com a app instalada como `.app`) |

## Usar a ilha

Uma borda à volta do notch enche à medida que gastas a sessão do Claude (fica vermelha sem internet). Com o rato por cima, ou com o atalho global (⌃⌥I por omissão, configurável em **Definições → Geral**), a ilha abre no ecrã onde está o rato.

No topo da ilha ficam a saudação e a data e, à direita, três grupos: o indicador **ao vivo** (verde com os dados a atualizar, vermelho «sem ligação» sem rede ou com o Claude offline; numa ilha estreita é só o ponto), o **sino** dos avisos e, depois de um separador, os botões **gráficos** (abre a página Gestão), **editar layout**, **atualizar** e **definições**.

Cada bloco está num card próprio e pode ser organizado em 1 a 3 colunas em **Definições → Cards** ou arrastado no modo **Editar layout**:

- **Claude** — uso da sessão e da semana, e histórico. A linha «Semana» marca «redefinida» ou «promoção» quando for o caso; a dica mostra a semana por produto e os créditos de uso.
- **Git** — Os meus PRs e A rever; aparecem em abas quando ambas as listas estão ligadas e têm conteúdo. Um PR onde te pediram review fica em A rever até o aprovares, mesmo que já o tenhas comentado. Menu de contexto para abrir, copiar o link ou silenciar um PR.
- **Jira** — As minhas tasks e Aprovações; aparecem em abas quando ambas as listas estão ligadas e têm conteúdo. Com o card da sprint visível, mostra só as que estão fora da sprint (e não aparece se não houver nenhuma).
- **Música** — Spotify, Música e o que toca no browser. Enquanto toca, a ilha fechada mostra um botão de pausa à esquerda do notch.
- **Foco** — temporizador Pomodoro (também na barra de menu).
- **Gráfico de eventos do dia** (card «Hoje», desligado por omissão; liga em Definições → Cards) e **Resumo do dia**.
- **Avisos:** estão no sino do cabeçalho, nos dois temas. O número conta os de hoje por ler, a lista fecha ao clicar fora dela, e fechá-la marca-os como lidos.
- **Sprint** e **Backlog** — as tuas tasks da sprint ativa, as que esperam a tua aprovação e o que está planeado para a próxima sprint.

Exemplos de uso no dia a dia:

- **Antes de pedir review:** o PR mostra o estado do CI (✓, a correr ou falhou), conflitos e alterações pedidas. Clica numa linha para abrir no browser; botão direito para copiar o link ou silenciar o PR.
- **A meio da tarde:** o anel do Claude diz quanto da sessão de 5 h já gastaste e quando reinicia; a barra da semana tem um marcador do ritmo de utilização esperado até hoje.
- **Numa daily:** o card da sprint mostra as tuas tasks e o tempo que falta; as **bloqueadas** (flag do Jira ou estado «Blocked») aparecem separadas com o 🚫 — no fim do card da sprint ou, se forem de fora da sprint, no topo do card Jira — incluindo as que esperavam a tua aprovação; o ⭐ marca as do *sprint goal* e o 🐞 os bugs.
- **Concentração:** inicia uma ronda de foco no card **Foco** (25 min por omissão); o tempo também aparece na barra de menu.

Podes arrastar a ilha para qualquer borda do ecrã (no notch, com **⌘** carregado, porque sem ⌘ ela abre ao passar o rato): em cima ou em baixo fica uma barrinha com os números do dia (Claude, PRs, Jira, foco ou música) e abre numa faixa com os cards lado a lado; numa lateral fica uma coluna fina que abre num painel. Enquanto a arrastas, estica como uma gota de líquido e, ao pousar, achata-se contra a borda e ondula até assentar. A posição fica guardada por ecrã. Aí a ilha abre ao fim de um instante com o rato parado, ou com um clique.

![Barrinha no canto superior direito](docs/images/bar-top.png)

![Faixa aberta a partir de baixo](docs/images/strip-bottom.png)

No rodapé, à esquerda, ficam os **atalhos de apps** (Definições → Apps no rodapé), com pasta opcional para abrir um projeto diretamente no editor.

### Avisos

Quando algo muda (review pedido, CI, aprovação, comentário, conflito, novidade no Jira…), a ilha avisa pelos canais que escolheres em **Definições → Avisos**: pulso na borda, ponto azul, linha destacada, mini ilha, confetti, notificação do macOS e som. Na mesma página, em **O que avisar**, escolhes que acontecimentos contam.

**Onde aparecem**

- Na **mini ilha**, por baixo do notch, durante alguns segundos.
- Dentro da ilha, se já estiver aberta.
- Sobre uma app em ecrã inteiro ficam retidos até saíres do ecrã inteiro, a menos que ligues a opção para os mostrar.

**Aprovações**

- Um PR está **aprovado** com o CodeRabbit e 1 pessoa, ou 2 pessoas se a task do Jira tiver a label `2nd_review`.
- Cada aprovação num PR teu avisa com o nome de quem aprovou. A que completa a regra avisa «PR aprovado».
- Os PRs dividem-se em «Pendentes de aprovação» e «Falta merge»; quantos se leem escolhe-se em Definições → GitHub (1 a 50).
- Cada linha de PR mostra a task do Jira com o seu estado (clica para a abrir), um coelho na cor do CI (cheio quando o CodeRabbit aprovou) e um selo por cada aprovação pedida: verde quando já foi dada, apagado enquanto falta.

**Silêncio e histórico**

- **Não incomodar** (manual, horário silencioso ou Focus do macOS) corta o som e as notificações.
- O histórico dos últimos 30 dias está no menu da barra → **Atividade…**, que abre **Definições → Atividade**.
- Em **Definições → Geral → Cópia de segurança**, há cópia num gist secreto do GitHub ou no OneDrive. Só o gist leva também as **definições** (sem o token do Jira): num Mac novo, basta o `gh` com a mesma conta para as recuperar.

**CI a começar** vem desligado. Ligado, avisa quando o CI de um PR teu começa. Enquanto houver CI pendente num PR teu, a app consulta o GitHub de 30 em 30 segundos.

**Resumo do dia:** é calculado depois das 05:00, quando o GitHub e o Jira fizerem uma leitura com sucesso (uma fonte que falhe durante 30 min deixa de ser esperada), e é anunciado no máximo uma vez por dia, se houver novidades. Também o podes pedir à mão. Regras completas em [Resumo do dia](docs/features/daily-summary-and-timeline.md).

**Experimentar:** os botões de teste no fim de **Definições → Avisos** mostram cada aviso no teu Mac. Há imagens em [Avisos e alertas](docs/features/alerts.md).

### Gestão da sprint

Com o Jira ligado, passa para a segunda página da ilha (deslizar com dois dedos ou o ícone de gráfico no canto) para ver a **Gestão** da sprint de cada quadro: percentagem concluída, dias úteis que faltam, ritmo face ao ideal, tasks bloqueadas, burndown com previsão, fluxo por estado, bugs das últimas 8 semanas e velocity das últimas sprints. Muda entre **Pontos** e **Tasks** no canto superior direito.

### Aparência e movimento

Em **Definições → Aparência** escolhes o estilo (**Camadas**, os teus blocos em colunas, ou **Bento**, com números grandes em cima (o do Claude mostra a sessão e a semana), as listas por baixo e a música no rodapé), o tema (Clássico, o padrão, com as cores de sempre, ou Neutro, em cinzento com um só acento), o Liquid Glass (macOS 26+) e o tamanho: **Normal** ou **Compacto**, com cards mais pequenos e linhas de uma só linha. O tamanho também pode ter um atalho de teclado próprio, em **Definições → Geral**. Também escolhes o efeito de abrir e fechar (Mola, Génio, Gota, Dissolver, Dobradiça, Fenda), com pré-visualização; a velocidade e a elasticidade estão em **Avançado**.

Imagens dos estilos, dos temas e dos tamanhos em [Layout e aparência](docs/features/layout-and-appearance.md).

Com **Reduzir movimento** ligado no macOS (Definições do Sistema → Acessibilidade → Ecrã), a ilha usa um fade curto em vez dos efeitos, e o cometa, os brilhos, as faíscas, o confetti, o crescimento dos ícones e o texto a deslizar ficam desligados. **Aumentar contraste** e **Reduzir transparência** também são respeitados.

## Problemas comuns

- **Os PRs não aparecem:** corre `gh auth status` no terminal.
- **Sem avisos do macOS:** a app tem de estar instalada como `.app` e com notificações permitidas.
- **Não incomodar com o Focus do macOS:** precisa de Acesso Total ao Disco.
- **O botão de pausa deixou de funcionar depois de uma build:** a assinatura ad-hoc mudou; volta a dar a permissão de Acessibilidade.
- **A sprint não aparece:** confirma que o Jira está ligado, que há uma sprint ativa e que o card **Sprint atual** está ligado em **Definições → Cards**; se falhar, o motivo fica no registo de erros.
- **A ilha está no sítio errado:** menu da barra → **Repor ilha ao centro**, ou **Definições → Geral → Ecrãs → Repor ao centro** (ou **Repor no notch**) para um só ecrã.
- **Registo de erros:** menu da barra → **Registo de erros…**.

## Desenvolvimento

Swift Package sem projeto Xcode, com dois módulos:

- `DrIslandCore` — lógica pura e testada (clientes de API, deteção de alterações, custo, sprint, layout).
- `DrIsland` — a app em AppKit/SwiftUI (stores `@Observable`, painéis da ilha, Definições).

```bash
scripts/bundle.sh debug     # build de desenvolvimento (para se a compilação falhar)
scripts/dev.sh              # reconstrói e relança a app (dados demo) sempre que gravas um ficheiro
scripts/test.sh
scripts/test.sh --filter SprintTests
```

- `swift build` simples falha por falta do plugin de macros do SwiftUI no SDK 27; o `scripts/bundle.sh` fixa o SDK 26 (muda com `SDKROOT_OVERRIDE`).
- A verificação estrita de concorrência está ligada; a build mostra hoje alguns avisos de concorrência, não acrescentes novos.
- Para depurar: `DR_ISLAND_SNAPSHOT=<png>` grava um render da ilha, `DR_ISLAND_FAKE=0..1` força a % do Claude sem rede e `DR_ISLAND_COLLAPSED` mantém-na fechada; `DR_ISLAND_THEME`, `DR_ISLAND_DENSITY`, `DR_ISLAND_STYLE`, `DR_ISLAND_COLUMNS` e `DR_ISLAND_SNAPSHOT_DELAY` forçam o tema, o tamanho, o estilo, as colunas e o atraso do render; `DR_ISLAND_NO_SPLASH=1` salta o splash do arranque (o `dev.sh` e o `screenshots.sh` já o usam).
- `DR_ISLAND_DEMO=1` preenche todos os cards com dados fictícios (sem rede, sem tocar nas tuas definições guardadas).
- **Iterar na interface:** `scripts/dev.sh` corre uma cópia de desenvolvimento (`.build/DrIsland-dev.app`, dados demo) e reconstrói-a e relança-a a cada alteração em `Sources/` ou `Packaging/`; aceita variáveis da app (`scripts/dev.sh DR_ISLAND_PAGE=management DR_ISLAND_FAKE_MANAGEMENT=1`) e `--real` para dados reais. Em alternativa, abre o `Package.swift` no Xcode: `Sources/DrIsland/Island/IslandPreviews.swift` tem previews da ilha aberta e fechada com dados demo.
- **Imagens da documentação:** `scripts/screenshots.sh` faz a build, abre a app em modo demo em cada configuração (estilos, temas, cada tipo de aviso, Gestão), corta e guarda os PNG em `docs/images/`. Corre-o depois de mudar a interface.
- A organização das pastas e as convenções (um tipo por ficheiro, pastas por domínio e por funcionalidade) estão no [CLAUDE.md](CLAUDE.md). Ao mudar comportamento, atualiza a página respetiva em [docs/features/](docs/features.md).

## Licença

[MIT](LICENSE).

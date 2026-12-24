# Layout e aparência

*[← Índice das funcionalidades](../features.md)*

**Colunas e blocos**
- 1–3 colunas simétricas em torno do notch (largura Normal 400 / 660 / 870 pt, Compacto 340 / 560 / 740 pt; ajuste extra por coluna −60…+120 pt). Predefinições: vertical (1 col), duas colunas, três colunas.
- Cada bloco move-se de coluna ou posição e aparece exatamente 1×: repetido mantém o 1º; em falta vai para o fim da 1ª coluna; ao reduzir colunas, os blocos passam para a última mantida.
- Blocos sem conteúdo, desligados ou ocultos não ocupam espaço. Altura = coluna mais alta.
- Um só interruptor por card (`CardSwitch`, DrIslandCore), em Definições → Cards. Um card está ligado quando a sua opção (`showFocus`, `showSprint`, `jiraBacklogEnabled`, `showMusic`, `showTimeline`, `showHistory`; os outros cards não têm) está ligada e ele não está oculto no layout. Ligar resolve as duas coisas; desligar usa a opção do card, ou oculta-o se não tiver nenhuma. Se a fonte (GitHub ou Jira) estiver desligada, a linha diz «GitHub desligado · Ligar…».
- Ocultar no modo «Editar»: o olho de cada card tira-o das colunas sem mexer na opção (a fonte continua a ser lida) e volta a mostrá-lo, mesmo que tenha sido desligado nas Definições. O estado (`hidden` no `IslandLayoutConfig`, DrIslandCore) fica na preferência do layout (`islandLayout`) e por isso também no gist. Um bloco oculto mantém o seu lugar na coluna: ao voltar a mostrá-lo, aparece onde estava. Mudar o número de colunas, a largura, a ordem dos destaques ou usar «Arrumar» (a disposição de origem para o número de colunas atual) não volta a mostrar os ocultos. Um layout gravado antes disto abre com tudo visível; sem nada oculto, o valor gravado é igual ao de antes. Ocultar só afeta os cards das colunas: em Bento, os números do topo e a dock seguem as suas próprias opções. Por isso, em Bento, o interruptor do Claude (que não tem opção) fica inativo.
- Mensagens de configuração e erro são clicáveis (`NoteAction`, texto em cor de destaque com ícone e dica): «gh não encontrado» e «Corre «gh auth login»» copiam o comando (`brew install gh` / `gh auth login`, mostra «Copiado»); outros erros do GitHub abrem Definições → GitHub; Jira por configurar, credenciais ou URL inválidos abrem Definições → Jira; erro HTTP do Jira abre o registo de erros; no Claude, «faz login no Claude Code» e «sessão expirada» abrem Definições → Claude.
- Sem linha divisória entre colunas. A ilha ocupa no máximo 70% da altura do ecrã (`ColumnHeight`; as colunas ficam com o que sobra do cabeçalho, números e rodapé, nunca menos de 240 pt). Uma coluna mais alta faz scroll e desvanece no fundo (fade). Cada vez que a ilha abre, todas as colunas voltam ao topo (Camadas e Bento).
- O recorte de cada coluna fica 4 pt afastado das bordas dos cards, para o topo deles não ser cortado durante a animação de abertura.
- Modo «Editar»: o lápis no topo da ilha (`pencil`, tooltip «Editar layout», só na vista geral) mostra os blocos como uma lista compacta (ícone e nome) que se arrasta dentro da coluna ou para outra coluna. Cada largada fica gravada logo, na mesma configuração das Definições; largar no espaço entre duas colunas conta para a mais próxima; largar fora das colunas ou no próprio sítio não muda nada e o card volta ao lugar. Sai-se com «Concluído» (no lugar do lápis), com o atalho global ou quando a ilha fecha. Enquanto se edita a ilha não fecha com o rato fora, o deslize para a «Gestão», o botão de gráficos e os pontinhos ficam desligados, e a faixa de números e o rodapé escondem-se.
- No modo «Editar» aparecem todos os blocos: os vazios com a legenda «vazio», os desligados esbatidos com «desligado» e os ocultos esbatidos com «oculto» e o olho riscado (clicar volta a mostrá-los; a legenda «oculto» ganha às outras). Cada card tem um olho à direita, com a dica «Ocultar «…» da ilha» / «Mostrar «…» na ilha». O número e a largura das colunas e ligar/desligar as fontes continuam nas Definições.
- O modo «Editar» é igual em Camadas e Bento: as mesmas colunas, pela mesma ordem. Os blocos que o Bento mostra noutro sítio aparecem com «na faixa de números», «no rodapé» ou «no sino»; podem ser arrastados, mas o lugar deles só conta em Camadas.
- Em Bento, por cima das colunas, os destaques (os números do topo que aparecem com o número de colunas atual) ficam numa linha que se arrasta para os lados para mudar a ordem; os de fontes desligadas aparecem esbatidos. A ordem fica no layout (`kpiOrder`, `BentoLayout.reordering`, DrIslandCore): mexer nos 4 visíveis com 1–2 colunas não muda o lugar de Jira e Avisos, que só aparecem com 3.
- Tudo o que o modo «Editar» muda fica na preferência do layout (`islandLayout`), que vai para o gist com as outras definições (ver «Definições no gist»).

![Ilha com tamanho Compacto, em duas colunas](../images/island-compact.png)

**Layout «Camadas»**
- Cada bloco é um card com fundo, borda fina, brilho no topo e um cabeçalho com um quadrado colorido da fonte (Claude laranja, Git roxo, Jira/Sprint/Backlog/Histórico/Linha do tempo azul, Foco verde, Música rosa, Avisos/Resumo âmbar); no Neutro, só o ícone em cinzento.
- Cabeçalho da ilha na faixa do notch: com 2+ colunas em Normal, a saudação («Bom dia» 05–11h, «Boa tarde» 12–19h, «Boa noite» no resto) e a data.
- **Linhas de PR e de task** (`ListRow`): tudo numa só linha, em Normal e em Compacto. Nos PRs: número, coelho, selos das aprovações, título, balão das alterações pedidas, triângulo dos conflitos, etiqueta, task do Jira com o estado, e dono (ver [Pull requests](./github-pull-requests.md)). Nas tasks: ícone, chave, story points, título, prioridade, aviso, PR ligado, estado e dono (ver [Jira](./jira.md)). O número ou a chave é o texto mais claro; o título vai em cinzento, fica com o espaço que sobra e está inteiro na dica. O estado da task é uma badge com as iniciais (`TaskStatusBadge`, com fundo também no Neutro). Os títulos começam na mesma coluna em todas as linhas do card (`listKeyCharacters`, `listBadgeWidth`, `listSealCount`). O dono aparece no fim, como avatar com as iniciais e uma cor estável por nome.
- **Abas nos cards Git e Jira**: Git «Meus N» / «A rever N»; Jira «Tasks N» / «Aprovações N». O card da Sprint não tem abas: mostra «As minhas · N» e «Aprovações · N» uma por baixo da outra, com os totais reais. Só há abas quando a 2.ª lista está ligada e as duas têm conteúdo; senão o card mostra uma só lista. Ao abrir a ilha, muda para a outra aba se a atual não tiver itens e a outra tiver, ou se a outra tiver novidades por ver e a atual não tiver nenhuma (`TabChoice`, DrIslandCore). As novidades por aba seguem o canal «linha destacada» dos avisos.

**Estilo: Camadas ou Bento** (Definições → Aparência → «Tema e tamanho» → «Estilo»; `islandStyle`, default Camadas)
- **Camadas**: os blocos nas colunas escolhidas em Definições → Cards.
- **Bento**: em cima, números grandes (`KPITile`): Claude (% da sessão, reinicia em, barra e, à direita, «Semana N%» na cor do ritmo semanal (a mesma regra da barra «Semana» do card Claude), com «Uso da semana» ligado; o tooltip diz quando a semana reinicia), Pull requests (abertos, teus · a rever, barra dividida), Sprint (dia X / Y dias, tuas · aprovações, progresso) e Foco (tempo, ronda, pontos; no cabeçalho os botões começar/pausar, «Reiniciar esta fase» e «Parar», estes dois esbatidos com o timer parado no início; também em Compacto, à direita). Com 3 colunas juntam-se Jira (tasks, aprovações) e Avisos (eventos de hoje, clicar abre o histórico); o número Avisos só existe no Clássico com o bloco de avisos ligado, senão ficam 5 números. A ordem é a do utilizador (modo «Editar»; por omissão a desta lista). 1 coluna: grelha 2×2; 2: uma linha de 4; 3: uma linha de 6. Uma linha única estica os números para ocupar a largura toda (por exemplo, 5 sem Avisos); com duas linhas, a última mantém a largura das de cima. Um número sem dados não desaparece: sem nada para mostrar fica no lugar com um estado vazio («—», o motivo por baixo e barra vazia), para os outros não mudarem de sítio. Motivos: Claude «sem leitura»; Pull requests «GitHub desligado», «gh não encontrado», «faz login no gh», «a carregar…» ou «sem leitura» (com leitura e nada aberto: 0, «nenhum aberto»); Sprint «sprint desligada», «sem sprint ativa» ou o motivo do Jira; Foco «foco desligado»; Jira «Jira desligado», «Jira por configurar», «credenciais inválidas», «a carregar…» ou «sem leitura» (com leitura e nada: 0, «nada por fazer»); Avisos, sem avisos hoje: 0, «sem avisos». Quando o motivo é uma definição (fonte desligada ou por configurar), clicar no número abre a página das Definições que o resolve (a da fonte; «sprint desligada» e «foco desligado» abrem Cards). Em Compacto cada número fica numa linha (ícone e valor; o Claude junta «semana N%» à direita).
- Por baixo, as listas: os blocos do layout menos os que estão noutro sítio (Claude e Foco nos números, Música no rodapé; os Avisos estão sempre no sino), cada um na coluna e na posição que o utilizador escolheu, como em Camadas (`BentoLayout.listColumns`, DrIslandCore). Uma coluna só com blocos mostrados noutro sítio fica vazia.
- Música no rodapé, ao lado dos atalhos, quando há algo a tocar: título e play/pausa.
- Largura: 1 coluna 400 pt (Compacto 340), 2 colunas 780 (620), 3 colunas 960 (800). `DR_ISLAND_STYLE=camadas|bento` força o estilo num arranque.
- Rodapé (nos dois temas e nos dois estilos): atalhos pequenos à esquerda, em cinzento e com cor ao passar o rato; o logótipo da Doutor Finanças à direita.

![Estilo Bento: números grandes em cima e listas por baixo](../images/island-bento.png)

**Temas** (Definições → Aparência → «Tema e tamanho», miniaturas)
- Os azuis partem do azul da Doutor Finanças, o `#0099CC` do logótipo (`ThemeColor.brandBlue`): tal e qual no Clássico, e mais fosco no Neutro (`calmBlue`).
- Clássico (o padrão, e o primeiro em Aparência: as cores originais) e Neutro (cinzento, com azul para o que precisa de ti e vermelho para o que está partido: CI falhado, task bloqueada, CodeRabbit).
- Os valores guardados continuam a ser `grafite` (Clássico) e `calma` (Neutro), para quem já escolheu um tema o manter; também se aceitam `classico`, `clássico` e `neutro`. Quem tinha um tema retirado (Meia-noite, Aurora, Claro) passa a Clássico. A janela de Definições em modo claro tem paleta própria (`IslandPalette.settingsLight`).

**Só no Neutro** (`quietChrome` na paleta)
- Menos espaço, para caber mais (`IslandMetrics.forDensity(_:theme:)`): em Normal, margem dos cards 10 pt (14 no Clássico), 8 pt entre cards (12) e linhas de 38 pt (40); em Compacto, 7, 6 e 20. O tamanho da letra não muda. Nas laterais, em Normal: 10 pt dentro dos cards (14 no Clássico), 10 entre colunas (24) e 14 até à borda da ilha (24).
- Verde e âmbar ficam só onde têm significado, em tons suaves. Verde: anel do Claude abaixo do limite, «ao vivo», PR aprovado, CI a passar, tarefas concluídas, pausa do foco. Âmbar: estrela do sprint goal, Claude perto do limite, CI a correr, alterações pedidas.
- Ícones de tipo das tasks em cinzento, menos o bug (vermelho) e a feature (verde); setas de prioridade em cinzento.
- Estado em texto cinzento, sem cápsula; avatares cinzentos com as iniciais; cabeçalhos dos cards sem o quadrado colorido atrás do ícone.
- Linhas sem fundo tingido, com um ponto à esquerda (`RowEmphasis`): vermelho (task bloqueada, CI falhado, CodeRabbit), azul (review pedida ou alteração por ver), nenhum (sucesso e neutro). O ponto fica na margem lateral do card, a 6 pt do conteúdo: no Neutro todas as linhas, com ou sem ponto, começam 5 pt para dentro do cabeçalho, por isso os títulos ficam alinhados entre si.
- Gráficos em cinzento, com vermelho acima do limite.
- **Liquid Glass** (interruptor em «Tema e tamanho», `islandGlass`, desligado por omissão; macOS 26+): o corpo da ilha expandida fica em vidro com um tom escuro, e a faixa por baixo do notch continua preta e esbate-se no vidro, para a ilha se fundir com o notch. Com «Reduzir transparência», ou em macOS 14–15, fica o fundo sólido do tema.
- A mini ilha e a borda do notch continuam pretas em todos os temas; só as cores de destaque seguem o tema.
- Cantos côncavos no topo (`IslandShoulders`), como os do notch do MacBook: duas curvas para fora ligam o topo da ilha à borda do ecrã, na ilha fechada, na mini ilha e na ilha expandida. Seguem a largura do topo durante a animação (incluindo o efeito génio) e crescem com a abertura: 6 pt fechada, até 12 pt expandida (10 pt na mini ilha). Cor do colarinho do tema na ilha, preto na mini ilha; não recebem cliques.
- **Contraste**: chaves, números de PR, legendas e eixos (`textTertiary`) têm pelo menos 4,5:1 sobre o fundo e os cards, nos dois temas; nas linhas pintadas do Clássico a chave usa o cinzento secundário (`IslandPalette.rowKey`). Garantido por `IslandPaletteTests`.
- **Alvos de clique**: pontinhos das páginas, atalhos do rodapé e setas da sprint respondem numa área de 24 × 24 pt; o desenho fica do mesmo tamanho.
- **VoiceOver**: uma linha de PR lê o aviso por ver, o número, o título, o repositório, o autor, o CI, o CodeRabbit, a review, as aprovações, os conflitos e as threads (`PullRequest.spoken`); uma de task lê o bloqueio ou sprint goal, a chave, o título, o tipo, o estado, a prioridade, os pontos, os PRs ligados e o responsável (`JiraTask.spoken`). As dicas dão o nome aos ícones e gráficos; em elementos com texto próprio são lidas depois dele (`IslandTipReading`).
- «Aumentar contraste» do macOS aproxima os textos secundários do principal e reforça bordas e cards; «Reduzir transparência» torna os cards opacos e desliga o Liquid Glass (`IslandPalette.adjusted`).

**Tamanho: Normal e Compacto**
- Compacto: cards mais pequenos (cantos 12 pt, padding 9), linhas de uma só linha (22 pt, sem detalhes), anel do Claude de 52 pt texto 11,5 pt; nunca fica mais alto do que a ilha antiga.
- **Tamanho da letra** (`islandTextPercent`, `IslandTextScale`): de 100 % a 140 %, em passos de 5, em «Tema e tamanho»; vale em Normal e em Compacto e nos dois temas. Crescem com ela as linhas, os cabeçalhos, os ícones, os números, os gráficos e as dicas (`IslandMetrics.scaled(by:)`); os espaços entre cards ficam iguais. A largura da ilha também cresce, para os títulos manterem o espaço, até à largura do ecrã (menos 20 pt de cada lado); se as colunas não couberem em altura, fazem scroll. A mini ilha dos avisos e os botões do cabeçalho ficam iguais.
- Escolha manual em «Tema e tamanho» e atalho global opcional «Atalho para alternar o tamanho» (desligado por defeito; mesmas opções do atalho principal). Os dois atalhos não podem ser iguais: o seletor desativa a combinação do outro e, se coincidirem, ganha o de abrir a ilha.

**Hover e atalho**
- `expandOnHover` ligado; atraso ao fechar 0–1s (default 0,2).
- Atalho global (Carbon hot key, sem Acessibilidade) abre/fecha no ecrã do rato. Opções: desligado, ⌃⌥I (default), ⌃⌥Espaço, ⌥⌘I.

**Efeitos abrir/fechar**: Mola (default), Génio (lamp), Gota, Dissolver, Dobradiça, Fenda. Velocidade 0,5–3× (default 1,6), elasticidade 0–1 (default 0,55); botão de pré-visualização nas Definições.

**Splash no arranque** (`SplashLogo`, inspirado no preloader da Doutor Finanças; ~3,2 s, dentro dos 3,5 s da mini ilha)
1. O balão do logo aparece ao centro, passa um pouco do tamanho final e assenta.
2. Desliza para a esquerda e «doutorfinanças» sai de trás dele para a direita, com um ligeiro desfoque de movimento.
3. O logo completo fica parado cerca de 1 s.
4. O nome recolhe-se para dentro do balão, que volta ao centro e encolhe até desaparecer.

Com «Reduzir movimento», o logo só aparece em fade. Quando e onde o splash toca está em [Avisos e alertas](./alerts.md).

**Ícone da app**: fundo azul da Doutor Finanças em diagonal, com brilho suave em cima e borda fina; o balão do logo em branco, com a linha do gráfico recortada; uma pequena pílula preta (a ilha) no topo. As margens seguem a grelha de ícones do macOS. Como a app não aparece na Dock, o ícone vê-se no Finder, nos itens de início de sessão e no DMG. Gerado por `scripts/tools/make-icon.swift` a partir de `Packaging/Resources/DoutorFinancasLogo.svg` para `Packaging/Resources/AppIcon.icns`.

**Notch e ecrãs**
- Medida detetada do sistema (`safeAreaInsets` + áreas auxiliares, com desvio do centro). Ajuste fino: largura ±20pt, altura ±10pt (só em notch real).
- Ecrãs: "Com notch (automático)" ou "Principal"; mostrar em todos os ecrãs ligado, com opção de desligar ecrãs individuais.
- Esconde a borda/ilha quando uma app está em ecrã inteiro nesse ecrã (deteção do Space de tipo 4 via CoreGraphics privada; se falhar, não esconde nada). Verifica ao mudar de Space e, durante os 4 s seguintes, 5 vezes por segundo (o sistema só marca o Space no fim da transição); fora disso não há poll.
- Com a ilha fechada, os relógios, barras de progresso, o texto a deslizar e o pulso dos gráficos do conteúdo expandido ficam em pausa (`islandContentHidden`).
- Com os ecrãs a dormir, o Mac a dormir ou a sessão bloqueada, nenhuma fonte lê (Claude, GitHub, Jira, custo, música e cópia no gist): a espera entre leituras não termina enquanto durar (`ActivityGate`, alimentado por `ActivityMonitor`). 3 s depois de voltar, todas leem logo, em vez de esperarem pelo fim do intervalo. O temporizador de foco continua a contar.
- O layout, o histórico de avisos (últimos avisos, contagem por hora, resumo) e os atalhos são descodificados uma vez e guardados até o valor guardado mudar (`IslandViewCache`, `Memo`); antes eram descodificados em cada render, várias vezes. Os atalhos voltam a verificar no disco, no máximo, uma vez por minuto, para uma app desinstalada sair do rodapé.
- Ícone de sincronização (à esquerda do notch) enquanto há refresh.

> [!bug] Corrigido: vista da ilha recriada no ecrã com notch
> No ecrã com notch o macOS arredonda a origem da janela (260,0 em vez de 260,5, por causa do desvio de 0,5 pt do notch) e `IslandInstance.update` comparava a moldura ao ponto exato. Resultado: RECRIAVA a vista da ilha a cada alteração de definições (o app grava definições a cada leitura de uso), apagando animações a meio. O monitor secundário (posição inteira) não era afetado, por isso o brilho só corria nele. Corrigido com tolerância de 1 pt (`CGRect.isClose`). Provável causa também de mini ilhas/animações cortadas no ecrã do notch. Medido: antes `frameEq=false` no ecrã integrado; depois só 1 criação por ecrã.

![Ícone na barra de menu](../images/menu-bar.png)

**Barra de menu**
- Ícone gauge; texto opcional com a % da sessão (ou o tempo do foco).
- Menu: 4 linhas de resumo (Sessão % · reinicia em; Semana %; PRs: N meus · N a rever; Jira: N tasks, N a aprovar), Atualizar agora (⌘R), Silenciar avisos (toggle), Acerca, Atividade…, Definições… (⌘,), Registo de erros…, Reiniciar, Sair (⌘Q).
- `showIsland=false` → só barra de menu. Arrancar no login em Definições → Geral.

**Páginas das Definições** (`SettingsPage`)

| Grupo | Página | O que tem |
|---|---|---|
| Ilha | Geral | arranque, mostrar a ilha, abrir com o rato, uso na barra de menu, ecrãs, os dois atalhos de teclado, cópia de segurança |
| Ilha | Cards | colunas, largura, «Arrumar», um interruptor por card com coluna e ordem, página «Gestão», dono nas linhas, música com a ilha fechada |
| Ilha | Aparência | tema, estilo, tamanho, letra, Liquid Glass, borda do notch, efeito de abrir e fechar |
| Fontes | Claude | estado da ligação, o que o card mostra, cores e ritmo, custo |
| Fontes | GitHub | ligar, estado, PRs a rever, repositórios, máximo por lista |
| Fontes | Jira | ligar, estado, conta, aprovações, máximo por lista, streams, linhas das tasks |
| Ferramentas | Foco | durações e rondas |
| Ferramentas | Apps no rodapé | apps e a pasta de cada uma |
| Avisos | Avisos | o que avisar, silenciados, como avisar, não incomodar, testes |
| Avisos | Atividade | os avisos de um dia (gráfico e números) ou dos últimos 30 dias |
| Dr Island | Acerca e diagnóstico | versão, origem dos dados, privacidade; separador «Registo de erros» |

- As três fontes seguem a mesma ordem: ligação, o que mostrar, «Avançado». O «Estado» diz o que falta e, quando há, o comando a correr (`ConnectionState`).
- «Avançado» (`AdvancedSection`) vem fechado e diz o que tem dentro: intervalos de leitura, JQL e projeto do backlog, caminho do `gh`, estimativa local e preços do Claude, velocidade da animação e ajuste do notch.
- A página de um card desligado diz isso e tem o botão para o ligar (`CardOffRow`).

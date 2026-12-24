# Histórico de alterações

*[← Índice das funcionalidades](../features.md)*

## Por lançar

## v1.4.0 (24/dez/2026)

- [Ilha arrastável](./draggable-island.md) para qualquer borda do ecrã, com a posição guardada por ecrã: barrinha em cima e em baixo, coluna nas laterais.
- Arrastar mostra um contorno no sítio onde a ilha vai encaixar; ao largar, ela voa até lá com uma mola que continua a velocidade do gesto e muda de forma pelo caminho.
- Fora do centro, a faixa aberta empilha os cards em colunas equilibradas, e o painel lateral tem saudação, estado da ligação e sino dos avisos.
- Corrigido: a barra de progresso da música animava 0,5 s em cada segundo e redesenhava o painel (~18 % de CPU com a ilha aberta em Camadas; agora ~1 %, medido na build de release em modo demo). Com a música em pausa, o relógio do card também para.
- Corrigido: o ponto que pulsa no burndown redesenhava o gráfico sem parar (33–37 % de CPU com a ilha aberta), também fora do ecrã, depois de voltar da «Gestão» à vista geral. Agora pulsa três vezes e para, e a página que não se vê fica em pausa (medido na build de release: 0 % nas duas páginas).
- A primeira leitura dos transcripts do Claude em cada arranque procura os campos nos bytes, sem converter cada linha em texto: ~1 GB (210 ficheiros) passou de ~5,9 s para ~0,8 s de CPU, com os mesmos registos.
- As alturas da ilha contam os números do Bento sem construir cada mosaico, e uma task só decide uma vez se está bloqueada: 8 ciclos de abrir e fechar passaram de 3,06 s para 2,75 s de CPU (modo demo).

## v1.3.0 (24/dez/2026)

- Enquanto toca música, a ilha fechada cresce para a esquerda com uma onda animada e um botão de pausa. Liga-se e desliga-se em Definições → Cards → «Música com a ilha fechada».
- Enquanto toca música, a borda do notch ganha um degradê que corre devagar e um brilho à volta, com o uso do Claude por cima. A animação desliga-se em Definições → Aparência → «Borda animada com música».
- Ao fechar a ilha, a borda volta a crescer a partir do notch, sem atraso.
- A app nota logo quando o Spotify ou a Música começam, pausam ou mudam de faixa.
- Definições reorganizadas: 11 páginas em vez de 16, por grupos (Ilha, Fontes, Ferramentas, Avisos, Dr Island). Nenhuma opção desapareceu e as escolhas de cada um mantêm-se.
- Novo Definições → Cards, em vez de Conteúdo e Layout: um só interruptor por card, com a coluna e a ordem. Se a fonte estiver desligada, a linha diz qual e leva até lá.
- Claude, GitHub e Jira passam a mostrar o estado da ligação, o que falta e o comando a correr. O custo está na página do Claude.
- As opções raras (JQL, caminho do `gh`, calibração, preços, intervalos de leitura, ajuste do notch) ficam em «Avançado», fechado, no fim da página a que pertencem.
- «O que avisar» e «Avisos» juntam-se numa página; «Dia» e «Histórico» passam a «Atividade» (também no menu da barra); a cópia de segurança passa para Geral, com os dois atalhos de teclado.
- Corrigido: com a música desligada nas definições, o card continuava na ilha com «Nada a tocar».
- No modo «Editar», o olho também volta a ligar um card desligado nas Definições.
- Novo «Tamanho da letra» em Definições → Aparência, de 100 % a 140 %: as linhas, os cards e a largura da ilha crescem com ela.
- Os PRs aparecem em dois grupos, «Pendentes de aprovação» e «Falta merge», em «Meus» e em «A rever», cada um com o seu «+N mais». As linhas deixam de ter a etiqueta «falta merge», que o grupo já diz.
- Novo «Máximo de PRs por lista» em Definições → GitHub, de 1 a 50 (10 por omissão). Ao expandir aparecem todos, sem o teto de 8.
- O máximo de tasks do Jira também vai de 1 a 50 (era 20) e passa a 10 por omissão, por lista. Ao expandir aparecem todas, sem o teto de 8. Uma task que só estava para lá do limite não avisa «task nova».
- Cada task do Jira ocupa uma só linha, também em Normal: tipo, chave, story points (só o número, numa badge; «n/a» sem estimativa), título, PR ligado, estado e dono. O título fica com o espaço que sobra.
- Corrigido: a cor do PR ligado a uma task não batia certo com a do coelho no card de PRs. Usam agora a mesma regra (CI e CodeRabbit).
- O estado das tasks passa a uma badge com as iniciais («In Dev» → «ID»); o nome completo está na dica.
- Corrigido: o máximo de tasks cortava também as tasks da sprint e as da label `2nd_review`.
- Um PR que fica para lá do limite deixa de avisar «fechado», e um que volta a entrar na lista deixa de avisar «novo review».
- Cada PR ocupa uma só linha, também em Normal: número, coelho, aprovações, título, task do Jira e dono. O coelho (CI e CodeRabbit) tem cor também no tema Neutro.
- Os PRs mostram a sua task do Jira, com o ícone do Jira e as iniciais do estado; clicar nela abre a task.
- As aprovações de um PR passam de «1/2» para selos: um por cada pessoa que tem de aprovar, verde quando já aprovou e apagado enquanto falta. Substituem também o olho de «aguarda review».
- Corrigido: em Compacto, o número de um rascunho ficava desalinhado dos outros.
- No tema Neutro, os pontos de aviso à esquerda das linhas ficam mais afastados do texto.
- Corrigido: a largura da ilha mostrada nas definições ignorava o estilo Bento; agora conta com ele e com o tamanho da letra.

## v1.2.1 (23/dez/2026)

- A mini ilha volta aos 320 pt de largura: com 420 ficava grande demais. O aviso dentro da ilha aberta mantém os 420.

## v1.2.0 (23/dez/2026)

- Corrigido: um PR teu acabado de abrir não avisava nada. Agora avisa «PR aberto» e, se for o caso, «CI a correr», «CI falhou» ou «Conflitos».
- Corrigido: depois de um push, um CI que começava e acabava entre duas leituras não avisava.
- Corrigido: com «Abrir ao passar o rato» desligado, fechar a ilha pelo atalho rebentava a app, e uma ilha aberta pelo atalho fechava-se sozinha a cada leitura. Os cliques à volta dela voltam a chegar às outras apps.
- Corrigido: as sprints fechadas contavam só o trabalho feito até ao fim planeado; agora contam até ao momento em que foram fechadas. Muda a Velocity, a média e o «cumpre N% do plano».
- Corrigido: os valores do burndown apareciam abaixo do eixo.
- Com o GitHub, o Jira ou o Claude a falhar, o cabeçalho deixa de dizer «ao vivo» e diz há quanto tempo foi a última leitura («GitHub há 40 min»); os cards de PRs e do Jira dizem também porquê.
- Corrigido: «Review pedido» podia repetir-se quando a pesquisa do GitHub vinha vazia, e «PR merged» perder-se quando o PR ainda aparecia na lista de abertos.
- Corrigido: o histórico de avisos ignorava um segundo aviso do mesmo tipo no mesmo PR ou task (outro estado, outra pessoa a aprovar, outro comentário).
- Corrigido: o primeiro card de cada coluna aparecia com o topo cortado, e o anel do Claude saía do seu espaço e tocava no título.
- Corrigido: a percentagem da semana do Claude tinha cores diferentes em Camadas e em Bento; agora as duas seguem o ritmo semanal.
- O «ao vivo» fica só no cabeçalho; o card do Claude só mostra o estado quando há algo a dizer.
- As linhas de PRs e tasks passam a ter duas alturas em Normal: o título em cima, com a largura toda, e por baixo a chave, os pontos, o PR e o estado. Deixam de aparecer títulos como «Simulador de…». Compacto continua com uma só linha.
- O card Jira deixa de repetir as tasks que já estão no card Sprint: com o Sprint visível, mostra só as que estão fora da sprint e, se não houver nenhuma, não aparece.
- Corrigido: com o card Sprint escondido em «Editar», as aprovações da sprint não apareciam em lado nenhum; agora ficam no card Jira.
- Mini ilha mais larga (420 pt), para caber mais do título do aviso.
- Acessibilidade: chaves, números de PR e eixos com mais contraste; pontinhos das páginas, atalhos e setas da sprint mais fáceis de acertar; o VoiceOver lê as linhas de PRs e tasks por inteiro, os números do Bento e o texto dos avisos.

## v1.1.3 (22/dez/2026)

Junta as versões 1.1.0, 1.1.1 e 1.1.2, que foram retiradas.

- Corrigido: a leitura dos transcripts do Claude fazia a memória subir para mais de 400 MB no arranque.
- Corrigido: o botão «resumo» aparecia quase sempre vazio; agora mostra o dia de hoje.
- Sino de avisos no cabeçalho, nos dois temas: o número conta os avisos de hoje por ler e, havendo, o sino muda para a cor de destaque e dá um salto; a lista mostra os últimos 8, com as linhas do histórico, fecha ao clicar fora e fechá-la (ou fechar a ilha) marca-os como lidos. Saem o bloco «Avisos recentes», a faixa de eventos e o número «Avisos».
- Ocultar e voltar a mostrar blocos da ilha, no modo «Editar» e em Definições → Layout.
- A ilha ocupa no máximo 70% da altura do ecrã; acima disso as colunas fazem scroll.
- Corrigido: as colunas cortavam o fundo do último card; agora crescem com o conteúdo.
- No Neutro, cards e linhas têm menos espaço à volta, para caber mais.
- Os azuis partem do azul da Doutor Finanças (`#0099CC`), mais fosco no Neutro.
- «A rever»: um PR onde te pediram review fica na lista até o aprovares (também se só o comentaste ou a review foi descartada); os aprovados saem.
- Cabeçalho em três grupos (estado, sino, ações) com mais espaço; numa ilha estreita o «ao vivo» é só o ponto.
- O resumo do dia só corre depois de o GitHub e o Jira lerem com sucesso (com rede), para vir completo; uma fonte que falhe durante 30 min deixa de ser esperada. Se sair vazio depois de um dia útil, volta a ser calculado uma vez na leitura seguinte.
- O Jira deixa de fazer pedidos quando nada na ilha o usa (cards Jira, Sprint, Backlog e Git escondidos, estilo Camadas e avisos do Jira desligados).
- O gráfico de eventos do dia (bloco «Hoje», antes «Linha do tempo» nas Definições) passa a vir desligado; liga-se em Definições → Conteúdo.
- Os atalhos ficam no rodapé, pequenos e à esquerda, também no tema Clássico; sai o dock centrado.
- Bloco Claude: a linha «Semana» marca «redefinida» no dia em que a Anthropic reinicia a semana antes do tempo e «promoção» quando a resposta de uso trouxer uma; a dica mostra a semana por produto e os créditos de uso.
- Ficam só dois temas: **Clássico** (as cores originais, o padrão) e **Neutro** (o antigo Calma). Meia-noite, Aurora e Claro saem; quem os tinha passa a Clássico. Novo interruptor **Liquid Glass** (macOS 26+) em Aparência: o corpo da ilha fica em vidro e a faixa do notch continua preta.
- Novo tema **Neutro** (no início chamado Calma): cinzento com um acento azul para o que precisa de ti e vermelho para o que está partido; verde e âmbar ficam onde têm significado (anel do Claude, aprovações, CI, sprint goal, bugs e features). As linhas trocam os fundos coloridos por um ponto à esquerda.
- Splash de arranque novo, baseado no preloader da Doutor Finanças, e ícone da app novo.
- Bento: os números de uma linha única esticam para a ocupar; as colunas voltam ao topo a cada abertura e o topo dos cards já não é cortado na animação.
- Registo de erros com menos ruído: a mesma mensagem só a cada 30 min, sem falhas de rede logo depois de o Mac acordar e com o traço de abrir/fechar só com `DR_ISLAND_TRACE_ISLAND=1`.
- Compila, testa e instala só com as Command Line Tools (`scripts/test.sh`), sem o Xcode.
- `DR_ISLAND_NO_SPLASH=1` salta o splash do arranque em desenvolvimento e nas imagens da documentação.

## v1.0.1 (18/dez/2026)

- GitHub só de leitura garantido no código (`GitHubReadOnlyGuard`): só `gh api` com `GET`/`HEAD` e GraphQL `query`; a única escrita é o gist de backup da app.
- Jira só de leitura mais estrito (sem corpo em stream nem cabeçalhos que mudem o método).
- Corrigido: o `gh` podia bloquear com várias leituras em simultâneo.
- Código formatado com `swift-format`, licença MIT, `CONTRIBUTING.md` e `CHANGELOG.md`; mais testes do Core (482).

## v1.0.0 (17/dez/2026)

- Primeira versão distribuída como DMG (`release/<VERSION>/`, gerado por `scripts/dmg.sh`).
- Sprint e gestão: story points, modelos de linha, página «Gestão» e tasks bloqueadas em destaque.
- PRs ligados às tasks pela chave Jira no título; regra de aprovação com CodeRabbit e `2nd_review`.
- Avisos do CodeRabbit e de reviews, ordenação das tasks do Jira e dos PRs, PRs numa só linha.
- Documentação dividida por funcionalidade em `docs/features/`.
- Código organizado em pastas por domínio e funcionalidade (sem mudanças de comportamento); `.claude/`, `.agents/` e `docs/superpowers/` deixaram de ser versionados.

## Alterações anteriores

- Briefing do dia anunciado na mini ilha (já não abre a ilha completa; `.briefing`).
- Confetti em PR aprovado/merged + definição `alertConfetti` + botão de teste.
- Regra de aprovação 2 humanos + CodeRabbit calculada no app.
- Linhas "a rever" mostram "aprovaste" até a barra da equipa ser cumprida.
- Correção dos avisos simulados que ficavam gravados.
- Marca de dono (eu/iniciais) no fim da linha.
- Origem nos avisos (GIT/JIRA/…).
- Investigação de travamentos nas Definições sem causa encontrada: uma amostra de 40 s não apanhou nenhum travamento; o único "bloqueio" registado foi o Mac a dormir; o vigia só regista bloqueios >4 s. O possível agravante (recriação da vista a cada alteração de definições) foi corrigido, mas não está provado que fosse a causa.
- Comentários do próprio utilizador já não geram aviso (PRs e Jira).
- Mini ilha: alertas seguidos fundem-se (máx. 4 linhas) em vez de se substituírem.
- Animação de nova sessão também no contorno da mini ilha; a mini ilha abre logo (0,15 s).
- Nova definição `claudeUpdateAnimation` ("Ao atualizar o uso"); estava desligada nas definições do utilizador e foi ligada.
- Bug de ecrãs: vista da ilha recriada a cada alteração de definições no ecrã com notch; corrigido com tolerância de 1 pt.

## Alterações de 11/dez/2026

- **Desempenho com a ilha fechada:**
  - A música lê a cada 30 s com a ilha fechada (4 s aberta) e para com os ecrãs a dormir ou bloqueados; uma leitura igual à anterior já não redesenha a ilha; os AppleScripts ficam compilados em cache.
  - O ecrã inteiro só é verificado nos 4 s depois de mudar de Space (antes, 5 vezes por segundo em cada ecrã, sempre).
  - Relógios, barras de progresso, texto a deslizar e o pulso dos gráficos ficam em pausa com a ilha fechada.
  - Com o Mac a dormir ou bloqueado, nenhuma fonte lê; ao voltar, todas leem 3 s depois. Testado com bloqueio simulado: 0 processos lançados em 75 s bloqueado, leitura do GitHub 3 s após desbloquear.
  - O layout, o histórico de avisos e os atalhos deixaram de ser descodificados em cada render da ilha.
  - O token do Claude fica em memória: cada leitura do uso já não lança `/usr/bin/security` (confirmado na app a correr).
  - Os transcripts que crescem são lidos só na parte nova: o desta sessão (9 MB) passou de ~56 ms para ~1 ms por leitura (build de release, 100 KB novos).
  - Medido na build de release, ilha fechada, sem música: CPU 0 % em repouso (média de 1,2 % num minuto), ~62–67 MB de memória, 1 lançamento do helper `perl` em 65 s (antes ~16).
- **Avisos:** a mini ilha desce só no ecrã do rato; fica retida sobre apps em ecrã inteiro; «CI a correr» tem interruptor próprio, desligado. Com a ilha aberta, os avisos (Jira, GitHub) aparecem logo dentro dela em vez de esperarem que feche.
- **Mensagens clicáveis** de configuração e erro (GitHub, Jira, Claude).
- **Iterar na interface:** `scripts/dev.sh` e `Island/IslandPreviews.swift`. O hot reload com InjectionIII ficou de fora: precisa dos registos de build do Xcode e a app compila com `swift build`.

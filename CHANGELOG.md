# Changelog

Todas as alterações relevantes. O formato segue o [Keep a Changelog](https://keepachangelog.com/pt-PT/1.1.0/) e as versões seguem o `VERSION`. O detalhe por funcionalidade está em [docs/features/changelog.md](docs/features/changelog.md).

## [Por publicar]

## [1.4.0] — 2026-12-24

### Adicionado
- Ilha arrastável: podes levá-la para qualquer borda do ecrã (no notch, com ⌘). Em cima ou em baixo fica uma barrinha com os números do dia; numa lateral, uma coluna fina. A posição fica guardada por ecrã e repõe-se em Definições → Geral.
- Enquanto a arrastas, um contorno mostra onde vai encaixar; ao largar, voa até lá com a velocidade do gesto e muda de forma pelo caminho. Respeita «Reduzir movimento».

### Corrigido
- Com música a tocar, a barra de progresso do card da música gastava perto de um quinto de um núcleo do processador com a ilha aberta.
- O ponto que pulsa no burndown gastava cerca de um terço de um núcleo do processador enquanto a ilha estivesse aberta, mesmo depois de voltar à vista geral. Agora pulsa três vezes e para.
- A primeira leitura dos transcripts do Claude, em cada arranque, gasta cerca de 7 vezes menos processador.
- Abrir e fechar a ilha gasta cerca de 10 % menos processador.

## [1.3.0] — 2026-12-24

### Adicionado
- Música com a ilha fechada: enquanto toca, a ilha cresce para a esquerda com uma onda animada e um botão de pausa. Desliga-se em Definições → Cards.
- Enquanto toca música, a borda do notch ganha um degradê em movimento e um brilho à volta, com o uso do Claude por cima. A animação desliga-se em Definições → Aparência.
- Definições → Cards: um só interruptor por card, com a coluna e a ordem. Se a fonte estiver desligada, a linha diz qual e leva até lá.
- Claude, GitHub e Jira mostram nas Definições o estado da ligação e o que falta.
- «Tamanho da letra» em Definições → Aparência, de 100 % a 140 %: as linhas, os cards e a largura da ilha crescem com ela.
- «Máximo de PRs por lista» em Definições → GitHub, de 1 a 50.
- Os PRs mostram a sua task do Jira, com o ícone do Jira e as iniciais do estado; clicar nela abre a task.

### Alterado
- Definições reorganizadas: 11 páginas em vez de 16, por grupos. Nenhuma opção desapareceu e as escolhas de cada um mantêm-se; as raras ficam em «Avançado», no fim de cada página.
- «Dia» e «Histórico» passam a «Atividade», também no menu da barra; a cópia de segurança passa para Geral.
- No modo «Editar», o olho também volta a ligar um card desligado nas Definições.
- A app nota logo quando o Spotify ou a Música começam, pausam ou mudam de faixa.
- Os PRs aparecem em dois grupos, «Pendentes de aprovação» e «Falta merge», cada um com o seu «+N mais».
- Cada PR e cada task ocupam uma só linha, também em Normal. Nas tasks, a chave vem antes do título, os story points são só o número («n/a» sem estimativa) e o estado aparece com as iniciais.
- As aprovações de um PR passam de «1/2» para selos: verde para quem já aprovou, apagado para quem falta.
- O coelho (CI e CodeRabbit) tem cor também no tema Neutro.
- O máximo de tasks do Jira vai de 1 a 50. Nos PRs e nas tasks, o valor por omissão é 10, e ao expandir aparecem todos os que foram lidos.
- No tema Neutro, os pontos de aviso ficam mais afastados do texto.

### Corrigido
- Com a música desligada, o card continuava na ilha com «Nada a tocar».
- Ao fechar a ilha, a borda reaparecia com atraso; agora cresce a partir do notch.
- A cor do PR ligado a uma task não batia certo com a do coelho no card de PRs.
- O máximo de tasks cortava também as tasks da sprint e as da label `2nd_review`.
- Um PR ou uma task que entra ou sai da lista só por causa do limite deixa de gerar avisos falsos («fechado», «novo review», «task nova»).
- A largura da ilha mostrada nas definições ignorava o estilo Bento.

## [1.2.1] — 2026-12-23

### Alterado
- A mini ilha volta à largura anterior (320 pt); a da 1.2.0 ficava grande demais.

## [1.2.0] — 2026-12-23

### Adicionado
- Aviso «PR aberto» quando abres um PR, com o estado do CI e os conflitos; depois de um push, o CI volta a avisar mesmo que acabe entre duas leituras.
- Com o GitHub, o Jira ou o Claude a falhar, o cabeçalho diz há quanto tempo foi a última leitura («GitHub há 40 min»); os cards de PRs e do Jira dizem também porquê.
- Acessibilidade: o VoiceOver lê por inteiro as linhas de PRs e tasks, os números do Bento e o texto dos avisos.

### Alterado
- Em Normal, as linhas de PRs e tasks têm duas alturas: o título em cima, com a largura toda, e por baixo a chave, os pontos, o PR e o estado. Compacto continua com uma só linha.
- O card Jira deixa de repetir as tasks do card Sprint: com o Sprint visível, mostra só as que estão fora da sprint e, se não houver nenhuma, não aparece.
- As sprints fechadas contam o trabalho até ao momento em que foram fechadas; muda a Velocity, a média e o «cumpre N% do plano».
- Chaves, números de PR e eixos com mais contraste; pontinhos das páginas, atalhos e setas da sprint mais fáceis de acertar.
- Mini ilha mais larga, e o «ao vivo» só no cabeçalho.

### Corrigido
- Com «Abrir ao passar o rato» desligado, fechar a ilha pelo atalho rebentava a app, e uma ilha aberta pelo atalho fechava-se sozinha. Os cliques à volta dela voltam a chegar às outras apps.
- «Review pedido» podia repetir-se, e «PR merged» perder-se.
- O histórico de avisos ignorava um segundo aviso do mesmo tipo no mesmo PR ou task.
- Com o card Sprint escondido em «Editar», as aprovações da sprint não apareciam em lado nenhum.
- Os valores do burndown apareciam abaixo do eixo.
- O primeiro card de cada coluna aparecia com o topo cortado, e o anel do Claude tocava no título.
- A percentagem da semana do Claude tinha cores diferentes em Camadas e em Bento.

## [1.1.3] — 2026-12-22

Junta as versões 1.1.0, 1.1.1 e 1.1.2, que foram retiradas.

### Adicionado
- Sino de avisos no cabeçalho, nos dois temas: conta os avisos de hoje por ler, destaca-se e dá um salto; a lista fecha ao clicar fora e fechá-la marca-os como lidos.
- Ocultar e voltar a mostrar blocos da ilha: o olho em cada card no modo «Editar» e um interruptor por bloco em Definições → Layout, com o mesmo estado (guardado no layout e no gist). O bloco oculto mantém o lugar.
- Interruptor **Liquid Glass** (macOS 26+) em Aparência.
- Bloco Claude: etiquetas «redefinida» e «promoção», semana por produto e créditos de uso na dica.
- `scripts/test.sh`: compila e testa só com as Command Line Tools, sem o Xcode.

### Alterado
- «A rever» mantém os PRs onde te pediram review até os aprovares; os aprovados saem.
- Só dois temas: **Clássico** (padrão) e **Neutro**; saem Meia-noite, Aurora e Claro.
- Os azuis partem do azul da Doutor Finanças (`#0099CC`), mais fosco no Neutro.
- No Neutro, cards e linhas têm menos espaço à volta, para caber mais.
- Cabeçalho em três grupos (estado, sino, ações).
- A ilha ocupa no máximo 70% da altura do ecrã; acima disso as colunas fazem scroll.
- Atalhos no rodapé; sai o dock centrado.
- Gráfico de eventos do dia desligado por omissão.
- O resumo do dia espera por leituras bem-sucedidas do GitHub e do Jira.
- O Jira não faz pedidos quando nada na ilha o usa.
- Splash de arranque e ícone da app novos.
- Registo de erros com menos ruído.

### Corrigido
- Pico de memória no arranque: a leitura dos transcripts do Claude deixa de o fazer subir para mais de 400 MB.
- O botão «resumo» aparecia quase sempre vazio; agora mostra o dia de hoje.
- As colunas cortavam o fundo do último card; agora crescem com o conteúdo.

### Removido
- O bloco «Avisos recentes», a faixa de eventos e o número «Avisos»: os avisos passam para o sino.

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

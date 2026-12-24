# Música

*[← Índice das funcionalidades](../features.md)*

- Bloco "Música" (`showMusic`, default ligado). Lê a música a cada 4 s só com a ilha aberta (e logo ao abrir); fechada, a cada 30 s, ou 10 s com a música à vista na ilha fechada; com os ecrãs a dormir ou bloqueados não lê (`MusicPolling`). Uma leitura igual à anterior (mesma faixa, estado e capa, posição onde a anterior já estaria, ±2 s) não é guardada, para não redesenhar a ilha. Os scripts AppleScript ficam compilados em cache.
- O Spotify e a Música avisam quando começam, pausam ou mudam de faixa (`DistributedNotificationCenter`, só escuta) e a app lê logo. As outras fontes (browsers, podcasts) não avisam: a ilha fechada pode demorar até 30 s a mostrar a música e até 10 s a recolher.
- **Música com a ilha fechada** (`musicIndicator`, default ligado; Definições → Cards → «Música com a ilha fechada»): enquanto a música toca, a ilha cresce para a esquerda do notch com uma onda animada e o botão de pausa (`PlayingWing`, DrIslandCore; `PlayingWingView`, `PlayingBars`). O título, o anterior e o seguinte ficam no card, na ilha aberta.
  - Ao pausar nesse botão, ele passa a play e fica 15 s, para se poder retomar; depois a ilha volta ao tamanho normal. Se a pausa vier de outro sítio (o leitor, as teclas), volta logo.
  - A onda são 7 barras simétricas com o degradê da borda. É uma animação, não segue o som. É feita em Core Animation, por isso não gasta CPU da app; em pausa encolhe para pontos e com «Reduzir movimento» fica parada.
  - Só essa zona recebe cliques com a ilha fechada (`NotchGeometry.wingRect`); passar lá o rato não abre a ilha, que abre no notch.
  - A borda ganha um degradê e um brilho à volta enquanto a música toca, mesmo com esta opção desligada (ver [Uso do Claude](./claude-usage.md)).
  - A borda, o pulso dos avisos e o ícone de sincronização seguem o contorno: ao fechar a ilha, borda e zona da música crescem juntas a partir do notch, com a mesma curva.
  - Recolhe com a ilha ou a mini ilha abertas e em ecrã inteiro. Tapa a parte dos menus da app da frente que chegue ao notch (cerca de 85 pt).
  - Precisa do card «Música» ligado, porque com ele desligado a app não lê a música. Nos browsers, o botão usa as teclas de música, que pedem a permissão de Acessibilidade.
- Fontes: Spotify e Música (AppleScript; só consulta apps já a correr para não as lançar; pede permissão de Automação) e qualquer outra fonte via Now Playing do sistema (Brave, Safari, podcasts), lido por helper dentro de `/usr/bin/perl`.
- Desde macOS 15.4 só processos Apple-signed respondem; numa execução `swift run` sem helper essa fonte não existe.
- Prefere o que está realmente a tocar. Mostra título, artista, capa (só https, ou bytes do sistema) e barra de progresso que avança entre polls.
- Controlos: play/pausa, anterior/seguinte via teclas de media (`MediaKeys`; pode precisar de Acessibilidade). Clique abre a app de origem.
- Vazio: uma só linha, "Nada a tocar".

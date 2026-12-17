# Música

*[← Índice das funcionalidades](../features.md)*

- Bloco "Música" (`showMusic`, default ligado). Lê a música a cada 4 s só com a ilha aberta (e logo ao abrir); fechada, a cada 30 s; com os ecrãs a dormir ou bloqueados não lê (`MusicPolling`). Uma leitura igual à anterior (mesma faixa, estado e capa, posição onde a anterior já estaria, ±2 s) não é guardada, para não redesenhar a ilha. Os scripts AppleScript ficam compilados em cache.
- Fontes: Spotify e Música (AppleScript; só consulta apps já a correr para não as lançar; pede permissão de Automação) e qualquer outra fonte via Now Playing do sistema (Brave, Safari, podcasts), lido por helper dentro de `/usr/bin/perl`.
- Desde macOS 15.4 só processos Apple-signed respondem; numa execução `swift run` sem helper essa fonte não existe.
- Prefere o que está realmente a tocar. Mostra título, artista, capa (só https, ou bytes do sistema) e barra de progresso que avança entre polls.
- Controlos: play/pausa, anterior/seguinte via teclas de media (`MediaKeys`; pode precisar de Acessibilidade). Clique abre a app de origem.
- Vazio: uma só linha, "Nada a tocar".

# Temporizador de foco (Pomodoro)

*[← Índice das funcionalidades](../features.md)*

Bloco "Foco" (`showFocus`, default desligado).

| Parâmetro | Default | Limite na UI |
|---|---|---|
| Foco | 25 min | 5–120 (passo 5) |
| Pausa curta | 5 min | 1–30 |
| Pausa longa | 15 min | 5–60 |
| Pausa longa a cada | 4 rondas | 2–8 |
| Auto-iniciar | desligado | — |

- Estado puro (`FocusTimer`): fases foco / pausa / pausa longa. Pausar guarda o tempo restante.
- Saltar uma fase de foco NÃO conta ronda; reset («Parar») volta à 1ª ronda, parado; reiniciar (`restart`) recomeça a fase atual do tempo todo, a correr, sem mexer nas rondas.
- A contagem só avança no fim real de foco; após N rondas completas → pausa longa.
- Estado persistido: sobrevive a reinício e recupera fases que acabaram com a app fechada.
- O fim de fase avisa pelos canais de aviso (pulso, mini ilha, som, notificação), respeitando Não incomodar.
- Barra de menu: ● foco / ☕︎ pausa, mm:ss, atualiza a cada segundo.

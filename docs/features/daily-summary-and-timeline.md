# Resumo do dia e gráfico de eventos do dia

*[← Índice das funcionalidades](../features.md)*

**Gráfico de eventos do dia** (antes «Linha do tempo»; bloco «Hoje», `showTimeline` desligado por omissão; Definições → Cards → «Hoje» ou o olho no modo «Editar»)
- Com o bloco desligado perde-se o botão «resumo» que está nele; o resumo automático continua, porque tem interruptor próprio.
- Eventos de hoje por ordem cronológica.
- Gráfico de eventos por hora em colunas (`HourlyColumnChart`, também em Definições → Atividade, com um dia escolhido): intervalo desde a 1ª atividade ou 08h, mínimo 6h, até à hora atual. Horas sem eventos ficam com um traço discreto; as colunas ficam esbatidas exceto a hora atual e a de pico, acesas com brilho; a coluna mais alta mostra o número; a hora atual aparece como «agora». Passar o rato numa coluna diz a hora e o total. Hora de pico = a mais cedo em caso de empate.
- "detalhes" abre Definições → Atividade no dia de hoje; o «Período» escolhe outro dia (30 dias), com gráfico e «Em números», ou todos juntos.

**Resumo/briefing**
- Automático (`briefingAuto` ligado, default): exatamente 1×/dia, no primeiro refresh do dia, ou seja, quando o GitHub e o Jira fizeram ambos uma leitura que funcionou depois das 05:00 de hoje (ou não têm nada para ler: desligados, por configurar, sem login, ou o Jira sem uso). Uma leitura falhada, como sem rede logo ao acordar o Mac, um limite de pedidos ou um erro do servidor, não conta, para o resumo trazer o que mudou durante a noite; uma fonte que continue a falhar 30 min (contados a partir das 05:00 ou de quando começou a falhar) deixa de ser esperada (`DayBriefing.readingCounts`). Se sair vazio e o dia anterior foi um dia útil (não sábado nem domingo), não gasta o dia: volta a ser calculado uma vez na leitura seguinte do GitHub ou do Jira, para o caso de as mudanças da noite ainda não estarem no registo (`DayBriefing.retriesEmpty`, `briefingEmptyRetry`); se continuar vazio, o dia fica gasto (`.sourceRefreshed` → `DayBriefing.isDailyDue`). Mostra o que mudou desde o resumo automático do dia anterior (`briefingLastShown`; sem isso, 24h atrás), por isso apanha a noite e, à segunda, o fim de semana. Esse primeiro refresh gasta o dia mesmo sem novidades (nesse caso não mostra nada); relançar a app, acordar o Mac ou leituras seguintes não o voltam a abrir até ao dia seguinte.
- Manual (botão "resumo"): o dia de hoje inteiro (etiqueta «Hoje»), ou desde a última vez que viste a ilha se for mais antiga (`briefingLastSeen`; sem isso, 24h atrás) (`DayBriefing.manualSince`).
- Anunciado na mini ilha ("Resumo do dia: 3 PRs · 2 Jira"); o bloco completo aparece na abertura seguinte até "ok" (marca como visto).
- Etiquetas: "Desde as 09:30", "Desde ontem · 18:12", "Desde 12 out · 18:12". O botão "resumo" mostra-o manualmente.

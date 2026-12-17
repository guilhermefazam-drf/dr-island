# Custo e tokens

*[← Índice das funcionalidades](../features.md)*

- `CostStore` refresca a cada 5 min. Master switch `costEnabled` (default ligado); sem ele não varre os logs.
- Mostra hoje, 7 dias, 14 dias, total e por família (Opus / Sonnet / Haiku / Outros, pelo nome do modelo).
- Preços editáveis, em USD por milhão de tokens:

| Família | Input | Output |
|---|---|---|
| Opus | 5 | 25 |
| Sonnet | 3 | 15 |
| Haiku | 1 | 5 |
| Outros | 3 | 15 |

- Cache write = 1,25× o preço de input; cache read = 0,1×.
- Os tokens mostrados não incluem cache reads (mostrados à parte).
- Formatação: "1,2 M", "340 mil", "$1,23" / "$12".
- Mostrar na ilha: `showCost` (default desligado).

> [!warning] Estimativa
> É "equivalente à API", não o gasto real de quem tem subscrição. Preços a confirmar em anthropic.com/pricing.

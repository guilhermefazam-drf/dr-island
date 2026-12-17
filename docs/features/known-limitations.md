# Limitações conhecidas

*[← Índice das funcionalidades](../features.md)*

> [!warning] A ter em conta
> - O endpoint de uso do Claude não é documentado e pode mudar.
> - A app não está notarizada por defeito (1ª abertura: botão direito → Abrir). Sem certificado estável, o macOS esquece a permissão de Acessibilidade a cada build.
> - O Focus requer Acesso Total ao Disco.
> - O Now Playing do sistema depende do helper no `perl`.
> - Os custos são estimativa; preços a confirmar em anthropic.com/pricing.
> - CodeRabbit e a barra "CodeRabbit + 1 pessoa, ou + 2 com `2nd_review` no Jira" são regra específica da equipa.
> - O campo Jira `customfield_10127` é específico desta instância.
> - Cada `scripts/bundle.sh release` muda a assinatura ad-hoc e o macOS pode voltar a pedir a permissão de Acessibilidade do botão de pausa do player.
> - A marca de dono ainda não foi vista no ecrã real (só compilada e testada); o confetti foi validado num snapshot, mas não a correr.
> - O desenho do cometa/brilhos na mini ilha foi validado só no código (o snapshot de teste não apanha animações a meio); a confirmar no ecrã real.
> - A contagem de comentários usa janelas de 30 comentários/reviews/threads por PR; num PR muito comentado (o 2370 tem 41) a contagem dos meus pode ser ligeiramente imprecisa. Se um comentário meu e um de outra pessoa chegam entre duas leituras, o alerta sai (há um de outra pessoa).
> - A regra de aprovação só conta o CodeRabbit se este der uma review de aprovação (se só comentar, nenhum PR chega a "aprovado").
> - Com a ilha fechada, uma mudança de faixa pode demorar até 30 s a aparecer (ao abrir a ilha lê logo).
> - O render de teste da mini ilha (`DR_ISLAND_COLLAPSED=1 DR_ISLAND_PEEK=…`) sai vazio; já acontecia antes da v0.2.0 de 11/dez e a causa não foi encontrada. Os renders da ilha aberta e fechada funcionam.
> - Ainda não vistos no uso real: a retenção dos avisos em ecrã inteiro, a mini ilha num só ecrã com monitor externo, as mensagens clicáveis com erros verdadeiros e os previews no Xcode (o alvo da app é um executável).

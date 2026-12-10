# Ilha arrastável (ecrãs sem notch)

*[← Índice das funcionalidades](../features.md)*

- Só em ecrãs **sem notch**; num ecrã com notch a ilha fica sempre no notch (uma posição guardada para esse ecrã é ignorada, e volta a valer se o ecrã deixar de ter notch).
- **Arrastar:** carregar na pílula ou na barrinha fechada e mover mais de **4 pt**. Um clique sem movimento abre a ilha. O arrasto fica no ecrã onde começou: largar com o rato noutro monitor encaixa na borda mais próxima do próprio ecrã.
- **Encaixe:** ao largar, vai para a borda mais próxima das quatro (cima, baixo, esquerda, direita); num canto (empate) ganha cima/baixo. Largar perto do centro do topo (±2 % da largura) volta ao centro, o comportamento por omissão.
- **Hover com atraso:** em ecrãs sem notch (no centro ou fora dele) a ilha só abre **0,4 s** depois de o rato parar em cima dela (cada movimento recomeça a contagem) e sem botões carregados; com notch abre logo, como antes.
- **Posição guardada por ecrã** (`islandPlacements`, JSON por `stableID`, fora da sincronização por gist): borda + fração 0…1 (ao longo da largura em cima/baixo, da altura útil nas laterais), por isso sobrevive a mudanças de resolução. Se o ecrã encolher, a barrinha é mantida inteira dentro dele.
- **Em cima / em baixo, fechada:** uma barrinha de **320 pt** com, por ordem, uso do Claude (%), PRs (teus + a rever, na cor do pior estado), Jira (tasks · aprovações) e o foco (tempo que falta) ou a música (com marquee). Partes sem dados escondem-se. Em cima encosta ao topo; em baixo flutua **6 pt** acima do Dock, com os cantos todos arredondados.
- **Em cima / em baixo, aberta:** uma **faixa** com os cards lado a lado (as colunas do «Editar» lidas da esquerda para a direita, de cima para baixo; no Bento os números grandes numa coluna à esquerda), cada card com a largura de uma coluna, altura máxima **40 %** do ecrã (scroll dentro de cada card) e scroll horizontal se não couber; fica a **12 pt** das laterais do ecrã. Em baixo tudo cresce para cima (a ilha é desenhada espelhada e o texto volta a ficar direito); o dock passa para cima dos cards, o cabeçalho fica junto à barrinha, e os avisos, o cometa, as faíscas e os confetis sobem a partir da barrinha (a gravidade continua para baixo).
- **Nas laterais, fechada:** uma barrinha vertical de **44 × 220 pt** colada à borda da área útil (fica ao lado de um Dock nessa lateral), com os mesmos números empilhados (ícone + valor; a música só com o ícone), a borda do Claude e o pulso de aviso. Fica dentro da área útil com **12 pt** de margem.
- **Nas laterais, aberta:** um painel numa só coluna ao lado da barrinha (cards um por baixo do outro, com scroll; o dock só com os atalhos de apps), ao nível da barrinha e deslocado para caber; não tem a página «Gestão». Aberta, só a barrinha e o cartão contam para o rato: o resto da coluna deixa passar os cliques e afastar o rato do cartão fecha-a. Os avisos aparecem num cartão ao lado da barrinha, com os avatares da aprovação do lado de dentro.
- **Ecrã completo:** com a barrinha em baixo ou numa lateral, esconde-se toda enquanto uma app está em ecrã completo; em cima faz como no notch (esconde a borda e os pontos, os avisos continuam).
- **Repor:** Definições → Geral → Ecrãs mostra a posição de cada ecrã sem notch com «Repor ao centro»; o menu da barra tem «Repor ilha ao centro» (todos os ecrãs), só visível com alguma posição guardada.
- Lógica em `IslandPlacement` e `IslandPlacements` (DrIslandCore, testada); barrinha em `IslandBarSummary`.

![Barrinha no canto superior direito](../images/bar-top.png)

![Faixa aberta a partir de baixo](../images/strip-bottom.png)

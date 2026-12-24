# Avisos e alertas

*[← Índice das funcionalidades](../features.md)*

**Canais** (cada um opcional; combinam-se)

| Canal | Default | Notas |
|---|---|---|
| Pulso da borda | ligado | 2 flashes, cor do tom |
| Ponto azul | ligado | até abrir a ilha |
| Linha destacada com tag | ligado | no tema Neutro, em vez do fundo tingido, um ponto à esquerda (azul: precisa de ti; vermelho: está partido) |
| Confetti | ligado | só aparece com a Mini ilha ligada; definição `alertConfetti` (default ligado) em Definições → Avisos; botão «Celebração» simula um PR aprovado; ~2,2 s, 36 peças, animação guiada pelo relógio (`ConfettiBurst`, TimelineView) que dispara em PR aprovado ou merged |
| Aprovação de review | ligado (mesma definição) | quando um review aprova um PR meu (`reviewApproved`): um cometa verde dá a volta ao contorno da mini ilha (~1 s) a largar faíscas (riscos curtos brancos, verdes e âmbar que saltam para fora da cabeça, abrandam, caem um pouco e apagam-se; fixos e repetíveis, desenhados num `Canvas`), com uma pequena explosão de faíscas onde a volta fecha; a borda acende quando fecha e, logo a seguir, sai de trás da borda direita um avatar redondo com as iniciais de quem aprovou (um por aprovador, máx. 3, sobrepostos) com um pequeno visto verde; ~2,8 s no total, guiado pelo relógio (`ApprovalCelebration`). Não toca se o confetti já disparar no mesmo aviso. Partilha `alertConfetti` (o interruptor chama-se agora «Celebrações»); botão «Testar aprovação de review»; desligado com Reduzir movimento |
| Banner | desligado | a ilha abre sozinha uns segundos |
| Notificação macOS | desligado | requer bundle `.app` |
| Som | desligado | Basso = crítico, Glass = sucesso, Tink = resto |

- "Mini ilha" (peek): mostra só o que mudou durante ~3,5s + 0,5s por linha extra (máx. de linhas definido). O hover abre a ilha completa e substitui-a.
- Com vários ecrãs, desce só no ecrã onde está o rato (ou o primeiro); «Mini ilha em todos os ecrãs» (`alertPeekAllScreens`, default desligado, não sincronizado) volta a mostrá-la em todos. O splash do arranque vai sempre a todos.
- Por cima de uma app em ecrã inteiro a mini ilha não desce: os avisos ficam retidos e aparecem quando o ecrã inteiro termina (o splash é simplesmente saltado). «Mini ilha em ecrã inteiro» (`alertPeekFullscreen`, default desligado) muda isto.
- **Fusão de alertas**: alertas seguidos fundem-se em vez de se substituírem. As leituras do GitHub e do Jira chegam com segundos de diferença e a segunda substituía a primeira (causa de "o alerta corre mas não exibe nada" e de comentários que não apareciam). `IslandInstance.peek` junta as novas linhas às existentes (máx. 4, ficam as mais recentes, sem duplicados por id) e reinicia o temporizador.
- A mini ilha tem 320 pt de largura (`IslandLayout.peekWidth`), para não tapar a barra de menus; os títulos compridos são cortados no fim. O aviso dentro da ilha aberta tem 420 pt (`IslandLayout.noticeWidth`; numa ilha mais estreita, a largura dela). O VoiceOver lê o que aconteceu e o título (`PRChange.spoken`); a chegada de um aviso não é anunciada sozinha.
- **Avisos com a ilha aberta**: um aviso que chega com a ilha completa aberta (hover, atalho) aparece logo dentro dela, num aviso flutuante por baixo do notch (`IslandView.openNotice`): as mesmas linhas da mini ilha (origem, referência, título, etiqueta), fundo opaco e contorno na cor do aviso mais forte, máx. 4 sem duplicados. Desaparece ao fim de 5 s (+0,5 s por linha a mais), ao clicar nele ou ao fechar a ilha, e não volta a aparecer na mini ilha depois de fechar. Antes ficava guardado e só aparecia quando a ilha fechava, o que parecia não haver aviso. Durante a pré-visualização do efeito, ou sobre ecrã inteiro com a ilha fechada, continua guardado (`IslandInstance.heldPeek`) e a mini ilha mostra-o depois. A decisão está em `PeekRoute` (DrIslandCore). Vale em Camadas e Bento.
- **Nova sessão na mini ilha**: com a mini ilha visível (Mini ilha e aviso de nova sessão ligados), o cometa e o brilho verde percorrem o CONTORNO da mini ilha (`miniSessionAnimation`, usa `IslandShape` com `outlineOnly`), os dois brilhos (sparkles) aparecem ao lado dela e a mini ilha abre logo (atraso de 0,15 s em vez de 1,4 s à espera da volta do cometa). Sem mini ilha, continua no anel do notch.

**Onde se veem os avisos na ilha aberta:** no **sino** do cabeçalho, nos dois temas. Não há bloco, faixa de eventos nem número «Avisos».

**Sino** (`AlertsBell`, `AlertsPopover`)
- No canto superior direito do cabeçalho, com o número de avisos de hoje por ler. O cabeçalho agrupa da esquerda para a direita: estado («ao vivo»), sino, um separador e as ações (gestão, editar, atualizar, definições). Com a ilha abaixo de 700 pt de largura, o estado é só o ponto.
- Clicar abre, dentro da ilha, a lista dos últimos 8 avisos, por baixo do sino e por cima das colunas, com fundo opaco. Sem avisos diz «Sem avisos».
- Cada linha é a mesma do histórico (`EntryRow`): um ponto na cor do tipo de aviso, a mensagem completa («GIT - CI passou: #2649») e há quanto tempo. As já lidas ficam esbatidas.
- Clicar numa linha abre o PR ou a task; «Ver histórico» abre o histórico completo.
- Fecha ao clicar fora dela (noutro ponto da ilha, que só fecha a lista, ou noutra app), ao clicar de novo no sino, em «Ver histórico» ou ao fechar a ilha.
- Com avisos por ler, o sino fica cheio e na cor de destaque, e dá um salto ao abrir a ilha e a cada aviso que chega com ela aberta (sem salto com «reduzir movimento»). Fechar a lista, ou a ilha, marca-os como lidos (`alertsReadAt`): o número desaparece, as linhas da lista ficam esbatidas e as etiquetas das linhas limpam-se.
- Não é um popover do sistema: a ilha é uma janela que não fica ativa, e um popover fecharia sozinho.

**Exemplos na mini ilha**

| | |
|---|---|
| ![CI falhou](../images/alert-ciFailed.png) | ![CI passou](../images/alert-ciPassed.png) |
| **CI falhou** no teu PR | **CI passou** |
| ![Alterações pedidas](../images/alert-changesRequested.png) | ![Conflitos](../images/alert-conflicts.png) |
| **Alterações pedidas** num review | **Conflitos** com a branch de destino |
| ![Novo review](../images/alert-reviewRequested.png) | ![Novo comentário](../images/alert-newComment.png) |
| Pediram o teu **review** | **Novo comentário** num PR teu |
| ![Review aprovou, com o avatar de quem aprovou](../images/alert-reviewApproved.png) | ![Aprovado, com confetti](../images/alert-approved.png) |
| Alguém **aprovou** o teu PR (cometa com faíscas e o avatar) | PR **aprovado** por todos (com confetti) |
| ![Nova sessão do Claude](../images/alert-claudeSession.png) | |
| Começou uma **nova sessão** do Claude | |

**Origem do aviso**
- Todas as mensagens começam pela origem, no formato `ORIGEM - texto`: `GIT - PR aprovado: #n`, `JIRA - Novo comentário em TEP-1`. Outras origens: `CLAUDE` (nova sessão), `REDE` (offline/online), `RESUMO` (briefing, só o título).
- Vale para a notificação do macOS, a mini ilha (marca pequena com a origem antes do código), a lista do sino, o histórico (Definições → Atividade) e a linha do tempo.
- As entradas antigas do histórico foram gravadas sem origem: ao mostrar, o app junta-a (`AlertEntry.displayMessage`); os dados guardados não mudaram.

**Avisos simulados**
- Os botões de «Experimentar na ilha» (Definições → Avisos) usam um PR real da lista para mostrar a etiqueta na linha, mas NÃO são gravados nos "não vistos" (`sampleIDs`). O «novo review» de teste vai para o primeiro PR à espera do meu review (os outros, para o primeiro PR meu).

**O que avisar**
- Avisam SEMPRE: PR meu aberto, review pedido (também pedido de novo), CI, aprovações (pessoas e CodeRabbit), comentários e pedidos de alterações do CodeRabbit, alterações pedidas, conflitos, novos commits e aprovação da equipa nos PRs que já reviste.
- Configuráveis: comentários e menções (`alertComments`, ligado), merged (ligado), Jira (ligado), fechado/left (`alertOnClose`, desligado).

**Não incomodar** — silencia SOM e NOTIFICAÇÕES (não os canais visuais). Ativo por:
- "silenciar agora" manual (também no menu da barra);
- horário silencioso (22:00–08:00 por defeito, desligado; janela pode cruzar a meia-noite; início = fim → sem janela);
- Focus do macOS (default ligado; lê `~/Library/DoNotDisturb/DB/Assertions.json`; precisa de Acesso Total ao Disco, senão nunca deteta).

**Não vistos**: até 40, persistidos; limpos ao fechar a ilha depois de aberta.

**Histórico de avisos** (`AlertLog`)
- 30 dias, máx. 300, mais recentes primeiro. O mesmo alerta (mesmo PR, tipo e texto) repetido nas últimas 12 h não duplica; outro estado ou outra pessoa a aprovar é um alerta novo. Comentários, CodeRabbit e novos commits só contam como repetidos durante 1 min, porque cada um é um acontecimento novo com o mesmo texto (`repeatWindow`).
- Só PRs e Jira (offline/online, nova sessão e briefing nunca entram). Entradas de tipos antigos removidos são ignoradas ao ler.
- Filtro por origem (Tudo / PRs / Jira); clicar abre o PR/task.
- Acesso: menu da barra «Atividade…», Definições → Atividade (os últimos 30 dias ou um só dia, com o gráfico por hora e «Em números»), sino («Ver histórico»).

**Cópia de segurança do histórico** (`HistorySyncStore`, `HistorySync`; Definições → Geral → Cópia de segurança → «Guardar o histórico em»)
- O histórico fica sempre neste Mac (UserDefaults); a cópia só acrescenta. Uma falha de sincronização mostra o erro na página e no registo de erros, sem perder nada.
- **Gist do GitHub** (default): gist secreto `dr-island-sync.json` na conta do `gh` (sem tokens na app; precisa do scope `gist`). No arranque procura um gist com esse ficheiro; se não houver, cria-o. O id e a conta ficam guardados; se o `gh` mudar de conta, procura de novo. Secreto = não listado: quem tiver o link consegue abri-lo.
- **OneDrive**: pasta `Dr Island` dentro de `~/Library/CloudStorage/OneDrive-…` (a da empresa antes da pessoal), um ficheiro por Mac (`dr-island-historico-<nome-do-mac>.json`), por isso o OneDrive nunca cria cópias de conflito. Lê e junta os ficheiros de todos os Macs. Se a pasta não existir, a opção aparece como "não encontrado" e não pode ser escolhida.
- **Só neste Mac**: pede confirmação ("sem cópia de segurança"); a cópia que já existia não é apagada.
- Sincroniza ~8s após o arranque, 5s depois de cada novo aviso (junta vários) e a cada 15 min; botão "Sincronizar agora" e "Abrir gist"/"Mostrar pasta".
- Junção: união por id, mais recentes primeiro, mesmos limites (30 dias, 300). "Limpar histórico…" grava a data da limpeza (`historyClearedAt`), que viaja com a cópia: as entradas até essa data desaparecem em todos os Macs.

**Definições no gist** (`settingsSyncEnabled`, default ligado; só com a cópia em «Gist do GitHub»)
- Ficheiro `dr-island-settings.json` no mesmo gist secreto do histórico, com a data da última alteração, o Mac e os valores (`SettingsBackup`, DrIslandCore).
- Vão todas as preferências com default em `Settings.registerDefaults()`, menos (`SyncedSettings.excluded`): caminho do `gh`, ecrãs (todos/desligados/ecrã da ilha), ajuste do notch, calibração interna do uso, o histórico e a sua configuração, a contabilidade desta sincronização, «silenciar agora», estado do resumo do dia, timer a correr e uso diário. O token do Jira nunca vai (só está na Keychain).
- Regras (`SettingsSync`): ganha a alteração mais recente (`settingsChangedAt`, carimbada ~2 s depois de uma preferência mudar neste Mac); um Mac que nunca sincronizou as definições (`settingsSyncedOnce`) adota as do gist; só se aplicam chaves conhecidas e do mesmo tipo; o que vem do gist não conta como alteração local.
- Sincroniza com o histórico (arranque, 15 min, "Sincronizar agora") e 5 s depois de uma alteração. Ao sair do modo «Editar» da ilha («Concluído», atalho ou a ilha a fechar) o layout vai logo, sem esperar (`settingsEditFinished`). Uma falha aparece à parte em Definições → Geral → Cópia de segurança e no registo de erros, sem afetar o histórico.

**Registo de erros: o que não é escrito** (`ErrorLog`; `~/Library/Logs/DrIsland/errors.log`, menu da barra → «Registo de erros…»)
- A mesma mensagem da mesma fonte só é escrita uma vez a cada 30 min.
- Falhas de rede no primeiro minuto depois de o Mac acordar não ficam registadas.
- A linha por cada abrir/fechar da ilha só é escrita com `DR_ISLAND_TRACE_ISLAND=1`.

**Offline/online**: a borda fica vermelha sem rede (`NetworkMonitor`); a mini ilha avisa "Sem ligação à internet" / "Ligação restabelecida"; ao voltar a rede (após 2s) atualiza tudo.

**Logo na ilha**: o logo da Doutor Finanças aparece pequeno, a branco (60 % de opacidade) no canto superior esquerdo da ilha aberta, à altura do notch, como marca de água (`IslandView.watermark`), sem interceptar cliques.

**Splash no arranque**: ~1s depois de abrir, a mini ilha mostra o logo da Doutor Finanças (`Packaging/Resources/DoutorFinancasLogo.svg`, copiado pelo `bundle.sh`; fora do `.app` não aparece), mesmo com o banner de avisos desligado, com a animação descrita em [Layout e aparência](./layout-and-appearance.md). A borda do notch e os pontos de atenção/novidades/sincronização só aparecem depois do splash terminar (`IslandState.splashPending`; se o splash não chegar a tocar, são libertados ao fim de 8s). Nos primeiros 15s após o arranque, as mudanças de rede não abrem a mini ilha ("Offline"/"Online"), mas a borda vermelha e o refresh ao voltar a rede mantêm-se.

## Resumo rápido

Ver [Avisos e alertas](./alerts.md) para canais e regras, e a tabela de tons em [Pull Requests](./github-pull-requests.md).

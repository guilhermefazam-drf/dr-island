# Histórico de alterações

*[← Índice das funcionalidades](../features.md)*

## Por lançar

## v1.1.2 (22/dez/2026)

- A ilha ocupa no máximo 70% da altura do ecrã; acima disso as colunas fazem scroll.
- No Neutro, cards e linhas têm menos espaço à volta, para caber mais.
- Os azuis partem do azul da Doutor Finanças (`#0099CC`), mais fosco no Neutro.
- Os avisos estão no sino do cabeçalho nos dois temas, com as linhas do histórico; saem o bloco «Avisos recentes», a faixa de eventos e o número «Avisos».

## v1.1.1 (22/dez/2026)

- Corrigido: as colunas cortavam o fundo do último card; agora crescem com o conteúdo e só fazem scroll quando não cabem no ecrã.

## v1.1.0 (22/dez/2026)

- «A rever»: um PR onde te pediram review fica na lista até o aprovares (também se só o comentaste ou a review foi descartada); os aprovados saem.
- Sino (tema Neutro): o número conta os avisos de hoje por ler e, havendo, o sino muda para a cor de destaque e dá um salto; fechar a lista ou a ilha marca-os como lidos. A lista fecha ao clicar fora dela.
- Cabeçalho em três grupos (estado, sino, ações) com mais espaço; numa ilha estreita o «ao vivo» é só o ponto.
- O resumo do dia só corre depois de o GitHub e o Jira lerem com sucesso (com rede), para vir completo; uma fonte que falhe durante 30 min deixa de ser esperada. Se sair vazio depois de um dia útil, volta a ser calculado uma vez na leitura seguinte.
- O Jira deixa de fazer pedidos quando nada na ilha o usa (cards Jira, Sprint, Backlog e Git escondidos, estilo Camadas e avisos do Jira desligados).
- O gráfico de eventos do dia (bloco «Hoje», antes «Linha do tempo» nas Definições) passa a vir desligado; liga-se em Definições → Conteúdo.
- Os atalhos ficam no rodapé, pequenos e à esquerda, também no tema Clássico; sai o dock centrado.
- Bloco Claude: a linha «Semana» marca «redefinida» no dia em que a Anthropic reinicia a semana antes do tempo e «promoção» quando a resposta de uso trouxer uma; a dica mostra a semana por produto e os créditos de uso.
- Ficam só dois temas: **Clássico** (as cores originais, o padrão) e **Neutro** (o antigo Calma). Meia-noite, Aurora e Claro saem; quem os tinha passa a Clássico. Novo interruptor **Liquid Glass** (macOS 26+) em Aparência: o corpo da ilha fica em vidro e a faixa do notch continua preta.
- Novo tema **Neutro** (no início chamado Calma): cinzento com um acento azul para o que precisa de ti e vermelho para o que está partido; verde e âmbar ficam onde têm significado (anel do Claude, aprovações, CI, sprint goal, bugs e features). As linhas trocam os fundos coloridos por um ponto à esquerda.
- O bloco **Avisos recentes** passa a vir desligado (em Bento sai também o número Avisos e a faixa de eventos). Os avisos continuam: pulso, mini ilha, banner, notificações e histórico. Liga-se em Definições → Conteúdo.
- No tema Neutro os avisos passam a um sino no cabeçalho (com o número de hoje) que abre a lista dos últimos 8 dentro da ilha; sem faixa nem bloco de avisos.
- Splash de arranque novo, baseado no preloader da Doutor Finanças, e ícone da app novo.
- Bento: os números de uma linha única esticam para a ocupar; as colunas voltam ao topo a cada abertura e o topo dos cards já não é cortado na animação.
- Registo de erros com menos ruído: a mesma mensagem só a cada 30 min, sem falhas de rede logo depois de o Mac acordar e com o traço de abrir/fechar só com `DR_ISLAND_TRACE_ISLAND=1`.
- Compila, testa e instala só com as Command Line Tools (`scripts/test.sh`), sem o Xcode.
- `DR_ISLAND_NO_SPLASH=1` salta o splash do arranque em desenvolvimento e nas imagens da documentação.
- Ocultar e voltar a mostrar blocos da ilha, no modo «Editar» e em Definições → Layout.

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

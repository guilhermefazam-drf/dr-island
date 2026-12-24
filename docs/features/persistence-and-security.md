# Persistência e segurança

*[← Índice das funcionalidades](../features.md)*

- Token do Claude: lido do Keychain do Claude Code e guardado só em memória; nunca escrito nem registado.
- Token do Jira: só no Keychain (`com.fazam.token-island` / `jira-api-token`), com cache em memória.
- GitHub: sem tokens na app; usa o `gh` autenticado.
- UserDefaults: preferências e estado (cache do uso, baselines de PRs/Jira, mutes, estado do foco, não vistos, `alertsReadAt` (quando os avisos foram lidos pela última vez, para o número do sino; só neste Mac, fora da cópia no gist), `briefingLastSeen`, `briefingEmptyRetry` e `usageWeeklyEarlyResetAt`, estes dois só neste Mac). As preferências têm cópia no gist (ver «Definições no gist»).
- Transcripts do Claude Code: só leitura.
- Jira: só https.

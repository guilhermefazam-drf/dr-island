# Marca de dono nas linhas

*[← Índice das funcionalidades](../features.md)*

- Avatar redondo no FIM de cada linha de PR e de task, com uma cor estável por nome (`AvatarColor`).
- Só nas linhas dos outros: as iniciais do autor/responsável (círculo com cor estável por nome). Quando é meu não aparece nada.
- Iniciais: nome com 2+ palavras → primeira e última (Luís Pedro Bettencourt Costa → LC); uma só palavra/login → 2 primeiras letras (luisinhoc → LU).
- Dica ao passar o rato: o nome completo.
- Definição `showOwner` (default ligado) em Definições → Conteúdo → "Dono nas linhas".
- Útil sobretudo nas Reviews e Aprovações, onde as linhas são de outras pessoas.
- Lógica em `Owner` (DrIslandCore).

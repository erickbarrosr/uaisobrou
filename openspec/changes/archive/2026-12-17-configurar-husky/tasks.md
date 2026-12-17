# Tasks

## 1. Instalação e registro

- [x] 1.1 Adicionar `husky`, `@commitlint/cli` e `@commitlint/config-conventional` como dependências de desenvolvimento em `frontend/`. Confirmar a instalação pelo npm e conferir as três entradas no manifesto e no lockfile.
- [x] 1.2 Configurar `prepare` para registrar o Husky a partir da raiz Git e documentar a ativação em `CONTRIBUTING.md`. Executar `npm run prepare` em `frontend/` e conferir `git config --local --get core.hooksPath`. Em uma cópia isolada, verificar também que a instalação termina sem registrar hooks com `HUSKY=0`, sem metadados Git e com dependências apenas de produção.

## 2. Validação das mensagens

- [x] 2.1 Versionar a configuração Conventional Commits do Commitlint e o hook `frontend/.husky/commit-msg`. Executar o hook registrado com um arquivo de mensagem cujo caminho tenha espaços e verificar que uma mensagem válida retorna código zero.
- [x] 2.2 Em um checkout descartável, verificar via `git commit` que `fix(transacoes): corrigir cálculo do saldo` cria um commit e que `corrigir saldo` é rejeitada com diagnóstico do Commitlint e a referência `HEAD` permanece igual após a tentativa rejeitada.

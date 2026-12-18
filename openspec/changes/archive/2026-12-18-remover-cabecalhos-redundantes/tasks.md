# Tarefas

## 1. Remoção do cabeçalho local

- [x] 1.1 Remover o cabeçalho de Movimentações, Contas e Categorias e limpar os seletores usados exclusivamente pelo bloco. Remover `RouterLink` de Contas e Categorias. Conferir que as três introduções continuam nos templates e que os links contextuais de Movimentações ainda usam `RouterLink`.

## 2. Verificação integrada

- [x] 2.1 Com uma sessão autenticada, abrir as três rotas a 360 px e 1280 px. Confirmar a ausência do cabeçalho duplicado, conferir o espaçamento acima da introdução e verificar que o menu indica a rota ativa. Voltar ao Dashboard pelo menu de cada tela e conferir os atalhos de Movimentações para Contas e Categorias nos estados em que aparecem.
- [x] 2.2 Em `frontend/`, executar `npm run build` e `npm test -- --watch=false` e confirmar que ambos passam.

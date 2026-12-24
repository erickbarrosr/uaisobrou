# Tarefas

## 1. Valor inicial em Nova transação

- [x] 1.1 Inicializar e reiniciar o campo **Valor** de `MovimentacoesComponent` com zero centavos, usando a formatação de `CampoMonetarioComponent`. Verificar no teste do formulário que o input exibe `0,00` ao abrir, após salvar e após cancelar uma edição, e que ao editar exibe o valor registrado.
- [x] 1.2 Preservar o mínimo de um centavo também quando a pessoa tenta salvar sem interagir com o campo. Verificar no teste existente que o zero inicial apresenta erro junto ao campo sem chamar o serviço e que R$ 0,01 chega ao serviço como um centavo. Executar os testes de movimentações e do campo monetário.

## 2. Verificação no navegador

- [x] 2.1 Em telas estreita e larga, abrir **Nova transação**, tentar salvar com `0,00`, digitar um valor positivo e salvar. Conferir a mensagem de validação, o retorno a `0,00` e a exibição do valor salvo ao abrir a edição.

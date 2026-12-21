# Tarefas

## 1. Entrada monetária compartilhada

- [x] 1.1 Implementar a conversão dos dígitos para centavos e a formatação automática em pt-BR. Verificar digitação, colagem com R$, zero, campo vazio e limite de R$ 999.999.999,99.
- [x] 1.2 Integrar o campo compartilhado aos formulários reativos. Verificar em teste o carregamento programático, a limpeza da entrada e a invalidação do formulário após substituir um valor válido por um acima do limite.

## 2. Formulários

- [x] 2.1 Integrar o campo ao saldo e à dívida inicial em Contas. Exercitar o cadastro com zero e com valor colado, o bloqueio de campo vazio e a edição sem mudar o saldo inicial. Conferir os centavos enviados ao serviço.
- [x] 2.2 Integrar o campo às receitas, despesas, compras e pagamentos em Transações. Exercitar criação e edição, envio com Enter ainda em foco e bloqueio de zero ou valor acima do limite. Conferir os centavos enviados e a rejeição do pagamento acima da dívida.

## 3. Verificação integrada

- [x] 3.1 Executar a suíte de testes e o build do frontend. Em telas estreitas e largas, exercitar criação e edição nos dois formulários e conferir teclado, colagem, mensagem junto ao campo e correspondência entre o valor exibido e o enviado.

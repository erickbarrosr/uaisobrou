# Proposta

## Por quê

A Vercel já publica a `main` em Production e as branches de trabalho em Preview. Para tornar o GitHub Flow confiável, o projeto precisa verificar mudanças antes do merge, isolar os dados financeiros de produção e coordenar o deploy do frontend com as migrações do banco.

## O que muda

- Executar build, testes do Angular e testes SQL em PRs para a `main`. Proteger a `main` com PR e verificações obrigatórias, com zero aprovações exigidas.
- Usar o Preview automático da Vercel nas branches de trabalho, inicialmente com o Supabase de homologação compartilhado e dados de teste.
- Preparar um Supabase separado para Production e configurar as URLs de autenticação e o envio de e-mails de confirmação e recuperação.
- A partir do merge na `main`, publicar o frontend de produção após as migrações da mesma revisão concluírem com sucesso. Documentar como verificar a publicação e recuperar uma falha.

## Capacidades

### Novas capacidades

- `entrega-continua` abrange as verificações para merge, o isolamento do Preview e a publicação coordenada em produção.

### Capacidades modificadas

## Impacto

- GitHub Actions, regras da `main` e documentação de contribuição e operação.
- Configuração do build Angular, integração Git da Vercel e variáveis por ambiente.
- Histórico de migrações do Supabase de homologação, provisionamento do banco de produção e configuração do Supabase Auth.
- A entrega usa os ambientes hospedados Preview e Production. Provisionar um banco por PR e criar uma branch permanente de homologação ficam fora do escopo.

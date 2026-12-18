# Tarefas

## 1. Publicação no GitHub

- [x] 1.1 Integrar a criação da Release com notas automáticas após a confirmação do domínio e o registro da tag. Verificar a ordem das operações, o link publicado e a ausência de tentativa quando o deploy ou a tag não forem confirmados.
- [x] 1.2 Consultar a Release pela tag antes de criar e após uma falha de criação. Verificar o reaproveitamento de uma Release existente, a recuperação de uma resposta perdida e a indicação de erros de consulta ou rascunhos pendentes.

## 2. Recuperação após o deploy

- [x] 2.1 Completar a Release no caminho de reexecução do deploy ativo. Simular uma falha depois do registro da tag e verificar que a retomada publica as notas sem instalação, migração, build ou nova promoção.
- [x] 2.2 Verificar que uma pendência de Release permite que a próxima revisão elegível prossiga, com a conferência da tag da publicação ativa ainda em vigor.
- [x] 2.3 Atualizar `docs/entrega.md` com o link registrado pela automação e a recuperação por reexecução ou publicação avulsa. Conferir que o procedimento identifica a tag e o SHA publicado quando o domínio já avançou.

## Acompanhamento após o merge

- No primeiro deploy com o novo fluxo, conferir se a Release publicada tem notas e usa a tag do mesmo commit confirmado no domínio de produção.

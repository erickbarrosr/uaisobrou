# Design

## Context

O Git opera na raiz do repositório. O manifesto, o lockfile e a instalação de dependências ficam em `frontend/`. A motivação está na [proposta](proposal.md).

## Goals / Non-Goals

**Objetivo**

- Ativar a validação na instalação local padrão, com um hook versionado que vale para commits de qualquer parte do repositório.

**Escopo**

- A verificação ocorre no `commit-msg` local e usa as regras de formato do Commitlint. A orientação de escrever no imperativo continua sendo editorial.

## Decisions

- Manter Husky, `@commitlint/cli` e `@commitlint/config-conventional` como dependências de desenvolvimento em `frontend/`. Reaproveitar a instalação e o lockfile existentes evita criar um segundo pacote npm para o repositório.
- Usar o script `prepare` do frontend para registrar o Husky com a raiz do Git como diretório de trabalho. Versionar o `commit-msg` em `frontend/.husky/` e a configuração do Commitlint em `frontend/`, junto às dependências que ela carrega.
- Executar o Commitlint instalado localmente a cada `commit-msg`, preservando o caminho recebido do Git ao mudar de diretório. Usar `@commitlint/config-conventional` como base para aplicar o formato documentado.

## Risks / Trade-offs

- O Git pode passar um caminho relativo para o arquivo de mensagem. Resolver o caminho a partir da raiz do repositório antes de entrar em `frontend/` e manter o argumento entre aspas para aceitar caminhos com espaços.
- O npm pode executar `prepare` em ambientes de build ou em uma cópia sem metadados Git. Permitir que a instalação termine sem registrar hooks fora de um checkout Git ou quando o Husky estiver desativado, inclusive quando o ambiente instala apenas dependências de produção.

## Migration Plan

O `npm install` em `frontend/` ativa o hook em clones novos e existentes. Depois de instalar as dependências, quem precisar repetir apenas o registro pode rodar `npm run prepare` em `frontend/`. Incluir essa instrução em `CONTRIBUTING.md`.

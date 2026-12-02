# Rascunho da ficha de segurança dos dados (Google Play Console)

Este documento é um rascunho para copiar as respostas no formulário **Data
safety / Segurança dos dados** do Google Play Console. O formulário em si só
existe dentro do Console (depende de conta paga do responsável); isto aqui
só organiza as respostas com base no que o app realmente faz hoje
(1/12/2026), para a entrada ser rápida quando a conta existir.

## O app coleta ou compartilha dados do usuário?

**Sim.**

## Tipos de dados

| Categoria | Coletado? | Compartilhado com terceiros? | Finalidade |
|---|---|---|---|
| E-mail (conta) | Sim, se o usuário criar conta | Não (fica no Firebase Authentication do próprio projeto) | Autenticação / funcionalidade do app |
| Localização aproximada/precisa | Sim, se autorizada | Enviada aos serviços meteorológicos consultados (Open-Meteo, MET Norway, INMET) | Funcionalidade do app (selecionar o ponto monitorado) |
| Relatos/histórico do usuário | Sim (armazenamento local; opcionalmente enviado a um servidor de relatos configurado pelo próprio usuário) | Só se o usuário configurar sincronização própria | Funcionalidade do app |
| Identificador do dispositivo | Sim, apenas se a sincronização opcional estiver configurada | Só com o servidor que o usuário configurar | Funcionalidade do app |

Não há coleta de: contatos, fotos, mensagens, histórico de navegação,
informações financeiras, saúde, ou dados de outros aplicativos.

## Os dados são criptografados em trânsito?

Sim — Firebase Authentication e as APIs meteorológicas usadas são HTTPS. A
sincronização opcional depende do servidor que o próprio usuário configurar
(fora do controle do app).

## O usuário pode solicitar a exclusão dos dados?

Sim. Ver seção "Direitos e contato" em
[`docs/privacy-policy.md`](privacy-policy.md) — contato:
heittorgomes@gmail.com.

## Finalidade declarada

- Funcionalidade do app (conta, localização, relatos).
- Não há uso para publicidade, nem venda de dados, nem perfis de terceiros.

## Público-alvo e classificação indicativa

Ainda não preenchido — depende de responder ao questionário oficial do
Console (perguntas sobre violência, conteúdo gerado por usuário, etc.). Como
é um protótipo didático sem conteúdo sensível, a expectativa é classificação
livre ("Livre"/"3+"), mas isso só é confirmado respondendo ao questionário
oficial.

## Pendências que dependem da conta do responsável

- Confirmar estas respostas diretamente no formulário do Console (o texto
  exato das perguntas muda com frequência).
- Responder ao questionário de classificação indicativa oficial.
- Definir o público-alvo declarado (ex.: uso geral, não voltado a crianças).

# Política de privacidade — VortexGuard

**Última atualização: 1 de dezembro de 2026**

O VortexGuard é um sistema experimental criado para detectar sinais
atmosféricos associados a tornados e analisar a evolução de tempestades severas.
As informações meteorológicas são usadas como entradas para essa finalidade,
e não apenas para exibir uma previsão do tempo. Esta política explica quais
dados são usados, para que são usados e quais controles o usuário possui.

## Dados utilizados

- **Localização:** quando o usuário autoriza, a localização do dispositivo é
  usada para selecionar o ponto meteorológico monitorado. Coordenadas podem ser
  enviadas às fontes meteorológicas configuradas para obter as condições do
  local.
- **Dados meteorológicos:** temperatura, umidade, pressão, vento, rajadas,
  precipitação, vento em altitude e indicadores derivados são recebidos de
  serviços meteorológicos e usados na análise experimental de sinais associados
  a tornados. Esses dados podem ser armazenados localmente no aparelho.
- **Histórico e relatos:** leituras, alertas e relatos inseridos pelo usuário
  podem ser mantidos no armazenamento local do dispositivo.
- **Sincronização opcional:** se o usuário configurar um servidor de relatos,
  os relatos selecionados, coordenadas informadas e um identificador técnico do
  dispositivo poderão ser enviados para esse servidor. A sincronização não é
  necessária para usar o monitoramento local.
- **Notificações:** as preferências de alertas são armazenadas no dispositivo
  para controlar quais notificações o usuário deseja receber.
- **Conta (opcional):** o usuário pode criar uma conta com e-mail e senha
  (via Firebase Authentication, serviço do Google) para identificar seus
  relatos e preferências entre sessões. O VortexGuard armazena apenas o
  e-mail informado e o identificador da conta gerado pelo Firebase; a senha
  não é visível nem armazenada pelo aplicativo, apenas pelo serviço do
  Firebase. Usar o aplicativo sem criar conta continua possível para o
  monitoramento local.

O aplicativo não vende dados pessoais e não coleta contatos, fotos,
mensagens ou conteúdo de outros aplicativos.

## Serviços de terceiros

As consultas meteorológicas podem usar serviços externos, como Open-Meteo e
MET Norway. Esses serviços podem receber a latitude e longitude necessárias
para responder à consulta. A criação e o acesso à conta usam o Firebase
Authentication (Google); o e-mail informado é processado pelo Firebase
conforme a [política de privacidade do Google](https://policies.google.com/privacy).
O usuário deve consultar também as políticas desses serviços.

## Segurança e retenção

Os históricos locais permanecem no aparelho até serem apagados pelo usuário,
limpos pelo sistema ou removidos pela função de limpeza do aplicativo.
A sincronização opcional depende da segurança, disponibilidade e política do
servidor configurado pelo usuário. Não informe tokens ou endpoints privados em
dispositivos compartilhados.

## Alertas e segurança

O VortexGuard foi criado para apoiar a detecção experimental de tornados,
mas não substitui Defesa Civil, INMET, bombeiros, autoridades locais, radar
meteorológico ou instruções oficiais. Os indicadores do aplicativo identificam
condições e sinais compatíveis com possível atividade tornádica; eles não
confirmam sozinhos a existência, localização ou intensidade de um tornado.
Em uma emergência, siga as autoridades e procure abrigo adequado.

## Direitos e contato

O usuário pode desativar a localização, desativar notificações, apagar o
histórico local, excluir sua conta (e-mail e senha) e deixar de usar a
sincronização opcional nas configurações do dispositivo ou do aplicativo.
Para dúvidas sobre esta política ou para solicitar a exclusão da conta e dos
dados associados, entre em contato pelo e-mail **heittorgomes@gmail.com**.

## Alterações

Esta política poderá ser atualizada quando novas funções ou integrações forem
adicionadas. A data no início do documento identifica a versão vigente.

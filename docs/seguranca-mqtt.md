# Segurança da comunicação MQTT

O gateway em C e o app VortexGuard funcionam em dois modos. O modo é escolhido
automaticamente pela configuração; nada muda para quem só vai apresentar o
trabalho.

| | Demonstração pública (padrão) | Seguro (broker privado) |
|---|---|---|
| Quando | Nenhuma credencial definida | `VG_MQTT_USERNAME`, `VG_MQTT_PASSWORD` (e, no gateway, `VG_MQTT_CA_FILE`) definidos |
| Broker | `broker.hivemq.com:1883` ou broker local em `127.0.0.1` | `VG_MQTT_HOST`, porta **8883** |
| Criptografia e senha | Não há: qualquer pessoa pode ler e publicar nos tópicos | TLS 1.2+, verificação do certificado e do nome do servidor, usuário e senha |
| Uso | Apresentação da disciplina, somente com dados de simulação | Estações reais ou dados que não podem ser públicos |

## Regras aplicadas pelo código

- **Configuração parcial é recusada.** Só usuário, só senha, falta do certificado
  da autoridade (gateway), broker público com credenciais ou porta diferente de
  8883 no modo seguro: o gateway encerra com uma mensagem e o app não se conecta.
  Não há volta silenciosa ao broker público.
- **Sem TLS, só o broker de demonstração ou um broker local.** Um host remoto sem
  credenciais é recusado, para não trafegar comandos abertos na rede.
- **Comandos validados no gateway.** Mensagens retidas (replay), vazias, maiores
  que 256 bytes ou com valor fora da lista (`ON`/`OFF`, `AUTO`/`SILENT`, `LOCAL`)
  são descartadas antes de chegar ao ATmega. As leituras do simulador
  (`vortexguard/command/data`) continuam limitadas a 0–150 km/h e 900–1100 hPa.
- **Credenciais nunca vão para o Git nem para o aplicativo compilado.** O gateway
  lê as variáveis de ambiente do serviço; o app as recebe em tempo de execução
  (variáveis de ambiente `VG_MQTT_USERNAME` e `VG_MQTT_PASSWORD`, ou parâmetros
  de `connect`).

## Como usar o modo seguro

1. Prepare um broker Mosquitto privado seguindo [infra/mqtt/README.md](../infra/mqtt/README.md)
   (exemplos de `mosquitto.conf` e ACL, sem segredos).
2. No PC do gateway, defina no ambiente do serviço:
   `VG_MQTT_HOST`, `VG_MQTT_USERNAME`, `VG_MQTT_PASSWORD` e `VG_MQTT_CA_FILE`
   (caminho do certificado da autoridade). Evite digitar a senha em scripts
   versionados ou no histórico do terminal.
3. Rode o gateway normalmente: `vortexguard-gateway COM6`. A mensagem
   `mqtts://...` confirma o modo seguro.
4. No app, compile com `--dart-define=VG_MQTT_HOST=<seu broker>` e forneça
   usuário e senha pelo ambiente ao abrir o programa.

## O que ainda não foi feito

Nenhum broker privado foi implantado e não houve ensaio de ponta a ponta no
modo seguro (credenciais erradas, ACL, revogação e reconexão). Até lá, a
apresentação usa o modo de demonstração pública, validado em 30/11/2026.

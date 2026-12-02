# Broker MQTT privado (proposta, não implantado)

Modelo para o **modo seguro** descrito em [docs/seguranca-mqtt.md](../../docs/seguranca-mqtt.md).
A apresentação da disciplina continua no modo de demonstração pública e não
depende destes arquivos.

- Use uma instância Mosquitto dedicada e atualizada, de preferência acessível só
  por VPN. Não exponha a porta 1883.
- `mosquitto.conf.example` escuta em `127.0.0.1:8883` por padrão; para clientes
  remotos, troque pelo IP da interface da VPN.
- Guarde senhas, identidades da ACL, endereço do servidor e chaves privadas fora
  do Git, legíveis só pelo serviço e por administradores.
- Crie contas distintas com `mosquitto_passwd` (interativo) e substitua as
  identidades de exemplo em `acl.example`.
- Use certificado de servidor válido para o nome do host. Revogar uma conta exige
  desconectar as sessões ativas (reiniciar, se preciso).

O gateway em C exige `VG_MQTT_HOST`, `VG_MQTT_USERNAME`, `VG_MQTT_PASSWORD` e
`VG_MQTT_CA_FILE`, injetados pelo ambiente do serviço. Nunca desative a
verificação do nome do servidor e não distribua credenciais compartilhadas no app.

**Critérios de aceite pendentes:** recusar acesso anônimo, credenciais erradas,
CA e nome de servidor errados; confirmar que o leitor não publica comandos, o
operador não publica telemetria e o gateway não publica comandos; telemetria e
comandos autorizados chegam ao destino; comandos inválidos e retidos são
recusados; reconexão e revogação verificadas. Depois dos testes, troque as
credenciais usadas.

Referência: <https://mosquitto.org/man/mosquitto-conf-5.html>.

# Revisão de integridade — modo seguro compatível com a demonstração

Autor do projeto: Heittor Araújo Gomes. Continuação técnica do PR 47 feita pelo Claude a pedido do titular, em 02/12/2026.

Consultas: código do PR 47 (gateway C e serviço MQTT do app), cabeçalho público `mosquitto.h` da versão 2.0.18 para verificar as assinaturas usadas, documentação do mqtt_client para Dart.
Fontes: https://mosquitto.org/api/files/mosquitto-h.html ; https://mosquitto.org/man/mosquitto-conf-5.html ; https://pub.dev/packages/mqtt_client
Similaridades: chamadas de API e diretivas são interfaces padronizadas do Mosquitto e do mqtt_client; a lógica de escolha de modo (MqttEndpoint e verificação no gateway) foi escrita para este projeto. Não identificada reprodução de trechos externos nesta revisão limitada.
Licencas: licença MIT do projeto preservada; Mosquitto e mqtt_client mantêm suas licenças; sem alteração de autoria.
Limitacoes: verificação do gateway feita com compilação -Wall -Wextra -Werror e execução com biblioteca MQTT simulada (regras de configuração); testes do app dependem do CI. Não houve broker privado nem ensaio de ponta a ponta no modo seguro; não atesta segurança operacional.
Conclusao: sem pendencias identificadas

A conclusão se restringe à integridade autoral documental. Não autoriza merge automático.

# Proteus

O projeto é `VortexGuard_RXD_4LED.pdsprj`. Ele usa
`firmware/atmega328p/main_proteus.c` e carrega
`firmware/atmega328p/VortexGuard_Proteus.hex`.

## Operação do firmware

- O modo inicial é SENSOR: RV1/PC0/ADC0 representa vento (0–150 km/h) e
  RV2/PC1/ADC1 representa pressão (900–1100 hPa).
- Os quatro LEDs são controlados separadamente pelo firmware: verde PD4,
  amarelo PD5, vermelho PD7 e azul PD2. O buzzer usa PD6.
- O LCD usa RS em PB0, E em PB1 e dados em PB2–PB5.
- O firmware envia telemetria UART a 9600 baud, 8N1. A sequência DEMO é
  opcional e pode ser iniciada por um host serial com `CMD,DEMO,ON`.

## Estado do esquemático e integração

O esquemático e o firmware Proteus permanecem sem botão E-STOP e sem Virtual
Terminal. O circuito tem quatro LEDs, LCD, dois potenciômetros e buzzer. O
fluxo UART necessita de um COMPIM no UART do ATmega e de um par de portas COM
virtuais; o projeto salvo não contém COMPIM. Não conecte saídas TX entre si.

O fluxo pretendido é ATmega → COMPIM → par serial virtual → gateway C →
Mosquitto local (`127.0.0.1:1883`) → app VortexGuard. O build do gateway foi
validado, mas o fluxo serial Proteus → app não foi: falta COMPIM/par COM.
Um teste MQTT local com mensagem publicada diretamente verifica apenas o
trecho broker → app e não comprova integração física ou com o Proteus.

O mapeamento de pinos no código não substitui a validação elétrica dos fios.
O firmware faz um teste sequencial de cada LED ao iniciar, mas a resposta de
cada LED e dos limiares precisa ser observada na simulação antes de declarar
o circuito aprovado. O projeto foi aberto no Proteus e seu desenho foi
visualizado com “Zoom To View Entire Sheet”; isso confirma a presença dos
componentes, não o funcionamento do firmware ou a conexão serial.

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
Terminal. O circuito tem quatro LEDs, LCD, dois potenciômetros, buzzer e um
COMPIM no UART do ATmega328P. PD1/TXD do ATmega vai ao RXD do COMPIM; TXD do
COMPIM vai ao PD0/RXD do ATmega. A instância do COMPIM está configurada em
COM5 a 9600 baud. Não conecte saídas TX entre si. O Windows também enumera
COM6, usada por padrão pelo gateway, mas ainda não foi confirmado que COM5 e
COM6 sejam as duas extremidades de um par virtual funcional.

| Extremidade | Sinal ligado | Pino |
|---|---|---:|
| ATmega328P U1 | PD1/TXD → RXD do COMPIM P1 | 31 → 2 |
| COMPIM P1 | TXD → PD0/RXD do ATmega328P U1 | 3 → 30 |
| Referência serial | GND comum | P1 pino 5 |

RXD e TXD do COMPIM são os sinais essenciais de dados; DCD, DSR, RTS, CTS,
DTR e RI podem permanecer sem ligação para esta comunicação UART simples.

O fluxo pretendido é ATmega → COMPIM → par serial virtual → gateway C →
Mosquitto local (`127.0.0.1:1883`) → app VortexGuard. O build do gateway foi
validado anteriormente, mas o fluxo serial Proteus → app ainda não foi
validado: falta confirmar o pareamento COM5↔COM6 e observar as leituras no app.
Um teste local de publicação e assinatura recebeu a mensagem de diagnóstico
no broker em `127.0.0.1:1883`, mas isso não valida o gateway ou a comunicação
serial. Um teste MQTT local com mensagem publicada diretamente verifica
apenas o trecho broker → app e não comprova integração com o Proteus.

O mapeamento de pinos no código não substitui a validação elétrica dos fios.
O firmware faz um teste sequencial de cada LED ao iniciar, mas a resposta de
cada LED e dos limiares precisa ser observada na simulação antes de declarar
o circuito aprovado. A captura de 29/11 mostra o desenho completo; em uma
tentativa posterior de reabertura, Proteus apresentou uma exceção interna em
`ISIS.DLL`. A captura confirma os componentes e as ligações visíveis, não o
funcionamento do firmware ou a conexão serial.

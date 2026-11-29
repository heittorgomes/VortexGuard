# Circuito e entradas simuladas

Os circuitos representam um sistema de monitoramento didático. O ATmega328P
executa o firmware e lê duas entradas analógicas; os potenciômetros substituem
os sensores físicos.

## Entradas e saídas do ATmega328P

| Sinal | SimulIDE | Proteus |
|---|---|---|
| Vento | PC0/ADC0 | PC0/ADC0 |
| Pressão | PC1/ADC1 | PC1/ADC1 |
| E-STOP | PD7, ativo baixo | Não instalado nesta versão |
| LED verde | PD2 | PD4 |
| LED amarelo | PD3 | PD5 |
| LED vermelho | PD4 | PD7 |
| LED azul | PD5 | PD2 |
| Buzzer | PD6 | PD6 |
| LCD RS/E | PB0/PB1 | PB0/PB1 |

O firmware converte ADC0 de 0 a 1023 para 0–150 km/h e ADC1 para 900–1100 hPa.
Somente a versão SimulIDE implementa E-STOP: a parada fica travada até
reiniciar o microcontrolador. É uma função didática por software, não uma
parada de segurança industrial. O perfil Proteus não tem E-STOP no firmware
nem no esquemático.

O LCD 16x2 exibe as leituras e o estado calculado. O mapeamento do LCD está
definido nas fontes C.

## Regras demonstrativas

As regras estão codificadas em C e não representam limites meteorológicos
oficiais. Entre as condições presentes estão vento acima de 80 km/h para
atenção, acima de 110 km/h ou pressão abaixo de 950 hPa para perigo, e
combinações de vento e queda de pressão para estados adicionais.

O projeto Proteus não inclui botão E-STOP nem Virtual Terminal. Também não
inclui COMPIM; por isso, a comunicação serial ao vivo com o gateway e o app
depende de uma futura conexão COMPIM/COM virtual e ainda não foi validada.
O esquemático contém LCD, dois potenciômetros, quatro LEDs com resistores e
buzzer. A pinagem declarada no firmware deve ser confirmada por teste elétrico
e pela simulação após cada alteração.

## O que não está demonstrado

- Sensores meteorológicos físicos e calibração.
- Coleta de chuva, raios, alagamento ou condições locais.
- Comunicação com serviços oficiais de alertas.
- Detecção ou previsão confiável de tornados.
- Integração validada com o firmware experimental de ESP32/gateway.

# Proteus

O projeto é `VortexGuard_RXD_4LED.pdsprj`. Ele usa
`firmware/atmega328p/main_proteus.c` e carrega
`firmware/atmega328p/VortexGuard_Proteus.hex` por caminho relativo; mantenha a
estrutura de pastas do repositório.

## Operação do firmware

- O modo inicial é SENSOR: RV1/PC0/ADC0 representa vento (0–150 km/h) e
  RV2/PC1/ADC1 representa pressão (900–1100 hPa).
- Os quatro LEDs são controlados separadamente pelo firmware: verde PD4,
  amarelo PD5, vermelho PD7 e azul PD2. O buzzer usa PD6.
- O LCD usa RS em PB0, E em PB1 e dados em PB2–PB5.
- O firmware envia telemetria UART a 9600 baud, 8N1, e aceita comandos como
  `CMD,BUZZER,OFF`, `CMD,STATUS` e `CMD,DEMO,ON`, respondendo com `ACK`.
- Leituras `vento=V,pressao=P` recebidas pela UART (Simulador do app) colocam o
  ATmega no modo RXD; o LCD mostra `A` no fim da primeira linha (`D` no modo
  demonstração). Sem novas leituras por ~3 s, ou com `CMD,SENSOR,LOCAL`, volta
  aos potenciômetros.

## Configuração do ATmega328P (U1)

| Propriedade | Valor |
|---|---|
| Program File | `firmware\atmega328p\VortexGuard_Proteus.hex` |
| CKSEL Fuses | `(1111) Ext. Crystal 8.0- MHz` |
| CLKDIV8 | `(1) Unprogrammed` |
| Clock Frequency | `16MHz` |

Com CKSEL em “Int. RC Osc. 8MHz” ou CLKDIV8 programado, o Proteus ignora os
16 MHz: o firmware fica lento e a UART sai a 4800 baud (bytes inválidos na COM6).

## Potenciômetros

| Componente | Extremidades | Cursor |
|---|---|---|
| RV1 (vento) | VCC e GND | PC0/ADC0 (pino 23) |
| RV2 (pressão) | VCC e GND | PC1/ADC1 (pino 24) |

Os pinos 23 e 24 não podem estar ligados entre si. Com os dois potenciômetros
a 50%, o LCD deve mostrar cerca de 75 km/h e 1000 hPa.

## LED azul e terminais

Para evitar fios sobrepostos aos pinos do ATmega, duas ligações usam terminais
com o mesmo nome (o Proteus liga automaticamente terminais de mesmo nome):

| Terminal | Liga | Função |
|---|---|---|
| `TX_ATMEGA` | PD1/TXD (pino 31) ↔ TXD do COMPIM (pino 3) | Telemetria para o PC |
| `LED_AZUL` | PD2 (pino 32) ↔ R4 → D4 (LED azul) | Estados Previsão e Tornado |

## Ligação serial (COMPIM P1)

O COMPIM segue a convenção da amostra oficial da Labcenter
(`SAMPLES\Interactive Simulation\COMPIM Demo\TERMECHO.pdsprj`): o pino TXD do
COMPIM é a entrada de dados que vai para o PC e o pino RXD é a saída de dados
que vem do PC. Por isso a ligação é direta:

| Extremidade | Sinal ligado | Pino |
|---|---|---:|
| ATmega328P U1 | PD1/TXD → TXD do COMPIM P1 (terminal `TX_ATMEGA`) | 31 → 3 |
| COMPIM P1 | RXD → PD0/RXD do ATmega328P U1 | 2 → 30 |

COMPIM: porta física COM5, 9600 baud, 8 bits, sem paridade, 1 bit de parada;
taxa virtual 9600. DCD, DSR, RTS, CTS, DTR e RI ficam sem ligação.

## Fluxo validado em 30/11/2026

ATmega → COMPIM (COM5) → SerialLoom (COM5 ⇄ COM6) → gateway C (COM6) →
broker MQTT → app VortexGuard. Com a simulação em execução, quadros
`fonte=ADC` chegaram ao app e o botão “Buzzer OFF” do app desligou o buzzer do
ATmega. Passo a passo e evidências em [serialloom.md](serialloom.md),
[requisitos.md](requisitos.md) e [status-validacao.md](status-validacao.md).

## Se o Proteus fechar ao abrir o projeto

- Se aparecer “Recover autosaved project?”, o diálogo pode ficar escondido
  atrás da tela inicial; responda **No** para abrir o projeto salvo.
- Edite o `.pdsprj` apenas pelo próprio Proteus. Edições externas do arquivo
  compactado já deixaram o projeto impossível de carregar.

O projeto não inclui botão E-STOP nem Virtual Terminal; o E-STOP existe apenas
no perfil SimulIDE. O circuito é didático e não substitui validação elétrica
em hardware real.

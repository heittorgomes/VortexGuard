# Arquitetura e organização do repositório

## Visão geral

O VortexGuard deste repositório é um protótipo acadêmico formado por duas
simulações AVR, um aplicativo Flutter e uma integração experimental serial /
MQTT. A cadeia completa de hardware ainda não foi validada.

```text
Potenciômetros → ATmega328P → LCD, quatro LEDs e buzzer
                                │ UART (a integrar)
                                ▼
             COMPIM → par de portas COM → gateway C
                                ▼
                     broker Mosquitto local
                                ▼
                       app Flutter VortexGuard
```

No Proteus, o firmware executa automaticamente a leitura dos potenciômetros.
O app pode receber telemetria MQTT, mas isso não significa que esteja
conectado ao simulador: o projeto Proteus ainda não inclui COMPIM nem há um
par de portas COM virtuais configurado.

## Pastas e arquivos principais

| Caminho | Conteúdo e responsabilidade |
|---|---|
| `VortexGuard_RXD_4LED.pdsprj` | Projeto Proteus com ATmega328P, LCD, dois potenciômetros, quatro LEDs/resistores e buzzer. Sem E-STOP e sem Virtual Terminal. |
| `VortexGuard_RXD_4LED_FINAL.sim1` | Circuito SimulIDE; o perfil correspondente mantém o E-STOP didático. |
| `firmware/atmega328p/` | Firmware C para os dois simuladores, Makefile de compilação e HEXs versionados. |
| `firmware/pc_gateway/` | Gateway serial/MQTT em C, Makefile e broker local de desenvolvimento. |
| `firmware/esp32/` | Firmware experimental para ESP32; requer configuração local e não é uma integração certificada. |
| `app/vortex_guard_app/` | Fontes Flutter, configurações de plataforma e testes. Builds e caches foram excluídos. |
| `app/README.md` | Configuração local do app, MQTT e Firebase sem versionar credenciais. |
| `docs/` | Site estático, arquitetura, guias dos simuladores, validação e material de apresentação. |
| `README.md` | Entrada do repositório: objetivo, limites, build e atalhos para documentação. |
| `ENTREGA.md` | Lista de artefatos e ressalvas da entrega acadêmica. |
| `.gitignore` | Ignora builds, caches e arquivos locais de configuração/credenciais. |

## Firmware e sinalização

O perfil Proteus lê ADC0 como vento (0–150 km/h) e ADC1 como pressão
(900–1100 hPa). Os estados experimentais selecionam os LEDs verde PD4,
amarelo PD5, vermelho PD7 e azul PD2; o buzzer usa PD6. LCD: RS PB0, E PB1 e
dados PB2–PB5. A sequência de demonstração é opcional.

O perfil SimulIDE tem outro mapeamento de LEDs e E-STOP em PD7. Não use a
pinagem de uma versão para carregar o HEX da outra.

## Comunicação e fronteiras de validação

O gateway inclui `mosquitto.h` e publica linhas `VG,...` em
`vortexguard/telemetry`. O app assina esse tópico. Para testar o percurso
completo, ainda é necessário:

1. conectar TX/RX do ATmega ao COMPIM respeitando direções e terra comum;
2. configurar COMPIM e um par COM virtual ligado ao gateway;
3. iniciar Mosquitto e o app, e conferir a telemetria recebida;
4. registrar teste por cenário, não apenas a compilação.

Um publish MQTT direto ajuda a verificar broker → app, mas não testa Proteus,
serial ou gateway. Consulte [o estado de validação](status-validacao.md).

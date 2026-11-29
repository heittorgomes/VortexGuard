# Arquitetura e organização do repositório

## Visão geral

O VortexGuard deste repositório é um protótipo didático formado por duas
simulações AVR, um aplicativo Flutter e uma integração experimental serial /
MQTT. O app também pode consultar modelos meteorológicos públicos e avisos
ativos do INMET, em uma trilha independente do circuito. A cadeia completa de
hardware ainda não foi validada.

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
O app pode receber telemetria MQTT e consultar dados meteorológicos externos,
mas essas funções não significam que esteja conectado ao simulador: o projeto
Proteus ainda não inclui COMPIM nem há um par de portas COM virtuais
configurado. O app não publica comandos MQTT para controlar o circuito.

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
| `docs/` | Site estático, arquitetura, guias dos simuladores, validação e contexto de aplicação real. |
| `README.md` | Entrada do repositório: objetivo, limites, build e atalhos para documentação. |
| `ENTREGA.md` | Inventário técnico dos arquivos e do estado de validação. |
| `.gitignore` | Ignora builds, caches e arquivos locais de configuração/credenciais. |

## Firmware e sinalização

O perfil Proteus lê ADC0 como vento (0–150 km/h) e ADC1 como pressão
(900–1100 hPa). Os estados experimentais selecionam os LEDs verde PD4,
amarelo PD5, vermelho PD7 e azul PD2; o buzzer usa PD6. LCD: RS PB0, E PB1 e
dados PB2–PB5. A sequência de demonstração é opcional.

O perfil SimulIDE tem outro mapeamento de LEDs e E-STOP em PD7. Não use a
pinagem de uma versão para carregar o HEX da outra.

## Fontes C e aplicativo

Os arquivos C versionados têm funções diferentes:

| Arquivo | Função e estado |
|---|---|
| `firmware/atmega328p/main_proteus.c` | Firmware do ATmega328P para o perfil Proteus. |
| `firmware/atmega328p/main_simulide.c` | Firmware do ATmega328P para o perfil SimulIDE. |
| `firmware/pc_gateway/main.c` | Gateway serial/MQTT em C; a compilação é validada, mas o fluxo serial do Proteus ainda não. |
| `firmware/esp32/main.c` | Exemplo experimental com configuração placeholder; não é uma integração validada. |
| `app/vortex_guard_app/windows/runner/native/telemetry_native.c` | Código nativo auxiliar da plataforma Windows; o app principal é escrito em Dart/Flutter. |

O cliente MQTT do app assina `vortexguard/telemetry` e interpreta campos
`VG,...` como `vento`, `pressao`, `queda`, `confianca` e `janela_s`. O gateway
publica telemetria nesse formato. Isso estabelece compatibilidade de formato
no código, não prova uma conexão ao vivo do circuito. O app atual recebe
telemetria, mas não publica comandos para o gateway.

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

## Fontes meteorológicas do aplicativo

Separadamente da telemetria do circuito, o app pode consultar dados de modelos
da Open-Meteo e da MET Norway e avisos ativos do INMET. Essas consultas
dependem de internet e não são leituras dos potenciômetros ou do ATmega328P.
Os indicadores calculados pelo app são experimentais e não constituem previsão
meteorológica validada nem aviso oficial.

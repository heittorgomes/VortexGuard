# Inventário do repositório

O repositório contém projetos Proteus e SimulIDE, firmwares AVR e HEXs,
aplicativo Flutter sem credenciais Firebase, gateway serial/MQTT e
documentação técnica. Os binários e caches de build não são versionados.

## Componentes principais

- [Firmware SimulIDE](firmware/atmega328p/main_simulide.c)
- [Firmware Proteus](firmware/atmega328p/main_proteus.c)
- [Projeto SimulIDE](VortexGuard_RXD_4LED_FINAL.sim1)
- [Projeto Proteus](VortexGuard_RXD_4LED.pdsprj)
- [Fonte do aplicativo Flutter](app/vortex_guard_app/)
- [Site do VortexGuard](docs/index.html)
- [Contexto real, Brasil e mundo](docs/visao-vida-real.md)
- [Arquitetura e pastas](docs/arquitetura.md)

## Estado de validação

Os firmwares AVR foram compilados localmente com `-Wall -Wextra -Werror`; o
gateway C e o app têm validações anteriores no histórico do repositório. O
workflow do GitHub Actions passou na
[execução #4](https://github.com/heittorgomes/VortexGuard/actions/runs/46318353014)
para AVR, gateway, Flutter e build Windows. O CI não executa os simuladores.

O esquema Proteus foi aberto e mostra quatro LEDs, LCD, dois potenciômetros e
buzzer, sem E-STOP nem Virtual Terminal. Ainda são necessários testes
interativos para confirmar cada LED, os dois canais ADC e o LCD.
O Proteus agora contém COMPIM em COM5/9600 e o UART está ligado cruzado ao
ATmega328P. O Windows enumera COM5 e COM6, mas não foi confirmado que formem
um par virtual. A simulação Proteus, o broker em `localhost:1883` e a cadeia
Proteus → gateway → app ainda não foram demonstrados juntos. No SimulIDE, o
arquivo salvo mais recente tem caminho relativo para o HEX, mas ainda requer
reabertura e teste manual dos dois potenciômetros, LCD, LEDs e E-STOP.

Consulte [o registro detalhado](docs/status-validacao.md). O protótipo não é
equipamento meteorológico certificado e não deve ser usado para emitir
alertas reais ou orientar decisões de segurança.

## Itens ainda necessários para a entrega acadêmica

O repositório reúne os códigos-fonte, os dois projetos de simulação e a
documentação. Antes de entregar, falta confirmar acesso do professor ao
repositório (ele está privado), validar a comunicação serial e o broker, fazer
capturas reais das leituras variando, terminar o relatório e inserir no corpo
dele o link público ou autorizado do vídeo. O vídeo ainda não foi gravado.
Consulte o [checklist da entrega](docs/checklist-entrega.md).

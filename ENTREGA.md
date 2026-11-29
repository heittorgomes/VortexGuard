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
- [PDF: contexto real, Brasil e mundo](docs/visao-vida-real.pdf)
- [Arquitetura e pastas](docs/arquitetura.md)

## Estado de validação

Em 29/11/2026, os firmwares AVR e o gateway C foram recompilados a partir das
fontes versionadas. `flutter analyze` e `flutter test` também passaram. O
workflow do GitHub Actions passou na [execução #4](https://github.com/heittorgomes/VortexGuard/actions/runs/46318353014)
para AVR, gateway, Flutter e build Windows; o pacote para Windows foi enviado
como artefato, com validade de 30 dias. O CI não substitui a simulação dos
circuitos.

O esquema Proteus foi aberto e mostra quatro LEDs, LCD, dois potenciômetros e
buzzer, sem E-STOP nem Virtual Terminal. Ainda são necessários testes
interativos para confirmar cada LED, os dois canais ADC e o LCD.
COMPIM/par COM ainda não estão configurados, então a comunicação ao vivo
Proteus → gateway → app não deve ser apresentada como validada.

Consulte [o registro detalhado](docs/status-validacao.md). O protótipo não é
equipamento meteorológico certificado e não deve ser usado para emitir
alertas reais ou orientar decisões de segurança.

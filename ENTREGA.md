# Material organizado para entrega

O pacote inclui os projetos Proteus e SimulIDE, firmwares AVR e HEXs,
aplicativo Flutter sem credenciais Firebase, gateway serial/MQTT, documentação,
site estático e PDFs.

## Arquivos para revisar

- [Firmware SimulIDE](firmware/atmega328p/main_simulide.c)
- [Firmware Proteus](firmware/atmega328p/main_proteus.c)
- [Projeto SimulIDE](VortexGuard_RXD_4LED_FINAL.sim1)
- [Projeto Proteus](VortexGuard_RXD_4LED.pdsprj)
- [Fonte do aplicativo Flutter](app/vortex_guard_app/)
- [Site do VortexGuard](docs/index.html)
- [Roteiro do vídeo](docs/roteiro-video.pdf)
- [PDF: contexto real, Brasil e mundo](docs/visao-vida-real.pdf)
- [Arquitetura e pastas](docs/arquitetura.md)

## O que está validado e o que falta

Em 29/11/2026, os firmwares AVR e o gateway C foram recompilados a partir das
fontes versionadas. `flutter analyze` e `flutter test` também passaram. O
workflow do GitHub Actions também passou para AVR, gateway e app e executa
essas verificações em cada push e pull request; ele não substitui a simulação
dos circuitos.

O esquema Proteus foi aberto e mostra quatro LEDs, LCD, dois potenciômetros e
buzzer, sem E-STOP nem Virtual Terminal. Ainda são necessários testes
interativos para confirmar cada LED, os dois canais ADC e o LCD.
COMPIM/par COM ainda não estão configurados, então a comunicação ao vivo
Proteus → gateway → app não deve ser apresentada como validada.

Consulte [o registro detalhado](docs/status-validacao.md). O protótipo não é
equipamento meteorológico certificado e não deve ser usado para emitir
alertas reais ou orientar decisões de segurança.

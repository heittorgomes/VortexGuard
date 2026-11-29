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

Os firmwares AVR compilaram em verificações anteriores; o gateway também
compilou após a instalação da biblioteca Mosquitto. Recompilar e validar a
cópia final faz parte desta entrega.

O circuito Proteus é automático, tem quatro LEDs, LCD, dois potenciômetros e
buzzer, e permanece sem E-STOP e sem Virtual Terminal. Ainda são necessários
testes interativos para confirmar cada LED, os dois canais ADC e o LCD.
COMPIM/par COM ainda não estão configurados, então a comunicação ao vivo
Proteus → gateway → app não deve ser apresentada como validada.

Consulte [o registro detalhado](docs/status-validacao.md). O protótipo não é
equipamento meteorológico certificado e não deve ser usado para emitir
alertas reais ou orientar decisões de segurança.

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

O esquema Proteus contém quatro LEDs, LCD, dois potenciômetros, buzzer e COMPIM;
a ligação cruzada do UART e a configuração COM5/9600 estão registradas no
projeto. O Proteus 8.13 encerra ao abrir com violação de acesso (`0xc0000005`), então a
execução do circuito e a cadeia Proteus → gateway → app não puderam ser
confirmadas. O SerialLoom mantém o par virtual COM5–COM6, mas os quadros MQTT de
diagnóstico não vieram do ATmega em execução no Proteus.

No SimulIDE, o circuito foi reaberto e executado em 30/11/2026. Com RV1=550 Ω
e RV2=550 Ω, o LCD indicou 67 km/h e 989 hPa (`NORMAL`). Com RV1=847 Ω, o
vento mudou para 22 km/h e a pressão permaneceu em 989 hPa; RV2=1000 Ω indicou
900 hPa (`SENSOR`). O HEX carregou e a simulação ficou em `Running`; o arquivo
foi restaurado e salvo no ponto normal. As capturas estão no registro de
validação. O teste do E-STOP permanece pendente.

Consulte [o registro detalhado](docs/status-validacao.md). O protótipo não é
equipamento meteorológico certificado e não deve ser usado para emitir
alertas reais ou orientar decisões de segurança.

## Itens ainda necessários para a entrega acadêmica

O repositório reúne os códigos-fonte, os dois projetos de simulação e a
documentação. Antes de entregar, falta confirmar acesso do professor ao
validar a comunicação serial real do Proteus, repetir o percurso MQTT e fazer
capturas reais das leituras variando, terminar o relatório e inserir no corpo
dele o link público ou autorizado do vídeo. O repositório está público. O vídeo ainda não foi gravado e seu link precisa ser inserido no relatório após a gravação.
Consulte o [checklist da entrega](docs/checklist-entrega.md).

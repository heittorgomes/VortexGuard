# Compilação e organização

## Requisitos

- GNU Make
- AVR-GCC e AVR Binutils (`avr-objcopy`)
- Microcontrolador ATmega328P configurado para 16 MHz nos simuladores

## Compilar

Na raiz do repositório, no PowerShell:

```powershell
make -C firmware\atmega328p
```

Em um terminal POSIX:

```sh
make -C firmware/atmega328p
```

O comando compila cada fonte com `-Wall -Wextra -Werror` e gera:

- `firmware/atmega328p/VortexGuard_SimulIDE.hex`
- `firmware/atmega328p/VortexGuard_Proteus.hex`

Para remover os artefatos e recompilar:

```sh
make -C firmware/atmega328p clean
make -C firmware/atmega328p
```

Os HEXs finais estão versionados para permitir abrir as simulações sem
compilação prévia. Ao modificar uma fonte, gere novamente os HEXs antes de
testar.

## Estrutura

- `main_simulide.c`: leitura manual dos potenciômetros e entradas do circuito
  SimulIDE.
- `main_proteus.c`: perfil do Proteus, que inicia lendo os potenciômetros;
  o modo DEMO é opcional.
- `firmware/esp32/main.c`: firmware experimental para uma placa ESP32; exige
  configuração local de Wi-Fi e broker.
- `firmware/pc_gateway/main.c`: gateway serial/MQTT para Windows e Linux.

Os projetos dos simuladores referenciam os HEXs usando caminhos relativos ao
repositório. Mantenha a estrutura de pastas ao mover ou clonar o projeto.
O código do ESP32 usa valores de exemplo para Wi-Fi e MQTT; configure-os
localmente e nunca publique credenciais reais.

## Compilar o gateway

O gateway precisa da biblioteca de desenvolvimento Mosquitto e do GNU Make.
No MSYS2 UCRT64 do Windows:

```sh
pacman -S --needed mingw-w64-ucrt-x86_64-mosquitto
make -C firmware/pc_gateway
```

O Makefile assume `C:\msys64\ucrt64`; ajuste `MOSQUITTO_ROOT` se o MSYS2
estiver instalado em outro local. Em Linux, instale `libmosquitto-dev` e
`make`, depois execute `make -C firmware/pc_gateway`.

Para iniciar um broker local de desenvolvimento, execute em outro terminal:

```sh
mosquitto -c firmware/pc_gateway/mosquitto-local.conf -v
```

Esse arquivo limita a escuta a `127.0.0.1` e permite clientes sem senha apenas
na máquina local; não o use como configuração de produção.

No Windows, o gateway usa `COM6` por padrão. O circuito Proteus precisa de um
COMPIM ligado ao TX/RX do ATmega e de um par de portas seriais virtuais (por
exemplo, COMPIM em COM5 e gateway em COM6). Este repositório não inclui driver
de portas virtuais. Sem esse par, o build do gateway e o teste MQTT do app não
comprovam a transmissão serial real do Proteus.

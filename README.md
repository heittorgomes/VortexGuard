# VortexGuard

[![Validação](https://github.com/heittorgomes/VortexGuard/actions/workflows/validate.yml/badge.svg?branch=main)](https://github.com/heittorgomes/VortexGuard/actions/workflows/validate.yml)

Protótipo acadêmico para demonstrar a leitura simulada de vento e pressão
atmosférica com um ATmega328P, LCD, LEDs e buzzer. O projeto contém dois
firmwares e circuitos para SimulIDE e Proteus.

Os firmwares AVR e o gateway do computador são escritos em C. O aplicativo é
desenvolvido em Flutter/Dart; o site e os guias usam HTML e Markdown.

> **Importante:** este protótipo não é um sistema meteorológico certificado,
> não prevê tornados e não substitui alertas do INMET ou da Defesa Civil.
> Os potenciômetros representam sensores; os limites do firmware são
> experimentais e não foram calibrados para uso real.

## Situação da validação

- Os dois firmwares AVR foram compilados com `-Wall -Wextra -Werror`.
- O gateway C compila com GCC UCRT64 e a biblioteca Mosquitto; o build Linux
  também passou no GitHub Actions.
- O SimulIDE foi observado em execução com firmware carregado. A validação
  interativa dos potenciômetros e do botão de emergência ainda não foi concluída.
- O HEX Proteus atual inicia no modo SENSOR para ler os potenciômetros; a
  sequência DEMO é opcional. A execução interativa desta versão ainda não foi
  confirmada. O teste anterior de 53,9 segundos foi feito com outro firmware.
- O esquemático Proteus foi aberto e o desenho foi visualizado com Zoom to View
  Entire Sheet. Os quatro LEDs, LCD, dois potenciômetros e buzzer aparecem no
  circuito; o teste funcional com o HEX atual ainda precisa ser registrado.
- A compilação AVR, a compilação do gateway, `flutter analyze` e `flutter test`
  passaram localmente. O [workflow do GitHub Actions passou](https://github.com/heittorgomes/VortexGuard/actions/runs/46315543598);
  ele valida builds e testes, não executa os simuladores Proteus ou SimulIDE.
- O projeto Proteus ainda não instancia COMPIM. O computador de validação
  mostra somente COM1, sem par serial virtual; portanto, a ligação Proteus →
  gateway → app ainda não foi comprovada.

Veja [o registro detalhado de validação](docs/status-validacao.md).
Veja também a [arquitetura e a função de cada pasta](docs/arquitetura.md).

## O que está no repositório

- `VortexGuard_RXD_4LED_FINAL.sim1` — circuito do SimulIDE.
- `VortexGuard_RXD_4LED.pdsprj` — projeto do Proteus.
- `firmware/atmega328p/` — fontes C, Makefile e HEXs usados pelos simuladores.
- `firmware/esp32/` e `firmware/pc_gateway/` — extensões experimentais.
- `app/vortex_guard_app/` — código-fonte do app Flutter; credenciais Firebase
  e Google Services não são incluídas.
- `docs/index.html` — site estático em português, pronto para GitHub Pages.
- `docs/roteiro-video.md` e `docs/roteiro-video.pdf` — fala sugerida para
  apresentação em vídeo.
- `docs/visao-vida-real.md` e `docs/visao-vida-real.pdf` — contexto real,
  tecnologias existentes e limites do protótipo.
- `docs/arquitetura.md` — função das pastas, dos firmwares e da comunicação.

## Compilar os firmwares

Requisitos: GNU Make, `avr-gcc` e `avr-objcopy`.

No PowerShell do Windows, a partir da raiz do repositório:

```powershell
make -C firmware\atmega328p
```

Em Linux, macOS ou Git Bash:

```sh
make -C firmware/atmega328p
```

O Makefile gera `VortexGuard_SimulIDE.hex` e `VortexGuard_Proteus.hex` ao lado
das fontes. Os HEXs incluídos permitem abrir os circuitos sem recompilar;
após alterar o código, compile novamente.

## Abrir os simuladores

1. Abra `VortexGuard_RXD_4LED_FINAL.sim1` no SimulIDE.
2. Abra `VortexGuard_RXD_4LED.pdsprj` no Proteus.
3. Ambos os projetos usam caminhos relativos para os HEXs dentro de
   `firmware/atmega328p/`.

Instruções detalhadas:

- [Compilação e organização](docs/build.md)
- [Circuito e entradas](docs/esquema.md)
- [SimulIDE](docs/simulide.md)
- [Proteus](docs/proteus.md)
- [Validação e limitações](docs/status-validacao.md)
- [Arquitetura e função das pastas](docs/arquitetura.md)

## Site e apresentação

O repositório remoto é [heittorgomes/VortexGuard](https://github.com/heittorgomes/VortexGuard)
(privado). O site pode ser publicado pelo GitHub Pages selecionando a pasta
`/docs` como origem. Consulte [as instruções do Pages](docs/github.md).

Para a fala do vídeo, consulte o [roteiro em Markdown](docs/roteiro-video.md)
ou o [PDF](docs/roteiro-video.pdf).

## Brasil e contexto global

O projeto é uma demonstração didática de monitoramento local. No Brasil,
consulte os avisos vigentes do [INMET](https://avisos.inmet.gov.br/). No
contexto global, a iniciativa da [Organização Meteorológica Mundial (WMO)
Early Warnings for All](https://wmo.int/all-activities/build-resilience/early-warnings-all)
trata da ampliação de sistemas de alerta antecipado.

O projeto não afirma que “não exista” no mercado um produto semelhante. A
comparação documentada separa componentes comerciais e serviços oficiais já
existentes do que ainda não foi implementado ou validado no VortexGuard.

## Licença

Distribuído sob a licença MIT. Consulte [LICENSE](LICENSE).

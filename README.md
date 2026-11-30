# VortexGuard

[![Validação](https://github.com/heittorgomes/VortexGuard/actions/workflows/validate.yml/badge.svg?branch=main)](https://github.com/heittorgomes/VortexGuard/actions/workflows/validate.yml)

Protótipo didático para demonstrar a leitura simulada de vento e pressão
atmosférica com um ATmega328P, LCD, LEDs e buzzer. O repositório reúne dois
firmwares e circuitos para SimulIDE e Proteus, além de um aplicativo
Flutter/Dart com consultas meteorológicas e leitura de telemetria MQTT.

Os firmwares AVR e o gateway do computador são escritos em C. O aplicativo é
desenvolvido em Flutter/Dart; o site e os guias usam HTML e Markdown.

> **Limites:** este projeto não é um sistema meteorológico certificado nem
> oferece previsão validada de tornados. O app consulta dados de modelos
> meteorológicos e avisos ativos do INMET separadamente do circuito; os
> indicadores experimentais não substituem alertas oficiais ou orientações
> da Defesa Civil. No circuito, potenciômetros representam sensores e os
> limites do firmware não foram calibrados para uso real.

## Situação da validação

- Os dois firmwares AVR foram compilados com `-Wall -Wextra -Werror`.
- O gateway C compila com GCC UCRT64 e a biblioteca Mosquitto; o build Linux
  também passou no GitHub Actions.
- Em 30/11/2026, o SimulIDE foi reaberto e iniciado com o HEX atual. Com RV1 e
  RV2 em 550 Ω, o LCD mostrou 67 km/h e 989 hPa (`NORMAL`); com RV1 em 847 Ω,
  o vento mudou para 22 km/h enquanto a pressão permaneceu em 989 hPa. RV2 em
  1000 Ω levou a leitura a 900 hPa (`SENSOR`). O circuito foi restaurado e salvo
  no ponto normal. Veja as [capturas do SimulIDE](docs/status-validacao.md).
  Isso valida a operação manual, não a integração MQTT.
- Em 30/11/2026 13:54, o SimulIDE foi testado de forma interativa: NORMAL
  (LED verde), ATENÇÃO a 100 km/h (LED amarelo), PERIGO a 125 km/h (LED
  vermelho) e E-STOP (`SISTEMA PARADO`, LEDs vermelho e azul).
- Os dois firmwares C e HEXs deste repositório foram sincronizados com a cópia
  compilada em 30/11/2026. O Proteus local ainda não foi validado em execução:
  o Proteus 8.13 desta estação fica parado em “Acquiring Proteus licence” ou encerra com violação de acesso à memória (`0xc0000005`): o Windows registrou falhas em `ntdll.dll` e `ISIS.DLL`, e a última tentativa indicou `MSVCR120.DLL`. É um problema da instalação, não do projeto.
- O esquemático Proteus foi aberto e o desenho foi visualizado com Zoom to View
  Entire Sheet. Os quatro LEDs, LCD, dois potenciômetros e buzzer aparecem no
  circuito; o teste funcional com o HEX atual ainda precisa ser registrado.
- A compilação AVR, a compilação do gateway, `flutter analyze` e `flutter test`
  passaram localmente. A [execução #4 do GitHub Actions](https://github.com/heittorgomes/VortexGuard/actions/runs/46318353014)
  passou nos builds AVR/gateway, análise e testes Flutter e build Windows.
  O pacote Windows foi publicado como artefato por 30 dias. O CI não executa
  os simuladores Proteus ou SimulIDE.
- O projeto Proteus contém COMPIM ligado em cruz ao UART do ATmega328P e
  configurado em COM5/9600. O par virtual COM5–COM6 é gerenciado pelo SerialLoom.
  Quadros de diagnóstico foram publicados no broker local, mas não vieram do
  ATmega em execução no Proteus; a rota real Proteus → gateway → app permanece
  sem validação.

- Em 30/11/2026 o gateway C foi testado com broker MQTT **em nuvem**
  (`broker.hivemq.com`): quadros recebidos pela serial foram publicados e
  guardados (retain + CSV), e comandos publicados na nuvem chegaram à serial
  do ATmega (`CMD,BUZZER,OFF`, `CMD,DEMO,ON`). Veja
  [como cada requisito da disciplina é atendido](docs/requisitos.md).

Veja [o registro detalhado de validação](docs/status-validacao.md) e a
[integração SerialLoom](docs/serialloom.md). Veja também a
[arquitetura e a função de cada pasta](docs/arquitetura.md).

## O que está no repositório

- `VortexGuard_RXD_4LED_FINAL.sim1` — circuito do SimulIDE.
- `VortexGuard_RXD_4LED.pdsprj` — projeto do Proteus.
- `firmware/atmega328p/` — fontes C, Makefile e HEXs usados pelos simuladores.
- `firmware/pc_gateway/` — gateway serial/MQTT em C: `vortexguard-gateway.exe
  [COM] [broker] [porta] [csv]`; publica telemetria na nuvem, grava CSV e
  repassa comandos remotos ao ATmega.
- `firmware/esp32/` — exemplo experimental, não validado.
- `app/vortex_guard_app/` — código-fonte do app Flutter; credenciais Firebase
  e Google Services não são incluídas.
- `docs/index.html` — site estático em português, pronto para GitHub Pages.
- `docs/visao-vida-real.md` — contexto real, tecnologias existentes e limites
  do protótipo.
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

O GitHub armazena e apresenta os arquivos; ele não executa Proteus ou
SimulIDE. Baixe o repositório por **Code → Download ZIP** (ou use `git clone`),
extraia a pasta inteira e mantenha a estrutura de diretórios para que os HEXs
sejam encontrados.

1. Abra `VortexGuard_RXD_4LED_FINAL.sim1` no SimulIDE.
2. Abra `VortexGuard_RXD_4LED.pdsprj` no Proteus.
3. Os dois arquivos carregam os HEXs por caminhos relativos dentro de
   `firmware/atmega328p/`.

Instruções detalhadas:

- [Compilação e organização](docs/build.md)
- [Circuito e entradas](docs/esquema.md)
- [SimulIDE](docs/simulide.md)
- [Proteus](docs/proteus.md)
- [Validação e limitações](docs/status-validacao.md)
- [Arquitetura e função das pastas](docs/arquitetura.md)

## Aplicativo Windows

O workflow do GitHub Actions compila o aplicativo para Windows e, na branch
`main`, publica o diretório de execução como artefato baixável da execução.
O pacote inclui `vortexguard.exe` e as DLLs/arquivos necessários; não copie
somente o executável. O binário não é versionado no Git.

## Site e apresentação

O repositório remoto é [heittorgomes/VortexGuard](https://github.com/heittorgomes/VortexGuard)
(público). O site pode ser publicado pelo GitHub Pages selecionando a pasta
`/docs` como origem. Consulte [as instruções do Pages](docs/github.md).

## Brasil e contexto global

O app pode consultar condições meteorológicas de modelos públicos da
[Open-Meteo](https://open-meteo.com/) e da [MET Norway](https://www.met.no/),
além de buscar avisos ativos do [INMET](https://avisos.inmet.gov.br/). Esses
recursos do app são independentes da simulação do ATmega328P: não representam
leituras dos potenciômetros nem comprovam uma ligação ao vivo com o Proteus.
O app também contém um cliente MQTT para receber telemetria, mas a cadeia
Proteus → gateway → app ainda não foi validada ponta a ponta.

No Brasil, o INMET publica avisos meteorológicos e o Cemaden monitora riscos
de desastres naturais e apoia ações de prevenção. Globalmente, a iniciativa
[Early Warnings for All da WMO](https://wmo.int/all-activities/build-resilience/early-warnings-all)
busca ampliar a cobertura de alertas antecipados até o fim de 2027, com foco
em conhecimento do risco, monitoramento e previsão, comunicação e preparação
para resposta.

O projeto não afirma que “não exista” no mercado um produto semelhante. A
comparação documentada separa componentes comerciais e serviços oficiais já
existentes do que ainda não foi implementado ou validado no VortexGuard.

## Licença

Distribuído sob a licença MIT. Consulte [LICENSE](LICENSE).

<div align="center">

**Autoria do projeto:** Heittor Araújo Gomes  
**Assistência técnica com IA:** Yuttita (ChatGPT, OpenAI) e Claude (Anthropic)

# VortexGuard

**Engenharia embarcada · Monitoramento meteorológico · Internet das Coisas**

[![Apresentação do VortexGuard](docs/media/vortexguard-capa.png)](https://heittorgomes.github.io/VortexGuard/)

[**Site oficial**](https://heittorgomes.github.io/VortexGuard/) · [**Downloads**](#-baixar-agora) · [**Vídeos**](#galeria-oficial-de-vídeos) · [**Documentação**](#documentação-técnica) · [**Roadmap**](ROADMAP.md)

[![Versão](https://img.shields.io/github/v/release/heittorgomes/VortexGuard?style=flat-square)](https://github.com/heittorgomes/VortexGuard/releases/latest)
[![CI](https://github.com/heittorgomes/VortexGuard/actions/workflows/validate.yml/badge.svg?branch=main)](https://github.com/heittorgomes/VortexGuard/actions/workflows/validate.yml)
[![Licença MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-2563eb?style=flat-square)](LICENSE)

**Protótipo acadêmico de alerta local — desenvolvido em C (AVR), com aplicativo Flutter e telemetria MQTT experimental.**

</div>

## Galeria oficial de vídeos

[![Prévia animada da apresentação — assistir na galeria](docs/media/vortexguard-preview-animado.gif)](https://heittorgomes.github.io/VortexGuard/#videos-oficiais)

**[Assistir aos vídeos com player no site oficial](https://heittorgomes.github.io/VortexGuard/#videos-oficiais)** — a prévia acima é um GIF; a galeria do site possui reprodução de MP4 com áudio.

| Vídeo | Assistir / baixar |
|---|---|
| Apresentação narrada com Vee | [MP4](docs/media/vortexguard-explicacao.mp4) |
| Demonstração real da tela | [MP4](docs/media/vortexguard-demo-ao-vivo.mp4) |
| Montagem visual dos três componentes | [MP4](docs/media/vortexguard-tres-projetos.mp4) |
| Demonstração distribuída com a versão 1.1 (28 s) | [MP4 da release](https://github.com/heittorgomes/VortexGuard/releases/download/v1.1/VortexGuard-Demo-Ao-Vivo.mp4) |

O anime 2D profissional é uma produção separada, ainda sem arquivo final publicado. A existência dos MP4 não equivale a uma nova validação audiovisual integral.


## Visão geral

| Sistema embarcado | Conectividade | Interface |
|---|---|---|
| ATmega328P, LCD, LEDs e buzzer | SerialLoom, gateway C e MQTT | Flutter para Windows e Android |

O VortexGuard integra simulação eletrônica, classificação de risco e monitoramento remoto. Não é um sistema meteorológico certificado.

### Arquitetura resumida

```mermaid
flowchart LR
  A["Proteus · ATmega328P"] <-->|Serial| B["SerialLoom"]
  B <-->|COM| C["Gateway em C"]
  C <-->|MQTT| D["Broker"]
  D <-->|Telemetria e comandos| E["App Flutter"]
  F["SimulIDE"] --> G["Demonstração manual independente"]
```

## Documentação técnica

| Para começar | Para aprofundar |
|---|---|
| [Execução local](docs/execucao-local.md) | [Arquitetura](docs/arquitetura.md) |
| [Proteus](docs/proteus.md) · [SimulIDE](docs/simulide.md) | [Firmware e compilação](docs/build.md) |
| [Configuração SerialLoom](docs/serialloom.md) | [Segurança MQTT](docs/seguranca-mqtt.md) |
| [Requisitos acadêmicos](docs/requisitos.md) | [Validação e limitações](docs/status-validacao.md) |
| [Galeria de vídeos](#galeria-oficial-de-vídeos) | [Integridade autoral](docs/integridade-autoral.md) |

## Autoria e contexto acadêmico

[![Integridade autoral - revisao documental](https://img.shields.io/badge/Integridade%20autoral-revis%C3%A3o%20documental-183B56)](docs/integridade-autoral.md)
[Politica de integridade autoral](docs/integridade-autoral.md)

**Sistema embarcado de alerta local para condições climáticas severas, em linguagem C.**
**Autor do projeto, criador do aplicativo VortexGuard e responsável pela simulação:** Heittor Araújo Gomes. O VortexGuard foi o trabalho final de Programação Procedimental da UFU (Faculdade de Engenharia Elétrica, Prof. Augusto Wohlgemuth Fleury), entregue por Heittor Araújo Gomes e Lívia Villares Souza de Paula.

**Que tipo de projeto é o VortexGuard?** Na UFU, foi o trabalho final da disciplina de Programação Procedimental (FEELT31201). Um TCC seria uma etapa acadêmica futura, ainda sem formalização. Depois da graduação, Heittor pretende continuar desenvolvendo o VortexGuard voluntariamente como projeto pessoal e profissional ao longo da carreira. Os ensaios com sensores físicos em áreas abertas fazem parte desse plano.

[Baixar o PDF sobre autoria, pesquisa de plágio e continuidade](docs/VortexGuard-autoria-e-continuidade.pdf)

[![Revisão de fontes públicas em 02/12/2026](https://img.shields.io/badge/fontes%20p%C3%BAblicas-revisadas%20em%2002%2F12%2F2026-blue)](docs/declaracao-originalidade.md#revisao-publica-autorizada)

A pedido e com autorização de Heittor, o ChatGPT pesquisou referências públicas para comparar o VortexGuard com projetos semelhantes. O selo leva às fontes, às semelhanças encontradas e aos limites da busca.

**Créditos ao reutilizar.** Ao copiar ou distribuir o software, inteiro ou em parte substancial, inclua o aviso de direitos autorais e o aviso de permissão presentes na [licença MIT](LICENSE). Para citar o projeto em um relatório, apresentação ou adaptação, use: *VortexGuard — Heittor Araújo Gomes, 2026. [Repositório oficial](https://github.com/heittorgomes/VortexGuard).*

[![Validação](https://github.com/heittorgomes/VortexGuard/actions/workflows/validate.yml/badge.svg?branch=main)](https://github.com/heittorgomes/VortexGuard/actions/workflows/validate.yml)
[![Release](https://img.shields.io/github/v/release/heittorgomes/VortexGuard?label=app%20Windows)](https://github.com/heittorgomes/VortexGuard/releases/latest)
[![Release Android](https://img.shields.io/github/v/release/heittorgomes/VortexGuard?label=app%20Android%20%28apk%29)](https://github.com/heittorgomes/VortexGuard/releases/latest)
[![Issues](https://img.shields.io/github/issues/heittorgomes/VortexGuard)](https://github.com/heittorgomes/VortexGuard/issues)
[![Licença MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-blue)](LICENSE)
![Linguagem C](https://img.shields.io/badge/firmware-C%20(AVR)-1F6FEB)
![Flutter](https://img.shields.io/badge/app-Flutter-02569B)

O circuito no **Proteus** troca dados e comandos com o aplicativo. O circuito no **SimulIDE** é uma demonstração manual independente. Heittor estuda uma etapa futura com sensores físicos em áreas abertas. [Plano de evolução](ROADMAP.md) · [Certificado declaratório de autoria](docs/certificado-declaratorio.md)

## ⬇ Baixar agora

| Arquivo | Link direto |
|---|---|
| **App Android** (.apk) | [Baixar](https://github.com/heittorgomes/VortexGuard/releases/latest/download/app-arm64-v8a-release.apk) |
| **App Windows** (.zip, assinado) | [Baixar](https://github.com/heittorgomes/VortexGuard/releases/latest/download/VortexGuard-App-Windows.zip) |
| **Proteus + SimulIDE + SerialLoom** (.zip) | [Baixar](https://github.com/heittorgomes/VortexGuard/releases/latest/download/VortexGuard-Projetos-Completos.zip) |

Com medo de baixar executáveis direto do repositório? Use o
**[site do projeto](https://heittorgomes.github.io/VortexGuard/#downloads)** —
mesmos arquivos, com explicação de cada um antes de baixar. Todo o código é
público e pode ser conferido antes.

## Sobre o projeto

Sistema embarcado didático em C (trabalho final de Programação Procedimental):
um ATmega328P lê vento e pressão (potenciômetros), classifica o risco de
tempestade e aciona LCD, quatro LEDs e buzzer. No Proteus, o circuito se
comunica com o PC pela serial (COMPIM + SerialLoom), um gateway em C publica os
dados em um broker MQTT na nuvem e o **app VortexGuard** mostra as leituras e
controla o circuito pela Internet.


## ▶ Assista à apresentação (6 min 11 s, com legendas)

[![Prévia animada da apresentação do VortexGuard — clique para assistir](docs/media/vortexguard-preview-animado.gif)](https://heittorgomes.github.io/VortexGuard/#demonstracao)

**[▶ Assistir no site do projeto](https://heittorgomes.github.io/VortexGuard/#demonstracao)** · [Abrir o MP4 no GitHub](docs/media/vortexguard-explicacao.mp4) · [Roteiro e texto da narração](docs/roteiro-video.md)

A narradora **Vee** explica os três projetos — **Proteus**, **SimulIDE** e **app VortexGuard** —, a lógica de classificação em C, a comunicação serial, a nuvem MQTT, o comando remoto, os requisitos e os próximos passos. O vídeo é uma animação feita com o código e as capturas reais dos simuladores (30/11/2026); Vee é uma personagem original com voz sintetizada.

**[▶ Gravação real da tela, narrada (83s)](docs/media/vortexguard-demo-ao-vivo.mp4)** — ao vivo neste PC (01/12/2026), com narração em voz sintetizada (pt-BR) explicando cada passo: o app e o Proteus lado a lado, o SerialLoom mencionado em segundo plano, o alerta subindo de NORMAL para ATENÇÃO e PERIGO conforme o vento aumenta pelo app, o Proteus confirmando cada estado no LCD, o retorno ao normal, e por fim o SimulIDE operado manualmente e ao vivo — o potenciômetro é girado na tela, sem app nem nuvem, e o LCD responde em tempo real até o estado PERIGO.

## Componentes do projeto e ferramentas de conexão

| Componente | Arquivo | O que faz |
|---|---|---|
| **Projeto Proteus** | [`VortexGuard_RXD_4LED.pdsprj`](VortexGuard_RXD_4LED.pdsprj) + [`firmware/atmega328p/main_proteus.c`](firmware/atmega328p/main_proteus.c) | Leitura automática dos potenciômetros, LCD, 4 LEDs, buzzer e COMPIM em COM5. Integra com o app. |
| **Projeto SimulIDE** (perfil manual) | [`VortexGuard_RXD_4LED_FINAL.sim1`](VortexGuard_RXD_4LED_FINAL.sim1) + [`firmware/atmega328p/main_simulide.c`](firmware/atmega328p/main_simulide.c) | Potenciômetros ajustados à mão, LCD, 4 LEDs, buzzer e botão E-STOP. Funciona sozinho. |
| **App VortexGuard** | Código: [`app/vortex_guard_app/`](app/vortex_guard_app/) · **Download:** [Releases](https://github.com/heittorgomes/VortexGuard/releases/latest) (Windows e Android) | Mostra a telemetria do circuito, envia comandos (Buzzer/Demo) e tem o **Simulador → Proteus**, que envia vento e pressão ao ATmega. |
| SerialLoom | [Configuração da ponte](docs/serialloom.md) | Cria o par de portas virtuais COM5 e COM6 entre o Proteus e o gateway. |
| Gateway em C | [`firmware/pc_gateway/main.c`](firmware/pc_gateway/main.c) | Ponte COM6 ↔ MQTT (`broker.hivemq.com`), grava CSV e repassa comandos ao ATmega. |

**Quem baixa o APK Android** encontra, na mesma página de
[Releases](https://github.com/heittorgomes/VortexGuard/releases/latest), o
pacote `VortexGuard-Projetos-Completos.zip` com o projeto Proteus, o projeto
SimulIDE, o firmware e o gateway + guia do SerialLoom juntos numa pasta só —
para rodar no PC Windows enquanto acompanha pelo celular. Resumindo o
controle de cada simulador: o **Proteus** é comandado automaticamente pelo
app (cartão **Simulador → Proteus**); o **SimulIDE** continua manual,
ajustado nos próprios potenciômetros/E-STOP da tela do simulador.

## Quero entender rápido / quero chegar direto a algo

| Quero… | Onde |
|---|---|
| Ver o projeto funcionando | [Vídeo](https://heittorgomes.github.io/VortexGuard/#demonstracao) e [evidências por componente](docs/images/README.md) |
| Testar a lógica no navegador | [Demonstração interativa](https://heittorgomes.github.io/VortexGuard/#demonstracao) (dados fictícios) |
| Testar o que aprendi | [Quiz rápido de 8 perguntas](https://heittorgomes.github.io/VortexGuard/#quiz) |
| Modificar o firmware | [Desafios em C para a turma](docs/desafios.md) |
| Rodar tudo no meu PC | [Execução local no Windows](docs/execucao-local.md) |
| Conferir os requisitos da disciplina | [Requisitos e evidências](docs/requisitos.md) |
| Apresentar o trabalho | [Roteiro com falas do Heittor e da Lívia](docs/roteiro-video.md#parte-2--apresentação-ao-vivo-heittor-e-lívia) |
| Perguntar ou sugerir | [Abrir uma Issue](https://github.com/heittorgomes/VortexGuard/issues/new/choose) |

## Como colocar tudo para funcionar (Proteus + app)

1. **SerialLoom:** deixe a ponte `VortexGuard` (COM5 ⇄ COM6) em execução.
2. **Gateway:** `firmware\pc_gateway\vortexguard-gateway.exe` (sem argumentos usa
   COM6 e `broker.hivemq.com`).
3. **Proteus:** abra `VortexGuard_RXD_4LED.pdsprj` e clique em Play.
4. **App:** baixe em [Releases](https://github.com/heittorgomes/VortexGuard/releases/latest),
   extraia a pasta inteira e execute `vortexguard.exe`.
5. No app, o cartão **ESCUDO ADAPTATIVO** mostra os dados do circuito e os botões
   Buzzer/Demo. No cartão **SIMULADOR → PROTEUS**, ligue a chave e mova os
   controles: o LCD do Proteus mostra os valores com **"A"** no fim da primeira
   linha e os LEDs mudam. Desligando, o circuito volta aos potenciômetros.
6. **Modo SIMULAÇÃO do app** (botão no fim da tela): o cenário simulado do app
   (calmo ou "INJETAR TEMPESTADE SIMULADA") é enviado ao Proteus a cada segundo,
   sem precisar da API real. Voltando para **API REAL**, o circuito volta aos
   potenciômetros e o app mostra a telemetria dele.

O SimulIDE não precisa de nada disso: abra `VortexGuard_RXD_4LED_FINAL.sim1`,
ligue a simulação e gire RV1/RV2 ou pressione o E-STOP.

### Inicializador para Windows

Depois de clonar ou extrair o repositório, use [o guia de execução local](docs/execucao-local.md) e rode no PowerShell:

```powershell
.\tools\start-demo.ps1 -Profile Proteus -CheckOnly
.\tools\start-demo.ps1 -Profile Proteus
```

O mesmo script aceita `-Profile SimulIDE` ou `-Profile All`. O perfil Proteus inicia SerialLoom, gateway, app e Proteus; o SimulIDE continua independente. O comando precisa ser executado no Windows com os aplicativos e a configuração COM necessários. O GitHub não executa as GUIs ou as portas seriais do computador do leitor.

> **Limites:** protótipo didático em simulação; não é sistema meteorológico
> certificado nem substitui alertas oficiais (INMET, Defesa Civil). O broker
> `broker.hivemq.com` é público e sem autenticação.

## Vida real e detecção de tornado

- [O que existe na vida real e o que ainda não existe](docs/visao-vida-real.md)
- [Como o VortexGuard poderia detectar a formação de um tornado em campo aberto](docs/deteccao-tornado.md)
  (proposta: rede de 3+ estações com barômetro, anemômetro e biruta, confirmada
  por radar e avisos oficiais).

## Organização do projeto no GitHub

| Onde | O que tem |
|---|---|
| [Issues](https://github.com/heittorgomes/VortexGuard/issues?q=is%3Aissue) | Bugs encontrados e corrigidos (fechados) e o roadmap: sensores reais, ESP32, MQTT seguro, rede de detecção, integração INMET/Cemaden |
| [Pull Requests](https://github.com/heittorgomes/VortexGuard/pulls?q=is%3Apr) | Mudanças revisadas antes de entrar em `main` |
| [Actions](https://github.com/heittorgomes/VortexGuard/actions) | A cada envio: compila os firmwares AVR e o gateway com `-Werror`, roda `flutter analyze`/`flutter test` e gera o app Windows |
| [Releases](https://github.com/heittorgomes/VortexGuard/releases) | App VortexGuard para Windows e Android pronto para baixar |
| [CHANGELOG](CHANGELOG.md) · [Como contribuir](CONTRIBUTING.md) | Histórico de versões e fluxo de trabalho |

## Evolução contínua

O projeto permanece em manutenção e evolução: alterações são organizadas em Issues e Pull Requests, avaliadas pela automação do GitHub Actions e registradas no [CHANGELOG](CHANGELOG.md). O roadmap inclui sensores reais, comunicação segura, estações distribuídas e integração com fontes meteorológicas oficiais. Cada etapa futura deve ser validada antes de ser descrita como funcional.

## Áudio dos simuladores

- **Proteus:** o projeto contém o componente `SOUNDER` (Piezo Sounder, saída pela placa de som) ligado ao pino de sirene `PD6`; o firmware gera o tom por temporizador quando o alerta está ativo e o buzzer não foi silenciado.
- **SimulIDE:** o circuito original contém `AudioOut` com `Buzzer="true"`, frequência configurada em 1 kHz, ligado ao pino digital 6; o firmware também comuta `PD6` para produzir a sirene.

Essas evidências confirmam a configuração e a lógica do áudio nos dois projetos. A audibilidade final depende do áudio habilitado no computador e das opções do simulador.

## Evidências visuais dos simuladores

**Proteus —** circuito em execução, previsão com LED azul, controle pelo aplicativo e cenário remoto:

![Painel de evidências do Proteus](docs/images/painel-evidencias-proteus.png)

**SimulIDE —** projeto mantido no perfil manual original, nos estados NORMAL, ATENÇÃO, PERIGO e E-STOP:

![Painel de evidências do SimulIDE](docs/images/painel-evidencias-simulide.png)

**App VortexGuard —** telemetria do circuito, nível de alerta e comandos remotos:

![App VortexGuard recebendo a telemetria do Proteus](docs/images/app-telemetria-proteus-2026-11-30.png)

## Situação da validação (30/11/2026)

- Firmwares AVR e gateway compilam com `-Wall -Wextra -Werror`; app com
  `flutter analyze` sem problemas e 33 testes passando; GitHub Actions aprovado.
- **Proteus:** LCD, quatro LEDs (incluindo o azul em PREVISÃO), buzzer e COMPIM
  sem erro. Telemetria `fonte=ADC` chega ao app; botão Buzzer OFF do app
  desliga o buzzer; o Simulador do app coloca o ATmega em `fonte=RXD`
  (ex.: 120 km/h / 970 hPa → LCD `VENTO 120 km/h A` / `P: 970 PERIGO`). No modo
  SIMULAÇÃO do app, a tempestade simulada leva o circuito a `VENTO 86 km/h A` /
  `P:1012 ATENCAO` (LED amarelo).
- **SimulIDE:** NORMAL, ATENÇÃO, PERIGO e E-STOP verificados na tela.
- Correções feitas no Proteus: clock (cristal externo 16 MHz), ligação
  UART↔COMPIM, potenciômetros e LED azul. Detalhes em
  [status-validacao.md](docs/status-validacao.md); requisitos da disciplina em
  [requisitos.md](docs/requisitos.md).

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

## Aplicativo Windows e Android

O workflow do GitHub Actions compila o aplicativo para Windows e, na branch
`main`, publica o diretório de execução como artefato baixável da execução.
O pacote inclui `vortexguard.exe` e as DLLs/arquivos necessários; não copie
somente o executável. O binário não é versionado no Git.

Um pacote Android (`.apk`, arquitetura arm64) também está disponível em
[Releases](https://github.com/heittorgomes/VortexGuard/releases/latest), com
login/criação de conta via Firebase (projeto `vortexguard-pro`) já
configurado e funcionando. Uma versão iOS depende de build em Mac/Xcode ou
serviço de build em nuvem com conta de desenvolvedor Apple, ainda não
configurados.

> **Importante para quem instala o APK:** o app, sozinho, não roda o
> circuito. Proteus, SimulIDE, SerialLoom e o gateway em C existem só para
> Windows e continuam rodando no PC de quem está demonstrando o projeto. O
> app (Windows ou Android) é apenas o painel remoto: ele assina a
> telemetria desse circuito por MQTT pela internet e envia comandos de
> volta. Sem um PC Windows rodando a cadeia completa em algum lugar, o app
> Android abre e funciona normalmente (login, interface), mas não mostra
> dados reais de nenhum circuito. Para rodar a cadeia completa, baixe
> também `VortexGuard-Projetos-Completos.zip` na mesma página de Releases
> (Proteus + SimulIDE + gateway + guia do SerialLoom).

`vortexguard.exe` e `vortexguard-gateway.exe` são assinados digitalmente
(certificado autoassinado, autor Heittor Araujo Gomes — certificado público
em [`docs/vortexguard-code-signing.cer`](docs/vortexguard-code-signing.cer)).
Por não vir de uma autoridade certificadora comercial, o Windows SmartScreen
e alguns antivírus ainda podem alertar sobre "editor desconhecido" — isso é
reputação padrão para qualquer executável sem certificado pago, não uma
detecção real de vírus.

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
O app também contém um cliente MQTT que recebe a telemetria do circuito e envia
comandos; a cadeia Proteus → gateway → app foi validada em 30/11/2026.

No Brasil, o INMET publica avisos meteorológicos e o Cemaden monitora riscos
de desastres naturais e apoia ações de prevenção. Globalmente, a iniciativa
[Early Warnings for All da WMO](https://wmo.int/all-activities/build-resilience/early-warnings-all)
busca ampliar a cobertura de alertas antecipados até o fim de 2027, com foco
em conhecimento do risco, monitoramento e previsão, comunicação e preparação
para resposta.

O projeto não afirma que “não exista” no mercado um produto semelhante. A
comparação documentada separa componentes comerciais e serviços oficiais já
existentes do que ainda não foi implementado ou validado no VortexGuard.

## Manutenção e colaboração

| Responsável | Função |
|---|---|
| [heittorgomes](https://github.com/heittorgomes) | Proprietário do repositório, coordenação e aprovação final das alterações. |
| ChatGPT (OpenAI) | Assistente de revisão técnica, documentação, testes e propostas de manutenção. |
| Claude (Anthropic) | Assistente de pesquisa, sugestões, revisão e manutenção técnica autorizada. |

Os assistentes seguem o [protocolo de coordenação](COORDENACAO-IA.md) para não
sobrescrever o trabalho um do outro. A autoria acadêmica indicada no início
deste README permanece inalterada.

**Cronograma permanente de evolução e melhorias:**

- **Todo dia 5 — Claude:** pesquisa e publicação de sugestões em `claude/sugestao-AAAA-MM`, condicionadas ao acesso autorizado.
- **Todo dia 6, às 9h (Brasília) — ChatGPT:** revisão técnica, validação e propostas de melhoria.
- **Após aprovação de heittorgomes:** implementação por uma única IA, em branch separada, com testes e documentação.
- **Preservação permanente:** manter este cronograma, os relatórios mensais, o histórico das melhorias e as funcionalidades aprovadas. Não remover, cancelar ou reverter melhorias ou agendamentos sem autorização explícita do proprietário; corrigir regressões mediante revisão e aprovação.
- Status das propostas: SUGERIDO, APROVADO, IMPLEMENTADO, TESTADO (somente com evidência real). Protótipos experimentais não implicam ineditismo mundial.
- Alterações de código somente após aprovação explícita do proprietário. A execução efetiva depende das automações externas e das permissões disponíveis.

**Próxima manutenção — dezembro de 2026:**

- **05/12/2026 — Claude:** pesquisa e sugestões, condicionadas à integração autorizada.
- **06/12/2026, às 9h (Brasília) — ChatGPT:** revisão das sugestões disponíveis e proposta técnica.
- **Via nuvem:** revisão do repositório e GitHub Actions sem necessidade de manter o PC ligado. Testes locais de Proteus, SimulIDE e áudio dependem de ambiente autorizado disponível.

Detalhes completos em [docs/AI_MAINTENANCE_SCHEDULE.md](docs/AI_MAINTENANCE_SCHEDULE.md).

## Licença

Distribuído sob a licença MIT. Consulte [LICENSE](LICENSE).


[Certificado declaratório de autoria e integridade (PDF)](docs/VortexGuard_Integridade_Autoral.pdf)

[Certificado declaratório de originalidade e verificação contínua](docs/certificado-originalidade-continuada.md)

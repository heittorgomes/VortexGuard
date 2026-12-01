# Histórico de versões

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/).

## [Não lançado]

### Corrigido
- Vídeo recodificado em 720p (H.264 Main 3.1, cores BT.709, AAC 44,1 kHz) porque no iPhone o áudio tocava, mas a imagem ficava parada.

### Adicionado
- Vídeo refeito com a Vee redesenhada em estilo anime 2D (contorno e cel-shading, cabelo com movimento, piscadas, expressões e gestos), cartões de capítulo, linhas de velocidade e arquivo mais leve para tocar liso no celular.
- Nova apresentação em vídeo (6 min 11 s, 720p, legendas na imagem): narradora Vee explica os três projetos, a lógica em C, serial, MQTT, comando remoto, requisitos e próximos passos. Substitui o vídeo anterior no mesmo endereço (`docs/media/vortexguard-explicacao.mp4`).
- Quiz de 8 perguntas e seção “Para o professor e a turma” no site do GitHub Pages.
- [Desafios em C para a turma](docs/desafios.md), testáveis no SimulIDE.
- Roteiro de apresentação reescrito com os nomes dos autores e falas divididas entre Heittor e Lívia.
- Vídeo explicativo narrado em português na página inicial do repositório, com miniatura clicável e demonstração dos componentes.
- Painéis de evidências do Proteus e do SimulIDE na documentação visual.
- Seção sobre áudio: firmware com sirene em PD6 e componentes SOUNDER/AudioOut configurados nos simuladores.
- Relatório atualizado com o aplicativo, a evolução contínua, detecção de tornados e galeria dos dois simuladores. O relatório permanece destinado ao Teams e não é versionado no GitHub.

### Melhorado
- README reforça que o projeto recebe revisões, otimizações, correções e novas funcionalidades ao longo do tempo.

## [1.1] — 30/11/2026

### Adicionado
- Modo **SIMULAÇÃO** do app comanda o projeto Proteus: o cenário calmo ou de
  tempestade é enviado ao ATmega a cada segundo, sem depender da API real
  (#7).
- Documento [docs/deteccao-tornado.md](docs/deteccao-tornado.md): o que existe
  na vida real, o que ainda não existe e a proposta de rede de campo (#14).
- Modelos de Issue e Pull Request, guia de contribuição e este histórico.

## [1.0] — 30/11/2026

### Adicionado
- Cartão **SIMULADOR → PROTEUS** no app (controles de vento e pressão) e
  tópicos MQTT ``vortexguard/command/data`` e ``vortexguard/command/sensor``.
- Firmware Proteus mostra ``A`` (dados do app) ou ``D`` (demonstração) na
  última coluna do LCD.
- Gateway em C com broker em nuvem (``broker.hivemq.com``) por padrão,
  histórico em CSV, status ONLINE/OFFLINE e validação das faixas recebidas.
- Release com o app para Windows.

### Corrigido
- Clock do ATmega no Proteus (cristal externo 16 MHz) (#1).
- Ligação UART ↔ COMPIM (#2).
- Conexão MQTT do app com o broker em nuvem (#3).
- Potenciômetros em curto e RV1 sem GND (#4).
- LED azul ligado ao RS do LCD (#5).
- Falsos erros de include no VS Code (#6).

## [0.9] — 29/11/2026

### Adicionado
- Projetos Proteus e SimulIDE, firmwares AVR em C, gateway serial/MQTT e app
  Flutter iniciais; integração SerialLoom COM5 ⇄ COM6.

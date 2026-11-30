# Registro de validação

Registro dos testes e limites conhecidos do projeto. Atualize-o após
reproduzir cada teste no simulador ou no hardware.

Este registro separa o que foi observado do que ainda precisa ser testado.

| Item | Resultado |
|---|---|
| Compilação dos firmwares AVR | Em 30/11/2026, `make -B -C firmware\atmega328p` passou com `-Wall -Wextra -Werror`; os dois HEXs foram gerados das fontes C revisadas nesta cópia de trabalho |
| Gateway C | Em 29/11/2026, `make -B -C firmware\pc_gateway` passou com GCC UCRT64 local e também no CI Ubuntu com `mosquitto.h` e `-Werror` |
| Análise estática do app | Em Flutter 3.47.8 local e Flutter stable no CI, a análise passou; o CI não falha por avisos informativos do SDK |
| Testes do app | `flutter test` passou localmente em Flutter 3.47.8 e no CI Ubuntu |
| Build Windows do app | Em 29/11/2026, o build local e o job Windows da [execução #4](https://github.com/heittorgomes/VortexGuard/actions/runs/46318353014) passaram; o artefato `VortexGuard-Windows` contém o executável e dependências e expira após 30 dias |
| Teste MQTT direto do app | Um teste anterior com telemetria publicada diretamente confirmou assinatura e leitura pelo app; isso não valida serial, gateway ou Proteus |
| Broker MQTT local | Em 30/11/2026, um teste local de publicação e assinatura recebeu a mensagem de diagnóstico em `127.0.0.1:1883`; isso confirma o broker local, não o gateway ou a integração com o app |
| Compatibilidade do formato de telemetria | Os nomes de campos publicados pelo gateway são aceitos pelo parser do app; é uma verificação do código, não um teste Proteus → app |
| Consultas meteorológicas no app | O código consulta Open-Meteo/MET Norway e avisos ativos do INMET; o funcionamento externo dessas fontes não foi testado nesta rodada |
| SimulIDE abre e inicia | Em 30/11/2026, o arquivo atual foi reaberto; o log mostrou `Firmware successfully loaded` e a tela ficou em `Running` |
| Potenciômetros SimulIDE | RV1=550 Ω / RV2=550 Ω: 67 km/h / 989 hPa (`NORMAL`); RV1=847 Ω / RV2=550 Ω: 22 km/h / 989 hPa (`NORMAL`); RV2=1000 Ω: 900 hPa (`SENSOR`). Circuito restaurado e salvo em 550 Ω nos dois canais |
| Níveis de alerta no SimulIDE | Em 30/11/2026 13:54–13:56, girando RV1 com a simulação em execução: 67 km/h / 989 hPa → `NORMAL` e LED verde; 100 km/h → `ATENCAO` e LED amarelo; 125 km/h → `PERIGO` e LED vermelho (capturas abaixo) |
| E-STOP SimulIDE | Validado em 30/11/2026 13:56: ao pressionar o botão, o LCD mostrou `SISTEMA PARADO` / `E-STOP ATIVO` e acenderam os LEDs vermelho e azul |
| Proteus abre com o projeto | Validado em 30/11/2026 14:23. O arquivo publicado em 29/11 travava o Proteus ao carregar (`0xc0000005`, provável edição externa do .pdsprj); foi substituído pela última versão íntegra (30/11 10:39) e o caminho do HEX foi definido pelo próprio Proteus (`firmware\atmega328p\VortexGuard_Proteus.hex`) |
| Esquemático Proteus | Foram vistos LCD, dois potenciômetros, quatro LEDs, resistores e buzzer; não foram vistos E-STOP nem Virtual Terminal no circuito |
| LCD, dois potenciômetros, quatro LEDs e buzzer no Proteus | Após a correção dos potenciômetros (30/11/2026 15:03): 50%/50% → `VENTO 75 km/h` / `P:1000 NORMAL` (LED verde); RV1 elevado → 124 km/h `PERIGO` (LED vermelho); RV1 a 81 km/h → `ATENCAO` (LED amarelo); RV2 alterou só a pressão (1038 e 998 hPa); ver [captura](images/proteus-executando-com5-2026-11-30.png) |
| Firmware Proteus sem E-STOP | Código e esquema devem permanecer sem botão E-STOP |
| Virtual Terminal Proteus | Intencionalmente ausente do esquemático |
| COMPIM e COM virtual | Corrigido em 30/11/2026: o COMPIM segue a convenção da amostra oficial Labcenter (TERMECHO), ligação direta: PD1/TXD → TXD (pino 3) e RXD (pino 2) → PD0/RXD. Antes, PD1 estava solto e RXD/TXD do COMPIM estavam em curto com PD0. COM5/9600 8N1 via SerialLoom COM5⇄COM6 |
| Serial → gateway C → MQTT em nuvem | Em 30/11/2026 13:41, quadros escritos na COM5 passaram pelo SerialLoom, foram lidos pelo gateway em COM6 e publicados em `broker.hivemq.com`; um assinante remoto recebeu telemetria, alerta e status, e o gateway gravou o CSV. Registro: [evidence/nuvem-hivemq-2026-11-30.txt](evidence/nuvem-hivemq-2026-11-30.txt). Quadros `DIAG_COM`, não gerados pelo ATmega |
| Comando remoto nuvem → gateway → serial | No mesmo ensaio, `mosquitto_pub` no broker em nuvem gerou `CMD,BUZZER,OFF` e `CMD,DEMO,ON` na COM5 (lado do ATmega) |
| Proteus ↔ app por UART/MQTT | Validado em 30/11/2026 14:32–14:40: quadros `fonte=ADC` do ATmega no Proteus chegaram ao gateway (COM6), ao broker `broker.hivemq.com` e ao app (“VortexGuard RXD conectado”, escudo ABRIGAR, janela 30 s); ver [captura do app](images/app-telemetria-proteus-2026-11-30.png) |
| Modo SIMULAÇÃO do app → Proteus | Validado em 30/11/2026 15:56: ao escolher SIMULAÇÃO o envio liga sozinho; cenário calmo → circuito `NORMAL` (11 km/h, 1013 hPa, `fonte=RXD`); "INJETAR TEMPESTADE SIMULADA" → LCD `VENTO 86 km/h A` / `P:1012 ATENCAO` e LED amarelo; voltando para API REAL → `fonte=ADC`. Capturas: [Proteus](images/proteus-cenario-tempestade-do-app-2026-11-30.png), [app](images/app-modo-simulacao-proteus-2026-11-30.png) |
| Simulador do app → Proteus | Validado em 30/11/2026 15:39: chave ligada no app → `vortexguard/command/data` → gateway → COMPIM → ATmega em `fonte=RXD`; 120 km/h / 970 hPa → LCD `VENTO 120 km/h A` / `P: 970 PERIGO`, LED vermelho; chave desligada → volta a `fonte=ADC`. Capturas: [Proteus](images/proteus-controlado-pelo-app-2026-11-30.png), [app](images/app-simulador-proteus-2026-11-30.png) |
| App → gateway/comandos de hardware | Validado: o botão “Buzzer OFF” do app gerou `CMD,BUZZER,OFF` no ATmega do Proteus e a telemetria passou a `buzzer=0`; `CMD,STATUS` respondeu `VG,STATUS=ONLINE` |
| GitHub Actions | Build AVR, gateway C, análise/testes Flutter e pacote Windows aprovados na [execução #4](https://github.com/heittorgomes/VortexGuard/actions/runs/46318353014); Proteus e SimulIDE não são executados pelo CI |
| Sensores físicos | Não existem no circuito atual; os potenciômetros são entradas simuladas |
| Integração com Cemaden | Não implementada |

## Reteste SimulIDE em 30/11/2026

O arquivo `VortexGuard_RXD_4LED_FINAL.sim1` foi aberto nesta rodada e iniciado com o HEX atualizado. O LCD mostrou 67 km/h / 989 hPa (`NORMAL`) com RV1=550 Ω e RV2=550 Ω. Ao ajustar RV2 para 1000 Ω, indicou 900 hPa (`SENSOR`); depois foi restaurado a 550 Ω e salvo. As capturas abaixo mostram as duas leituras em execução. Elas documentam o SimulIDE; não são evidência de execução do Proteus.

![SimulIDE executando, 67 km/h e 989 hPa](images/SimulIDE_67kmh_989_normal_2026-11-30.jpg)

![SimulIDE executando, 22 km/h e 989 hPa](images/SimulIDE_22kmh_989_normal_2026-11-30.jpg)

## Reteste interativo do SimulIDE (30/11/2026, 13:54)

Simulação iniciada com o HEX atual (`Firmware successfully loaded`) e o
potenciômetro RV1 girado durante a execução.

| Normal | Atenção |
|---|---|
| ![NORMAL, 67 km/h, LED verde](images/simulide-normal-67kmh-2026-11-30.png) | ![ATENCAO, 100 km/h, LED amarelo](images/simulide-atencao-100kmh-2026-11-30.png) |
| **Perigo** | **E-STOP** |
| ![PERIGO, 125 km/h, LED vermelho](images/simulide-perigo-125kmh-2026-11-30.png) | ![SISTEMA PARADO, E-STOP ATIVO](images/simulide-estop-2026-11-30.png) |

## Interpretação

A compilação AVR passou com `-Wall -Wextra -Werror`. Os quadros `DIAG_COM` foram usados só no teste isolado do gateway; o ensaio de 30/11/2026 14:32 usou telemetria real (`fonte=ADC`) do ATmega executando no Proteus.

“Abriu” ou “iniciou” não significa que todas as funções foram validadas.
Reproduza cada teste após qualquer alteração de firmware, HEX ou projeto do
simulador e atualize este registro com data e evidência.

O protótipo é didático e não deve ser utilizado para decisões de segurança,
avisos públicos ou previsão meteorológica.


## Correções do Proteus em 30/11/2026

1. Clock do ATmega: `CKSEL` estava em “Int. RC Osc. 8MHz” e `CLKDIV8` programado, o que ignorava a propriedade de 16 MHz; o firmware (compilado para 16 MHz) rodava lento e a UART saía a 4800 baud (bytes `E0 86 F8...` na COM6). Agora `CKSEL = (1111) Ext. Crystal 8.0- MHz`, `CLKDIV8 = Unprogrammed`, `Clock Frequency = 16MHz`.
2. UART ↔ COMPIM religada conforme a amostra oficial (ligação direta TXD→TXD, RXD→RXD).
3. Potenciômetros: PC0 (ADC0) e PC1 (ADC1) estavam em curto por um trecho de fio entre os pinos 23 e 24, e as duas extremidades de RV1 estavam no VCC; os dois canais liam sempre o mesmo valor (~75% da escala, 112 km/h e 1050 hPa). O trecho foi removido e a extremidade inferior de RV1 foi ligada ao GND.
4. LED azul: R4/D4 estava ligado à rede de PB0 (RS do LCD) em vez de PD2, e um fio sobre os pinos unia PD1/TXD e PD2. O fio foi removido e as ligações refeitas com terminais nomeados: `TX_ATMEGA` (pino 31 → COMPIM TXD) e `LED_AZUL` (pino 32 → R4/D4). Verificado em 30/11/2026 15:21: 81 km/h e 956 hPa → `PREV.60`, LED azul aceso, app em ANTECIPAR.
5. App: o cliente MQTT enviava CONNECT com QoS de “will” sem tópico; o broker em nuvem descartava a conexão. Corrigido em `hardware_telemetry_service.dart` (MQTT 3.1.1, sem will).

![Proteus em execução com COM5](images/proteus-executando-com5-2026-11-30.png)

![App recebendo a telemetria do Proteus](images/app-telemetria-proteus-2026-11-30.png)


## Reteste de integração app → Proteus (30/11/2026, revisão final)

- No modo **SIMULAÇÃO**, o app enviou o cenário pela cadeia MQTT → gateway C (COM6) → SerialLoom (COM6↔COM5) → COMPIM/ATmega no Proteus. Durante o cenário de tempestade, o LCD mostrou a fonte `A` (dados recebidos pela UART), 84 km/h e 1007 hPa, com estado `ATENCAO` e LED amarelo.
- No modo de interface **API REAL**, com o cartão `SIMULADOR → PROTEUS` ativado e cenário de teste em 100 km/h / 960 hPa, o LCD do Proteus exibiu os mesmos valores e `TORNADO`, com LED azul aceso. Esses números foram injetados pelo simulador do app; a palavra `TORNADO` confirma apenas a regra de classificação do firmware para esse cenário de teste, não a detecção de um tornado real.
- O perfil SimulIDE permaneceu separado e manual. A verificação de som é limitada à configuração/acionamento lógico do buzzer no simulador; não se afirma medição acústica independente nesta revisão.
- O VortexGuard segue em otimização contínua, com correções e novas melhorias documentadas no repositório. Estas observações são de simulação e não substituem sensores físicos nem alertas meteorológicos oficiais.

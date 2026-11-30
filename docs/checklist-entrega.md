# Checklist da entrega do trabalho final

## O que já está no repositório

- Projetos Proteus e SimulIDE e respectivos firmwares em C para ATmega328P.
- Fonte C do gateway serial/MQTT para computador.
- Código-fonte do aplicativo Flutter.
- Documentação técnica, arquitetura, limites do protótipo e instruções de
  compilação.
- Esquemático Proteus com COMPIM ligado ao UART do ATmega328P (PD1/TXD → TXD, RXD → PD0/RXD) em
  COM5/9600.

Repositório: <https://github.com/heittorgomes/VortexGuard>

## O que precisa ser concluído antes da entrega

1. ~~Reabrir o SimulIDE e demonstrar LCD, LEDs e E-STOP~~ — feito em
   30/11/2026 (Normal, Atenção, Perigo e E-STOP; ver status-validacao.md).
   Repetir na gravação do vídeo.
2. Abrir a versão recente do Proteus e demonstrar as leituras automáticas, LCD,
   quatro LEDs e buzzer com o HEX versionado.
3. Confirmar que COM5 e COM6 formam um par serial virtual; garantir que o
   broker em `127.0.0.1:1883` continue ativo e provar a cadeia Proteus →
   gateway → app com valores alterados no circuito.
4. Tirar capturas de tela reais das duas simulações em funcionamento e incluir
   valores de pressão e vento legíveis. As imagens de esquemático existentes
   provam a configuração visual, não o funcionamento.
5. Concluir e revisar o relatório, incluindo capa, resumo, objetivos,
   introdução, descrição do projeto, resultados, conclusão e bibliografia.
   No corpo, manter o link do repositório e inserir o link de visualização do
   vídeo.
6. Gravar uma captura de tela narrada, publicar com permissão de visualização
   para o professor e substituir o texto “ainda não gravado” pelo link. Não é
   necessário aparecer no vídeo; a captura de tela com narração é aceita.
7. O repositório já está público. Antes da entrega, conferir o link em uma
   sessão sem login.
8. Requisitos da atividade: consulte [requisitos.md](requisitos.md). Serial
   com o PC, MQTT em nuvem (`broker.hivemq.com`) e acionamento remoto
   (Internet/Wi‑Fi → gateway → serial → ATmega) foram testados em 30/11/2026
   com quadros de diagnóstico. Falta repetir o ensaio com o ATmega rodando no
   Proteus e gravar isso no vídeo. Sensores físicos e ESP32 com Wi‑Fi próprio
   continuam como trabalho futuro.

## O que existe hoje e o que é proposta

Hoje há circuitos de simulação, microcontrolador AVR em firmware C, LEDs,
LCD, buzzer, potenciômetros e um app Flutter que pode consultar fontes
meteorológicas externas e receber telemetria MQTT. A integração serial entre
Proteus, gateway, broker e app ainda aguarda validação ponta a ponta.

Uma aplicação de campo poderia substituir os potenciômetros por sensores
calibrados, usar um equipamento com conectividade Wi‑Fi ou Bluetooth, enviar
telemetria a um broker MQTT seguro, manter alertas locais e remotos e integrar
fontes oficiais de aviso. Essa arquitetura é uma proposta; sensores,
calibração, serviço em nuvem, rede redundante, ensaios de campo, validação
meteorológica e certificação ainda não existem neste projeto.

Para o roteiro de fala, consulte [roteiro-video.md](roteiro-video.md). Para
resultados já verificados e pendentes, consulte
[status-validacao.md](status-validacao.md).

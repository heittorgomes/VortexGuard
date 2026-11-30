# Checklist da entrega do trabalho final

## O que já está no repositório

- Projetos Proteus e SimulIDE e respectivos firmwares em C para ATmega328P.
- Fonte C do gateway serial/MQTT para computador.
- Código-fonte do aplicativo Flutter.
- Documentação técnica, arquitetura, limites do protótipo e instruções de
  compilação.
- Esquemático Proteus com COMPIM ligado cruzado ao UART do ATmega328P em
  COM5/9600.

Repositório: <https://github.com/heittorgomes/VortexGuard>

## O que precisa ser concluído antes da entrega

1. Reabrir a versão mais recente do projeto SimulIDE e demonstrar a mudança de
   vento e pressão no LCD, a resposta dos LEDs e o E-STOP.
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
7. O repositório está privado. Conceder acesso ao professor ou tornar público
   somente após decidir a forma de compartilhamento; conferir o link em uma
   sessão sem login antes da entrega se ele for público.
8. A atividade pede comunicação com PC, armazenamento em nuvem MQTT ou
   similar, acesso/acionamento de dispositivo e comunicação remota por
   Bluetooth ou Wi‑Fi. O protótipo atual usa broker local e entradas
   simuladas; ainda não tem sensores físicos, conexão MQTT em nuvem ou
   dispositivo remoto Bluetooth/Wi‑Fi validado. Descrever isso como limitação e
   como trabalho futuro, sem afirmar que já foi implementado.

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

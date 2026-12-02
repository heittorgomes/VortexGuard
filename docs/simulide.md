# SimulIDE

O arquivo salvo mais recentemente do circuito é
`VortexGuard_RXD_4LED_FINAL.sim1`. Ele carrega o HEX
`firmware\atmega328p\VortexGuard_SimulIDE.hex` por caminho relativo. O arquivo
preserva o arranjo atual do circuito, o E-STOP didático e as posições de
potenciômetros salvas no projeto.

## Executar

1. Abra o arquivo `.sim1` no SimulIDE.
2. Inicie a simulação.
3. Ajuste os potenciômetros para alterar as entradas de vento e pressão.
4. Observe o LCD, os LEDs e o buzzer.
5. Se desejar, pressione o botão E-STOP desta versão para observar a
   sinalização de parada didática.

Os potenciômetros simulam sensores; não são instrumentos meteorológicos.
O firmware mantém a parada do E-STOP travada mesmo após soltar o botão; é
necessário reiniciar o microcontrolador para voltar à operação normal. Esse
comportamento foi verificado no SimulIDE em 30/11/2026 (LCD SISTEMA PARADO e
LEDs vermelho e azul).
O E-STOP existe apenas no perfil SimulIDE; o perfil Proteus não o contém.

## Estado da validação

Validado em 30/11/2026: o arquivo atual foi reaberto, o log mostrou
`Firmware successfully loaded` e a simulação ficou em `Running`. Girando
RV1 e RV2 durante a execução, os quatro estados responderam como previsto —
`NORMAL` (LED verde), `ATENÇÃO` (LED amarelo), `PERIGO` (LED vermelho) e o
E-STOP (`SISTEMA PARADO`, LEDs vermelho e azul). Detalhes, horários e
capturas de tela em [status-validacao.md](status-validacao.md).

### Medição adicional dos estados e da saída de áudio

O circuito atual foi reaberto no SimulIDE 1.1.0-SR2 no Windows. O log confirmou
o carregamento do firmware. Com os ajustes salvos, o LCD indicou vento de
67 km/h, pressão 989 e estado NORMAL, com o LED verde aceso.

Durante a simulação, os dois potenciômetros responderam. Com vento de 18 km/h,
a mudança de pressão de 1068 para 920 levou o estado de NORMAL para PERIGO
(LED vermelho). Com pressão 1068 e vento de 106 km/h, o LCD mostrou ATENCAO
e o LED amarelo acendeu.

Ao acionar o E-STOP, o LCD mostrou SISTEMA PARADO e E-STOP ATIVO, com os LEDs
vermelho e azul acesos. Depois de desativar a chave e reiniciar a simulação,
o circuito voltou a NORMAL.

O medidor da sessão de áudio do SimulIDE no Windows registrou pico zero nas
40 amostras em NORMAL, sinal nas 40 amostras em PERIGO (pico de 0,5254 em uma
escala de 0 a 1) e pico zero nas 40 amostras após restaurar a pressão. Essa
medição verifica a saída de áudio do aplicativo. A reprodução nos
alto-falantes físicos depende da saída e do volume selecionados no Windows.

Para recompilar após mudanças, consulte [build.md](build.md).

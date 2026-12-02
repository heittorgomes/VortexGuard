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

Para recompilar após mudanças, consulte [build.md](build.md).

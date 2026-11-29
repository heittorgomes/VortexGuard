# SimulIDE

O arquivo do circuito é `VortexGuard_RXD_4LED_FINAL.sim1`. Ele carrega o HEX
`firmware\atmega328p\VortexGuard_SimulIDE.hex` por caminho relativo.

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
comportamento está no código, mas ainda não foi validado interativamente.
O E-STOP existe apenas no perfil SimulIDE; o perfil Proteus não o contém.

## Estado da validação

A simulação foi observada em execução e o log do SimulIDE registrou o
carregamento bem-sucedido do firmware. Ainda não foi confirmada a resposta de
cada LED, potenciômetro ou o comportamento completo do botão em uma rodada
interativa reproduzível. Não apresente esses pontos como aprovados até
concluir os testes.

Para recompilar após mudanças, consulte [build.md](build.md).

# Registro de validação

Registro dos testes e limites conhecidos do projeto. Atualize-o após
reproduzir cada teste no simulador ou no hardware.

Este registro separa o que foi observado do que ainda precisa ser testado.

| Item | Resultado |
|---|---|
| Compilação dos firmwares AVR | Em 29/11/2026, `make -B -C firmware\atmega328p` passou com `-Wall -Wextra -Werror`; os dois HEXs foram gerados da fonte versionada e o build AVR passou no CI Ubuntu |
| Gateway C | Em 29/11/2026, `make -B -C firmware\pc_gateway` passou com GCC UCRT64 local e também no CI Ubuntu com `mosquitto.h` e `-Werror` |
| Análise estática do app | Em Flutter 3.47.8 local e Flutter stable no CI, a análise passou; o CI não falha por avisos informativos do SDK |
| Testes do app | `flutter test` passou localmente em Flutter 3.47.8 e no CI Ubuntu |
| Build Windows do app | Em 29/11/2026, o build local e o job Windows da [execução #4](https://github.com/heittorgomes/VortexGuard/actions/runs/46318353014) passaram; o artefato `VortexGuard-Windows` contém o executável e dependências e expira após 30 dias |
| Serviço MQTT do app ↔ broker ativo | Verificado com Mosquitto local: conectou, assinou o tópico e recebeu uma telemetria de teste |
| Compatibilidade do formato de telemetria | Os nomes de campos publicados pelo gateway são aceitos pelo parser do app; é uma verificação do código, não um teste Proteus → app |
| Consultas meteorológicas no app | O código consulta Open-Meteo/MET Norway e avisos ativos do INMET; o funcionamento externo dessas fontes não foi testado nesta rodada |
| SimulIDE abre e inicia | A janela mostrou a simulação em execução e o log registrou o carregamento bem-sucedido de um HEX; respostas individuais ainda pendentes |
| Potenciômetros SimulIDE | Teste interativo ainda não concluído |
| E-STOP SimulIDE | Código trava até reset; teste interativo pendente |
| Proteus abre com o projeto | O projeto local abriu; o desenho ficou visível após usar “Zoom To View Entire Sheet” |
| Esquemático Proteus | Foram vistos LCD, dois potenciômetros, quatro LEDs, resistores e buzzer; não foram vistos E-STOP nem Virtual Terminal no circuito |
| LCD, dois potenciômetros, quatro LEDs e buzzer no Proteus | Presença visual confirmada; teste funcional dos quatro LEDs, entradas e LCD ainda pendente |
| Firmware Proteus sem E-STOP | Código e esquema devem permanecer sem botão E-STOP |
| Virtual Terminal Proteus | Intencionalmente ausente do esquemático |
| COMPIM e COM virtual | Ainda não configurados; esta máquina mostrou somente COM1 |
| Gateway C ↔ broker ↔ app via MQTT local | Gateway compilado; fluxo iniciado pelo gateway ainda não testado |
| Proteus ↔ app por UART/MQTT | Não validado; depende de COMPIM e par COM virtual |
| App → gateway/comandos de hardware | Não implementado; o cliente MQTT atual do app assina telemetria e não publica comandos |
| GitHub Actions | Build AVR, gateway C, análise/testes Flutter e pacote Windows aprovados na [execução #4](https://github.com/heittorgomes/VortexGuard/actions/runs/46318353014); Proteus e SimulIDE não são executados pelo CI |
| Sensores físicos | Não existem no circuito atual; os potenciômetros são entradas simuladas |
| Integração com Cemaden | Não implementada |

## Interpretação

“Abriu” ou “iniciou” não significa que todas as funções foram validadas.
Reproduza cada teste após qualquer alteração de firmware, HEX ou projeto do
simulador e atualize este registro com data e evidência.

O protótipo é didático e não deve ser utilizado para decisões de segurança,
avisos públicos ou previsão meteorológica.

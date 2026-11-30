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
| SimulIDE abre e inicia | Uma versão anterior mostrou a simulação em execução e o log registrou um HEX carregado. O arquivo mais recente ainda não foi reaberto; não afirmar que ele inicia corretamente até repetir a verificação |
| Potenciômetros SimulIDE | Teste interativo ainda não concluído |
| E-STOP SimulIDE | Código trava até reset; teste interativo pendente |
| Proteus abre com o projeto | A captura de 29/11 mostra o esquemático completo. Em tentativa posterior de reabertura, Proteus mostrou uma exceção interna em `ISI.DLL`; não há confirmação de uma execução funcional atual |
| Esquemático Proteus | Foram vistos LCD, dois potenciômetros, quatro LEDs, resistores e buzzer; não foram vistos E-STOP nem Virtual Terminal no circuito |
| LCD, dois potenciômetros, quatro LEDs e buzzer no Proteus | Presença visual confirmada; teste funcional dos quatro LEDs, entradas e LCD ainda pendente |
| Firmware Proteus sem E-STOP | Código e esquema devem permanecer sem botão E-STOP |
| Virtual Terminal Proteus | Intencionalmente ausente do esquemático |
| COMPIM e COM virtual | Esquemático atualizado contém COMPIM ligado cruzado ao UART do ATmega e configurado em COM5/9600; Windows enumera COM5 e COM6, mas pareamento e teste ponta a ponta estão pendentes |
| Gateway C ↔ broker ↔ app via MQTT local | O gateway compila e o broker local aceita publicação; o percurso serial iniciado pelo gateway continua sem teste |
| Proteus ↔ app por UART/MQTT | Não validado; depende de carregar o projeto sem erro, confirmar o par COM5↔COM6, iniciar o broker e verificar os valores alterados no app |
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

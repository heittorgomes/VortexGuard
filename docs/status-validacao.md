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
| Serviço MQTT do app ↔ broker ativo | Verificado com Mosquitto local: conectou, assinou o tópico e recebeu uma telemetria de teste |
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
| GitHub Actions | Build AVR, gateway C, análise e testes Flutter aprovados na [execução #2](https://github.com/heittorgomes/VortexGuard/actions/runs/46315543598); Proteus e SimulIDE não são executados pelo CI |
| Sensores físicos e alertas oficiais | Não fazem parte do protótipo validado |

## Interpretação

“Abriu” ou “iniciou” não significa que todas as funções foram validadas.
Reproduza cada teste após qualquer alteração de firmware, HEX ou projeto do
simulador e atualize este registro com data e evidência.

O protótipo é acadêmico e não deve ser utilizado para decisões de segurança,
avisos públicos ou previsão meteorológica.

## Requisitos da entrega no Teams

A atividade “Relatório do Trabalho Final de PP” solicita um relatório em PDF
com capa, resumo, objetivos, introdução, descrição do projeto, resultados
obtidos, conclusão e bibliografia. Também exige links para o repositório/código
e para o vídeo de apresentação, com acesso público ou autorizado ao professor.

- O DOCX de revisão foi atualizado com as seções exigidas, os registros de
  simulação e o link do repositório.
- O repositório GitHub está privado; o professor ainda precisa receber acesso
  de leitura. Nenhuma permissão foi alterada.
- O vídeo de apresentação ainda não foi publicado nem vinculado.
- A exportação do DOCX revisado para PDF permanece pendente.
- As imagens do Proteus identificadas como históricas não comprovam a
  execução da versão atual nem a comunicação UART/MQTT ponta a ponta.

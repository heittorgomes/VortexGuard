# Checklist da entrega do trabalho final

## Requisitos da disciplina

- Grupo com duas pessoas, dentro do máximo de cinco integrantes.
- Aplicação da linguagem C em microcontrolador: firmware C para ATmega328P, com leitura de entradas, classificação de risco e acionamento de LCD, LEDs e sirene.
- Comunicação com o PC pela serial: Proteus COMPIM em COM5 a 9600 baud, SerialLoom COM5–COM6 e gateway C usando COM6.
- Armazenamento e comunicação em nuvem: o gateway publica e recebe comandos via MQTT em `broker.hivemq.com:1883` e registra telemetria em CSV.
- Acionamento remoto: o app envia comandos pelo MQTT ao gateway e à serial para controlar o buzzer e enviar cenários de vento/pressão ao projeto Proteus.
- Documentação em GitHub: código C, circuitos Proteus e SimulIDE, app Flutter, gateway, instruções, imagens, Issues, Pull Requests e Actions.
- Relatório técnico em PDF: capa, resumo, objetivos, introdução, descrição, resultados, conclusão e referências, com os códigos-fontes e links do material.

## Evidências já preparadas

1. **Proteus:** projeto com COMPIM/COM5, leitura ADC, LCD, quatro LEDs (incluindo o azul em Previsão), buzzer e integração com o app. As capturas mostram execução, controle remoto e cenários enviados pelo app.
2. **SimulIDE:** circuito preservado no perfil manual original; capturas dos estados NORMAL, ATENÇÃO, PERIGO e E-STOP.
3. **Relatório para o Teams:** a cópia privada mais recente identificada localmente é `Relatorio_Tecnico_VortexGuard_v15_2026-11-30.pdf`, fora deste repositório porque contém identificações dos integrantes. Antes do envio, confira no computador que DOCX e PDF são a mesma versão e anexe o PDF ao Teams.
4. **Vídeo no repositório:** o README liga para `docs/media/vortexguard-explicacao.mp4` (apresentação narrada com telas animadas) e `docs/media/vortexguard-tres-projetos.mp4` (montagem visual animada). Nenhum dos dois é uma gravação contínua recém-capturada dos três programas. A captura ao vivo contínua ainda precisa ser gravada, revisada e publicada antes de ser apresentada como tal.
5. **Evolução do projeto:** o README e o CHANGELOG registram que o VortexGuard continua sendo revisado, otimizado e ampliado.

## Verificações técnicas e limites

- A integração Proteus → SerialLoom → gateway C → MQTT → app, e os comandos no sentido inverso, foram verificados em 30/11/2026. O gateway usa o broker público em nuvem, não `127.0.0.1:1883`.
- No modo SIMULAÇÃO do app, cenários são enviados ao Proteus sem depender da API meteorológica. No modo API REAL, o app pode consultar fontes externas e receber telemetria MQTT; essas fontes não são leituras dos potenciômetros.
- A sirene está implementada no firmware em PD6. Proteus contém `SOUNDER`; SimulIDE contém `AudioOut` com buzzer habilitado. A audibilidade ainda depende da saída de áudio e do volume configurados no computador.
- O SimulIDE permanece independente, manual e sem a ponte COM5/COM6. Não foi alterado para integrar com o app.
- Não há sensores meteorológicos físicos, calibração de campo ou detecção validada de tornados. A proposta de rede de estações é trabalho futuro; o protótipo não substitui alertas oficiais.

## Antes de entregar

1. Confirmar que o commit da atualização documental/vídeo está publicado na branch `main`; a cópia local deve estar sincronizada com o GitHub.
2. Abrir o link público do repositório e os vídeos em uma janela sem login para confirmar que o professor consegue visualizá-los.
3. Gravar uma tomada contínua e legível de Proteus, app e SimulIDE; revisar o arquivo inteiro e só então publicar o vídeo e atualizar este checklist e o relatório privado.
4. Anexar o PDF mais recente ao Teams e abrir o arquivo enviado para confirmar que é a versão final. A versão atualmente localizada é v15; não presumir que continue sendo a final se houver outra mais recente.
5. Colocar no relatório privado os links públicos do repositório e do vídeo contínuo depois que ele for publicado. Não adicionar o relatório ao GitHub.

## Proposta inicial

A foto do plano de ensino também menciona uma proposta anterior com nomes dos integrantes, nome do projeto, descrição e cronograma. Os arquivos disponíveis nesta pasta não confirmam se essa proposta já foi entregue no prazo de 24/09; conferir o registro no Teams.

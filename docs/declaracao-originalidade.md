# Declaração de originalidade e ausência de plágio

**Projeto:** VortexGuard — trabalho final de Programação Procedimental (UFU ·
Faculdade de Engenharia Elétrica · Prof. Augusto Wohlgemuth Fleury).

**Autor do projeto e responsável pela simulação:** Heittor Araújo Gomes.

**Coautoria da entrega acadêmica:** Heittor Araújo Gomes e Lívia Villares Souza de Paula.

## Declaração de Heittor Araújo Gomes

Concebi o VortexGuard para o trabalho final de Programação Procedimental e fui o responsável pela simulação do circuito. Minha proposta foi integrar a leitura de vento e pressão, a classificação do risco em C e a comunicação serial com o aplicativo via gateway e MQTT. Desenvolvi essa proposta para a disciplina. A entrega acadêmica foi realizada em dupla com Lívia Villares Souza de Paula.

Sobre a implementação do projeto:

- A lógica de classificação de risco, a máquina de estados, o protocolo
  serial entre o Proteus/SimulIDE e o PC, o gateway em C e o app Flutter
  foram escritos especificamente para este projeto.
- Onde o firmware usa técnicas padrão de programação de registradores do
  ATmega328P (UART, ADC, temporizadores, LCD HD44780) — comuns em qualquer
  curso de sistemas embarcados e descritas no datasheet do próprio
  microcontrolador — isso é a aplicação do conteúdo da disciplina, não a
  cópia de uma solução pronta de um terceiro para este trabalho.
- Nenhum código-fonte proprietário ou de outro repositório foi copiado sem
  atribuição. Entre as ferramentas e bibliotecas identificadas no repositório estão Flutter, SimulIDE, Proteus e SerialLoom.

## Uso de inteligência artificial

Usei Claude e ChatGPT como apoio para otimizar o trabalho. O histórico do repositório registra assistência em partes da implementação, nos testes, na documentação e na manutenção. A concepção do projeto e a responsabilidade pela simulação são minhas.

[Histórico de contribuições](https://github.com/heittorgomes/VortexGuard/commits/main/) · [Registro de coordenação entre assistentes](../COORDENACAO-IA.md)

## Verificação feita na internet (02/12/2026)

A revisão registrou cinco consultas sobre o nome do projeto, as ferramentas utilizadas e os identificadores do firmware.

1. `"VortexGuard" wind storm alert Arduino Proteus GitHub`
2. `VortexGuard embedded weather alert system Flutter MQTT`
3. `"VortexGuard" github.com repository`
4. `"VortexGuard_RXD_4LED" OR "VortexGuard_SimulIDE" OR "vortexguard-gateway"` (nomes exatos de arquivos e binários deste projeto)
5. `"classify_risk" "wind_kmh" "pressure_hpa" atmega328p` (nomes exatos de função e variáveis do firmware)

Entre os resultados examinados, a revisão identificou projetos com objetivos, nomes ou ferramentas semelhantes. Nenhum dos exemplos listados apresentou a mesma combinação de monitoramento de vento e pressão, simulação em Proteus e SimulIDE, gateway em C e aplicativo Flutter com MQTT.

- [Smart Wind Turbine Monitor (Hackster)](https://www.hackster.io/25qdatttt/smart-wind-turbine-monitor-with-arduino-raspberry-pi-2bca69)
- [Weather is Happening (GitHub)](https://github.com/nicolasweninger/Weather-is-Happening)
- [IoT Weather Alert System — thunder, rain e flood (Zbotic)](https://zbotic.in/iot-weather-alert-system-thunder-rain-and-flood-warning/)
- [FallWatcher — ESP8266 + MQTT + Flutter (GitHub)](https://github.com/pcamposu/FallWatcher) — arquitetura parecida (MQTT + Flutter), mas é um detector de quedas, não um sistema de clima
- [VectorGuard (GitHub)](https://github.com/aadiltajani/VectorGuard) — nome parecido, mas é um projeto de defesa de LLMs contra prompts adversariais, sem relação nenhuma com este

Nos resultados consultados, a revisão não identificou correspondência para as combinações de nomes de arquivos e identificadores pesquisadas.

## Comparação complementar com projetos públicos (02/12/2026)

O antecedente mais próximo encontrado foi o **Early Cyclone Detector**, que os desenvolvedores datam de 2024. Ele também combina vento, pressão atmosférica, LCD e sirene. A descrição documenta um Arduino Mega com comunicação GSM. No VortexGuard, o circuito simulado se comunica por serial com um gateway em C e um aplicativo Flutter via MQTT. [Descrição e componentes do Early Cyclone Detector](https://www.bagresearch.co.in/early-cyclone-detector.php)

No GitHub, a estação **pws-iot** também mede vento e pressão e publica dados por MQTT. No YouTube, o vídeo **TRONIK AVENTUR 210** apresenta um alarme de tempestade com Arduino e sensor de pressão BMP180. [Repositório pws-iot](https://github.com/rkaczorek/pws-iot) · [Demonstração no YouTube](https://www.youtube.com/watch?v=3yuJU6RmgoY)

A busca em resultados públicos indexados de redes sociais também encontrou o nome VortexGuard em outro contexto, o de segurança de redes. O acesso ao TikTok foi bloqueado. Publicações privadas e conteúdo sem indexação ficaram fora da revisão. [Ocorrência do nome no LinkedIn](https://ke.linkedin.com/in/stephen-njoroge-83b56b277)

Essas referências mostram que o princípio de monitorar vento e pressão para emitir alertas e o uso de MQTT em estações meteorológicas já eram conhecidos. Nos materiais examinados, não foi identificada evidência de que Heittor tenha extraído sua proposta de um deles. Uma busca pública, por si só, não determina a origem pessoal da ideia nem certifica a originalidade de todo o código.

## Limite desta declaração

Esta declaração registra o relato dos autores sobre a origem do projeto. A busca manual cobre apenas os resultados consultados. Uma avaliação institucional de similaridade exigiria uma análise própria do código e da documentação.

## O que é este projeto: disciplina, TCC ou projeto pessoal?

Para deixar claro o tipo de trabalho que este repositório representa:

- **Não é um TCC** (Trabalho de Conclusão de Curso). Um TCC, no Brasil, é o
  trabalho de encerramento de todo o curso de graduação, geralmente no
  último ano, com banca avaliadora própria. Este projeto não é isso.
- **É o trabalho final de uma disciplina**: Programação Procedimental
  (FEELT31201), uma matéria específica do curso de Engenharia Elétrica da
  UFU, com entrega em 01/12/2026. É "final" no sentido de ser a avaliação
  de encerramento *dessa disciplina*, não do curso inteiro.
- **Pode continuar existindo além da disciplina, por escolha dos autores.**
  Nada impede que o VortexGuard seja mantido, ampliado ou usado como
  portfólio pessoal depois da entrega e da nota — isso já está acontecendo
  (app publicado, site, APK, builds assinados), mas é uma continuação
  voluntária do projeto, não um requisito da disciplina nem parte da
  entrega avaliada.

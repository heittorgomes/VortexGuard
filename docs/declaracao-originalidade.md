# Declaração de originalidade e ausência de plágio

**Projeto:** VortexGuard — trabalho final de Programação Procedimental (UFU ·
Faculdade de Engenharia Elétrica · Prof. Augusto Wohlgemuth Fleury).

**Autor do projeto e responsável pela simulação:** Heittor Araújo Gomes.

**Coautoria da entrega acadêmica:** Heittor Araújo Gomes e Lívia Villares Souza de Paula.

## Declaração de Heittor Araújo Gomes

Declaro que concebi o VortexGuard e fui responsável pela simulação do circuito. Criei o aplicativo VortexGuard em Flutter para acompanhar as leituras e enviar comandos. No perfil conectado, o circuito roda no Proteus. O SerialLoom cria o par de portas virtuais COM5 e COM6 no PC. O gateway em C liga essa conexão serial ao broker MQTT, por onde passam os dados e comandos do aplicativo. Em uma segunda versão, o circuito roda de forma independente no SimulIDE. Nela, ajusto os potenciômetros do próprio simulador e observo a resposta do LCD, dos LEDs e da buzina. Desenvolvi essa proposta para o trabalho final da disciplina de Programação Procedimental da UFU, entregue em dupla com Lívia Villares Souza de Paula.

Declaro, de boa-fé, que não apresentei trabalho de terceiros como meu. A pesquisa documentada abaixo não identificou indícios de plágio nos materiais públicos examinados.

Sobre a implementação do projeto:

- A lógica de classificação de risco, a máquina de estados, o protocolo
  serial entre o Proteus e o PC, o gateway em C e o app Flutter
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

<a id="revisao-publica-autorizada"></a>

## Revisão de fontes públicas autorizada pelo autor

Em 2 de dezembro de 2026, Heittor Araújo Gomes solicitou e autorizou que o ChatGPT ampliasse a busca. A revisão combinou consultas pelo nome VortexGuard e por identificadores do projeto com buscas em português e inglês por simulação de alertas de vento e pressão com Proteus, SimulIDE, Flutter e MQTT.

Além dos antecedentes citados acima, a estação *MQTT Simple Weather Station with Proteus Simulation* reúne simulação no Proteus, medições de vento e pressão e transmissão por MQTT para um painel em Raspberry Pi. O projeto *WindSense* monitora o vento e emite alertas por SMS. Esses exemplos documentam sobreposições técnicas concretas. [Estação simulada no Proteus](https://projects-raspberry.com/mqtt-simple-weather-station-with-proteus-simulation/) · [WindSense no GitHub](https://github.com/K2Sandy/WindSense)

Nos resultados examinados, a revisão não identificou evidência de cópia do VortexGuard. O selo registra a data e o alcance desta pesquisa comparativa em fontes públicas. Uma certificação institucional de autoria ou uma auditoria linha a linha do código exigiria uma avaliação distinta.

## Alcance da declaração

Esta declaração reúne meu relato de autoria, o histórico de desenvolvimento e a comparação com as fontes públicas citadas. A busca abrangeu páginas e publicações acessíveis à época da revisão. Uma avaliação institucional de similaridade dependeria de uma análise específica do código e da documentação.

## Continuidade e melhorias futuras

O VortexGuard nasceu como trabalho final da disciplina de Programação Procedimental (FEELT31201), com entrega em 1º de dezembro de 2026. A classificação acadêmica corresponde a um projeto de disciplina, distinto de um TCC de graduação.

Após a entrega, pretendo estudar o uso de sensores físicos em áreas abertas. Considero a possibilidade de desenvolver essa pesquisa em um futuro TCC ou projeto independente. Quero investigar recursos novos para o VortexGuard, comparar cada proposta com soluções existentes e documentar o resultado de cada teste antes de anunciar uma capacidade de campo. O plano de desenvolvimento reúne as propostas para versões futuras. O histórico de alterações registra o que foi implementado, permitindo distinguir a entrega acadêmica original das contribuições posteriores.

[Certificado declaratório de autoria](certificado-declaratorio.md) · [Plano de desenvolvimento](../ROADMAP.md) · [Histórico de alterações](../CHANGELOG.md)

## Proposta do painel Circuito ao vivo (02/12/2026)

Heittor Araújo Gomes propôs acrescentar ao VortexGuard um painel no aplicativo
Flutter em que a pessoa ajusta vento e pressão e vê imediatamente a resposta
didática do circuito, inclusive os LEDs virtuais, com o Proteus fechado. A
implementação recebeu apoio do ChatGPT e reaproveita as faixas de entrada e os
limiares do próprio VortexGuard. A queda de pressão é a diferença positiva
entre o início e o valor atual de cada ajuste. As leituras são simuladas dentro
da tela e ficam separadas da telemetria real, dos alertas e dos comandos MQTT.

Na pesquisa comparativa de 02/12/2026, foram encontradas propostas com partes
semelhantes. A [estação meteorológica em Wokwi](https://wokwi.com/projects/481148923954819073)
simula uma estação ESP32 com controles virtuais e leituras de vento e pressão.
O [MeteoLab](https://bandananor.github.io/MeteoLAB/en/guide/) permite ajustar
condições atmosféricas e acompanhar uma tempestade simulada no navegador.
A tela do VortexGuard foi escrita para este projeto com as regras de resposta
do seu próprio firmware e sem incorporar código, texto ou arte desses exemplos.
A busca foi limitada às fontes públicas consultadas e não estabelece ineditismo
da simulação meteorológica interativa ou de seus controles.

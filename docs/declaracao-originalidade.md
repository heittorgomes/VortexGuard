# Declaração de originalidade e ausência de plágio

**Projeto:** VortexGuard — trabalho final de Programação Procedimental (UFU ·
Faculdade de Engenharia Elétrica · Prof. Augusto Wohlgemuth Fleury).
**Autores:** Heittor Araujo Gomes e Lívia Villares Souza de Paula.

## Declaração

A ideia do VortexGuard — um sistema embarcado de alerta local para condições
climáticas severas, lendo vento e pressão, classificando o risco em C,
comunicando por serial com o PC e disponibilizando os dados e o comando
remoto por um app via nuvem MQTT — foi concebida por **Heittor Araujo
Gomes**, para atender aos requisitos deste trabalho final (serial com o PC,
dados na nuvem, acionamento remoto por Wi‑Fi/Bluetooth, documentação no
GitHub). Lívia Villares Souza de Paula é coautora do trabalho entregue em
dupla, conforme exigido pela disciplina, e concordou com a ideia e com o que
já havia sido feito, mas não foi quem concebeu o conceito original do
projeto. Não é a cópia de um projeto, artigo ou repositório de terceiros,
nem a reentrega de um trabalho de outra turma ou de um colega.

O projeto **não contém plágio de código, documentação ou trabalho de
terceiros**:

- A lógica de classificação de risco, a máquina de estados, o protocolo
  serial entre o Proteus/SimulIDE e o PC, o gateway em C e o app Flutter
  foram escritos especificamente para este projeto.
- Onde o firmware usa técnicas padrão de programação de registradores do
  ATmega328P (UART, ADC, temporizadores, LCD HD44780) — comuns em qualquer
  curso de sistemas embarcados e descritas no datasheet do próprio
  microcontrolador — isso é a aplicação do conteúdo da disciplina, não a
  cópia de uma solução pronta de um terceiro para este trabalho.
- Nenhum código-fonte proprietário ou de outro repositório foi copiado sem
  attribuição. Bibliotecas e ferramentas de terceiros usadas no projeto são
  de código aberto e estão identificadas no próprio repositório (Flutter,
  SimulIDE, Proteus, SerialLoom).

## Uso de inteligência artificial (transparência total)

Parte da implementação, documentação e manutenção deste repositório contou
com assistentes de IA (Claude e ChatGPT) como ferramentas de
desenvolvimento, sob supervisão constante dos autores — isso está descrito
em detalhe no [`README.md`](../README.md#manutenção-e-colaboração) e no
[protocolo de coordenação entre as IAs](../COORDENACAO-IA.md). O uso de IA
como ferramenta de apoio ao código não é a mesma coisa que plágio: a ideia,
os requisitos, as decisões de arquitetura e a validação final do que foi
produzido são dos autores. Esta declaração documenta esse uso de forma
aberta, em vez de escondê‑lo, exatamente para que não seja confundido com
apropriação de trabalho alheio.

## Verificação feita na internet (02/12/2026)

Antes de publicar esta declaração, foi feita uma busca na internet para
tentar encontrar um projeto já existente com a mesma ideia ou o mesmo nome,
com três buscas separadas:

1. `"VortexGuard" wind storm alert Arduino Proteus GitHub`
2. `VortexGuard embedded weather alert system Flutter MQTT`
3. `"VortexGuard" github.com repository`

**Resultado: nenhum projeto chamado "VortexGuard" foi encontrado**, e nenhum
projeto combinando as mesmas peças (Proteus + SimulIDE + SerialLoom +
gateway em C + app Flutter + MQTT, para um alerta de vento/pressão) apareceu
nas buscas. Os resultados mais próximos foram projetos de terceiros com
objetivo parecido (estações meteorológicas e alertas de tempestade em
Arduino/ESP32), mas nenhum usa o mesmo conjunto de ferramentas, nem o mesmo
nome, nem o mesmo código:

- [Smart Wind Turbine Monitor (Hackster)](https://www.hackster.io/25qdatttt/smart-wind-turbine-monitor-with-arduino-raspberry-pi-2bca69)
- [Weather is Happening (GitHub)](https://github.com/nicolasweninger/Weather-is-Happening)
- [IoT Weather Alert System — thunder, rain e flood (Zbotic)](https://zbotic.in/iot-weather-alert-system-thunder-rain-and-flood-warning/)
- [FallWatcher — ESP8266 + MQTT + Flutter (GitHub)](https://github.com/pcamposu/FallWatcher) — arquitetura parecida (MQTT + Flutter), mas é um detector de quedas, não um sistema de clima
- [VectorGuard (GitHub)](https://github.com/aadiltajani/VectorGuard) — nome parecido, mas é um projeto de defesa de LLMs contra prompts adversariais, sem relação nenhuma com este

Essa verificação não encontrou indício de plágio.

## Limite desta declaração

Esta é uma declaração de boa‑fé dos autores sobre a origem do projeto,
reforçada por uma busca manual na internet (acima), e não o resultado de uma
ferramenta institucional de detecção de plágio (como Turnitin ou similar)
rodada contra todo o conteúdo já publicado — não existe nenhuma entidade
"oficial" fora da universidade que possa emitir esse tipo de certificado
para um trabalho acadêmico. Qualquer revisor (professor, colega ou
ferramenta institucional de verificação) é bem‑vindo a comparar este
repositório com outras fontes; os autores não têm conhecimento de nenhuma
fonte da qual o projeto tenha sido copiado.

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

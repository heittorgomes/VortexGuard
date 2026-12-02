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

## Limite desta declaração

Esta é uma declaração de boa‑fé dos autores sobre a origem do projeto, não o
resultado de uma ferramenta automática de detecção de plágio rodada contra
todo o conteúdo já publicado na internet. Qualquer revisor (professor,
colega ou ferramenta institucional de verificação) é bem‑vindo a comparar
este repositório com outras fontes; os autores não têm conhecimento de
nenhuma fonte da qual o projeto tenha sido copiado.

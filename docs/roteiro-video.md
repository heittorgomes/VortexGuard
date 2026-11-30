# Roteiro para vídeo — apresentação do VortexGuard

**Duração sugerida:** 3 a 4 minutos
**Personalize:** substitua `[seu nome]` e ajuste as falas ao que estiver visível
na gravação.

## 1. Abertura

> Olá, meu nome é [seu nome]. Neste vídeo vou apresentar o VortexGuard, um
> protótipo acadêmico que demonstra a leitura de vento e pressão atmosférica
> usando um microcontrolador ATmega328P.
>
> O objetivo é mostrar como entradas simuladas podem ser lidas e convertidas
> em indicações visuais e sonoras. Este projeto não é um equipamento
> meteorológico certificado e não substitui os avisos oficiais.

## 2. Componentes e funcionamento

> Nos circuitos, os potenciômetros representam os sensores. O firmware está
> programado para ler o vento pelo canal ADC0, em uma escala de zero a 150
> quilômetros por hora, e a pressão pelo canal ADC1, na escala de 900 a 1100
> hectopascais.
>
> O ATmega328P deve apresentar as leituras no LCD e acionar LEDs e buzzer de
> acordo com regras experimentais do código. Essas regras incluem estados como
> normal, atenção, perigo e outros estados de demonstração; não são critérios
> oficiais de previsão do tempo.

## 3. SimulIDE — modo manual

> Este é o circuito do SimulIDE, preparado para alterar manualmente as
> entradas pelos potenciômetros. O arquivo foi atualizado com o firmware em
> caminho relativo; ainda preciso reabrir esta versão e confirmar a resposta
> de cada entrada, do LCD, dos LEDs e do E-STOP. Na gravação, vou mostrar
> somente o que conseguir reproduzir.
>
> O firmware atual mantém o E-STOP travado até reiniciar o microcontrolador.
> Ainda preciso demonstrar esse comportamento no simulador antes de afirmar
> que foi validado.

**Na gravação:** mova os potenciômetros e pressione o E-STOP somente se o
comportamento tiver sido conferido naquele momento. Se não tiver sido possível
validar a resposta, diga: “Esta interação ainda está em validação.”

## 4. Proteus — leitura automática e integração serial

> Este é o projeto do Proteus, que inicia lendo os potenciômetros. A sequência
> DEMO é opcional. O circuito reúne LCD, dois potenciômetros, quatro LEDs com
> resistores e buzzer. O firmware foi alinhado para não incluir E-STOP.
>
> O esquema não tem botão E-STOP nem Virtual Terminal. Ele tem um COMPIM
> ligado ao UART do ATmega328P (PD1/TXD → TXD, RXD → PD0/RXD), em COM5 a 9600 baud. O Windows também
> enumera COM6, que o gateway usa por padrão, mas ainda falta confirmar o par
> virtual, iniciar o broker e demonstrar a telemetria chegando ao app. Por
> isso, a comunicação ao vivo Proteus → app ainda não está validada.

**Na gravação:** mostre a tela real e varie os potenciômetros. Se as leituras
ou os quatro LEDs não responderem, registre que o teste ainda está pendente;
não simule um resultado. Apresente a captura do COMPIM como configuração do
esquema, não como prova da integração serial.

## 5. Brasil, mundo e encerramento

> No Brasil, os avisos meteorológicos oficiais podem ser consultados no portal
> do INMET. No cenário global, a Organização Meteorológica Mundial promove a
> iniciativa Early Warnings for All para ampliar a cobertura de alertas
> antecipados.
>
> O VortexGuard é apenas uma demonstração didática com entradas simuladas.
> Para evoluí-lo, ainda seria necessário validar o circuito e os requisitos do
> trabalho, integrar sensores reais, calibrar os dados e testar qualquer
> comunicação de ponta a ponta. Obrigado por assistir.

## Fontes para citar na tela

- INMET — <https://avisos.inmet.gov.br/>
- Cemaden — <https://www.gov.br/cemaden/pt-br>
- WMO — <https://wmo.int/all-activities/build-resilience/early-warnings-all>
- Contexto de mercado e limites — [visao-vida-real.md](visao-vida-real.md)
- Situação dos testes — [status-validacao.md](status-validacao.md)

## Link do vídeo

Ainda não gravado. Depois de gravar, publique o vídeo com acesso permitido ao
professor e substitua esta indicação pelo link de visualização.

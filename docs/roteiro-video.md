# Roteiro de apresentação — VortexGuard

**Autores:** Heittor Araujo Gomes e Lívia Villares Souza de Paula
**Disciplina:** Programação Procedimental — UFU, Faculdade de Engenharia Elétrica
**Professor:** Augusto Wohlgemuth Fleury · 2026

Este roteiro tem duas partes:

1. **Vídeo narrado (6 min 11 s):** é o texto exato do vídeo publicado em
   [`docs/media/vortexguard-explicacao.mp4`](media/vortexguard-explicacao.mp4),
   que também aparece no [site do projeto](https://heittorgomes.github.io/VortexGuard/).
2. **Apresentação ao vivo (8 a 10 min):** falas divididas entre Heittor e
   Lívia, para apresentar à turma com os simuladores abertos.

> O vídeo é uma animação feita a partir do código e das capturas reais do
> Proteus, do SimulIDE e do app (30/11/2026). A narradora, **Vee**, é uma
> personagem original com voz sintetizada; o vídeo não é uma gravação ao vivo
> da tela.

---

## Parte 1 — Narração do vídeo

Os tempos indicam o início de cada capítulo do vídeo.

### 0:00 · Abertura

> Oi, pessoal! Eu sou a Vee, e hoje eu vou apresentar o VortexGuard.

> Ele é o trabalho final de Programação Procedimental do Heittor Araujo Gomes e da Lívia Villares Souza de Paula, na Universidade Federal de Uberlândia, com orientação do professor Augusto Fleury.

> A ideia é simples, mas bem ambiciosa: um sistema em linguagem C que observa o vento e a pressão, e avisa quando o tempo começa a ficar perigoso.


### 0:24 · O problema

> Tempestades com ventos fortes chegam rápido e deixam pouco tempo pra reagir.

> Os grandes alertas vêm de radares e de órgãos oficiais, como o INMET e o Cemaden.

> O VortexGuard explora a outra ponta: uma unidade pequena e barata, que mede no próprio local e mostra o risco na hora.

> Mas atenção: é um protótipo didático, feito em simulação. Ele não substitui os alertas oficiais.


### 0:48 · Os três projetos

> O trabalho tem três projetos que conversam entre si.

> O primeiro é o circuito no Proteus, que se comunica com o computador, com a nuvem e com o aplicativo.

> O segundo é o circuito no SimulIDE, que funciona sozinho e tem o botão de emergência.

> E o terceiro é o aplicativo VortexGuard, feito em Flutter, que mostra os dados e manda comandos de volta para o circuito.


### 1:11 · Como o sistema decide

> Tudo começa no microcontrolador ATmega328P, o mesmo chip do Arduino Uno.

> Dois potenciômetros fazem o papel dos sensores: um representa o vento, de 0 a 150 km/h, e o outro, a pressão, de 900 a 1100 hPa.

> O conversor analógico-digital lê os dois, o firmware converte para as unidades reais e decide o nível de risco.

> Com tempo calmo, acende o LED verde.

> Com vento acima de 80 km/h, ou pressão abaixo de 980 hPa, vem a atenção, com o LED amarelo.

> Se o vento passa de 110 km/h, ou a pressão cai abaixo de 950 hPa, é perigo: LED vermelho e buzzer tocando.

> No meio do caminho ainda existem os estados de previsão e de tornado, com o LED azul, que também olham para a queda da pressão entre uma leitura e outra.

> E se o sensor travar no limite por três leituras seguidas, o sistema acusa falha de sensor.


### 2:10 · O código em C

> E olha como isso fica em C.

> A função classify_risk testa os níveis do mais grave para o mais leve: primeiro perigo, depois tornado, previsão, atenção e, por fim, normal.

> Essa ordem garante que uma situação grave nunca seja mostrada como algo mais leve.

> Os firmwares compilam com avr-gcc e com todos os avisos tratados como erro, então qualquer descuido impede a compilação.


### 2:35 · Projeto 1 — Proteus

> Agora, o primeiro projeto: o Proteus.

> Aqui o ATmega mostra vento e pressão no LCD, acende os quatro LEDs e controla a sirene.

> A cada 250 milissegundos, ele manda uma linha de texto pela serial, a 9600 baud.

> Essa linha sai pelo COMPIM na porta COM5. O SerialLoom liga a COM5 à COM6, onde está o gateway, um programa em C rodando no computador.

> O gateway grava tudo num arquivo CSV e publica os dados num broker MQTT na nuvem, o HiveMQ.

> E aí, qualquer aparelho com internet consegue acompanhar o circuito.


### 3:09 · Projeto 1 — Comando remoto

> E o caminho também funciona ao contrário.

> Quando alguém toca em Buzzer OFF no aplicativo, o comando vai para a nuvem, o gateway recebe e manda pela serial.

> O ATmega responde com um ACK e desliga o buzzer. Isso foi testado com o Proteus rodando, no dia 30 de novembro.

> O aplicativo também consegue mandar valores de vento e pressão para o circuito. Quando isso acontece, aparece a letra A no canto do LCD.

> Com 120 km/h e 970 hPa, o LCD mostrou perigo e o LED vermelho acendeu.

> Quando a chave é desligada, o circuito volta a ler os potenciômetros.


### 3:46 · Projeto 2 — SimulIDE

> O segundo projeto é o SimulIDE.

> Aqui os potenciômetros são girados à mão, e dá pra ver cada nível acontecendo.

> Com 67 km/h, está tudo normal.

> Com 100, entra em atenção. Com 125, perigo.

> E aqui está o botão de emergência, o E-STOP. Quando ele é pressionado, o LCD mostra “sistema parado”, os LEDs vermelho e azul acendem, e tudo fica travado até reiniciar.

> No Proteus não existe esse botão: lá o circuito é automático, e quem manda os comandos é o aplicativo.


### 4:19 · Projeto 3 — App VortexGuard

> O terceiro projeto é o aplicativo VortexGuard, feito em Flutter. A versão para Windows está pronta para baixar no repositório.

> Ele se conecta ao mesmo broker MQTT e mostra o nível de alerta, o vento, a pressão, a queda de pressão e de onde os dados estão vindo.

> No modo API real, ele mostra a telemetria do circuito. No modo simulação, ele mesmo cria um cenário, e dá até pra injetar uma tempestade simulada.

> Nesse teste, o Proteus recebeu a tempestade simulada do app e entrou em atenção, com o LED amarelo.

> O app também consulta previsões da Open-Meteo e os avisos oficiais do INMET, e tem 33 testes automatizados.


### 4:59 · Requisitos do trabalho

> E os requisitos do trabalho? Vamos conferir.

> Comunicação com o PC pela porta serial: feito.

> Dados armazenados na nuvem, com MQTT: feito.

> Acionar o dispositivo remotamente, por Wi-Fi e internet: feito, passando pelo computador.

> E todo o código, a documentação e este vídeo estão no GitHub.


### 5:19 · Próximos passos

> E pra onde o projeto pode ir?

> A proposta é uma rede de pelo menos três estações em campo aberto, formando um triângulo, com ESP32, barômetro, anemômetro e biruta.

> Um servidor junta os dados e calcula a circulação do vento ao redor do triângulo.

> Se a rede inteira concordar, e houver tempestade confirmada por radar ou aviso oficial, aparece: rotação provável.

> Isso ainda é uma proposta. Por enquanto, não há montagem física nem sensores reais calibrados.


### 5:48 · Encerramento

> Quer explorar o projeto? Aponte a câmera para o QR code, ou acesse github.com/heittorgomes/VortexGuard.

> Lá tem o site interativo, um quiz rapidinho, desafios em C para a turma e o passo a passo para rodar tudo no seu computador.

> O VortexGuard foi feito pelo Heittor e pela Lívia. Obrigada por assistir, e até a próxima!


---

## Parte 2 — Apresentação ao vivo (Heittor e Lívia)

### Antes de começar (deixe tudo aberto)

1. **SerialLoom** com a ponte `VortexGuard` (COM5 ⇄ COM6) em execução.
2. **Gateway:** `firmware\pc_gateway\vortexguard-gateway.exe` (usa COM6 e
   `broker.hivemq.com` por padrão).
3. **Proteus** com `VortexGuard_RXD_4LED.pdsprj` aberto, ainda sem Play.
4. **App VortexGuard** aberto (baixe em
   [Releases](https://github.com/heittorgomes/VortexGuard/releases/latest)).
5. **SimulIDE** com `VortexGuard_RXD_4LED_FINAL.sim1` aberto.
6. O site <https://heittorgomes.github.io/VortexGuard/> em uma aba, para o quiz
   no final.

Atalho no Windows: `.\tools\start-demo.ps1 -Profile All` abre tudo
(veja [execucao-local.md](execucao-local.md)).

### 1. Abertura — Lívia (≈1 min)

> Boa tarde! Eu sou a Lívia, e este é o Heittor. Nosso trabalho final é o
> VortexGuard: um sistema embarcado em C, para o ATmega328P, que lê vento e
> pressão, classifica o risco de tempestade e avisa no LCD, nos LEDs e no
> buzzer.
>
> O trabalho tem três projetos: o circuito no Proteus, que conversa com o PC,
> com a nuvem e com o aplicativo; o circuito no SimulIDE, que funciona sozinho
> e tem o botão de emergência; e o aplicativo VortexGuard, feito em Flutter.
> É um protótipo didático, todo em simulação, e não substitui os alertas
> oficiais.

**Na tela:** slide ou página inicial do repositório.

### 2. A lógica em C — Heittor (≈2 min)

**Na tela:** `firmware/atmega328p/main_proteus.c`, função `classify_risk`.

> Os dois potenciômetros fazem o papel dos sensores. O ADC lê de 0 a 1023, e o
> firmware converte: vento de 0 a 150 km/h e pressão de 900 a 1100 hPa.
>
> A função `classify_risk` testa do mais grave para o mais leve: perigo, com
> vento acima de 110 ou pressão abaixo de 950; depois tornado; depois
> previsão, que também olha a queda de pressão entre leituras; depois
> atenção, acima de 80 km/h ou abaixo de 980 hPa; e, por fim, normal. Assim
> uma situação grave nunca aparece como algo mais leve.
>
> Se o ADC ficar travado no limite por três leituras seguidas, o sistema
> indica falha de sensor. Tudo compila com `-Wall -Wextra -Werror`, e o
> GitHub Actions compila de novo a cada envio.

### 3. Proteus, serial e nuvem — Heittor (≈2 min)

**Na tela:** clique em Play no Proteus e gire RV1 e RV2; mostre o terminal do
gateway.

> No Proteus, o LCD mostra vento e pressão e os LEDs mudam com o risco. A cada
> 250 ms o ATmega envia uma linha `VG,vento=...,fonte=ADC` pela UART, a 9600
> baud. Ela sai pelo COMPIM na COM5, o SerialLoom liga a COM5 à COM6, e o
> gateway em C recebe aqui no terminal. Ele grava tudo em CSV e publica no
> broker MQTT `broker.hivemq.com`.

### 4. Aplicativo e comando remoto — Lívia (≈2 min)

**Na tela:** app VortexGuard.

> O aplicativo se conecta ao mesmo broker e mostra a telemetria do circuito:
> fonte, nível de alerta, vento, pressão e queda de pressão.
>
> Agora o caminho inverso: quando eu toco em **Buzzer OFF**, o comando vai à
> nuvem, o gateway envia `CMD,BUZZER,OFF` pela serial e o ATmega responde com
> `ACK` e desliga o buzzer.
>
> No cartão **SIMULADOR → PROTEUS** eu escolho vento e pressão. Vejam o LCD:
> aparece a letra **A** no canto, porque os dados vêm do app. Com 120 km/h e
> 970 hPa, entra em PERIGO. Desligando a chave, o circuito volta aos
> potenciômetros. No modo **SIMULAÇÃO**, o app cria uma tempestade e envia o
> cenário ao Proteus a cada segundo.

### 5. SimulIDE e E-STOP — Lívia (≈1 min)

**Na tela:** SimulIDE em execução.

> No SimulIDE os potenciômetros são girados à mão: 67 km/h, normal; 100,
> atenção; 125, perigo. E este é o E-STOP: ao pressionar, o LCD mostra
> "SISTEMA PARADO", os LEDs vermelho e azul acendem e o sistema fica travado
> até reiniciar. No Proteus não há esse botão: lá o circuito é automático e os
> comandos vêm do app.

### 6. Requisitos e próximos passos — Heittor (≈1 min 30 s)

> Os requisitos mínimos foram atendidos: comunicação com o PC pela serial,
> armazenamento na nuvem com MQTT e acionamento remoto por Wi-Fi e internet,
> passando pelo computador. Tudo está documentado no GitHub.
>
> Como próximo passo, propomos uma rede de pelo menos três estações com ESP32,
> barômetro, anemômetro e biruta. Um servidor calcularia a circulação do
> vento ao redor do triângulo e só indicaria "rotação provável" com
> confirmação por radar ou aviso oficial. Isso ainda é proposta: não houve
> montagem física nem sensores reais.

### 7. Encerramento — Lívia e Heittor (≈30 s)

**Na tela:** site do projeto, seção **Quiz**, ou o QR code do vídeo.

> **Lívia:** No repositório vocês encontram o vídeo, o site com a
> demonstração, um quiz rápido e desafios em C para quem quiser modificar o
> firmware.
>
> **Heittor:** Obrigado! Ficamos à disposição para perguntas.

### Se algo não responder na hora

Diga o que aconteceu e mostre a captura correspondente em
[`docs/images/`](images/README.md). Não simule um resultado que não apareceu.

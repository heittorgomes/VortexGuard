# Roteiro para vídeo — apresentação do VortexGuard

**Duração sugerida:** 4 a 5 minutos.
**Personalize:** substitua `[nomes]` e ajuste as falas ao que estiver na tela.
Não é preciso aparecer no vídeo; gravação de tela com narração é suficiente.

## Antes de gravar (deixe tudo aberto)

1. **SerialLoom** aberto, com a ponte `VortexGuard` (COM5 ⇄ COM6) em execução.
2. **Gateway** no terminal (ou tarefa do VS Code “Gateway: COM6 -> MQTT nuvem”):

   ```powershell
   firmware\pc_gateway\vortexguard-gateway.exe COM6 broker.hivemq.com 1883
   ```

3. **Proteus** com `VortexGuard_RXD_4LED.pdsprj` aberto (ainda sem Play).
4. **App VortexGuard** aberto (download em Releases; já usa o broker em nuvem).
5. Opcional: um terminal com
   `mosquitto_sub -h broker.hivemq.com -t "vortexguard/#" -v` para mostrar os
   dados na nuvem.

## 1. Abertura (≈30 s)

> Olá, somos [nomes]. Este é o VortexGuard, trabalho final de Programação
> Procedimental: um sistema embarcado em C para o ATmega328P que lê vento e
> pressão, classifica o risco de tempestade e se comunica com o PC, com a
> nuvem e com um aplicativo. É um protótipo didático em simulação, não um
> equipamento meteorológico certificado.

## 2. Código em C (≈40 s)

Mostre `firmware/atmega328p/main_proteus.c` no VS Code.

> O firmware lê os potenciômetros pelo ADC, converte para km/h e hPa,
> classifica o risco em Normal, Atenção, Previsão, Tornado, Perigo ou Falha
> de sensor e aciona LCD, quatro LEDs e buzzer. A cada 250 ms envia um quadro
> de texto pela UART a 9600 baud e aceita comandos como `CMD,BUZZER,OFF`.

## 3. Proteus e comunicação serial com o PC (≈1 min)

Clique em Play no Proteus e gire RV1 e RV2.

> No Proteus, o LCD mostra vento e pressão e os LEDs mudam conforme o risco.
> A UART do ATmega está ligada ao COMPIM, que usa a porta COM5. O SerialLoom
> liga a COM5 à COM6, onde o gateway em C, rodando no PC, recebe os quadros —
> aqui no terminal do gateway aparecem as linhas `VG,vento=...,fonte=ADC`.

## 4. Nuvem MQTT e aplicativo (≈1 min)

Mostre o terminal do `mosquitto_sub` (opcional) e o app.

> O gateway publica cada leitura no broker MQTT em nuvem `broker.hivemq.com`
> e guarda o histórico em um arquivo CSV. O aplicativo VortexGuard se conecta
> a esse broker pela Internet e mostra os dados do circuito: veja a fonte
> “VortexGuard RXD”, o escudo e a janela de reação mudando quando eu giro os
> potenciômetros no Proteus.

## 5. Acionamento remoto (≈40 s)

No app, clique em **Buzzer OFF** e depois em **Buzzer ON**.

> Agora o caminho inverso: o botão do app publica um comando na nuvem, o
> gateway recebe e envia `CMD,BUZZER,OFF` pela serial, e o ATmega desliga o
> buzzer — a telemetria passa a mostrar `buzzer=0`. É o acesso remoto a um
> dispositivo do circuito por Wi‑Fi/Internet.

## 5b. Simulador do app controlando o Proteus (≈40 s)

No app, ligue a chave do cartão **SIMULADOR → PROTEUS** e mova o vento até
~120 km/h.

> O simulador do app envia vento e pressão ao ATmega pela nuvem e pela
> serial. Veja o LCD do Proteus: aparece "A" no fim da linha, indicando que
> os dados vêm do app, e o LED vermelho acende em PERIGO. Ao desligar a
> chave, o circuito volta a ler os potenciômetros.

## 5c. Modo SIMULAÇÃO do app com o Proteus (≈40 s)

No fim da tela do app, clique em **SIMULAÇÃO** e depois em **INJETAR TEMPESTADE SIMULADA**.

> No modo simulação, o app não depende da API real: ele cria um cenário de
> tempestade e envia vento e pressão ao ATmega a cada segundo. O LCD do Proteus
> mostra os valores com "A" e o LED amarelo acende em ATENÇÃO. Voltando para
> API REAL, o circuito volta aos potenciômetros.

## 6. SimulIDE (≈30 s, opcional)

Abra `VortexGuard_RXD_4LED_FINAL.sim1`, clique em Power, gire RV1 e pressione
o E-STOP.

> No SimulIDE testamos os mesmos níveis de risco — Normal, Atenção e Perigo —
> e o botão de emergência, que trava o sistema até reiniciar.

## 7. Encerramento (≈20 s)

> Todo o código, os circuitos e a documentação estão no GitHub,
> github.com/heittorgomes/VortexGuard. Como evolução, o protótipo precisaria
> de sensores reais calibrados, um microcontrolador com Wi‑Fi próprio, como o
> ESP32, e um broker com autenticação. Obrigado.

**Na gravação:** mostre a tela real. Se algo não responder, diga isso no
vídeo; não simule um resultado.

## Fontes para citar na tela

- INMET — <https://avisos.inmet.gov.br/>
- Cemaden — <https://www.gov.br/cemaden/pt-br>
- WMO — <https://wmo.int/all-activities/build-resilience/early-warnings-all>
- Requisitos atendidos — [requisitos.md](requisitos.md)
- Situação dos testes — [status-validacao.md](status-validacao.md)

## Link do vídeo

Ainda não gravado. Depois de gravar, publique o vídeo com acesso permitido ao
professor e coloque o link aqui e na seção 4.3 do relatório.

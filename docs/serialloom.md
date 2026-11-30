# Integração serial com SerialLoom

O SerialLoom cria a ponte serial virtual COM5–COM6 usada para conectar o COMPIM do Proteus ao gateway C no computador. A ponte não simula sensores e não cria telemetria: ela apenas transporta bytes entre as portas configuradas.

## Configuração do protótipo

- COMPIM do Proteus: COM5, 9600 baud, 8N1.
- UART do ATmega328P: PD1/TXD ligado ao TXD do COMPIM e RXD do COMPIM ligado a PD0/RXD (convenção da amostra oficial TERMECHO).
- Gateway C: `vortexguard-gateway.exe` (padrão: COM6 e `broker.hivemq.com:1883`) abre COM6, publica os quadros VG,... no broker e envia ao ATmega os comandos e as leituras do Simulador do app (`vortexguard/command/data`).
- Aplicativo VortexGuard: conecta ao broker e assina vortexguard/telemetry.

## O que foi verificado

Um teste anterior enviou dois quadros de diagnóstico pela COM5 e observou a publicação MQTT pela ponte e pelo gateway. Os valores passaram de 35 km/h / 1012 hPa para 72 km/h / 996 hPa. A captura está em [evidence/two-values.out](evidence/two-values.out) e a imagem em [images/captura-mqtt-two-values.png](images/captura-mqtt-two-values.png). Como os quadros usam fonte=DIAG_COM, esse teste valida a ponte, o gateway e a publicação de diagnóstico; não valida a leitura do ATmega dentro do Proteus.

Em 30/11/2026 14:32 a cadeia completa foi validada com o ATmega executando no Proteus: quadros `fonte=ADC` chegaram ao gateway em COM6, ao broker `broker.hivemq.com` e ao app, e o botão “Buzzer OFF” do app desligou o buzzer do ATmega (resposta `ACK,CMD,BUZZER,OFF` e telemetria `buzzer=0`). Para isso foram corrigidos o clock do ATmega no Proteus (cristal externo 16 MHz) e a ligação UART↔COMPIM (PD1/TXD → TXD, RXD → PD0/RXD, como na amostra oficial TERMECHO). Ver [status-validacao.md](status-validacao.md).

O SimulIDE foi validado separadamente com ajustes manuais nos potenciômetros. Essa verificação não usa o SerialLoom e não comprova o trajeto serial do Proteus.

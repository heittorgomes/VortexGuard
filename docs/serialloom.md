# Integração serial com SerialLoom

O SerialLoom cria a ponte serial virtual COM5–COM6 usada para conectar o COMPIM do Proteus ao gateway C no computador. A ponte não simula sensores e não cria telemetria: ela apenas transporta bytes entre as portas configuradas.

## Configuração do protótipo

- COMPIM do Proteus: COM5, 9600 baud, 8N1.
- UART do ATmega328P: PD1/TXD ligado ao RXD do COMPIM; TXD do COMPIM ligado a PD0/RXD. Terra comum é necessário para referência do sinal.
- Gateway C: abre COM6 e encaminha quadros VG,... ao broker MQTT em 127.0.0.1:1883.
- Aplicativo VortexGuard: conecta ao broker e assina vortexguard/telemetry.

## O que foi verificado

Um teste anterior enviou dois quadros de diagnóstico pela COM5 e observou a publicação MQTT pela ponte e pelo gateway. Os valores passaram de 35 km/h / 1012 hPa para 72 km/h / 996 hPa. A captura está em [evidence/two-values.out](evidence/two-values.out) e a imagem em [images/captura-mqtt-two-values.png](images/captura-mqtt-two-values.png). Como os quadros usam fonte=DIAG_COM, esse teste valida a ponte, o gateway e a publicação de diagnóstico; não valida a leitura do ATmega dentro do Proteus.

A simulação Proteus permanece sem validação ponta a ponta: a instalação local falhou ao abrir o projeto com violação de acesso à memória (`0xc0000005`): o Windows registrou falhas em `ntdll.dll` e `ISIS.DLL`, e a última tentativa indicou `MSVCR120.DLL`. Até a aplicação voltar a iniciar e a publicação conter fonte=ADC ou fonte=RXD originada pelo firmware, não se deve afirmar que a telemetria real do circuito chegou ao app.

O SimulIDE foi validado separadamente com ajustes manuais nos potenciômetros. Essa verificação não usa o SerialLoom e não comprova o trajeto serial do Proteus.

# Requisitos do trabalho final e como o VortexGuard os atende

Disciplina: Programação Procedimental (FEELT31201), Prof. Augusto Wohlgemuth
Fleury. Requisitos mínimos do Plano de Ensino 2026/2: comunicar com o PC pela
porta serial, armazenar dados na nuvem (servidor MQTT ou similar), acionar ou
acessar algum dispositivo remotamente usando Bluetooth ou Wi‑Fi, documentar no
GitHub e entregar relatório técnico ABNT com links do vídeo e do repositório.

| Requisito | Como o VortexGuard atende | Evidência | Situação |
|---|---|---|---|
| Linguagem C em microcontrolador | Dois firmwares C para ATmega328P (`main_proteus.c`, `main_simulide.c`) e gateway C para o PC | Compilação com `-Wall -Wextra -Werror`; GitHub Actions | Atendido |
| Comunicar com o PC pela porta serial | UART 9600 8N1 do ATmega → COMPIM (COM5) → par virtual SerialLoom → gateway C em COM6 | [serialloom.md](serialloom.md), [evidence/nuvem-hivemq-2026-11-30.txt](evidence/nuvem-hivemq-2026-11-30.txt) | Atendido e validado em 30/11/2026 com o ATmega executando no Proteus (quadros `fonte=ADC` na COM6) |
| Armazenar dados na nuvem (MQTT) | O gateway publica cada quadro em `vortexguard/telemetry` e o alerta em `vortexguard/alert` no broker público `broker.hivemq.com`, com *retain* (o broker guarda a última leitura). Também grava o histórico em `vortexguard_log.csv` | Ensaio de 30/11/2026: assinante remoto recebeu telemetria e alerta; CSV com data e hora | Atendido |
| Acionar dispositivo remotamente (Wi‑Fi) | Qualquer dispositivo com Internet (celular ou PC por Wi‑Fi) publica em `vortexguard/command/buzzer`, `.../mode` ou `.../demo`; o gateway converte em `CMD,...` e envia ao ATmega pela serial, que liga/desliga o buzzer ou o modo demonstração (LEDs/LCD). O app tem botões para esses comandos | Ensaio de 30/11/2026: botão “Buzzer OFF” do app → `ACK,CMD,BUZZER,OFF` e `buzzer=0` no ATmega do Proteus; antes, `mosquitto_pub` na nuvem → `CMD,BUZZER,OFF` e `CMD,DEMO,ON` na COM5 | Atendido pelo caminho Wi‑Fi/Internet → PC → serial. O ATmega não possui rádio próprio; um ESP32 com Wi‑Fi está em `firmware/esp32/` como proposta, não validado |
| Documentação no GitHub | Descrição, código-fonte, esquemáticos, imagens das simulações, guias, site com quiz e desafios para a turma | Este repositório | Atendido |
| Relatório técnico ABNT com links | Relatório entregue no Teams com os links do repositório e do vídeo | Relatório privado (fora do repositório) e [vídeo](media/vortexguard-explicacao.mp4) | Atendido |

## Como reproduzir o ensaio em nuvem

1. Abra o SerialLoom e confirme o par COM5–COM6 ativo.
2. No PC, inicie o gateway apontando para a nuvem:

   ```powershell
   firmware\pc_gateway\vortexguard-gateway.exe COM6 broker.hivemq.com 1883
   ```

3. Em outro terminal (ou no celular, com qualquer cliente MQTT), acompanhe:

   ```powershell
   mosquitto_sub -h broker.hivemq.com -t "vortexguard/#" -v
   ```

4. Abra `VortexGuard_RXD_4LED.pdsprj` no Proteus e clique em Play (COMPIM em COM5). Sem o Proteus, envie um
   quadro de teste para a COM5 (identificado como `fonte=DIAG_COM`).
5. Acione o dispositivo remotamente:

   ```powershell
   mosquitto_pub -h broker.hivemq.com -t vortexguard/command/buzzer -m OFF
   mosquitto_pub -h broker.hivemq.com -t vortexguard/command/demo -m ON
   ```

6. O app já usa `broker.hivemq.com` por padrão. No cartão **SIMULADOR → PROTEUS**,
   ligue a chave e mova os controles: o LCD do Proteus mostra os valores com `A`.

## Limites

O broker `broker.hivemq.com` é público e sem autenticação: serve para a
demonstração acadêmica, não para um sistema real. Uma versão de campo exigiria
broker com TLS e usuário/senha, sensores calibrados e um microcontrolador com
Wi‑Fi (ex.: ESP32) no lugar do caminho via PC. Para dados reais, há um modo seguro com broker privado, TLS e senha: veja [seguranca-mqtt.md](seguranca-mqtt.md).

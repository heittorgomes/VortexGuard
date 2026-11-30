# Como o VortexGuard poderia detectar a formação de um tornado em campo aberto

> **Proposta de evolução.** Nada desta página está implementado em hardware. O
> protótipo atual roda em simulação com potenciômetros. Detecção de tornado é
> responsabilidade de serviços meteorológicos com radar e especialistas; um
> sistema de campo como o descrito aqui só poderia **complementar** esses
> serviços, nunca substituir os avisos oficiais (INMET, Defesa Civil).

## 1. O que um tornado deixa medir no chão

Um tornado é uma coluna de ar em rotação ligada à base de uma tempestade. Perto
do solo, a passagem ou a aproximação de uma circulação intensa costuma
produzir sinais que sensores comuns conseguem registrar:

| Sinal no solo | Por que aparece | Sensor |
|---|---|---|
| Queda rápida de pressão | O centro do vórtice tem pressão muito mais baixa | Barômetro digital de alta resolução |
| Mudança brusca na direção do vento | O ar gira em torno do centro; o vento muda de quadrante em poucos minutos | Anemômetro + biruta (ou sônico 2D) |
| Rajadas fortes e intermitentes | Ventos da circulação e da corrente descendente da tempestade | Anemômetro |
| Variação súbita de temperatura e umidade | Entrada de ar frio e úmido da corrente descendente traseira | Termo-higrômetro |

Nenhum desses sinais, sozinho, prova que existe um tornado: uma frente de
rajada também derruba pressão e muda o vento. Por isso a proposta usa **uma
rede de estações** e **confirmação externa**.

## 2. O que existe na vida real

- **Radar meteorológico Doppler:** é a principal ferramenta operacional. Mede
  a velocidade do vento dentro da tempestade e permite ver padrões de rotação
  (mesociclone e assinaturas de vórtice) minutos antes ou durante o tornado.
- **Redes de estações automáticas (mesonets):** redes densas de estações de
  superfície, como a Oklahoma Mesonet nos EUA, registram pressão, vento e
  temperatura a cada poucos minutos e ajudam meteorologistas a acompanhar
  tempestades.
- **Avisos oficiais:** no Brasil, o INMET emite avisos meteorológicos e o
  Cemaden monitora riscos de desastres; nos EUA, o National Weather Service
  emite avisos de tornado com base em radar, observadores e modelos.
- **Pesquisa em infrassom:** grupos de pesquisa estudam sons de baixíssima
  frequência emitidos por tempestades com tornado. É uma área promissora, mas
  ainda não é um serviço operacional de alerta.

## 3. O que ainda não existe (e o VortexGuard não resolve sozinho)

- Uma forma barata e confiável de **confirmar um tornado só com sensores de
  solo** em um ponto: os sinais se confundem com outros fenômenos de tempestade.
- Previsão do **local exato** de formação de um tornado com antecedência.
- No VortexGuard atual: sensores físicos, rádio próprio no microcontrolador,
  rede de estações, sincronização de tempo, comunicação segura e validação com
  dados reais.

## 4. Proposta: rede VortexGuard de campo

```text
   Nó A ───────── 1 a 5 km ───────── Nó B        cada nó: ESP32 + barômetro
     \                                 /         + anemômetro + biruta
      \          campo aberto         /          + termo-higrômetro + GPS
       \                             /           + painel solar e bateria
        ────────────  Nó C ──────────
                        │ LoRa / 4G / Wi-Fi
                        ▼
              gateway → broker MQTT com TLS → app VortexGuard
                        │
                        └── cruza com radar e avisos INMET/Cemaden
```

**Cada nó (firmware em C, evolução do atual):**

1. Mede pressão, vento, direção, temperatura e umidade a cada segundo e guarda
   médias de 1 minuto com horário do GPS.
2. Calcula a **queda de pressão** em janelas de 1, 5 e 15 minutos (o firmware
   atual já calcula `queda` entre leituras e usa isso na regra `TORNADO`).
3. Detecta **giro rápido da direção do vento** (por exemplo, mais de 90° em
   poucos minutos) e **rajadas** acima de limiares.
4. Publica tudo por MQTT e sobe o nível local quando vários sinais coincidem.

**No servidor (rede):**

5. Com três ou mais nós em volta de uma área, estima a **circulação do vento**
   pelo contorno do triângulo (soma do vento ao longo dos lados): circulação
   forte num sentido indica rotação na área entre os nós.
6. Estima a **convergência** (ar entrando de todos os lados), outro indício
   de uma tempestade organizada.
7. Só gera o nível **"ROTAÇÃO PROVÁVEL"** quando a rede concorda por alguns
   minutos **e** há tempestade confirmada por radar ou aviso oficial na região.
8. O app mostra o nível, a área estimada e a orientação de abrigo, sempre com
   o link para o aviso oficial.

## 5. Como validar antes de usar

- Calibrar sensores e comparar com estações oficiais próximas.
- Rodar a rede por várias estações do ano e medir alarmes falsos e perdidos.
- Comparar os eventos detectados com registros de radar e relatórios de danos.
- Só depois disso pensar em piloto com Defesa Civil e órgãos meteorológicos.

## Referências para consulta

- INMET — avisos meteorológicos: <https://avisos.inmet.gov.br/>
- Cemaden — monitoramento de desastres: <https://www.gov.br/cemaden/pt-br>
- NOAA/NWS — segurança e avisos de tornado: <https://www.weather.gov/safety/tornado>
- WMO — Early Warnings for All: <https://wmo.int/all-activities/build-resilience/early-warnings-all>

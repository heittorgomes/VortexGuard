# Desafios em C para a turma

Quer mexer no VortexGuard? Estes desafios partem do firmware real
([`firmware/atmega328p/main_simulide.c`](../firmware/atmega328p/main_simulide.c))
e podem ser testados no SimulIDE, sem montar nada. Estão em ordem crescente
de dificuldade.

## Como testar suas mudanças

1. Faça um **fork** do repositório (botão *Fork* no GitHub) ou baixe o ZIP.
2. Edite `main_simulide.c` e compile:

   ```sh
   make -C firmware/atmega328p
   ```

3. Abra `VortexGuard_RXD_4LED_FINAL.sim1` no SimulIDE. Ele carrega o HEX
   recém-compilado. Gire **RV1** (vento) e **RV2** (pressão) e observe o LCD,
   os LEDs e o buzzer.

> As mudanças no seu fork não alteram o repositório original. Se fizer algo
> legal, abra uma Issue contando o que fez.

---

## Nível 1 — Aquecimento

### 1.1 Mensagem de boas-vindas

Hoje o circuito começa direto nas leituras. Faça o LCD mostrar, por
2 segundos, uma mensagem com o nome do seu grupo antes do laço principal.
Lembre que cada linha do LCD tem **16 caracteres**.

*Dica:* veja como o E-STOP escreve "SISTEMA PARADO": `lcd_command(0x80)`
posiciona na primeira linha, `lcd_command(0xC0)` na segunda, e
`lcd_write_line` escreve o texto. Use `_delay_ms(2000)` para esperar.

### 1.2 Vento em m/s

Hoje o LCD mostra km/h. Crie uma função `uint16_t kmh_para_ms(uint16_t kmh)`
e mostre o vento em m/s. Quanto é 150 km/h em m/s? Como evitar perder
precisão usando só inteiros?

*Dica:* `1 km/h = 1/3,6 m/s`; multiplique antes de dividir.

---

## Nível 2 — Lógica

### 2.1 Histerese nos níveis de alerta

Quando o vento fica perto de 80 km/h, o sistema pode alternar entre NORMAL e
ATENÇÃO a cada leitura (o LED "pisca"). Faça o nível só **baixar** quando o
vento cair alguns km/h abaixo do limite, por exemplo 75 km/h.

```c
/* Esboço: guarde o último nível e use limites diferentes para subir e descer. */
static risk_level_t ultimo = RISK_NORMAL;
```

*Teste:* gire RV1 devagar em volta de 80 km/h. O LED amarelo deve parar de
oscilar.

### 2.2 Média móvel das leituras

Ruído no ADC faz o valor "tremer". Guarde as últimas 4 leituras em um vetor e
use a média. Por que uma média de 4 valores pode ser calculada com `>> 2`?

### 2.3 Contador de alertas

Conte quantas vezes o sistema **entrou** em PERIGO desde que ligou (não
quantas leituras ficaram em PERIGO). Mostre o número no LCD por 2 segundos
sempre que o perigo terminar.

---

## Nível 3 — Comunicação (perfil Proteus)

### 3.1 Novo comando serial

O firmware Proteus entende `CMD,BUZZER,OFF` e `CMD,STATUS`. Crie
`CMD,LIMITES`, que responde com os limites atuais de atenção e perigo, por
exemplo `VG,LIMITES,ATENCAO=80,PERIGO=110`.

*Dica:* veja como `CMD,STATUS` é tratado em
[`main_proteus.c`](../firmware/atmega328p/main_proteus.c).

### 3.2 Validar a linha recebida

O que acontece se chegar `vento=999,pressao=10` pela serial? Encontre no
código onde a faixa é verificada e explique por que essa validação existe.

---

## Para pensar (sem código)

- Por que `classify_risk` testa **PERIGO primeiro** e NORMAL por último?
- Por que o broker público `broker.hivemq.com` não serve para um sistema
  real? O que mudaria com TLS e senha?
- Uma única estação consegue confirmar um tornado? Leia
  [deteccao-tornado.md](deteccao-tornado.md) e compare com a rede de três
  estações.

---

**Atenção:** estes desafios são exercícios didáticos. Não altere os limites,
os pinos ou a lógica de emergência do repositório original sem abrir uma
Issue e combinar com os autores.

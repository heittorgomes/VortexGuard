# Sugestão 2026-12 — Histerese nos níveis de alerta (unidade local)

- **Data:** 02/12/2026 (rodízio do dia 5: tema do mês = unidade local; primeira sugestão, sem relatórios anteriores em `claude/sugestao-*`)
- **Commit consultado:** `3625968f8a61ca4f874f0d3a6ea89804fc56f06b` (main)
- **Status:** SUGERIDO — nada foi implementado nem alterado no firmware.
- **Depende de aprovação do proprietário:** sim (altera a lógica de `classify_risk` na prática e introduz novas constantes de margem; não muda pinos, limites existentes, nomes nem o E-STOP).
- **Teste executado:** NENHUM. Os resultados abaixo são raciocínio sobre o código, não evidência. Não há nenhum item TESTADO.

## Fontes
- `firmware/atmega328p/main_simulide.c` e `main_proteus.c` (`classify_risk`, `set_outputs`, laço principal)
- `docs/desafios.md`, item 2.1 (histerese já proposta como exercício didático)
- `COORDENACAO-IA.md` (seção "Em andamento" vazia) e `docs/AI_MAINTENANCE_SCHEDULE.md`
- Conceito geral de histerese / gatilho de Schmitt (conhecimento geral, sem fonte externa consultada nesta execução)

## Diferenças entre o contexto da tarefa e o repositório
- O firmware usa LEDs em PD4 (verde), PD5 (amarelo), PD2 (vermelho), PD3 (azul), buzzer em PD6, E-STOP em PD7 e ADC em PC0/PC1 — não D8–D11/D12/A0–A2. Vale o repositório.
- Há 6 níveis (NORMAL, ATENCAO, PREVISAO, TORNADO, PERIGO, SENSOR) e não só atenção/perigo; a sugestão abaixo cobre todos.

## O que é
Hoje `classify_risk()` é sem memória: com vento oscilando entre 79 e 82 km/h o nível alterna NORMAL ↔ ATENÇÃO a cada ciclo de 250 ms (LED amarelo, LCD e linha serial `VG,...` mudam juntos). A proposta é usar limiares diferentes para **subir** e para **descer** de nível: subir continua imediato; descer só ocorre quando a leitura cai uma margem abaixo do limite (ex.: vento ≤ 75 km/h, pressão ≥ limite + 3 hPa).

## Por que ajuda
- Elimina o "pisca-pisca" de LED, texto do LCD e buzzer perto dos limites (80/110 km/h, 975/980 hPa etc.).
- Reduz ruído também no app e no gateway, que consomem a mesma linha serial.
- Não atrasa nenhum alerta: só a saída de um alerta fica um pouco mais estável (comportamento conservador).
- Já existe como exercício 2.1 em `docs/desafios.md`; aqui seria a versão completa para os 6 níveis.

## Como implementar (esboço — NÃO aplicado)
Atenção: a ordem do `enum risk_level_t` não é a ordem de gravidade (`classify_risk` testa PERIGO antes de TORNADO), por isso se usa uma função de "rank".

```c
#define HYST_WIND_KMH     5U   /* propostas, sujeitas a aprovação */
#define HYST_PRESSURE_HPA 3U
#define HYST_DROP_HPA     3U

static uint8_t risk_rank(risk_level_t level) {
    switch (level) {
    case RISK_DANGER:     return 4;
    case RISK_TORNADO:    return 3;
    case RISK_PREDICTION: return 2;
    case RISK_ATTENTION:  return 1;
    default:              return 0;
    }
}

static risk_level_t classify_risk_hys(
    uint16_t wind_kmh, uint16_t pressure_hpa, uint16_t drop_hpa,
    risk_level_t previous
) {
    const risk_level_t raw = classify_risk(wind_kmh, pressure_hpa, drop_hpa);
    if (risk_rank(raw) >= risk_rank(previous)) {
        return raw;                      /* subir ou manter: imediato */
    }
    /* descer: reavalia com a leitura "relaxada" (como se estivesse pior) */
    const risk_level_t held = classify_risk(
        (uint16_t)(wind_kmh + HYST_WIND_KMH),
        (uint16_t)(pressure_hpa > HYST_PRESSURE_HPA ? pressure_hpa - HYST_PRESSURE_HPA : 0),
        (uint16_t)(drop_hpa + HYST_DROP_HPA));
    const risk_level_t keep = risk_rank(held) < risk_rank(previous) ? held : previous;
    return risk_rank(keep) > risk_rank(raw) ? keep : raw;
}
```

No laço principal, guardar `static risk_level_t last_risk` e trocar a chamada de `classify_risk(...)` por `classify_risk_hys(..., last_risk)`, atualizando `last_risk` ao fim. Pontos de cuidado:
- Manter `RISK_SENSOR_FAULT` e o ramo do **E-STOP** exatamente como estão (a histerese só entra no ramo `classify_risk`; falha de sensor e E-STOP continuam com prioridade). Não usar `RISK_SENSOR_FAULT` como "previous" — usar o último nível classificado.
- Ao sair de modo remoto (RXD) para ADC e vice-versa, considerar zerar `last_risk` para não "segurar" um alerta de outra fonte.
- A queda de pressão (`pressure_drop_hpa`) vem da leitura anterior e já é ruidosa; a margem de 3 hPa nela é a parte mais discutível e pode ser omitida na primeira versão.
- Ordem de grandeza: 1 LSB do ADC ≈ 0,15 km/h (vento) e ≈ 0,2 hPa (pressão); margens de 5 km/h e 3 hPa ficam bem acima do ruído já filtrado pela média de 8 amostras.
- Replicar em `main_proteus.c` (mesma função), mantendo os dois perfis coerentes.

## Comportamento esperado (raciocínio manual, não testado)
- ATENÇÃO por vento: sobe em ≥ 81 km/h; só volta a NORMAL com vento ≤ 75 km/h (a 76–80 permanece ATENÇÃO).
- PERIGO por vento: sobe em ≥ 111 km/h; deixa PERIGO a partir de ≤ 105 km/h (cai então para o nível que a leitura justificar, normalmente ATENÇÃO).
- Subidas (inclusive PERIGO e TORNADO) permanecem sem atraso.

## Como testar (a executar após aprovação)
1. **Teste de mesa no PC (gcc):** extrair `classify_risk` e a nova função para um arquivo de teste e verificar: (a) sequência 79,81,79,82,78,81,77,76,75 gera menos transições que a versão atual; (b) subir nunca atrasa; (c) para qualquer vento 0–150, pressão 900–1100 e nível anterior, o resultado nunca fica abaixo do `classify_risk` puro nem acima do maior entre ele e o nível anterior; (d) com `previous == raw` o resultado é idêntico ao atual (regressão).
2. **SimulIDE:** girar RV1 devagar em torno de 80 km/h e de 110 km/h; o LED amarelo/vermelho não deve oscilar; conferir a linha serial `VG,...`.
3. **E-STOP e sensor:** repetir os testes existentes de E-STOP e de falha de sensor e confirmar que nada mudou.
4. **Evidência:** registrar prints/log em `docs/evidence/` e só então marcar TESTADO.

## Fluxo
SUGERIDO (esta nota) → revisão do ChatGPT no dia 6 → aprovação explícita do proprietário → implementação em branch separada por uma única IA → validação documentada.

*Protótipo educacional; não é sistema de segurança certificado.*

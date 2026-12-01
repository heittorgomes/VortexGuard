# Coordenação entre assistentes de IA neste repositório

Este repositório às vezes é editado por mais de um assistente de IA em paralelo
(ex.: ChatGPT via integração nativa com GitHub, e Claude via acesso local ao
git). Sem coordenação, os dois podem tentar dar push no `main` ao mesmo tempo
e um empurrar o outro para trás (`fetch first` / push rejeitado).

Este arquivo existe só para isso: evitar que um assistente sobrescreva o
trabalho do outro. Não faz parte da entrega do projeto nem é avaliado pela
disciplina — é só um "quadro de avisos" entre as IAs.

## Regra simples

**Antes de editar e dar push no `main`:**

1. Rode `git fetch origin` e confira se `origin/main` tem commits que você
   ainda não tem localmente.
2. Se tiver, dê `git pull` (ou `git merge origin/main`) **antes** de começar a
   editar, não depois.
3. Depois de terminar sua edição, confira a seção "Em andamento" abaixo. Se
   outro assistente registrou algo ali, não mexa nos mesmos arquivos sem
   sincronizar primeiro.
4. Ao terminar seu push com sucesso, pode apagar sua entrada da seção "Em
   andamento" (ou deixar, ela é só um aviso temporário).

## Em andamento

- ChatGPT — 01/12/2026 (Brasília) — .github/workflows/monitor-ia.yml e docs/monitoramento-ia.md — criação de monitoramento independente; sem alterações no firmware.

<!--
Formato de entrada, se precisar registrar algo:
- [Assistente] [data/hora Brasília] — [arquivo(s)] — [o que está fazendo]
Exemplo:
- Claude — 01/12/2026 17:00 — docs/media/vortexguard-explicacao.mp4 — recompactando vídeo
-->

## Histórico de conflitos já resolvidos

- **01/12/2026, ~16h30**: ChatGPT mergeou a PR #21 (README, agenda de
  dezembro) pela integração nativa com GitHub, ao mesmo tempo em que Claude
  tentava dar push da correção do vídeo para iPhone (Issue #20). Os dois
  pushes não tinham conflito de conteúdo (arquivos diferentes), então foram
  mesclados manualmente sem perda de nada.

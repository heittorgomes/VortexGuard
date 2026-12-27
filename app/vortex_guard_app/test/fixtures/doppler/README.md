# Arquivos reais usados nos testes

Todos são dados históricos. Servem para testar o leitor e nunca aparecem no app.

| Arquivo | Origem |
|---|---|
| `PAH_NTV_2021_12_11_03_29_39`, `PAH_NMD_2021_12_11_03_29_39` | NEXRAD Nível III de Paducah (KPAH), tornado de Mayfield, Kentucky; bucket público `unidata-nexrad-level3` |
| `KTLX_NTV_sem_tvs`, `KTLX_NMD_sem_circulacao` | `tgftp.nws.noaa.gov`, varredura de 27/12/2026 sem assinatura |
| `nws_tornado_warning.json` | Aviso real de `api.weather.gov` (dezembro de 2026), só com os campos usados |
| `jma_VPHW51_20261226183307.xml` | Aviso real da JMA para Fukui, 26/12/2026 UTC. Fonte: 気象庁 (Agência Meteorológica do Japão) |

Os casos "observado", "com avistamento", "treino" e "corrompido" são variações
desses arquivos feitas dentro do teste e identificadas como tal.

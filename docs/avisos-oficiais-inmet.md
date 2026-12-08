# Avisos meteorológicos oficiais do INMET

Este componente é separado da telemetria do VortexGuard (firmware, simuladores, MQTT e app). Um aviso é uma **previsão oficial para uma área e um período**, não uma leitura de sensor, nem a confirmação de falta de energia. Para interrupções de energia, consulte a concessionária.

A consulta usa o índice oficial do INMET e compara o código IBGE do município configurado. O código não é armazenado no registro nem impresso nos logs. Não use endereço residencial. Não há envio automático de avisos, publicação no GitHub Pages ou alterações no app Flutter.

## Usar em um computador autorizado

1. Defina a variável de ambiente `VORTEXGUARD_INMET_IBGE` com o código IBGE de sete dígitos do município a acompanhar.
2. Na raiz do repositório, rode `python scripts/inmet_monitor.py --registro-local` (no Windows, `py -3` também serve se estiver disponível). Em instalações sem a base de fusos, instale `tzdata` no ambiente Python.
3. Abra `~/.vortexguard/inmet/latest.json` na sua conta. No Windows, `~` corresponde à pasta do usuário. O arquivo é local e não deve ser sincronizado ou publicado. Cada consulta substitui o estado anterior; não é um histórico de ocorrências.

O registro mostra a hora da checagem em Brasília, os avisos vigentes, seus períodos e uma faixa de vento somente quando ela vem explicitamente do texto oficial. Caso a fonte esteja indisponível ou inconsistente, mostra **não verificado**, nunca “sem avisos”. O GitHub Actions não pode gravar esse registro local e sua saída continua sem resultados por município.

## Testes

`python -m unittest discover -s tests -p test_inmet_monitor.py`

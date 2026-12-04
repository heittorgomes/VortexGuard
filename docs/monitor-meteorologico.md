# Verificação de avisos meteorológicos do VortexGuard

A rotina consulta o [índice oficial de avisos do INMET](https://apiprevmet3.inmet.gov.br/avisos/ativos), disponibilizado pelo mesmo órgão que mantém o [portal de avisos do INMET](https://avisos.inmet.gov.br/). O formato pode mudar sem aviso. A rotina cruza os códigos de município IBGE do campo `geocodes` com a região configurada, em vez de tentar correspondência por nome, e aplica os horários do aviso (horário de Brasília), encerramento e revisão. Uma falha na fonte **não significa ausência de avisos**.

## Configuração futura

- Coloque o código IBGE de sete dígitos em um **secret** do GitHub Actions chamado `VORTEXGUARD_INMET_IBGE`; não inclua o valor em arquivos, rótulos, variáveis do repositório, inputs manuais ou logs.
- A execução de testes usa localidades fictícias. A consulta real só é elegível no branch padrão após uma integração deliberada. O agendamento é duas vezes por hora e pode atrasar ou ser suspenso pelo GitHub. Sem configuração, a consulta não acontece.
- A execução mostra apenas estado operacional: não publica código, município, resultado geográfico, IDs, quantidade de avisos, arquivos de saída ou artefatos. Não abre issues e **não envia alertas**. Uma entrega privada deve ser configurada separadamente com destino e escopo autorizados.

## Limites

Esta checagem não emite alertas oficiais, não prevê tornados, interrupções de energia ou condições de um bairro, e não é um canal de emergência. Siga os [avisos do INMET](https://avisos.inmet.gov.br/) e os [alertas da Defesa Civil](https://www.gov.br/mdr/pt-br/assuntos/protecao-e-defesa-civil/alertas-de-desastres-1).

Teste local sem rede: `python3 -m unittest discover -s tests -p test_inmet_monitor.py`.

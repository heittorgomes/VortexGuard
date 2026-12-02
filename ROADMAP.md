# VortexGuard — evolução contínua / Continuous evolution

## Manutenção mensal
A manutenção assistida por IA está programada externamente para o dia 5 de cada mês, aproximadamente às 09h (Brasília). O GitHub Actions valida alterações; a agenda externa não é um workflow deste repositório.

O ciclo inclui revisão de código, correções, melhorias educacionais, testes Flutter, compilação AVR e MQTT, pacote Windows, documentação e changelog. Alterações são propostas em branches separadas e pull requests; a integração exige validação e aprovação do mantenedor.

## Pesquisa para uso em áreas abertas

Heittor considera levar o protótipo a áreas abertas como projeto independente ou futuro TCC. A proposta é começar em bancada com sensores reais de vento e pressão, comparar as leituras com uma referência e registrar as condições do ensaio. Um piloto em campo dependerá desses resultados. Ao estudar cada recurso, registrar soluções semelhantes e explicar qual diferença poderá ser testada no VortexGuard. [Visão de aplicação física](docs/visao-vida-real.md) · [Guia de instrumentos e métodos de observação da OMM](https://community.wmo.int/site/knowledge-hub/programmes-and-initiatives/instruments-and-methods-of-observation-programme-imop/guide-instruments-and-methods-of-observation-wmo-no-8-0)

## Laboratório experimental
Possíveis linhas de pesquisa, ainda não implementadas nem comprovadas como inéditas mundialmente:
- Gêmeo digital educacional com cenários reproduzíveis de falhas.
- Simulação de sensores virtuais e diagnóstico explicável.
- Alertas adaptativos em ambiente simulado, com testes de áudio e acessibilidade.
- Simulação de recuperação de comunicação e comparação de estratégias.

Cada conceito deve explicitar hipóteses, limites, evidências e testes. O projeto é educacional e não substitui sistemas certificados de segurança.

## Validação prática
Testes de interface, áudio, buzina e simuladores locais dependem de ambiente autorizado disponível. Pendências são registradas para retomada; não se considera um teste físico aprovado sem evidência.

## English summary
Monthly AI-assisted maintenance is scheduled externally for the fifth day of each month. Proposed improvements are reviewed through pull requests, automated checks and maintainer approval. Experimental concepts are educational prototypes, not claims of worldwide novelty or certified safety systems. Local runtime checks depend on an available authorized environment.

# PR 53 — Registro de manutenção técnica e revisão documental separada

Data da consulta: 18/12/2026 (Asia/Tokyo). Repositório oficial: heittorgomes/VortexGuard. Base observada: main 53fe0211faf14ed4919d47c79bb1b1fcaa82069d; head analisado antes das correções: ef1c1f34a11cd98913dcc5e3867614b61e272e02. PR: https://github.com/heittorgomes/VortexGuard/pull/53

## Revisão autoral documental (somente leitura do diff de origem)

Foram inspecionados os cinco arquivos do PR original e a licença MIT. A busca pública incluiu os trechos distintivos “Identificador municipal inválido” + “Cadastro municipal indisponível”, os nomes “RegionalMunicipalityDialog” + “RegionalMunicipality” com Dart, e conceitos de cadastro municipal e geocodificação. A busca de trechos não retornou uma correspondência específica útil nos resultados exibidos; isso não prova ausência de cópias. O uso de endpoints, campos de identificação e widgets públicos corresponde a interfaces e padrões de implementação usuais, não a reivindicação de ineditismo. Não se atribui autoria do cadastro ao VortexGuard.

Fontes consultadas e finalidade:

- https://www.gov.br/conecta/catalogo/apis/registro-referencia-municipios — IBGE é gestor dos dados; atribuir o cadastro ao IBGE. A abertura direta do manual não foi possível nesta sessão; não foi inferida licença específica para o cadastro.
- https://open-meteo.com/en/docs/geocoding-api — parâmetros de busca, tipos de localidade e atribuição do GeoNames.
- https://open-meteo.com/en/terms e https://open-meteo.com/en/license — distinguir licença de dados, crédito e restrição não comercial da infraestrutura gratuita.
- https://www.geonames.org/export/ e https://creativecommons.org/licenses/by/4.0/ — atribuição dos dados geográficos; sem incorporação de código externo e sem alteração da licença MIT.
- https://www.weather.gov/media/impacts/Tornado-IBW.pdf e https://journals.ametsoc.org/view/journals/atot/37/6/JTECH-D-19-0152.1.xml — contraste conceitual com observação Doppler e sinais de circulação; o PR não implementa esse algoritmo ou reproduz o artigo. Direitos do artigo permanecem com os titulares.
- Pesquisa pública de patentes pela expressão “tornado detection doppler radar tornado vortex signature” foi tentada, mas não se obteve nesta consulta um documento específico suficiente para confronto. Não foi realizada busca exaustiva de patentes.
- Fonte secundária sobre formato da resposta do INMET: https://huggingface.co/FinweeBR/controle-popular/blame/a1e36e6898112881b7cd08f50f421790ea6a4aa3/etl/betim/etl/apis/inmet_avisos.py . Foi consultada apenas a descrição do formato nome/UF/código; nenhum código desse projeto foi reutilizado. A abertura direta do endpoint https://apiprevmet3.inmet.gov.br/avisos/ativos não foi possível no ambiente de consulta. O formato e a disponibilidade ao vivo continuam por validar.

Resultado dessa revisão de origem: faltavam créditos explícitos de GeoNames/Open-Meteo no fluxo regional; a licença de dados e os termos de uso do serviço não são a licença MIT do software. Não foi identificado indício específico de cópia nos resultados limitados, mas não há certificação de originalidade, parecer legal ou aprovação autoral automática. Não alterar o PDF ou o selo.

## Correções técnicas autorizadas nesta branch, em separado da revisão acima

- Créditos visíveis com URLs e condições de uso e nota de transformação própria na configuração e no centro de confiabilidade. Não há novas dependências.
- Geocodificação exige nome, UF e país, tipo de localidade habitada e um ponto único dentro dos intervalos coordenados. Homônimos, centroides administrativos e ambiguidades não são apresentados como localização comprovada.
- Na associação de avisos regionais, não usar substring isolada de nome. Considerar o formato descrito de nome completo, sigla estadual e código de município com prefixo estadual correspondente; formato sem evidência suficiente é sinalizado como não verificado. Seleção regional não é cobertura geográfica total ou garantia de disponibilidade. Busca geral não regional mantém o comportamento anterior e necessita revisão própria.
- Respostas meteorológicas e avisos têm identificadores para descartar respostas antigas; seleção de município invalida solicitações anteriores. Busca do diálogo rejeita resultados atrasados e o salvamento aguarda geocodificação. Mensagem sem dados atuais não informa normalidade.
- Testes de unidade/widget adicionados cobrem normalização, homônimos, coordenadas inválidas e ambíguas, formato regional de avisos e apresentação dos créditos. Fixtures sintéticas, não observações reais.

## Evidências e pendências

- No head original ef1c1f3: https://github.com/heittorgomes/VortexGuard/actions/runs/50133716527 — análise, testes Flutter, compilação AVR/gateway C e build Windows hospedado concluídos. https://github.com/heittorgomes/VortexGuard/actions/runs/50133716511 — verificação documental concluída. Estes resultados não se transferem automaticamente para um novo commit.
- Para o novo head deste PR, aguardar os workflows existentes e verificar os trabalhos individualmente. Não promover a main antes de testes pertinentes e revisão independente. Workflow de integridade checa presença e formato do registro, não originalidade universal.
- Pendentes: validar em execução o cadastro e geocodificação nas quatro UFs, a resposta real do INMET (inclusive associação, vigência e formato), seleção e troca de localidade na interface, limite de utilização agregada da API, e revisão autoral humana das correções antes da integração. Validação científica de previsão de tornado exige evidência independente; nenhum teste físico ou meteorológico é reivindicado.
- Fora deste PR: issue 10, broker privado MQTT ainda sem implantação e ensaios autenticados comprovados; issues 8 e 9, bancada e calibração/ESP32 pendentes; issue 11, rede de estações sem validação independente; issue 12, associação e integração de alertas oficiais em andamento. PR 29 integrado historicamente; Proteus/SimulIDE, buzina física, SerialLoom e hardware não foram testados aqui. APK Android e pacote Windows publicados não foram revalidados nesta rodada, iOS não comprovado, downloads, Pages e PDF de integridade autoral continuam sem revisão integral. Não fechar issues por compilação.
- A main está protegida; consulta detalhada da proteção retornou HTTP 403 pelo conector. Não ignorar, desabilitar ou contornar proteção. Nenhum sistema pessoal ou Claude foi acessado.

O código original permanece sob sua licença e créditos. Este registro não altera certificação, autoria ou selo do projeto e não é uma autorização para publicação de uma nova release.

## Manutenção de 19/12/2026

Revisão documental separada do head f8c4345cf29a8555ead46d59e0e24ef060dfd9b1: os READMEs oficiais https://github.com/open-meteo/geocoding-api/blob/main/README.md e https://github.com/open-meteo/open-meteo/blob/main/README.md declaram respectivamente CC BY-NC 4.0 e CC BY 4.0 para dados das APIs; https://www.geonames.org/export/ declara atribuição para os dados de origem. A descrição anterior agrupava licenças distintas. Correção técnica separada: distinguir as licenças no README e na interface e acrescentar verificação do segundo URL no teste de créditos. Nenhum código externo incorporado. Não é revisão autoral integral nem aprovação humana. Aguardar CI do novo head; resultados anteriores não se transferem. Não integrar antes das verificações e proteções pertinentes.

# VortexGuard

Sistema experimental de **detecção e análise de tornados** para celular e
Windows.

O aplicativo foi criado do zero para acompanhar sinais atmosféricos associados
a tempestades severas, analisar persistência e combinação de indicadores e
apresentar níveis de atenção ao usuário. Entre as entradas analisadas estão
temperatura, umidade, pressão, vento, rajadas, precipitação, vento em altitude,
CAPE e cisalhamento vertical.

## Objetivo

O VortexGuard não é apenas um aplicativo meteorológico comum. O objetivo
principal é desenvolver uma camada de detecção experimental que:

- avalie se o ambiente apresenta condições favoráveis à formação de tornado;
- acompanhe a persistência dos sinais ao longo do tempo;
- compare fontes meteorológicas independentes;
- diferencie ambiente favorável, tempestade severa e alerta oficial;
- registre evidências, histórico e relatos do local;
- avise o usuário quando os critérios configurados atingirem níveis elevados.

## Limites da detecção

O aplicativo identifica sinais e condições compatíveis com possível atividade
tornádica, mas não confirma sozinho um tornado. A confirmação operacional exige
fontes especializadas, como radar Doppler, observadores treinados e autoridades
meteorológicas. Em uma emergência, siga sempre a Defesa Civil e os alertas
oficiais.

## Principais recursos

- análise de risco de tempestade severa e potencial de rotação;
- persistência de sinais recentes;
- comparação entre Open-Meteo e MET Norway quando disponíveis;
- avaliação da qualidade e da idade dos dados;
- localização e mapa;
- alertas e notificações configuráveis;
- histórico de leituras, alertas e relatos;
- simulação experimental de evolução de tempestades;
- execução para Android e Windows.

## Desenvolvimento

O projeto usa Flutter e Dart. Para instalar dependências e validar:

```powershell
flutter pub get
flutter analyze
flutter test
```

Para gerar o pacote de publicação Android:

```powershell
flutter build appbundle --release
```

## Cobertura regional experimental

Em Local de monitoramento, selecione **Todos os municípios de MG, PR, SC e RS**. O cadastro do IBGE é consultado por UF, sem lista fixa de cidades. A cidade selecionada é qualificada pelo estado e geocodificada antes de iniciar a análise existente. Falhas de catálogo ou de geocodificação não devem ser interpretadas como ausência de risco.

O monitoramento é de um município por vez; não há varredura contínua simultânea de todos os municípios. A disponibilidade de dados meteorológicos e radar varia por localidade. O radar de precipitação não basta para detectar rotação Doppler e nenhum nível experimental confirma tornado. Consulte os avisos oficiais do INMET e a Defesa Civil. Não há nova integração Doppler, visão computacional ou serviço pago nesta etapa.

## Fontes, créditos e limites de uso

- Cadastro oficial de municípios: Instituto Brasileiro de Geografia e Estatística ([IBGE — API Localidades](https://servicodados.ibge.gov.br/api/docs/localidades), [catálogo governamental](https://www.gov.br/conecta/catalogo/apis/registro-referencia-municipios)).
- Geocodificação: [GeoNames](https://www.geonames.org/export/) por meio da [API Open-Meteo](https://open-meteo.com/en/docs/geocoding-api). Dados de origem GeoNames sob [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); os dados da API de geocodificação Open-Meteo são declarados sob [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/) no [README do serviço](https://github.com/open-meteo/geocoding-api/blob/main/README.md). Os dados meteorológicos Open-Meteo são declarados sob CC BY 4.0 no [README meteorológico](https://github.com/open-meteo/open-meteo/blob/main/README.md). O VortexGuard ordena, filtra e associa os dados a análises próprias; não altera a autoria das bases nem presume endosso das instituições.
- A API gratuita do Open-Meteo destina-se ao uso não comercial, nos limites descritos nos [termos](https://open-meteo.com/en/terms) (menos de 600 chamadas/minuto, 5.000/hora e 10.000/dia, observadas as regras de contabilização do provedor). Não há contratação nem varredura simultânea; a conformidade depende também do uso agregado por IP e aplicação. Não distribuir como serviço comercial usando esse endpoint gratuito.
- A licença MIT do código do VortexGuard é distinta das licenças e condições de acesso das fontes externas. Nenhuma nova biblioteca, credencial ou ativo de terceiros foi incorporado.

A localização selecionada exige correspondência única de nome, UF, país, tipo de localidade habitada e coordenadas válidas na geocodificação. Se não houver correspondência inequívoca, fica indisponível; um ponto não representa o território inteiro do município. A associação regional de um aviso do INMET exige nome completo, UF e código municipal coerente com a UF; formato desconhecido é sinalizado como não verificado, não como ausência de risco. Consulte os [avisos oficiais do INMET](https://alertas2.inmet.gov.br/) e a Defesa Civil.

Créditos e termos estão também acessíveis na interface (configuração de local e centro de confiabilidade). Testes de unidade usam entradas sintéticas, não boletins meteorológicos reais.

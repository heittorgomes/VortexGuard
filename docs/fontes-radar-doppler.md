# Fontes de radar Doppler: o que foi testado e o que entrou no app

Verificação feita em 27/12/2026 (UTC), baixando os arquivos de cada fonte.
"Comprovada" aqui quer dizer: baixou sem pagamento, tinha hora do mesmo dia e o
conteúdo foi aberto e conferido.

> O VortexGuard é um protótipo didático. Este painel não emite alertas e não
> substitui INMET, Defesa Civil, NWS ou JMA.

## Resultado

| Fonte | Velocidade radial numérica | Atual | Grátis | No app |
|---|---|---|---|---|
| NOAA NEXRAD, TVS (61) e mesociclone (141) | Usa a velocidade; entrega a detecção pronta, com posição e hora | Sim | Sim, sem cadastro | **Rotação indicada** |
| NWS, avisos de tornado | Não se aplica: aviso oficial | Sim | Sim | **Rotação indicada** ou **confirmado** |
| JMA, 竜巻注意情報 | Não se aplica: aviso oficial | Sim | Sim | **Condições favoráveis** |
| JMA, velocidade Doppler por radar (GRIB2) | Existe | Não verificado | Distribuída pelo centro JMBSC; não achei download aberto | Não |
| FMI, volumes HDF5 | Sim, `VRADH` em m/s, 12 radares, 13 varreduras | Sim, a cada 5 min | Sim, CC BY 4.0 | Só a hora do volume |
| INPE/DECEA, Canguçu (RS) | Não: imagem de refletividade | Sim, cerca de 15 min de atraso | Sim | Só a hora da imagem |
| INPE/DECEA, Santiago (RS) | Não: imagem de refletividade | **Parado** desde 07/11/2026 | Sim | Não |
| INPE, `nowcasting/DADOS` e `nowcasting/radar` | Sim, volumes e PNG | **Não**: 27/09/2023 e 12/09/2026 | Sim | Não |
| REDEMET/DECEA, API | Não: imagens MAXCAPPI e CAPPI | Não testado | Exige cadastro e chave | Não |
| Simepar | O radar mede vento radial | Não verificado | Não achei API nem download público; o site bloqueou a consulta automática | Não |

## Sul do Brasil

Não encontrei fonte pública, gratuita e atual de velocidade radial para Paraná,
Santa Catarina ou Rio Grande do Sul. **Hoje o VortexGuard não consegue indicar
rotação por radar no Sul do Brasil**, e a tela diz isso.

O dado existe: os radares do Simepar e da Defesa Civil de SC medem velocidade.
O caminho é pedir acesso de pesquisa, com apoio da UFU, a:

1. Simepar (radares do Paraná): volume com `VRAD`, em tempo real ou histórico.
2. Defesa Civil de SC (Lontras, Chapecó, Araranguá).
3. INPE/CPTEC (DISSM): incluir velocidade na pasta pública de Canguçu, que já
   recebe a refletividade.

## Como o app separa as evidências

| Nível | Quando aparece |
|---|---|
| Sem leitura de rotação | Fonte fora do ar, arquivo não reconhecido, varredura com mais de 20 min ou região sem fonte |
| Nada indicado nesta leitura | Leitura atual e válida, sem assinatura. Tornados podem ocorrer sem TVS |
| Condições favoráveis | Aviso da JMA, ou aviso do NWS sem método informado |
| Rotação indicada pelo radar | TVS, mesociclone de força 5 ou mais, ou aviso NWS `RADAR INDICATED` |
| Tornado confirmado por órgão oficial | **Somente** aviso NWS com `tornadoDetection: OBSERVED` |

Armadilhas encontradas nos dados reais e tratadas no código:

- A JMA envia o boletim VPHW51, "com avistamento" no título, junto de **todo**
  aviso. Só há avistamento se existir o bloco `竜巻注意情報（目撃情報あり）`.
- O NWS usa `certainty: Observed` até em cancelamento. Só `tornadoDetection` vale.
- Se a contagem de TVS declarada não bate com as linhas lidas, o produto é
  recusado. Erro de leitura nunca vira "nada indicado".

## Verificação

- Teste com o arquivo real do radar de Paducah de 11/12/2021, 03:29:39 UTC: o
  TVS fica a menos de 6 km do centro de Mayfield, Kentucky, atingida naquela noite.
- Leitura única dos dois produtos nos 159 radares: 318 arquivos, nenhum erro de
  formato. 100 radares tinham varredura de até 20 min; 59 não.
- Nenhum TVS real estava ativo durante a verificação. A detecção positiva foi
  testada só com arquivo histórico.
- Repetir: `dart run tools/doppler_live_check.dart` em `app/vortex_guard_app`.

## Limitações

- O mesociclone automático erra muito: em avaliação da própria NOAA, com força 5
  ou mais, 91% das detecções foram falso alarme. Nesta verificação apareceram
  "mesociclones" sobre o Mauna Loa, no Havaí, compatíveis com eco de relevo.
- O painel consulta os dois NEXRAD mais próximos, até 230 km, a cada 5 min
  enquanto está aberto. Não há vigilância em segundo plano.
- No navegador, as fontes podem ser bloqueadas por CORS; aparecem como sem leitura.
- A FMI entrega o vento bruto. Calcular rotação exige corrigir a ambiguidade de
  velocidade (o limite é 7,6 m/s nas varreduras baixas) e validar com casos reais.

## O que não mudou

Firmware (AVR e ESP32), sirene, E-STOP, GPS, MQTT, notificações, limites e o
índice ambiental. `dopplerRotation` continua em 0 no cálculo de evidência.

## Referências

- [NEXRAD na AWS](https://registry.opendata.aws/noaa-nexrad/) e [ICD 2620001](https://www.roc.noaa.gov/public-documents/icds/2620001Y.pdf)
- [NWS: etiquetas dos avisos](https://www.weather.gov/media/impacts/Tornado-IBW.pdf) e [orientação de força 5](https://training.weather.gov/wdtd/courses/rac/documentation/rac18-warn-method.pdf)
- [NOAA ROC: avaliação do detector de mesociclone](https://www.roc.noaa.gov/WSR88D/PublicDocs/TAC/2004/MDA_NN_TAC.pdf)
- [JMA: informe técnico 397](https://www.data.jma.go.jp/suishin/jyouhou/pdf/397.pdf) e [especificação 13702](https://www.data.jma.go.jp/suishin/shiyou/pdf/no13702)
- [FMI: dados de radar](https://en.ilmatieteenlaitos.fi/radar-data-on-aws-s3)
- [INPE: Canguçu](https://dataserver.cptec.inpe.br/dataserver_dissm/radar/decea/cangucu/ppi/ppicz/) e [API REDEMET](https://ajuda.decea.mil.br/base-de-conhecimento/api-redemet-produtos-radar/)

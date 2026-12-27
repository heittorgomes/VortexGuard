# Revisão de integridade: evidências de radar Doppler

Escopo: leitura de produtos NEXRAD, avisos do NWS e da JMA e hora dos dados da FMI e do INPE no Mapa de Evidências. Sem mudança em firmware, sirene, GPS, MQTT, notificações ou limites.

Consultas: teste direto de NOAA, NWS, JMA, FMI, INPE, REDEMET e Simepar em 27/12/2026; documentação oficial dos formatos e das etiquetas de aviso.
Fontes: [NEXRAD na AWS](https://registry.opendata.aws/noaa-nexrad/), [ICD 2620001 da NOAA](https://www.roc.noaa.gov/public-documents/icds/2620001Y.pdf), [NWS IBW](https://www.weather.gov/media/impacts/Tornado-IBW.pdf), [JMA 397](https://www.data.jma.go.jp/suishin/jyouhou/pdf/397.pdf), [FMI](https://en.ilmatieteenlaitos.fi/radar-data-on-aws-s3), [INPE](https://dataserver.cptec.inpe.br/dataserver_dissm/radar/).
Similaridades: ler TVS e mesociclone e exibir avisos oficiais é prática comum em programas meteorológicos (ex.: MetPy, IEM); não se reivindica ineditismo. O leitor foi escrito a partir da especificação e dos arquivos, sem copiar código.
Licencas: nenhuma dependência nova. Fixtures: dados públicos da NOAA/NWS e um boletim da JMA com fonte citada. Nenhum arquivo da FMI (CC BY 4.0) ou do INPE foi incluído; não localizei termos de uso na pasta do INPE, por isso o app só consulta a hora e mostra o link.
Limitacoes: sem velocidade radial pública atual no Sul do Brasil; detecção positiva testada só com caso histórico; não testado em aparelho físico; revisão autoral humana pendente.
Conclusao: sem pendencias identificadas

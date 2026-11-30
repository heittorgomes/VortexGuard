# VortexGuard no contexto real

## Resumo

VortexGuard é um protótipo didático que combina firmware AVR em C, circuitos
de simulação e um aplicativo Flutter. Nos projetos Proteus e SimulIDE,
potenciômetros representam vento e pressão; o ATmega328P processa as entradas
e aciona LCD, LEDs e buzzer. O perfil SimulIDE também tem uma parada de
emergência didática por software.

O aplicativo tem funções separadas do circuito: pode consultar dados
meteorológicos de modelos da Open-Meteo e da MET Norway, buscar avisos ativos
do INMET e assinar um tópico MQTT para receber telemetria. O formato de
telemetria é tratado no código, e a conexão do Proteus até o app foi
demonstrada em simulação. Os dados obtidos pela internet não são medições dos
potenciômetros e não tornam o circuito uma estação meteorológica.

O app pode apresentar indicadores experimentais de condições meteorológicas,
mas não há modelo validado de previsão ou detecção de tornado, acesso a dados
de radar Doppler no fluxo atual, nem certificação. Portanto, o protótipo não
deve orientar evacuação, resposta a emergências ou qualquer decisão de
segurança e não substitui avisos oficiais.

## O que já existe no mundo real

Estas funções já existem em sistemas e serviços diferentes — não são uma
invenção do VortexGuard:

- **Medição meteorológica:** anemômetros, barômetros e estações automáticas
  medem vento, pressão e outras variáveis em campo.
- **Monitoramento e previsão:** serviços meteorológicos usam observações,
  modelos numéricos e análise especializada para produzir previsões e avisos.
- **Avisos públicos no Brasil:** o INMET publica avisos meteorológicos; o
  Cemaden monitora riscos de desastres naturais e apoia ações de prevenção.
- **Alertas antecipados no mundo:** a iniciativa Early Warnings for All, da
  WMO, busca ampliar a cobertura global de alertas até o fim de 2027.

Um sistema real de alerta é uma cadeia sociotécnica: observação confiável,
interpretação e previsão, comunicação acessível e resposta preparada. Um
microcontrolador com duas entradas simuladas demonstra apenas uma pequena
parte dessa cadeia.

## Estado atual do VortexGuard

| Área | O que existe no repositório | Limite atual |
|---|---|---|
| Circuitos | Dois perfis AVR; potenciômetros simulam vento e pressão. O Proteus tem quatro LEDs, LCD e buzzer; o SimulIDE também tem E-STOP didático. | Não há sensores meteorológicos físicos ou calibração; os testes foram feitos apenas em simulação. |
| Firmware | Código C para ATmega328P aplica regras fixas e sinaliza estados locais. | As regras são experimentais e não foram justificadas por dados meteorológicos ou avaliação especializada. |
| App e dados externos | O app consulta condições previstas pela Open-Meteo e MET Norway e consulta avisos ativos do INMET. | São fontes e funções separadas do circuito. O app não emite avisos oficiais; a disponibilidade dos serviços depende de rede e das próprias fontes. |
| Telemetria | Há parser MQTT no app e gateway serial/MQTT em C; os formatos de mensagem são compatíveis no código. | O caminho Proteus → COMPIM → gateway → broker → app e o comando remoto do app foram validados em simulação, com broker público sem autenticação; não há hardware real nem comunicação segura. |
| Análise de risco | O app calcula indicadores experimentais com dados meteorológicos disponíveis. | Não há previsão ou detecção validada de tornado, nem integração de radar Doppler ou confirmação operacional de fenômenos severos. |
| Segurança e disponibilidade | O E-STOP didático existe somente no perfil SimulIDE. | Não substitui circuito de segurança industrial. Redundância, operação contínua, segurança de comunicação e recuperação de falhas não foram validadas. |

O esquema Proteus permanece sem botão E-STOP e sem Virtual Terminal, e contém
quatro LEDs, LCD, dois potenciômetros, buzzer e COMPIM em COM5/9600, ligado ao
UART do ATmega328P. O SerialLoom forma o par COM5–COM6, e a simulação com o
firmware atual enviou telemetria até o app em 30/11/2026.

## Brasil e contexto global

No Brasil, o [INMET](https://portal.inmet.gov.br/) publica previsões e avisos
meteorológicos. O [Cemaden](https://www.gov.br/cemaden/pt-br) monitora riscos
de desastres naturais e apoia ações de prevenção. O app do VortexGuard consulta
avisos ativos do INMET no seu próprio painel, mas não integra o Cemaden nem
participa da emissão ou distribuição oficial de alertas.

A iniciativa [Early Warnings for All da WMO](https://wmo.int/all-activities/build-resilience/early-warnings-all)
busca que todos estejam cobertos por alertas antecipados até o fim de 2027.
O programa organiza essa meta em quatro pilares: conhecimento do risco;
observação, monitoramento, análise e previsão; disseminação e comunicação;
preparação e resposta. Um protótipo local cobre apenas uma fração pequena
desses requisitos.

## Mercado e comparação responsável

Esta página não é uma pesquisa exaustiva de mercado, marcas, patentes ou
produtos. Como anemômetros, barômetros, estações meteorológicas, plataformas
de monitoramento, previsões baseadas em modelos e serviços públicos de alerta
já são categorias estabelecidas, não é correto afirmar que “não existe algo
parecido” sem uma pesquisa específica.

O valor atual do VortexGuard é didático: reúne firmware, simulação e uma
interface que consulta fontes meteorológicas públicas e pode receber
telemetria MQTT. Essa combinação não demonstra novidade comercial,
superioridade, previsão de fenômenos ou prontidão para implantação.

## O que ainda não existe

- Um jeito barato e confiável de **confirmar um tornado só com sensores de solo**
  em um único ponto: queda de pressão e giro do vento também acontecem em
  frentes de rajada.
- Previsão do **local exato** onde um tornado vai se formar.
- No VortexGuard: sensores físicos, rádio no microcontrolador, rede de
  estações, comunicação segura e validação com dados reais.

A proposta de como uma rede VortexGuard de campo poderia **indicar rotação**,
sempre com confirmação por radar e avisos oficiais, está em
[deteccao-tornado.md](deteccao-tornado.md).

## Caminho necessário para uma aplicação de campo

Uma evolução responsável exigiria, no mínimo:

- substituir potenciômetros por sensores adequados, instalados e calibrados,
  com manutenção e registro de qualidade dos dados;
- testar regras e indicadores contra séries históricas e observações
  independentes, medindo falsos positivos, falsos negativos e incerteza;
- validar a operação em campo por períodos representativos, incluindo falhas
  de energia, rede e sensores;
- proteger a comunicação, monitorar a saúde dos dispositivos e prever
  redundância e modos de falha seguros;
- avaliar acessibilidade, requisitos regulatórios e coordenação com os órgãos
  responsáveis antes de qualquer piloto público.

Consulte os [avisos do INMET](https://avisos.inmet.gov.br/) e as informações
do [Cemaden](https://www.gov.br/cemaden/pt-br) diretamente. Essas fontes não
validam o firmware VortexGuard nem certificam o protótipo.

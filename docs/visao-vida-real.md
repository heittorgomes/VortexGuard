# VortexGuard no contexto real

## Resumo

VortexGuard é um protótipo acadêmico para estudar leitura de entradas,
classificação experimental de estados e sinalização local. No circuito
Proteus, os potenciômetros representam vento e pressão; o ATmega328P apresenta
os estados no LCD, em quatro LEDs e no buzzer. No SimulIDE há também um
E-STOP de software didático.

Isto **não** é uma estação meteorológica certificada, não prevê tornados e
não deve orientar evacuação, resposta a emergências ou qualquer decisão de
segurança. O firmware trabalha com valores simulados e limites arbitrários,
sem calibração ou validação científica.

## O que já existe no mundo real

Estas funções já existem em sistemas e serviços diferentes — não são uma
invenção do VortexGuard:

- **Medição meteorológica:** anemômetros, barômetros e estações automáticas
  medem vento, pressão e outras variáveis em campo.
- **Monitoramento e previsão:** redes de observação e centros meteorológicos
  combinam dados, modelos e análise especializada.
- **Avisos públicos no Brasil:** o INMET publica avisos meteorológicos; o
  Cemaden monitora riscos de desastres naturais e apoia ações de prevenção.
- **Coordenação global:** a iniciativa Early Warnings for All, da WMO, busca
  ampliar sistemas de alerta antecipado para riscos relacionados ao clima.

Um sistema real de alerta é uma cadeia sociotécnica: observação confiável,
interpretação e previsão, comunicação acessível e resposta preparada. Um
microcontrolador com dois valores de entrada cobre apenas uma pequena
demonstração de instrumentação.

## O que o protótipo já demonstra e o que falta

| Área | No projeto acadêmico | Necessário antes de uma aplicação real |
|---|---|---|
| Entradas | Dois potenciômetros simulam vento e pressão. | Sensores adequados, instalação, calibração, manutenção e controle de qualidade. |
| Processamento | ATmega328P aplica regras fixas experimentais. | Algoritmos avaliados com dados, métricas de erro, limites justificados e revisão especializada. |
| Saídas | LCD, LEDs e buzzer no esquema Proteus. | Interfaces acessíveis, redundância e testes em condições reais. |
| Comunicação | Código experimental de UART, gateway e MQTT. | Enlace robusto, autenticação, criptografia, monitoramento e recuperação de falhas. |
| Alertas | Sem integração com serviços oficiais. | Governança, validação, autorização e coordenação com órgãos competentes. |
| Segurança | E-STOP por software apenas no perfil SimulIDE. | Projeto de segurança independente, análise de risco e componentes certificados. |
| Evidência | Firmware compilado; parte dos testes interativos pendente. | Ensaios de campo, operação prolongada, auditoria e validação independente. |

O esquema Proteus deve permanecer sem botão E-STOP e sem Virtual Terminal.
Esse perfil tem quatro LEDs, mas o seu funcionamento individual precisa ser
demonstrado com o HEX correto. A comunicação ao vivo Proteus → gateway → app
também não foi comprovada: faltam COMPIM e par de portas seriais virtuais.

## Mercado e comparação responsável

Esta página não é uma pesquisa exaustiva de mercado, marcas, patentes ou
produtos. Como anemômetros, barômetros, estações meteorológicas, plataformas
de monitoramento e serviços de alerta já são categorias estabelecidas, não é
correto afirmar que “não existe algo parecido” sem uma pesquisa específica.

O diferencial didático do VortexGuard é reunir uma demonstração de firmware,
simulação de hardware e uma interface de aplicativo em um projeto de ensino.
Isso não demonstra novidade comercial, superioridade, previsão de fenômenos
ou prontidão para implantação.

## Brasil e mundo

Para avisos vigentes no Brasil, consulte as fontes oficiais:

- [INMET — avisos meteorológicos](https://avisos.inmet.gov.br/)
- [Cemaden — Centro Nacional de Monitoramento e Alertas de Desastres Naturais](https://www.gov.br/cemaden/pt-br)
- [WMO — Early Warnings for All](https://wmo.int/all-activities/build-resilience/early-warnings-all)

As fontes descrevem serviços e iniciativas públicas; não validam o firmware
VortexGuard nem certificam o protótipo.

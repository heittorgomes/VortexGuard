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

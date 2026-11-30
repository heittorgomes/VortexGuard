# Aplicativo VortexGuard

O código Flutter do aplicativo está em `vortex_guard_app/`. O diretório
contém fontes e arquivos de projeto, não caches nem builds locais.

**Download para Windows:** [Releases do repositório](https://github.com/heittorgomes/VortexGuard/releases/latest)
(extraia a pasta inteira e execute `vortexguard.exe`).

## Integração com o circuito (MQTT)

O app conecta por padrão ao broker em nuvem `broker.hivemq.com:1883`, o mesmo
usado pelo gateway C. Para um broker local, compile com
`--dart-define=VG_MQTT_HOST=127.0.0.1`.

| Tópico | Sentido | Uso |
|---|---|---|
| `vortexguard/telemetry` | circuito → app | Quadros `VG,vento=...,fonte=ADC/RXD` do ATmega |
| `vortexguard/command/buzzer`, `mode`, `demo` | app → circuito | Botões do cartão Escudo Adaptativo |
| `vortexguard/command/data` | app → circuito | **Simulador → Proteus**: `vento=V,pressao=P` a cada segundo |
| `vortexguard/command/sensor` | app → circuito | `LOCAL`: devolve o circuito aos potenciômetros |

**Os dois modos do app funcionam com o Proteus:**

- **API REAL:** o painel mostra a telemetria do circuito (potenciômetros,
  `fonte=ADC`); o cartão SIMULADOR → PROTEUS tem controles deslizantes opcionais.
- **SIMULAÇÃO:** ao entrar no modo, o envio liga sozinho e o cenário simulado do
  app (calmo ou tempestade) vai ao ATmega a cada segundo (`fonte=RXD`). A
  telemetria do circuito aparece no cartão sem sobrescrever o cenário.

No modo API REAL, no cartão **SIMULADOR → PROTEUS**, a chave liga o envio dos controles de vento
(0–150 km/h) e pressão (900–1100 hPa). O ATmega passa ao modo RXD, o LCD do
Proteus mostra `A` no fim da primeira linha e os LEDs seguem o nível calculado
pelo firmware. A integração foi validada em 30/11/2026; veja o
[registro de validação](../docs/status-validacao.md).

## Firebase no Android

As configurações Firebase reais não são versionadas. O arquivo
`lib/firebase_options.dart` lê valores fornecidos durante a compilação, e o
app mantém o modo local/offline quando Firebase não está configurado.
Configure os quatro valores localmente sem adicioná-los ao Git:

```powershell
flutter run --dart-define=FIREBASE_API_KEY=... `
  --dart-define=FIREBASE_APP_ID=... `
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=... `
  --dart-define=FIREBASE_PROJECT_ID=...
```

O build Android também pode exigir `android/app/google-services.json` gerado
para o seu projeto Firebase. Esse arquivo está ignorado pelo Git e deve ser
obtido diretamente no Firebase Console. Não cole chaves ou credenciais no
repositório nem em mensagens.

## Build desktop

Com Flutter instalado:

```powershell
cd app\vortex_guard_app
flutter pub get
flutter analyze
flutter build windows
```

O Firebase Auth só é inicializado no Android; o modo Windows não precisa de
configuração Firebase para exibir as telas locais.

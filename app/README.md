# Aplicativo VortexGuard

O código Flutter do aplicativo está em `vortex_guard_app/`. O diretório
contém fontes e arquivos de projeto, não caches nem builds locais.

## MQTT local

No desktop, o app assina `vortexguard/telemetry` em `127.0.0.1:1883`. O
gateway publica nesse broker e converte as linhas `VG,...` recebidas pela
serial. Para usar uma rede ou host diferente, configure `host` na criação de
`HardwareTelemetryService`.

O broker de desenvolvimento incluído no repositório escuta somente em
`127.0.0.1`. Ele não está pronto para uso em rede ou produção.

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

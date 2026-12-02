# Build de iOS em nuvem (sem precisar de Mac)

O VortexGuard não pode ser compilado para iOS neste PC Windows: o Xcode só
roda em macOS, e é exigido para gerar o `.ipa`. A solução sem comprar um Mac
é usar um serviço de build em nuvem. O repositório já traz a configuração
pronta em [`codemagic.yaml`](../codemagic.yaml) para o
[Codemagic](https://codemagic.io) (tem plano gratuito para projetos Flutter).

## O que já está pronto

- Identificador iOS alinhado ao Android: `com.vortexguard.app`.
- `codemagic.yaml` com o workflow `ios-workflow`, pronto para compilar o
  `.ipa` assim que as credenciais abaixo existirem.

## O que só você pode fazer (contas e decisões)

1. **Conta Apple Developer** (obrigatória para instalar em iPhone de
   verdade ou publicar na App Store): <https://developer.apple.com/programs/>,
   US$ 99/ano. Sem isso, não existe caminho — nem em nuvem — para rodar o
   app assinado num iPhone real.
2. **Conta Codemagic** (gratuita): <https://codemagic.io> → "Sign up" →
   conecte com a conta GitHub `heittorgomes` → autorize o acesso ao
   repositório `VortexGuard`.
3. **App Store Connect API Key** (dentro da conta Apple Developer): gerar em
   App Store Connect → Users and Access → Integrations → App Store Connect
   API → criar uma chave com acesso "App Manager". Isso permite ao Codemagic
   assinar o app automaticamente, sem precisar abrir um Mac.
4. **App Firebase para iOS**: no [Firebase Console](https://console.firebase.google.com/project/vortexguard-pro/settings/general),
   clique em "Adicionar app" → iOS → use o mesmo bundle id
   `com.vortexguard.app` → baixe o `GoogleService-Info.plist` (não precisa
   subir esse arquivo ao repositório; os valores dele viram variáveis
   secretas no Codemagic, no passo 5).
5. **Variáveis de ambiente no Codemagic** (Codemagic → o projeto →
   Environment variables → crie estes dois grupos):
   - Grupo `vortexguard_firebase`: `FIREBASE_API_KEY`,
     `FIREBASE_APP_ID_IOS`, `FIREBASE_MESSAGING_SENDER_ID`,
     `FIREBASE_PROJECT_ID` — tire os valores do `GoogleService-Info.plist`
     do passo 4 (`API_KEY`, `GOOGLE_APP_ID`, `GCM_SENDER_ID`, `PROJECT_ID`).
   - Grupo `vortexguard_ios_signing`: as credenciais da App Store Connect
     API Key do passo 3 (Codemagic tem um formulário próprio para isso em
     Teams → Code signing identities → iOS).

## Depois de tudo configurado

No Codemagic, clique em "Start new build" no workflow `ios-workflow`. O
`.ipa` gerado aparece como artefato do build; o Codemagic também pode enviar
direto ao TestFlight se configurado. Instalar num iPhone exige TestFlight
(ou distribuição ad-hoc com o UDID do aparelho cadastrado na conta Apple
Developer) — iOS não permite instalar um `.ipa` direto como o Android
permite com `.apk`.

## Alternativa sem conta Apple Developer

Sem a conta Apple Developer, não existe forma de instalar um build num
iPhone físico, nem em nuvem. A única alternativa realista é testar a
interface em um simulador iOS — que também só roda dentro de um Mac com
Xcode, então continua fora do alcance deste PC.

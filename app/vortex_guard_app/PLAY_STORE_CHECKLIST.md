# Checklist de publicação do VortexGuard — sistema de detecção de tornados

## Já preparado no projeto

- Identificador Android: `com.vortexguard.app`.
- Nome exibido: `VortexGuard`.
- Finalidade: detectar e analisar experimentalmente sinais atmosféricos
  associados a tornados e tempestades severas.
- Versão atual: `1.0.1` (código `2`).
- Permissões declaradas: internet, localização aproximada/precisa e notificações.
- Testes automatizados e `flutter analyze` sem erros no estado atual.
- Firebase Authentication configurado e funcionando (projeto `vortexguard-pro`):
  login/criação de conta com e-mail e senha.
- Política de privacidade atualizada (conta/Firebase incluídos) e hospedada
  em uma URL HTTPS pública:
  [`docs/privacy-policy.md`](../../docs/privacy-policy.md) — link público:
  <https://github.com/heittorgomes/VortexGuard/blob/main/docs/privacy-policy.md>.
  Contato público: heittorgomes@gmail.com.
- Rascunho da ficha de segurança dos dados em
  [`docs/play-store-data-safety.md`](../../docs/play-store-data-safety.md),
  para copiar no formulário oficial do Console quando a conta existir.
- Pacote de teste (`.apk`, arm64) já compilado e anexado à
  [Release v1.1](https://github.com/heittorgomes/VortexGuard/releases/tag/v1.1)
  para instalação local — não é o formato de envio à Play Store (ver abaixo).
- Duas capturas de tela reais do app Android (emulador, 01/12/2026), já no
  repositório:
  [login](../../docs/images/app-android-login-2026-12-01.png) e
  [criar conta](../../docs/images/app-android-criar-conta-2026-12-01.png).

## Bloqueios que exigem dados/decisão do responsável

- Criar ou acessar uma conta Google Play Console ($25 único) e concluir a
  verificação.
- Criar uma chave de assinatura de produção e guardar o arquivo e a senha fora
  do repositório (a chave de debug não pode ser usada em uma publicação).
- Preencher a ficha de segurança dos dados e a classificação indicativa
  dentro do próprio formulário do Console (rascunho pronto, ver acima).
- Decidir e criar a identidade visual: ícone do app (hoje usa o ícone padrão
  do Flutter), ícone promocional de 512×512 e imagem de destaque de 1024×500.
  As capturas de tela mínimas já existem (ver acima), mas mais telas do app
  em uso ajudam a listagem. Isso depende de uma decisão visual do
  responsável, não só de automação.
- Confirmar se a conta pessoal está sujeita ao teste fechado exigido pela
  Google antes da produção.

## Processo técnico

1. Hospedar a política de privacidade em uma URL HTTPS pública.
2. Configurar a assinatura de release no Android; nunca usar a chave de debug
   em uma publicação.
3. Gerar o pacote:

   ```powershell
   flutter build appbundle --release
   ```

4. Testar o `.aab` em uma faixa interna do Play Console.
5. Corrigir problemas de compatibilidade, permissões e conteúdo.
6. Executar o teste fechado quando solicitado pela conta.
7. Enviar a versão para análise de produção.

O APK é útil para testes locais, mas o envio de um novo aplicativo à Google
Play deve ser feito como Android App Bundle (`.aab`) assinado.

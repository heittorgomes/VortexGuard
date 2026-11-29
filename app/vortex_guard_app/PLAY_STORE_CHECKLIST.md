# Checklist de publicação do VortexGuard — sistema de detecção de tornados

## Já preparado no projeto

- Identificador Android: `com.vortexguard.app`.
- Nome exibido: `VortexGuard`.
- Finalidade: detectar e analisar experimentalmente sinais atmosféricos
  associados a tornados e tempestades severas.
- Versão atual: `1.0.1` (código `2`).
- Permissões declaradas: internet, localização aproximada/precisa e notificações.
- Testes automatizados e `flutter analyze` sem erros no estado atual.
- Política de privacidade inicial em `docs/privacy-policy.md`.

## Bloqueios que exigem dados do responsável

- Criar ou acessar uma conta Google Play Console e concluir a verificação.
- Definir um e-mail de suporte público e um endereço público para a política de
  privacidade.
- Criar uma chave de assinatura de produção e guardar o arquivo e a senha fora
  do repositório.
- Preencher a ficha de segurança dos dados, classificação indicativa e público
  alvo.
- Criar ícone promocional de 512 x 512, imagem de destaque de 1024 x 500 e
  pelo menos duas capturas de tela reais do aplicativo.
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

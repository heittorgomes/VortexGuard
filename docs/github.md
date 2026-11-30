# Publicação no GitHub

O repositório remoto deste projeto é
[`heittorgomes/VortexGuard`](https://github.com/heittorgomes/VortexGuard) e é
privado. O diretório local é uma cópia independente; o push deve ser feito a
partir da raiz `VortexGuard-GitHub`.

O GitHub não abre os arquivos `.pdsprj` e `.sim1` dentro dos simuladores ao
clicar neles na página. Baixe o ZIP pelo botão **Code → Download ZIP** ou use
`git clone`, extraia o projeto e abra os arquivos com Proteus ou SimulIDE no
computador. Preserve a árvore de pastas para que os caminhos relativos dos
firmwares HEX continuem válidos. Como o repositório é privado, o leitor também
precisa ter permissão de acesso.

## Enviar alterações

1. Confira as mudanças e os arquivos que serão enviados:

   ```sh
   git status --short
   git diff --check
   ```

2. Adicione os arquivos revisados, crie um commit e envie:

   ```sh
   git add .
   git diff --cached --check
   git commit -m "Update VortexGuard deliverables"
   git push -u origin main
   ```

Não adicione `google-services.json`, credenciais, builds ou configurações
Firebase privadas. Verifique o `.gitignore` e o resultado de `git status`
antes de cada push.

## Publicar o site com GitHub Pages

Depois que o código estiver enviado:

1. Abra **Settings > Pages** no GitHub.
2. Em **Build and deployment**, selecione **Deploy from a branch**.
3. Escolha `main` e a pasta `/docs`; salve.
4. Aguarde a publicação indicada pelo GitHub e use o endereço mostrado na
   página de configurações.

O site é estático e não requer dependências ou build. Confira as opções de
visibilidade do Pages antes de habilitá-lo, pois a configuração do site pode
ter regras diferentes das do repositório privado.

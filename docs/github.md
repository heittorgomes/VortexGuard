# Publicação no GitHub

O repositório remoto deste projeto é
[`heittorgomes/VortexGuard`](https://github.com/heittorgomes/VortexGuard) e é
público. O diretório local é uma cópia independente; o push deve ser feito a
partir da raiz `VortexGuard-GitHub`.

O GitHub não abre os arquivos `.pdsprj` e `.sim1` dentro dos simuladores ao
clicar neles na página. Baixe o ZIP pelo botão **Code → Download ZIP** ou use
`git clone`, extraia o projeto e abra os arquivos com Proteus ou SimulIDE no
computador. Preserve a árvore de pastas para que os caminhos relativos dos
firmwares HEX continuem válidos.

## Enviar alterações

1. Confira as mudanças e os arquivos que serão enviados:

   ```sh
   git status --short
   git diff --check
   ```

2. Adicione os arquivos revisados, crie um commit e envie por um branch —
   o `main` exige Pull Request, push direto é recusado pelo GitHub:

   ```sh
   git add .
   git diff --cached --check
   git commit -m "Update VortexGuard deliverables"
   git checkout -b minha-mudanca
   git push -u origin minha-mudanca
   ```

   Depois abra o Pull Request pela interface do GitHub (ou `gh pr create`)
   e faça o merge por lá.

Não adicione `google-services.json`, credenciais, builds ou configurações
Firebase privadas. Verifique o `.gitignore` e o resultado de `git status`
antes de cada push.

## Site do projeto no GitHub Pages

O site está publicado em [heittorgomes.github.io/VortexGuard](https://heittorgomes.github.io/VortexGuard/), a partir da branch `main` e da pasta `/docs`. Ele apresenta a arquitetura, o vídeo narrado, uma demonstração web da lógica e links para os projetos e suas evidências.

Para conferir ou restaurar a origem da publicação:

1. Abra **Settings > Pages** no GitHub.
2. Em **Build and deployment**, selecione **Deploy from a branch**.
3. Escolha `main` e a pasta `/docs`; salve.
4. Aguarde a publicação indicada pelo GitHub e use o endereço mostrado na
   página de configurações.

O site é estático e não requer dependências ou build. O vídeo e as imagens são arquivos versionados no repositório. A demonstração web gera valores fictícios no navegador e não envia comandos ao app, ao Proteus ou ao SimulIDE.

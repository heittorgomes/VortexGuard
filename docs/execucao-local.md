# Execução local das demonstrações

O repositório oferece um inicializador PowerShell para abrir os programas instalados no Windows. Ele não executa Proteus, SimulIDE ou SerialLoom dentro do site do GitHub: esses aplicativos e as portas COM existem no computador onde o comando é executado.

## Preparar o Windows

- Windows 10/11 de 64 bits.
- Para o perfil Proteus: Proteus 8 instalado e licenciado, COMPIM configurado para COM5 e o projeto `VortexGuard_RXD_4LED.pdsprj` aberto a partir da pasta extraída do repositório.
- SerialLoom instalado, com a ponte virtual chamada `VortexGuard` em COM5↔COM6. Em **Settings → Automation**, habilite **Allow other programs to control SerialLoom**. O inicializador verifica a ponte e pode iniciá-la, mas não instala drivers, cria portas ou troca os números COM.
- Gateway C compilado em `firmware/pc_gateway/vortexguard-gateway.exe`. Veja [compilação](build.md) se o executável não estiver presente.
- App VortexGuard para Windows. Se o build Flutter não estiver no clone, o inicializador baixa o ZIP oficial da [Release mais recente](https://github.com/heittorgomes/VortexGuard/releases/latest) para `%LOCALAPPDATA%\VortexGuard\release` na primeira execução.
- Para o perfil SimulIDE: SimulIDE instalado. O caminho padrão é detectado; em uma instalação personalizada, passe `-SimulIDEPath`.

## Comandos

Abra o PowerShell na pasta raiz clonada/extraída do repositório. Primeiro, valide as dependências sem abrir aplicativos:

```powershell
.\tools\start-demo.ps1 -Profile Proteus -CheckOnly
```

Abra Proteus, SerialLoom, gateway e app:

```powershell
.\tools\start-demo.ps1 -Profile Proteus
```

Abra SimulIDE e app. Essa simulação permanece manual e independente do app:

```powershell
.\tools\start-demo.ps1 -Profile SimulIDE
```

Abra os dois simuladores e o app. O SerialLoom e o gateway atendem somente a cadeia Proteus:

```powershell
.\tools\start-demo.ps1 -Profile All
```

Se o Windows bloquear a execução do script, rode-o com política liberada somente para esse processo de PowerShell, sem alterar a política permanente do computador:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\start-demo.ps1 -Profile Proteus
```

O script não altera os arquivos dos circuitos. Ele ignora aplicativos que já estejam em execução e não abre uma segunda instância. Se o Proteus ou o SimulIDE estiverem em outro local, informe o caminho do executável, por exemplo `-ProteusPath 'D:\Apps\Proteus\BIN\PDS.EXE'` ou `-SimulIDEPath 'D:\Apps\SimulIDE\simulide.exe'`.

## O que o GitHub executa

O GitHub Actions pode compilar os firmwares e o gateway, analisar/testar o app Flutter e gerar o pacote Windows. Para disparar essa validação no site, abra **Actions → Validate → Run workflow** ou consulte as [execuções](https://github.com/heittorgomes/VortexGuard/actions). O runner hospedado não tem acesso ao PC do usuário, à licença do Proteus, à interface gráfica do SimulIDE, ao SerialLoom instalado nem às portas COM locais. Assim, a Action valida compilação e testes automatizados; ela não abre os simuladores nem demonstra o circuito em tempo real.

## Proteção do repositório

O projeto é público para leitura. Pessoas sem permissão de escrita não conseguem enviar alterações diretamente ao repositório original; um fork é uma cópia separada e não muda este projeto. A conta proprietária e colaboradores autorizados continuam podendo atualizar o original. O histórico de commits permite identificar qual versão do script foi publicada; antes de executar, leia o conteúdo de `tools/start-demo.ps1`.


[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [ValidateSet('Proteus', 'SimulIDE', 'All')]
    [string] $Profile = 'Proteus',

    [switch] $CheckOnly,

    [string] $SerialLoomCliPath,
    [string] $SerialLoomPath,
    [string] $ProteusPath,
    [string] $SimulIDEPath,
    [string] $AppPath
)

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$proteusProject = Join-Path $repoRoot 'VortexGuard_RXD_4LED.pdsprj'
$simulideProject = Join-Path $repoRoot 'VortexGuard_RXD_4LED_FINAL.sim1'
$gatewayExe = Join-Path $repoRoot 'firmware\pc_gateway\vortexguard-gateway.exe'
$appExe = Join-Path $repoRoot 'app\vortex_guard_app\build\windows\x64\runner\Release\vortexguard.exe'

function Find-Program([string] $ProvidedPath, [string[]] $Candidates, [string] $CommandName) {
    if ($ProvidedPath) {
        if (Test-Path -LiteralPath $ProvidedPath -PathType Leaf) { return (Resolve-Path -LiteralPath $ProvidedPath).Path }
        throw "O caminho informado para $CommandName não existe: $ProvidedPath"
    }
    $command = Get-Command $CommandName -ErrorAction SilentlyContinue
    if ($command) { return $command.Source }
    foreach ($candidate in $Candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Leaf)) { return $candidate }
    }
    return $null
}

function Get-SerialBridge([string] $CliPath) {
    $json = & $CliPath list --json
    if ($LASTEXITCODE -ne 0) { throw 'Não foi possível consultar as conexões do SerialLoom.' }
    $connections = @($json | ConvertFrom-Json)
    return $connections | Where-Object {
        $_.spec.name -eq 'VortexGuard' -and
        $_.spec.kind -eq 'bridge' -and
        $_.spec.master.spec.port -eq 'COM5' -and
        @($_.spec.members | Where-Object { $_.spec.port -eq 'COM6' }).Count -gt 0
    } | Select-Object -First 1
}

function Ensure-SerialBridge([string] $CliPath, [switch] $OnlyCheck) {
    $status = & $CliPath status 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0) {
        if ($OnlyCheck) { throw 'SerialLoom não está acessível. Instale-o e habilite Settings > Automation > Allow other programs to control SerialLoom.' }
        $loomExe = Find-Program $SerialLoomPath @('C:\Program Files\SerialLoom\serialloom.exe') 'serialloom.exe'
        if (-not $loomExe) { throw 'SerialLoom não foi encontrado. Instale-o ou informe -SerialLoomPath.' }
        Start-Process -FilePath $loomExe
        Start-Sleep -Seconds 2
    }

    $bridge = Get-SerialBridge $CliPath
    if (-not $bridge) {
        throw 'Não encontrei a ponte SerialLoom VortexGuard COM5↔COM6. Crie/configure a ponte no SerialLoom; o script não cria nem renumera portas.'
    }
    if (-not $bridge.status.running -and -not $OnlyCheck) {
        & $CliPath start VortexGuard
        if ($LASTEXITCODE -ne 0) { throw 'O SerialLoom não conseguiu iniciar a ponte VortexGuard.' }
        $bridge = Get-SerialBridge $CliPath
    }
    if (-not $bridge.status.running) { throw 'A ponte SerialLoom VortexGuard está parada.' }
    $endpoints = @($bridge.status.endpoints)
    if ($endpoints.Count -lt 2 -or @($endpoints | Where-Object { -not $_.connected -or $_.droppedBytes -gt 0 }).Count -gt 0) {
        throw 'A ponte COM5↔COM6 não está conectada sem erros; verifique o SerialLoom antes de iniciar a demonstração.'
    }
    Write-Host 'SerialLoom: VortexGuard COM5↔COM6 ativo (9600, 8N1).'
}

function Start-VisibleApp([string] $ProcessName, [string] $Executable, [string[]] $Arguments = @(), [string] $TitleToken = '') {
    $existing = Get-Process -Name $ProcessName -ErrorAction SilentlyContinue | Where-Object {
        if ($TitleToken) { return $_.MainWindowTitle.Contains($TitleToken) }
        return $_.Path -and $_.Path.Equals($Executable, [StringComparison]::OrdinalIgnoreCase)
    } | Select-Object -First 1
    if ($existing) {
        Write-Host "$ProcessName já está em execução (PID $($existing.Id)); não vou abrir outra instância."
        return
    }
    if ($WhatIfPreference) {
        Write-Host "WhatIf: abriria $Executable $($Arguments -join ' ')"
        return
    }
    if ($Arguments.Count -gt 0) {
        Start-Process -FilePath $Executable -ArgumentList $Arguments
    } else {
        Start-Process -FilePath $Executable
    }
    Write-Host "Iniciado: $Executable"
}

$needsProteus = $Profile -in @('Proteus', 'All')
$needsSimulIDE = $Profile -in @('SimulIDE', 'All')
$needApp = $true

if ($needsProteus -and -not (Test-Path -LiteralPath $proteusProject -PathType Leaf)) { throw "Projeto Proteus ausente: $proteusProject" }
if ($needsSimulIDE -and -not (Test-Path -LiteralPath $simulideProject -PathType Leaf)) { throw "Projeto SimulIDE ausente: $simulideProject" }
if (-not (Test-Path -LiteralPath $gatewayExe -PathType Leaf) -and $needsProteus) { throw "Gateway C não compilado: $gatewayExe. Consulte docs/execucao-local.md." }

$cli = Find-Program $SerialLoomCliPath @('C:\Program Files\SerialLoom\serialloom-cli.exe') 'serialloom-cli.exe'
if ($needsProteus -and -not $cli) { throw 'serialloom-cli.exe não foi encontrado. Instale o SerialLoom ou informe -SerialLoomCliPath.' }

$proteusExe = $null
if ($needsProteus) {
    $proteusExe = Find-Program $ProteusPath @(
        "${env:ProgramFiles(x86)}\Labcenter Electronics\Proteus 8 Professional\BIN\PDS.EXE",
        "$env:ProgramFiles\Labcenter Electronics\Proteus 8 Professional\BIN\PDS.EXE"
    ) 'PDS.EXE'
    if (-not $proteusExe) { throw 'Proteus PDS.EXE não foi encontrado. Instale uma cópia licenciada ou informe -ProteusPath.' }
}

$simulideExe = $null
if ($needsSimulIDE) {
    $simulideExe = Find-Program $SimulIDEPath @(
        "$env:ProgramFiles\SimulIDE\simulide.exe",
        "${env:ProgramFiles(x86)}\SimulIDE\simulide.exe",
        "$env:USERPROFILE\Downloads\SimulIDE_1.1.0-SR2_Win64\simulide.exe"
    ) 'simulide.exe'
    if (-not $simulideExe) { throw 'simulide.exe não foi encontrado. Instale o SimulIDE ou informe -SimulIDEPath.' }
}

$appExe = Find-Program $AppPath @($appExe) 'vortexguard.exe'
if (-not $appExe -and -not $CheckOnly) {
    $downloadRoot = Join-Path $env:LOCALAPPDATA 'VortexGuard\release'
    $zipPath = Join-Path $env:TEMP 'VortexGuard-App-Windows.zip'
    New-Item -ItemType Directory -Path $downloadRoot -Force | Out-Null
    Write-Host 'Baixando o pacote oficial do app Windows (Release mais recente)...'
    Invoke-WebRequest -Uri 'https://github.com/heittorgomes/VortexGuard/releases/latest/download/VortexGuard-App-Windows.zip' -OutFile $zipPath
    Expand-Archive -LiteralPath $zipPath -DestinationPath $downloadRoot -Force
    $downloadedApp = Get-ChildItem -LiteralPath $downloadRoot -Filter vortexguard.exe -File -Recurse | Select-Object -First 1
    if ($downloadedApp) { $appExe = $downloadedApp.FullName }
}

if ($appExe -and -not (Test-Path -LiteralPath $appExe -PathType Leaf)) {
    throw "O app VortexGuard.exe não foi encontrado. Baixe o pacote da Release em https://github.com/heittorgomes/VortexGuard/releases/latest ou compile o app Flutter conforme docs/execucao-local.md."
}

if ($CheckOnly) {
    if ($needsProteus) { Ensure-SerialBridge $cli -OnlyCheck }
    Write-Host "Proteus: $(if ($needsProteus) { $proteusExe } else { 'fora deste perfil' })"
    Write-Host "SimulIDE: $(if ($needsSimulIDE) { $simulideExe } else { 'fora deste perfil' })"
    if ($appExe) { Write-Host "App Flutter: $appExe" }
    else { Write-Host 'App Flutter: o ZIP oficial da Release será baixado ao iniciar a demonstração.' }
    Write-Host 'Verificação concluída. Nenhum programa foi iniciado e nenhum arquivo de circuito foi alterado.'
    exit 0
}

if ($needsProteus) {
    Ensure-SerialBridge $cli
    $serialLoomExe = Find-Program $SerialLoomPath @('C:\Program Files\SerialLoom\serialloom.exe') 'serialloom.exe'
    Start-VisibleApp 'serialloom' $serialLoomExe
    Start-VisibleApp 'vortexguard-gateway' $gatewayExe
}
Start-VisibleApp 'vortexguard' $appExe
if ($needsProteus) { Start-VisibleApp 'PDS' $proteusExe @('"' + $proteusProject + '"') 'VortexGuard_RXD_4LED' }
if ($needsSimulIDE) { Start-VisibleApp 'simulide' $simulideExe @('"' + $simulideProject + '"') 'VortexGuard_RXD_4LED_FINAL.sim1' }

Write-Host 'Inicialização concluída. No perfil All, o SimulIDE permanece uma simulação manual independente; a conexão SerialLoom/MQTT pertence somente ao Proteus.'

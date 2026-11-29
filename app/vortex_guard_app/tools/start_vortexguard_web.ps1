$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$webRoot = Join-Path $projectRoot 'build\web'
$port = 8090
$url = "http://127.0.0.1:$port"

if (-not (Test-Path (Join-Path $webRoot 'index.html'))) {
    throw "A versão web não foi encontrada em $webRoot. Execute flutter build web --release."
}

$listener = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue
if (-not $listener) {
    $python = Get-Command py -ErrorAction SilentlyContinue
    if (-not $python) {
        $python = Get-Command python -ErrorAction SilentlyContinue
    }
    if (-not $python) {
        throw 'Python não foi encontrado para iniciar o servidor web local.'
    }

    Start-Process `
        -FilePath $python.Source `
        -ArgumentList "-m http.server $port --bind 0.0.0.0 --directory `"$webRoot`"" `
        -WindowStyle Hidden
    Start-Sleep -Seconds 2
}

Start-Process $url

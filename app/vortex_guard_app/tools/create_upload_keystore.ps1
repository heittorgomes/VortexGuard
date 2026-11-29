$ErrorActionPreference = "Stop"

$projectRoot = Split-Path -Parent $PSScriptRoot
$androidRoot = Join-Path $projectRoot "android"
$keystorePath = Join-Path $androidRoot "vortexguard-upload.jks"
$propertiesPath = Join-Path $androidRoot "key.properties"

if (Test-Path $keystorePath) {
    throw "O keystore já existe em $keystorePath. Não o substitua sem fazer backup."
}

$keytool = Get-Command keytool.exe -ErrorAction SilentlyContinue
if ($keytool) {
    $keytoolPath = $keytool.Source
} else {
    $candidates = @(
        (Join-Path $env:JAVA_HOME "bin\keytool.exe"),
        "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"
    )
    $keytoolPath = $candidates | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
}
if (-not $keytoolPath) {
    throw "keytool.exe não foi encontrado. Abra o terminal do Android Studio ou configure o Java no PATH."
}

$storePassword = Read-Host "Senha do keystore" -AsSecureString
$keyPassword = Read-Host "Senha da chave" -AsSecureString
$storePlain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($storePassword)
)
$keyPlain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($keyPassword)
)

& $keytoolPath -genkeypair `
    -alias vortexguard `
    -keyalg RSA `
    -keysize 4096 `
    -validity 10000 `
    -keystore $keystorePath `
    -storepass $storePlain `
    -keypass $keyPlain `
    -dname "CN=VortexGuard, OU=Mobile, O=VortexGuard, L=Brasil, C=BR"

@"
storePassword=$storePlain
keyPassword=$keyPlain
keyAlias=vortexguard
storeFile=$($keystorePath.Replace('\', '\\'))
"@ | Set-Content -LiteralPath $propertiesPath -Encoding ASCII

Write-Output "Keystore criado em: $keystorePath"
Write-Output "Configuração criada em: $propertiesPath"
Write-Output "Faça backup seguro dos dois arquivos antes de publicar."

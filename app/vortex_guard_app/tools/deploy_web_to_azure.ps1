param(
    [string]$ResourceGroup = "rg-vortexguard",
    [string]$Location = "brazilsouth",
    [string]$AccountName = "vortexguard$(Get-Random -Minimum 100000 -Maximum 999999)"
)

$ErrorActionPreference = "Stop"
$projectRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
Set-Location $projectRoot

az account show *> $null
if ($LASTEXITCODE -ne 0) {
    throw "Execute 'az login' antes de publicar o site."
}

flutter build web --release

az group create --name $ResourceGroup --location $Location --output none
az storage account create `
    --name $AccountName `
    --resource-group $ResourceGroup `
    --location $Location `
    --sku Standard_LRS `
    --kind StorageV2 `
    --allow-blocked-blob-types false `
    --output none

az storage blob service-properties update `
    --account-name $AccountName `
    --static-website `
    --index-document index.html `
    --404-document index.html `
    --output none

az storage blob upload-batch `
    --account-name $AccountName `
    --source "build/web" `
    --destination '$web' `
    --overwrite `
    --output none

$endpoint = az storage account show `
    --name $AccountName `
    --resource-group $ResourceGroup `
    --query "primaryEndpoints.web" `
    --output tsv

Write-Host "Site publicado em: $endpoint"

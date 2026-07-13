# deploy.ps1 - Script helper para pdf-to-web skill
# Uso: .\deploy.ps1 <project-name> <html-file>

param(
    [Parameter(Mandatory=$true)]
    [string]$ProjectName,
    
    [Parameter(Mandatory=$true)]
    [string]$HtmlFile
)

# Cargar variables del .env
$envFile = Join-Path $PSScriptRoot "..\..\.env"
if (Test-Path $envFile) {
    Get-Content $envFile | ForEach-Object {
        if ($_ -match "^([^#=]+)=(.+)$") {
            [Environment]::SetEnvironmentVariable($matches[1].Trim(), $matches[2].Trim(), "Process")
        }
    }
}

$token = $env:CLOUDFLARE_API_TOKEN
if (-not $token) {
    Write-Error "CLOUDFLARE_API_TOKEN no encontrado en .env"
    exit 1
}

# Obtener Account ID
Write-Host "Obteniendo Account ID..."
$accounts = curl.exe -s -X GET "https://api.cloudflare.com/client/v4/accounts" `
    -H "Authorization: Bearer $token" `
    -H "Content-Type: application/json" | ConvertFrom-Json

$accountId = $accounts.result[0].id
Write-Host "Account ID: $accountId"

# Calcular hash
$hash = (Get-FileHash -Algorithm SHA1 $HtmlFile).Hash.ToLower()
Write-Host "File hash: $hash"

# Desplegar
Write-Host "Desplegando a Cloudflare Pages..."
$result = curl.exe -s -X POST "https://api.cloudflare.com/client/v4/accounts/$accountId/pages/projects/$ProjectName/deployments" `
    -H "Authorization: Bearer $token" `
    -F "manifest={`"/`":`"$hash`"}" `
    -F "=@$HtmlFile;type=text/html;filename=index.html" | ConvertFrom-Json

if ($result.success) {
    Write-Host "Despliegue exitoso!" -ForegroundColor Green
    Write-Host "URL: $($result.result.url)"
} else {
    Write-Error "Error: $($result.errors | ConvertTo-Json)"
}

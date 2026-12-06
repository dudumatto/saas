$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$envFile = Join-Path $repo '.env'
$composeExe = (Get-Command docker-compose.exe -ErrorAction SilentlyContinue).Source
if (-not $composeExe) { $composeExe = Join-Path $env:LOCALAPPDATA 'Programs\DockerDesktop\resources\bin\docker-compose.exe' }
if (-not (Test-Path $composeExe)) { throw 'Docker Compose não encontrado no PATH nem na instalação padrão do Docker Desktop.' }
$dockerConfig = Join-Path $repo '.local\docker-config'
New-Item -ItemType Directory -Force -Path $dockerConfig | Out-Null
if (-not (Test-Path (Join-Path $dockerConfig 'config.json'))) { '{"auths":{}}' | Set-Content -Encoding ascii (Join-Path $dockerConfig 'config.json') }
if (-not (Test-Path $envFile)) {
  $random = [Security.Cryptography.RandomNumberGenerator]::Create()
  function New-LocalSecret($rng) { $bytes = New-Object byte[] 32; $rng.GetBytes($bytes); [Convert]::ToBase64String($bytes).TrimEnd('=').Replace('+','A').Replace('/','B') }
  $migrator = New-LocalSecret $random; $runtime = New-LocalSecret $random; $bootstrap = New-LocalSecret $random; $random.Dispose()
  @("POSTGRES_DB=business_erp", "POSTGRES_BOOTSTRAP_USER=local_bootstrap", "POSTGRES_BOOTSTRAP_PASSWORD=$bootstrap", "APP_MIGRATOR_PASSWORD=$migrator", "APP_RUNTIME_PASSWORD=$runtime") | Set-Content -Encoding ascii $envFile
  Write-Host 'Arquivo .env local criado (ignorado pelo Git). Segredos não foram exibidos.'
}
Push-Location $repo
$env:DOCKER_CONFIG = $dockerConfig
try { & $composeExe --env-file $envFile up -d postgres; if ($LASTEXITCODE -ne 0) { throw 'Docker Compose falhou.' } }
finally { Pop-Location }

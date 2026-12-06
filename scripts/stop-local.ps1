$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$composeExe = (Get-Command docker-compose.exe -ErrorAction SilentlyContinue).Source
if (-not $composeExe) { $composeExe = Join-Path $env:LOCALAPPDATA 'Programs\DockerDesktop\resources\bin\docker-compose.exe' }
if (-not (Test-Path $composeExe)) { throw 'Docker Compose não encontrado.' }
$envFile = Join-Path $repo '.env'
$env:DOCKER_CONFIG = Join-Path $repo '.local\docker-config'
Push-Location $repo
try { & $composeExe --env-file $envFile down; if ($LASTEXITCODE -ne 0) { throw 'Docker Compose down falhou.' } }
finally { Pop-Location }

param([string[]] $MavenArgs = @('spring-boot:run'))
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$envFile = Join-Path $repo '.env'
if (-not (Test-Path $envFile)) { throw 'Execute scripts/start-local.ps1 primeiro para criar o .env local.' }
$config = @{}
foreach ($line in Get-Content $envFile) {
  if ($line -match '^([^=]+)=(.*)$') { $config[$Matches[1]] = $Matches[2] }
}
$env:DB_URL = 'jdbc:postgresql://localhost:54329/business_erp'
$env:DB_USERNAME = 'erp_runtime'
$env:DB_PASSWORD = $config['APP_RUNTIME_PASSWORD']
$env:FLYWAY_ENABLED = 'true'
$env:FLYWAY_URL = $env:DB_URL
$env:FLYWAY_USER = 'erp_migrator'
$env:FLYWAY_PASSWORD = $config['APP_MIGRATOR_PASSWORD']
Push-Location (Join-Path $repo 'backend')
try { & .\mvnw.cmd @MavenArgs; if ($LASTEXITCODE -ne 0) { throw "Maven terminou com código $LASTEXITCODE" } }
finally { Pop-Location }

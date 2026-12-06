$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$envFile = Join-Path $repo '.env'
$config = @{}
foreach ($line in Get-Content $envFile) { if ($line -match '^([^=]+)=(.*)$') { $config[$Matches[1]] = $Matches[2] } }
$compose = (Get-Command docker-compose.exe -ErrorAction SilentlyContinue).Source
if (-not $compose) { $compose = Join-Path $env:LOCALAPPDATA 'Programs\DockerDesktop\resources\bin\docker-compose.exe' }
if (-not (Test-Path $compose)) { throw 'Docker Compose não encontrado.' }
$env:DOCKER_CONFIG = Join-Path $repo '.local\docker-config'
$psqlBaseArgs = @('--env-file', $envFile, 'exec', '-T', 'postgres', 'psql', '-U', $config['POSTGRES_BOOTSTRAP_USER'], '-d', $config['POSTGRES_DB'], '-v', 'ON_ERROR_STOP=1', '-A', '-t', '-c')
$rolesSql = "SELECT rolname || ':' || rolsuper || ':' || rolcreatedb || ':' || rolcreaterole || ':' || rolreplication || ':' || rolbypassrls FROM pg_roles WHERE rolname IN ('erp_owner','erp_migrator','erp_runtime') ORDER BY rolname; SELECT c.relname || ':' || r.rolname || ':' || c.relforcerowsecurity FROM pg_class c JOIN pg_roles r ON r.oid=c.relowner WHERE c.relnamespace='app'::regnamespace AND c.relkind='r' ORDER BY c.relname;"
$roles = (& $compose @psqlBaseArgs $rolesSql) -join "`n"
if ($LASTEXITCODE -ne 0) { throw 'Consulta de roles/ownership falhou.' }
if ($roles -notmatch 'erp_runtime:false:false:false:false:false') { throw 'A role runtime possui atributo administrativo ou BYPASSRLS.' }
if ($roles -notmatch 'erp_migrator:false:false:false:false:false') { throw 'A role migrator possui atributo administrativo ou BYPASSRLS.' }
if ($roles -notmatch 'branches:erp_owner:true' -or $roles -notmatch 'companies:erp_owner:true' -or $roles -notmatch 'organizations:erp_owner:true') { throw 'Ownership ou FORCE ROW LEVEL SECURITY não corresponde ao ADR.' }
$tenantSql = @'
BEGIN;
INSERT INTO app.organizations (id,name) VALUES
('00000000-0000-4000-8000-000000000001','Tenant fictício A'),
('00000000-0000-4000-8000-000000000002','Tenant fictício B');
COMMIT;
SET ROLE erp_runtime;
BEGIN;
SELECT count(*)=0 FROM app.organizations;
SELECT set_config('app.organization_id','00000000-0000-4000-8000-000000000001',true);
SELECT count(*)=1 FROM app.organizations;
SELECT set_config('app.organization_id','00000000-0000-4000-8000-000000000002',true);
SELECT count(*)=1 FROM app.organizations;
COMMIT;
BEGIN;
SELECT count(*)=0 FROM app.organizations;
ROLLBACK;
BEGIN;
SELECT set_config('app.organization_id','00000000-0000-4000-8000-000000000001',true);
ROLLBACK;
BEGIN;
SELECT count(*)=0 FROM app.organizations;
ROLLBACK;
RESET ROLE;
BEGIN;
DELETE FROM app.organizations WHERE id IN ('00000000-0000-4000-8000-000000000001','00000000-0000-4000-8000-000000000002');
COMMIT;
'@
$tenantArgs = @('--env-file', $envFile, 'exec', '-T', 'postgres', 'psql', '-U', $config['POSTGRES_BOOTSTRAP_USER'], '-d', $config['POSTGRES_DB'], '-v', 'ON_ERROR_STOP=1', '-A', '-t', '-c', $tenantSql)
$cleanupArgs = @('--env-file', $envFile, 'exec', '-T', 'postgres', 'psql', '-U', $config['POSTGRES_BOOTSTRAP_USER'], '-d', $config['POSTGRES_DB'], '-v', 'ON_ERROR_STOP=1', '-c', "DELETE FROM app.organizations WHERE id IN ('00000000-0000-4000-8000-000000000001','00000000-0000-4000-8000-000000000002')")
try {
  $tenant = (& $compose @tenantArgs) -join "`n"
  if ($LASTEXITCODE -ne 0) { throw 'Verificação RLS transacional falhou.' }
  $checks = @($tenant -split "`r?`n" | Where-Object { $_ -eq 't' })
  if ($checks.Count -ne 5) { throw "Esperadas cinco asserções RLS verdadeiras; recebidas $($checks.Count)." }
}
finally {
  & $compose @cleanupArgs | Out-Null
  if ($LASTEXITCODE -ne 0) { throw 'Não foi possível remover os tenants fictícios da verificação local.' }
}
$fkSql = @'
BEGIN;
INSERT INTO app.organizations (id,name) VALUES
('00000000-0000-4000-8000-000000000001','Tenant fictício A'),
('00000000-0000-4000-8000-000000000002','Tenant fictício B');
INSERT INTO app.companies (id,organization_id,legal_name) VALUES ('00000000-0000-4000-8000-000000000010','00000000-0000-4000-8000-000000000001','Empresa fictícia');
DO $$ BEGIN
  BEGIN
    INSERT INTO app.branches (id,organization_id,company_id,name) VALUES ('00000000-0000-4000-8000-000000000011','00000000-0000-4000-8000-000000000002','00000000-0000-4000-8000-000000000010','Filial cruzada');
    RAISE EXCEPTION 'FK deveria impedir a filial cross-tenant';
  EXCEPTION WHEN foreign_key_violation THEN RAISE NOTICE 'composite_fk_blocked';
  END;
END $$;
ROLLBACK;
'@
$fkArgs = @('--env-file', $envFile, 'exec', '-T', 'postgres', 'psql', '-U', $config['POSTGRES_BOOTSTRAP_USER'], '-d', $config['POSTGRES_DB'], '-v', 'ON_ERROR_STOP=1', '-c', $fkSql)
$fkOutput = (& $compose @fkArgs 2>&1) -join "`n"
if ($LASTEXITCODE -ne 0 -or $fkOutput -notmatch 'composite_fk_blocked') { throw "FK composta não confirmou bloqueio cross-tenant. Saída: $fkOutput" }
Write-Host 'PostgreSQL: roles sem privilégios administrativos; tabelas com owner/FORCE RLS; contexto ausente, tenant alternado, conexão reciclada e FK composta verificados.'

$ErrorActionPreference = 'Stop'
$base = 'http://127.0.0.1:8080'
$status = Invoke-RestMethod "$base/api/v1/system/status"
if ($status.status -ne 'available' -or $status.stage -ne 'foundation') { throw 'Endpoint de status retornou conteúdo inesperado.' }
$health = Invoke-RestMethod "$base/actuator/health"
if ($health.status -ne 'UP') { throw 'Actuator health não está UP.' }
$docs = Invoke-WebRequest "$base/v3/api-docs" -UseBasicParsing
if ($docs.StatusCode -ne 200) { throw 'OpenAPI indisponível.' }
foreach ($path in @('/api/v1/admin/users','/api/v1/unimplemented')) {
  try { Invoke-WebRequest "$base$path" -UseBasicParsing | Out-Null; throw "Endpoint $path deveria ser negado." }
  catch { if ($_.Exception.Response.StatusCode.value__ -ne 403) { throw "Endpoint $path não foi negado com 403." } }
}
Write-Host 'HTTP: status/health/OpenAPI disponíveis; rotas administrativas e não implementadas negadas.'

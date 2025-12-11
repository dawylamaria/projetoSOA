$prometheusUrl = "http://localhost:9090"

Write-Host "Verificando métricas disponíveis..."
Write-Host ""

# 1. Métricas de serviços
$response = Invoke-RestMethod -Uri "$prometheusUrl/api/v1/label/job/values" -Method GET
Write-Host "Jobs monitorados:"
foreach ($job in $response.data) {
    Write-Host "  $job"
}

# 2. Métricas personalizadas
$metrics = @(
    "requests_total",
    "user_registrations_total",
    "post_creations_total",
    "request_latency_seconds_count"
)

Write-Host ""
Write-Host "Métricas personalizadas:"
foreach ($metric in $metrics) {
    $resp = Invoke-RestMethod -Uri "$prometheusUrl/api/v1/query?query=$metric" -Method GET
    if ($resp.data.result.Count -gt 0) {
        Write-Host "  $metric - OK"
    } else {
        Write-Host "  $metric - Não encontrado"
    }
}

# 3. Health checks
Write-Host ""
Write-Host "Status dos serviços:"
$resp = Invoke-RestMethod -Uri "$prometheusUrl/api/v1/query?query=up" -Method GET
foreach ($result in $resp.data.result) {
    $job = $result.metric.job
    $instance = $result.metric.instance
    $value = $result.value[1]
    $status = if ($value -eq "1") { "✓ UP" } else { "✗ DOWN" }
    Write-Host "  $status $job ($instance)"
}

Write-Host ""
Write-Host "Verificação de métricas concluída!"

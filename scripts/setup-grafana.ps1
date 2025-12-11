# =========================================
# Configuração automática do Grafana
# =========================================

Write-Host "====================================="
Write-Host "   CONFIGURACAO AUTOMATICA DO GRAFANA"
Write-Host "====================================="

# 1. Aguardando Grafana ficar disponível
Write-Host "`n1. Aguardando Grafana ficar disponível..."
do {
    try {
        $statusCode = (Invoke-WebRequest -Uri http://localhost:3000/api/health -UseBasicParsing -TimeoutSec 5).StatusCode
    } catch {
        $statusCode = 0
    }

    if ($statusCode -ne 200) {
        Write-Host "Grafana ainda nao esta pronto, aguardando 5 segundos..."
        Start-Sleep -Seconds 5
    }
} while ($statusCode -ne 200)

Write-Host "Grafana esta respondendo! StatusCode: $statusCode"

# 2. Configurando datasource Prometheus
Write-Host "`n2. Configurando datasource do Prometheus..."

$headers = @{
    'Content-Type' = 'application/json'
    'Accept'       = 'application/json'
}

$auth = 'admin:admin'
$base64 = [System.Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($auth))
$headers.Authorization = "Basic $base64"

$datasource = @{
    name      = 'Prometheus'
    type      = 'prometheus'
    access    = 'proxy'
    url       = 'http://prometheus:9090'
    isDefault = $true
    jsonData  = @{
        timeInterval  = '15s'
        queryTimeout  = '60s'
    }
} | ConvertTo-Json

try {
    $response = Invoke-RestMethod -Uri 'http://localhost:3000/api/datasources' -Method Post -Headers $headers -Body $datasource
    Write-Host "Datasource Prometheus configurado com sucesso! ID: $($response.datasource.id)" -ForegroundColor Green
} catch {
    if ($_.Exception.Response.StatusCode.Value__ -eq 409) {
        Write-Host "Datasource ja existe, continuando..." -ForegroundColor Yellow
    } else {
        Write-Host "Erro ao configurar datasource: $($_.Exception.Message)" -ForegroundColor Red
    }
}

# 3. Importando dashboard padrão
Write-Host "`n3. Importando dashboard padrão..."

$dashboardJson = @'
{
  "dashboard": {
    "id": null,
    "title": "SOA Architecture Monitoring",
    "tags": ["soa","monitoring"],
    "timezone": "browser",
    "panels": [
      {
        "id": 1,
        "title": "HTTP Requests Total",
        "type": "stat",
        "targets": [ { "expr": "sum(requests_total)", "legendFormat": "Total Requests", "refId": "A" } ],
        "gridPos": { "h": 8, "w": 12, "x": 0, "y": 0 },
        "fieldConfig": { "defaults": { "color": {"mode":"palette-classic"}, "unit":"short" } }
      },
      {
        "id": 2,
        "title": "Request Latency",
        "type": "timeseries",
        "targets": [ { "expr": "rate(request_latency_seconds_sum[5m])/rate(request_latency_seconds_count[5m])", "legendFormat":"Avg Latency", "refId":"A" } ],
        "gridPos": { "h":8,"w":12,"x":12,"y":0 },
        "fieldConfig": { "defaults": { "unit":"s","color":{"mode":"palette-classic"}} }
      },
      {
        "id":3,
        "title":"User Registrations",
        "type":"stat",
        "targets":[{"expr":"user_registrations_total","legendFormat":"Registrations","refId":"A"}],
        "gridPos":{"h":8,"w":8,"x":0,"y":8},
        "fieldConfig":{"defaults":{"color":{"mode":"palette-classic"}}}
      },
      {
        "id":4,
        "title":"Post Creations",
        "type":"stat",
        "targets":[{"expr":"post_creations_total","legendFormat":"Posts Created","refId":"A"}],
        "gridPos":{"h":8,"w":8,"x":8,"y":8},
        "fieldConfig":{"defaults":{"color":{"mode":"palette-classic"}}}
      },
      {
        "id":5,
        "title":"Service Health",
        "type":"stat",
        "targets":[{"expr":"up{job=~\"api-gateway|usuarios-service|posts-service\"}","legendFormat":"{{job}}","refId":"A"}],
        "gridPos":{"h":8,"w":8,"x":16,"y":8},
        "fieldConfig":{"defaults":{"color":{"mode":"thresholds"},"thresholds":{"steps":[{"color":"red","value":null},{"color":"green","value":1}]},"unit":"short"}}
      }
    ],
    "time":{"from":"now-1h","to":"now"},
    "refresh":"10s",
    "schemaVersion":35,
    "version":1
  },
  "folderId":0,
  "overwrite":true
}
'@

$dashboard = $dashboardJson | ConvertFrom-Json

try {
    $response = Invoke-RestMethod -Uri 'http://localhost:3000/api/dashboards/db' -Method Post -Headers $headers -Body ($dashboard | ConvertTo-Json -Depth 10)
    Write-Host "Dashboard SOA Architecture importado com sucesso!" -ForegroundColor Green
    Write-Host "URL: http://localhost:3000" -ForegroundColor Cyan
} catch {
    Write-Host "Erro ao importar dashboard: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host "`n4. Configuração do Grafana concluída!"
Write-Host "Acesse: http://localhost:3000"
Write-Host "Usuário: admin"
Write-Host "Senha: admin"

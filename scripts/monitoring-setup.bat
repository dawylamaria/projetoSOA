@echo off
echo =====================================
echo    CONFIGURACAO DE MONITORAMENTO
echo =====================================

echo.
echo 1. Verificando serviços de monitoramento...
docker ps --filter "name=prometheus" --format "table {{.Names}}\t{{.Status}}"
docker ps --filter "name=grafana" --format "table {{.Names}}\t{{.Status}}"

echo.
echo 2. Configurando Grafana...
powershell -ExecutionPolicy Bypass -File scripts\setup-grafana.ps1

pause

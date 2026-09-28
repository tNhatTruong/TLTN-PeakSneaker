# =============================================================================
# PeakSneaker - Fullstack Development Runner (PowerShell)
# Usage:
#   .\dev.ps1                 -> Run both Backend (Spring Boot) & Frontend (Vite) concurrently
#   .\dev.ps1 -BackendOnly    -> Run only Backend (Spring Boot :8080)
#   .\dev.ps1 -FrontendOnly   -> Run only Frontend (Vite :5173)
#   .\dev.ps1 -DbOnly         -> Run only Docker PostgreSQL (:5433)
# =============================================================================
param (
    [switch]$BackendOnly,
    [switch]$FrontendOnly,
    [switch]$DbOnly
)

$ErrorActionPreference = "Stop"
$rootDir = $PSScriptRoot

Write-Host "`n==========================================================" -ForegroundColor Cyan
Write-Host "          PEAKSNEAKER - LOCAL DEV RUNNER                  " -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Cyan

# 0. Nap bien moi truong tu file .env neu co
$envFile = Join-Path $rootDir ".env"
if (Test-Path $envFile) {
    Write-Host "[ENV] Nap bien moi truong tu .env..." -ForegroundColor DarkGray
    Get-Content $envFile | ForEach-Object {
        $line = $_.Trim()
        if ($line -and -not $line.StartsWith("#") -and $line.Contains("=")) {
            $pair = $line -split "=", 2
            $key = $pair[0].Trim()
            $val = $pair[1].Trim()
            [System.Environment]::SetEnvironmentVariable($key, $val, "Process")
        }
    }
}

$dbPort = if ($env:DB_PORT) { $env:DB_PORT } else { "5433" }

# 1. Kiem tra va khoi dong PostgreSQL Container qua Docker Compose
Write-Host "`n[1/3] Kiem tra PostgreSQL Container..." -ForegroundColor Blue
$pgRunning = docker ps --filter "name=peaksneaker_postgres" --filter "status=running" --format "{{.Names}}" 2>$null

if (-not $pgRunning) {
    Write-Host " -> Khoi dong Docker Database (infra/docker-compose.yml)..." -ForegroundColor Yellow
    docker compose --env-file "$rootDir\.env" -f "$rootDir\infra\docker-compose.yml" up -d
    Start-Sleep -Seconds 2
    Write-Host " -> PostgreSQL Database da san sang tai port $dbPort." -ForegroundColor Green
} else {
    Write-Host " -> PostgreSQL Container (peaksneaker_postgres) dang chay tren port $dbPort." -ForegroundColor Green
}

if ($DbOnly) {
    Write-Host "`n[DONE] Database da san sang! Dung theo yeu cau -DbOnly.`n" -ForegroundColor Green
    exit 0
}

# 2. Dinh nghia lenh khoi chay
$backendCmd = "cd backend && .\gradlew.bat bootRun"
$frontendCmd = "pnpm --dir frontend dev"

if ($BackendOnly) {
    Write-Host "`n[2/3] Khoi dong Backend Spring Boot (port 8080)..." -ForegroundColor Blue
    cmd.exe /c $backendCmd
    exit 0
}

if ($FrontendOnly) {
    Write-Host "`n[2/3] Khoi dong Frontend React Vite (port 5173)..." -ForegroundColor Blue
    cmd.exe /c $frontendCmd
    exit 0
}

# 3. Khoi dong dong thoi ca Backend va Frontend qua pnpm dlx concurrently
Write-Host "`n[2/3] Khoi dong dong thoi ca Backend (Spring Boot :8080) va Frontend (Vite :5173)..." -ForegroundColor Cyan
Write-Host "      Nhan [Ctrl + C] de tat ca 2 dich vu an toan.`n" -ForegroundColor DarkGray

pnpm dlx concurrently -k -n "BACKEND,FRONTEND" -c "blue.bold,cyan.bold" "$backendCmd" "$frontendCmd"

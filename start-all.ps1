param(
    [switch]$DevTools = $false
)

$gatewayDir = $PSScriptRoot
$root = Split-Path $gatewayDir -Parent

# Ensure the shared network exists
$networkExists = docker network ls --filter name=webshop --format "{{.Name}}" | Select-String -Quiet "^webshop$"
if (-not $networkExists) {
    Write-Host "Creating shared network 'webshop'..."
    docker network create webshop
}

$serviceDirs = @(
    "$root\rabbitmq",
    "$root\identity-service",
    "$root\products-service",
    "$root\cart-service",
    "$root\inventory-service",
    "$root\orders-service",
    "$root\payment-service",
    "$gatewayDir",
    "$root\frontend",
    "$root\notification-service"
)

foreach ($dir in $serviceDirs) {
    $name = Split-Path $dir -Leaf
    Write-Host "Starting $name..."
    Push-Location $dir
    docker compose up -d --build
    $exitCode = $LASTEXITCODE
    Pop-Location
    if ($exitCode -ne 0) {
        Write-Error "Failed to start $name"
        exit $exitCode
    }
}

if ($DevTools) {
    Write-Host "Starting dev tools (pgAdmin + Redis Commander)..."
    docker compose -f "$gatewayDir\docker-compose.devtools.yml" up -d
}

Write-Host "All services started."


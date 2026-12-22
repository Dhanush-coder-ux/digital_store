<#
.SYNOPSIS
    Run any Flutter command for ShopiQ/digital_store inside Docker (no local Flutter SDK required).

.EXAMPLE
    .\flutter-docker.ps1 run
    .\flutter-docker.ps1 pub get
    .\flutter-docker.ps1 analyze
    .\flutter-docker.ps1 test
    .\flutter-docker.ps1 build web
    .\flutter-docker.ps1 build apk --release
#>
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$FlutterArgs = @("run")
)

$ProjectDir = Split-Path -Parent $MyInvocation.MyCommand.Path

if ($FlutterArgs.Count -eq 1 -and $FlutterArgs[0] -eq "run") {
    Write-Host "Starting ShopiQ Digital Store in Docker at http://localhost:8085 ..." -ForegroundColor Cyan
    docker compose -f (Join-Path $ProjectDir "docker-compose.yml") up --build
    exit $LASTEXITCODE
}

$joined = $FlutterArgs -join " "
Write-Host "Running in Docker: flutter $joined" -ForegroundColor Cyan
docker run --rm -it `
    -e "JAVA_TOOL_OPTIONS=-Djava.net.preferIPv4Stack=true" `
    -v "${ProjectDir}:/app" `
    -v "shopiq_pub_cache:/root/.pub-cache" `
    -v "shopiq_gradle_cache:/root/.gradle" `
    -w /app `
    ghcr.io/cirruslabs/flutter:stable `
    flutter @FlutterArgs

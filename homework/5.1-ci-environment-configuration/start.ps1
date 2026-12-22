$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot

if (-not (Test-Path -LiteralPath 'sonarqube/.env')) {
    throw 'Create sonarqube/.env from sonarqube/.env.example and set SONAR_DB_PASSWORD before starting.'
}

# This applies to the Linux kernel used by Docker Desktop. It must be reapplied
# after a complete WSL shutdown when Docker Desktop overrides the kernel setting.
wsl -d docker-desktop -u root -- sysctl -w vm.max_map_count=524288
if ($LASTEXITCODE -ne 0) { throw 'Could not configure vm.max_map_count.' }

docker network inspect ci-net *> $null
if ($LASTEXITCODE -ne 0) {
    docker network create ci-net | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Could not create ci-net.' }
}

foreach ($service in @('jenkins', 'sonarqube', 'nexus')) {
    docker compose -f "$service/docker-compose.yml" up -d
    if ($LASTEXITCODE -ne 0) { throw "Could not start $service." }
}

# A daemon restart can start SonarQube before the kernel parameter is applied.
docker compose -f sonarqube/docker-compose.yml restart sonarqube
if ($LASTEXITCODE -ne 0) { throw 'Could not restart SonarQube.' }
docker ps --filter name=ci- --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'

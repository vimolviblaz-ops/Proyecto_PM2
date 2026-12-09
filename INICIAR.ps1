param([switch]$Development)
$ErrorActionPreference = 'Stop'
$abastoProject = $PSScriptRoot
$abastoNode = (Get-Command node -ErrorAction Stop).Source
$abastoFlutterCommand = Get-Command flutter -ErrorAction SilentlyContinue
$abastoFlutter = if ($abastoFlutterCommand) { $abastoFlutterCommand.Source } else {
    Join-Path $env:USERPROFILE 'development/flutter/bin/flutter.bat'
}
if (-not (Test-Path -LiteralPath $abastoFlutter)) {
    throw 'Flutter no está disponible. Añade flutter/bin al PATH y vuelve a ejecutar este script.'
}
$abastoRuntime = Join-Path $abastoProject '.runtime'
New-Item -ItemType Directory -Path $abastoRuntime -Force | Out-Null
$abastoStorage = if ($env:ABASTO_STORAGE) { $env:ABASTO_STORAGE } else { 'sqlite' }
if ($abastoStorage -notin @('sqlite', 'firestore')) { throw 'ABASTO_STORAGE debe ser sqlite o firestore.' }
function Test-AbastoService {
    try {
        $abastoHealth = Invoke-RestMethod -Uri 'http://127.0.0.1:8089/health' -TimeoutSec 2
        if ($abastoHealth.data.status -ne 'ok') { return $false }
        if ($abastoHealth.data.storage) { return $abastoHealth.data.storage }
        return 'sqlite'
    } catch { return $false }
}
$abastoRunningStorage = Test-AbastoService
if ($abastoRunningStorage -and $abastoRunningStorage -ne $abastoStorage) {
    throw "La API en 8089 usa $abastoRunningStorage. Detén esa instancia antes de iniciar con $abastoStorage."
}
if (-not $abastoRunningStorage) {
    $abastoServerFile = Join-Path $abastoProject 'backend/server.mjs'
    $abastoService = Start-Process -FilePath $abastoNode -ArgumentList @('"' + $abastoServerFile + '"') `
        -WorkingDirectory $abastoProject -WindowStyle Hidden -PassThru `
        -RedirectStandardOutput (Join-Path $abastoRuntime 'api.stdout.log') `
        -RedirectStandardError (Join-Path $abastoRuntime 'api.stderr.log')
    $abastoService.Id | Set-Content -LiteralPath (Join-Path $abastoRuntime 'api.pid')
    for ($abastoAttempt = 0; $abastoAttempt -lt 30; $abastoAttempt++) {
        if ((Test-AbastoService) -eq $abastoStorage) { break }
        if ($abastoService.HasExited) { throw 'La API no pudo arrancar. Revisa .runtime/api.stderr.log.' }
        Start-Sleep -Milliseconds 300
    }
    if ((Test-AbastoService) -ne $abastoStorage) { throw 'La API no respondió. Revisa .runtime/api.stderr.log.' }
}
Push-Location $abastoProject
try {
    if ($Development) {
        & $abastoFlutter run -d edge --web-port 8088 --dart-define=API_URL=http://localhost:8089
    } else {
        if (-not (Test-Path -LiteralPath (Join-Path $abastoProject 'build/web/offline-assets.json'))) {
            & (Join-Path $abastoProject 'COMPILAR_WEB.ps1')
        }
        $abastoWebReady = $false
        try {
            $abastoWebPage = Invoke-WebRequest -UseBasicParsing -Uri 'http://127.0.0.1:8088/' -TimeoutSec 2
            $abastoWebReady = $abastoWebPage.StatusCode -eq 200 -and $abastoWebPage.Content.Contains('AbastoZona')
        } catch { }
        if (-not $abastoWebReady) {
            $abastoPreviewFile = Join-Path $abastoProject 'backend/preview.mjs'
            $abastoPreview = Start-Process -FilePath $abastoNode -ArgumentList @('"' + $abastoPreviewFile + '"') `
                -WorkingDirectory $abastoProject -WindowStyle Hidden -PassThru `
                -RedirectStandardOutput (Join-Path $abastoRuntime 'web.stdout.log') `
                -RedirectStandardError (Join-Path $abastoRuntime 'web.stderr.log')
            $abastoPreview.Id | Set-Content -LiteralPath (Join-Path $abastoRuntime 'web.pid')
        }
        Start-Process 'http://localhost:8088'
        Write-Output 'AbastoZona: http://localhost:8088 · API Comunidad: http://localhost:8089'
    }
} finally { Pop-Location }

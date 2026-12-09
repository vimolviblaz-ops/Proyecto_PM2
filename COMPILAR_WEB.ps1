$ErrorActionPreference = 'Stop'
$abastoFlutterCommand = Get-Command flutter -ErrorAction SilentlyContinue
$abastoFlutter = if ($abastoFlutterCommand) { $abastoFlutterCommand.Source } else {
    Join-Path $env:USERPROFILE 'development/flutter/bin/flutter.bat'
}
Push-Location $PSScriptRoot
try {
    & $abastoFlutter build web --release --no-web-resources-cdn
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo compilar la web.' }
    $abastoWebRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot 'build/web'))
    $abastoFiles = @(Get-ChildItem -LiteralPath $abastoWebRoot -Recurse -File | Where-Object {
        $_.Name -notin @('offline-assets.json', 'offline-worker.js', 'flutter_service_worker.js', '_headers', '_redirects') -and $_.FullName -notmatch '[\\/]bodega3d[\\/]' -and
        $_.Extension -notin @('.map', '.symbols')
    } | ForEach-Object { $_.FullName.Substring($abastoWebRoot.Length + 1).Replace('\','/') })
    $abastoFiles | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $abastoWebRoot 'offline-assets.json') -Encoding utf8
    $abastoCacheVersion = [DateTime]::UtcNow.ToString('yyyyMMddHHmmssfff')
    $abastoWorker = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'web/offline-worker.js') -Raw -Encoding utf8
    $abastoWorker.Replace('__BUILD_VERSION__', $abastoCacheVersion) |
        Set-Content -LiteralPath (Join-Path $abastoWebRoot 'offline-worker.js') -Encoding utf8
    Write-Output "Web lista: $($abastoFiles.Count) recursos locales preparados para uso offline."
} finally { Pop-Location }

[CmdletBinding()]
param(
    [ValidateSet('dev', 'prod')]
    [string]$Environment = 'prod',

    [string]$ApiBaseUrl = 'https://opassage-backend.onrender.com/api',

    [switch]$ConnectOnly
)

$ErrorActionPreference = 'Stop'

$adbCommand = Get-Command adb.exe -ErrorAction SilentlyContinue
$adbPath = if ($null -ne $adbCommand) {
    $adbCommand.Source
} else {
    Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
}

if (-not (Test-Path -LiteralPath $adbPath)) {
    throw "ADB est introuvable. Verifie l'installation des Android Platform Tools."
}

& $adbPath start-server | Out-Host

$deviceLines = @(& $adbPath devices -l)
$directLine = $deviceLines |
    Where-Object { $_ -match '^((?:\d{1,3}\.){3}\d{1,3}:\d+)\s+device(?:\s|$)' } |
    Select-Object -First 1

if ($null -ne $directLine) {
    $null = $directLine -match '^((?:\d{1,3}\.){3}\d{1,3}:\d+)'
    $deviceId = $Matches[1]
} else {
    $serviceLines = @(& $adbPath mdns services)
    $serviceLine = $serviceLines |
        Where-Object {
            $_ -match '_adb-tls-connect\._tcp\.?\s+((?:\d{1,3}\.){3}\d{1,3}:\d+)\s*$'
        } |
        Select-Object -Last 1

    if ($null -eq $serviceLine) {
        throw @'
Aucun telephone Android n'est annonce sur le reseau.
Active « Options pour les developpeurs > Debogage sans fil », garde le telephone deverrouille, puis relance ce script.
'@
    }

    $null = $serviceLine -match '_adb-tls-connect\._tcp\.?\s+((?:\d{1,3}\.){3}\d{1,3}:\d+)\s*$'
    $deviceId = $Matches[1]

    $mdnsSerials = $deviceLines |
        Where-Object { $_ -match '^(adb-.*_adb-tls-connect\._tcp\.?)\s+' } |
        ForEach-Object {
            $null = $_ -match '^(adb-.*_adb-tls-connect\._tcp\.?)\s+'
            $Matches[1]
        }

    foreach ($serial in $mdnsSerials) {
        & $adbPath disconnect $serial | Out-Host
    }

    & $adbPath connect $deviceId | Out-Host
    Start-Sleep -Seconds 1
}

$state = (& $adbPath -s $deviceId get-state 2>&1 | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $state -ne 'device') {
    throw "Le telephone n'est pas joignable via $deviceId. Reactive le debogage sans fil puis relance ce script."
}

Write-Host "Telephone Android connecte via $deviceId" -ForegroundColor Green
Write-Host "API O'Passage : $ApiBaseUrl" -ForegroundColor Cyan

if ($ConnectOnly) {
    exit 0
}

& flutter run `
    -d $deviceId `
    "--dart-define=ENV=$Environment" `
    "--dart-define=API_BASE_URL=$ApiBaseUrl"

exit $LASTEXITCODE

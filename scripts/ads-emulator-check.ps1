# Merge Meadow - prima li Google nase AdMob jedinice? (build 21, 10d; analiza-reklame-2026-12-21)
#
# Release APK (prave jedinice iz monetization_config.gd) na emulatoru -> logcat -> zahtjevi mads/gma
# za Rewarded i Interstitial -> HTTP kod i velicina odgovora. Emulator je za Google testni uredjaj, pa
# ispravna jedinica vrati TESTNU reklamu (200 + tijelo); jedinica s "Partnersko licitiranje" vrati 403.
# Ne ceka "onAdLoaded": stari WebView na emulatoru ni Googleovu testnu reklamu ne ucita do kraja.
#
#   ADS OK     obje jedinice: 200 s reklamom u odgovoru         -> smije na Play
#   ADS 403    Google odbija jedinicu (partnersko licitiranje)  -> NE uploadati, nove jedinice u AdMobu
#   ADS EMPTY  zahtjev otisao, a 200 bez tijela / drugi kod / bez odgovora
#   ADS NONE   nijedan zahtjev u vremenu (plugin, pristanak, mreza emulatora)
#
# Rucni korak prije uploada (P13 / play-uploads); emulator na ovom laptopu traje ~10-15 min.
# Redoslijed: prvo APK (Gradle), TEK ONDA emulator - nikad istovremeno (6 GB RAM).
#
# Primjeri:
#   .\scripts\ads-emulator-check.ps1                 # APK ako je zastario, emulator, provjera, gasi emulator
#   .\scripts\ads-emulator-check.ps1 -Rebuild        # uvijek novi release APK
#   .\scripts\ads-emulator-check.ps1 -KeepEmulator   # emulator ostaje upaljen
#   .\scripts\ads-emulator-check.ps1 -ParseLog game\export\android\ads-check-x.log   # samo procitaj log

param(
    [int]$Minutes = 6,
    [switch]$Rebuild,
    [string]$Avd = "Pixel_4_API33",
    [switch]$KeepEmulator,
    [string]$ParseLog = ""
)

$ErrorActionPreference = "Stop"
$repo = Split-Path $PSScriptRoot -Parent
$game = Join-Path $repo "game"
$apk = Join-Path $game "export\android\merge_meadow_release.apk"
$cfgPath = Join-Path $game "scripts\monetization\monetization_config.gd"
$adb = Join-Path $env:LOCALAPPDATA "Android\Sdk\platform-tools\adb.exe"
$package = "com.mergemeadow.game"
$launcher = "com.godot.game.GodotAppLauncher"
# Googleove testne jedinice (debug build) - ako se pojave, APK nije release.
$googleTestSlots = @("5224354917", "1033173712")

function Get-Units {
    $text = Get-Content $cfgPath -Raw -Encoding UTF8
    $r = [regex]::Match($text, 'ADMOB_REWARDED_ANDROID_PROD\s*:=\s*"ca-app-pub-\d+/(\d+)"')
    $i = [regex]::Match($text, 'ADMOB_INTERSTITIAL_ANDROID_PROD\s*:=\s*"ca-app-pub-\d+/(\d+)"')
    if (-not $r.Success -or -not $i.Success) { throw "Ne nalazim PROD jedinice u $cfgPath" }
    return [ordered]@{ Rewarded = $r.Groups[1].Value; Interstitial = $i.Groups[1].Value }
}

# Logcat (-v threadtime) -> po jedinici: zahtjevi, kodovi, velicine odgovora.
# GMA Debug CONTENT nosi JSON dogadjaje (onNetworkRequest / onNetworkResponse / onNetworkResponseBody);
# dugi JSON se zna prelomiti u vise CONTENT linija - spajaju se po niti (TID) pa dijele na dogadjaje.
function Read-AdTraffic([string[]]$lines) {
    $byTid = @{}
    foreach ($line in $lines) {
        $m = [regex]::Match($line, '^\S+\s+\S+\s+\d+\s+(\d+)\s+\w\s+GoogleMobileAdsNetwork\s*:.*?GMA Debug CONTENT (.*)$')
        if (-not $m.Success) { continue }
        $tid = $m.Groups[1].Value
        if (-not $byTid.ContainsKey($tid)) { $byTid[$tid] = New-Object System.Text.StringBuilder }
        [void]$byTid[$tid].Append($m.Groups[2].Value)
    }
    $req = @{}; $code = @{}; $body = @{}; $err = @{}
    foreach ($tid in $byTid.Keys) {
        $text = $byTid[$tid].ToString() -replace '\\"', '"'
        foreach ($ev in ($text -split '\{"timestamp":')) {
            $id = [regex]::Match($ev, 'network_request_([0-9a-fA-F-]+)')
            if (-not $id.Success) { continue }
            $key = $id.Groups[1].Value
            if ($ev -match '"event":"onNetworkRequest"' -and $ev -match 'mads/gma') {
                $slot = [regex]::Match($ev, 'slotname=(?:[^&"]*?%2F)?(\d{6,})')
                if ($slot.Success) { $req[$key] = $slot.Groups[1].Value }
            } elseif ($ev -match '"event":"onNetworkResponse"') {
                $c = [regex]::Match($ev, '"firstline":\{"code":(\d+)')
                if ($c.Success) { $code[$key] = [int]$c.Groups[1].Value }
            } elseif ($ev -match '"event":"onNetworkResponseBody"') {
                $b = [regex]::Match($ev, '"bodylength":(\d+)')
                if ($b.Success) { $body[$key] = [int]$b.Groups[1].Value }
            } elseif ($ev -match '"event":"onNetworkRequestError"') {
                $err[$key] = $true
            }
        }
    }
    $out = @{}
    foreach ($key in $req.Keys) {
        $slot = $req[$key]
        if (-not $out.ContainsKey($slot)) { $out[$slot] = @() }
        $out[$slot] += [pscustomobject]@{
            Id = $key
            Code = $(if ($code.ContainsKey($key)) { $code[$key] } else { -1 })
            Body = $(if ($body.ContainsKey($key)) { $body[$key] } else { -1 })
            Error = $err.ContainsKey($key)
        }
    }
    return $out
}

# Jedna jedinica: OK (200 + tijelo), 403, EMPTY (zahtjev bez dobrog odgovora), NONE (nema zahtjeva).
function Get-UnitVerdict($requests) {
    if ($null -eq $requests -or $requests.Count -eq 0) { return "NONE" }
    foreach ($r in $requests) { if ($r.Code -eq 200 -and $r.Body -gt 0) { return "OK" } }
    foreach ($r in $requests) { if ($r.Code -eq 403) { return "403" } }
    return "EMPTY"
}

function Write-Report($units, $traffic, [string[]]$lines) {
    $verdicts = @()
    foreach ($name in $units.Keys) {
        $slot = $units[$name]
        $reqs = $traffic[$slot]
        $v = Get-UnitVerdict $reqs
        $verdicts += $v
        $detail = "nema zahtjeva"
        if ($null -ne $reqs -and $reqs.Count -gt 0) {
            $detail = ($reqs | ForEach-Object {
                $c = if ($_.Code -ge 0) { "HTTP $($_.Code)" } elseif ($_.Error) { "greska mreze" } else { "bez odgovora" }
                $b = if ($_.Body -ge 0) { ", $($_.Body) B" } else { "" }
                "$c$b"
            }) -join " | "
        }
        Write-Host ("  {0,-13} {1}  {2,-6} {3}" -f $name, $slot, $v, $detail)
    }
    foreach ($s in $googleTestSlots) {
        if ($traffic.ContainsKey($s)) { Write-Warning "APK trazi Googleove TESTNE jedinice ($s) - to je debug build, ne release." }
    }
    $godot = $lines | Where-Object { $_ -match 'AdMob (rewarded|interstitial) load failed|AdManager:|UMP update failed|consent form failed' } | Select-Object -Last 4
    if ($godot) { Write-Host "  igra javlja:"; $godot | ForEach-Object { Write-Host "    $($_.Substring([Math]::Max(0, $_.IndexOf(':', 20) + 1)).Trim())" } }
    if ($verdicts -contains "403") { return "ADS 403" }
    if (($verdicts | Where-Object { $_ -ne "OK" }).Count -eq 0) { return "ADS OK" }
    if (($verdicts | Where-Object { $_ -ne "NONE" }).Count -eq 0) { return "ADS NONE" }
    return "ADS EMPTY"
}

$units = Get-Units
Write-Host "[ads] Jedinice iz monetization_config.gd: Rewarded $($units.Rewarded), Interstitial $($units.Interstitial)"

if ($ParseLog -ne "") {
    $lines = Get-Content $ParseLog -Encoding UTF8
    $status = Write-Report $units (Read-AdTraffic $lines) $lines
    Write-Host $status
    if ($status -eq "ADS OK") { exit 0 } else { exit 1 }
}

if (-not (Test-Path $adb)) { throw "adb nije pronadjen: $adb" }

# PowerShell 5.1 + ErrorActionPreference Stop: svaki red koji adb napise na stderr ("daemon not running;
# starting now") bio bi kraj skripte. Zato adb ide kroz ovo: stderr se baca, vraca se samo stdout.
function Invoke-Adb {
    $old = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        & $adb @args 2>&1 | Where-Object { $_ -isnot [System.Management.Automation.ErrorRecord] } | ForEach-Object { "$_" }
    } finally {
        $ErrorActionPreference = $old
    }
}

function Test-EmulatorUp {
    $dev = Invoke-Adb devices | Out-String
    return $dev -match "emulator-\d+\s+device"
}

Invoke-Adb start-server | Out-Null

# 1) APK - Gradle samo dok emulator NE radi.
$sources = @($cfgPath, (Join-Path $game "project.godot"), (Join-Path $game "scripts\monetization\admob_backend.gd"),
    (Join-Path $game "scripts\monetization\ad_manager.gd"))
$stale = -not (Test-Path $apk)
if (-not $stale) {
    $apkTime = (Get-Item $apk).LastWriteTime
    foreach ($s in $sources) { if ((Get-Item $s).LastWriteTime -gt $apkTime) { $stale = $true } }
}
if ($Rebuild -or $stale) {
    if (Test-EmulatorUp) {
        throw "Emulator radi, a APK treba praviti (Gradle). Nikad istovremeno: ugasi emulator (adb emu kill) pa pokreni ponovo."
    }
    Write-Host "[ads] Pravim release APK (Gradle)..."
    & (Join-Path $PSScriptRoot "android-export.ps1") -Preset Apk
    if (-not (Test-Path $apk)) { throw "Release APK nije napravljen: $apk" }
} else {
    Write-Host "[ads] Release APK je svjez: $apk"
}

# 2) Emulator - tek poslije Gradlea.
$startedEmu = $false
if (-not (Test-EmulatorUp)) {
    Write-Host "[ads] Palim emulator $Avd..."
    & (Join-Path $PSScriptRoot "start-android-emulator.ps1") -Avd $Avd
    $startedEmu = $true
}
Write-Host "[ads] Cekam da se emulator digne (do 8 min)..."
$deadline = (Get-Date).AddMinutes(8)
$boot = ""
do {
    Start-Sleep -Seconds 5
    $boot = (Invoke-Adb shell getprop sys.boot_completed | Out-String).Trim()
} while ($boot -ne "1" -and (Get-Date) -lt $deadline)
if ($boot -ne "1") { throw "Emulator se nije digao za 8 min." }
Start-Sleep -Seconds 20

# 3) Instalacija i pokretanje; logcat od nule.
Write-Host "[ads] Instaliram APK..."
$inst = Invoke-Adb install -r $apk | Out-String
Write-Host $inst.Trim()
if ($inst -notmatch "Success") { throw "adb install nije uspio" }
Invoke-Adb shell am force-stop $package | Out-Null
Invoke-Adb logcat -c | Out-Null
Invoke-Adb shell am start -n "$package/$launcher" | Out-Null
Write-Host "[ads] Igra pokrenuta. Cekam zahtjeve za reklamama (do $Minutes min; igra ih trazi odmah pri pokretanju)..."

# 4) Citaj logcat dok obje jedinice nemaju konacan odgovor ili istekne vrijeme.
$stamp = Get-Date -Format "yyyyMMdd_HHmmss"
$logPath = Join-Path $game "export\android\ads-check-$stamp.log"
New-Item -ItemType Directory -Force (Split-Path $logPath -Parent) | Out-Null
$end = (Get-Date).AddMinutes($Minutes)
$lines = @()
do {
    Start-Sleep -Seconds 15
    $lines = Invoke-Adb logcat -d -v threadtime
    $traffic = Read-AdTraffic $lines
    $done = $true
    foreach ($slot in $units.Values) {
        $v = Get-UnitVerdict $traffic[$slot]
        if ($v -ne "OK" -and $v -ne "403") { $done = $false }
    }
    $seen = ($units.Values | Where-Object { $traffic.ContainsKey($_) }).Count
    Write-Host ("[ads] {0:HH:mm:ss} jedinica sa zahtjevom: {1}/2" -f (Get-Date), $seen)
} while (-not $done -and (Get-Date) -lt $end)
$lines | Set-Content -Path $logPath -Encoding UTF8
Write-Host "[ads] Logcat: $logPath"

Write-Host "[ads] Rezultat:"
$status = Write-Report $units (Read-AdTraffic $lines) $lines

# 5) Emulator gasi ako ga je skripta upalila (RAM za Gradle / Godot).
if ($startedEmu -and -not $KeepEmulator) {
    Write-Host "[ads] Gasim emulator."
    Invoke-Adb emu kill | Out-Null
}

Write-Host ""
Write-Host $status
if ($status -eq "ADS OK") { exit 0 } else { exit 1 }

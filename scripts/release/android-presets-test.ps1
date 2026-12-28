# Proba za scripts\release\android-presets.ps1 (review N-03): kapija gleda version/code samo
# tri Android preseta po imenu, mjerni "Android Phone Perf" je ne blokira, a kapija i dalje
# pada na različit code, preimenovan ili obrisan preset. Bez Godota, ništa ne piše na disk.
#
#   .\scripts\release\android-presets-test.ps1    # na kraju "ANDROID PRESETS TEST OK", exit 0

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\android-presets.ps1"

$cfgPath = Join-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) "game\export_presets.cfg"
$real = Get-Content $cfgPath -Raw
$failures = 0

function Check([string]$label, [bool]$ok, [string]$detail = "") {
    if ($ok) { Write-Host "  OK   $label $detail" } else { Write-Host "  FAIL $label $detail" -ForegroundColor Red; $script:failures++ }
}

# Stara kapija (do 2026-12-28): svaki version/code u fajlu, svi moraju biti isti.
function Get-OldGateCodes([string]$text) {
    return @([regex]::Matches($text, '(?m)^version/code=(\d+)') | ForEach-Object { [int]$_.Groups[1].Value } | Sort-Object -Unique)
}

function Get-NewGateCodes([string]$text) {
    return @(Get-GateAndroidPresetVersions $text | ForEach-Object { $_.Code } | Sort-Object -Unique)
}

function Get-PresetIndex([string]$text, [string]$presetName) {
    $m = [regex]::Match($text, "(?m)^\[preset\.(\d+)\]\s*\r?\nname=""$([regex]::Escape($presetName))""")
    if (-not $m.Success) { return -1 }
    return [int]$m.Groups[1].Value
}

function Set-PresetCode([string]$text, [int]$index, [int]$code) {
    $r = [regex]::new("(?ms)(^\[preset\.$index\.options\]\s*$.*?^version/code=)\d+")
    if (-not $r.IsMatch($text)) { throw "preset.$index nema version/code u kopiji" }
    return $r.Replace($text, "`${1}$code", 1)
}

function Expect-Throw([string]$label, [string]$text, [string]$want) {
    try {
        [void](Get-GateAndroidPresetVersions $text)
        Check $label $false "(nije bacilo grešku)"
    } catch {
        $msg = $_.Exception.Message
        Check $label ($msg -like "*$want*") "-> $msg"
    }
}

Write-Host "=== android-presets (N-03) na kopiji $cfgPath ==="
$gate = Get-GateAndroidPresetVersions $real
$perfIdx = Get-PresetIndex $real "Android Phone Perf"
Check "pravi fajl: tri preseta kapije" ($gate.Count -eq 3) "($(($gate | ForEach-Object { "$($_.Name)=preset.$($_.Index) code $($_.Code)" }) -join '; '))"
Check "pravi fajl: jedan code" ((Get-NewGateCodes $real).Count -eq 1)
Check "pravi fajl: perf preset postoji (preset.$perfIdx) i nije u kapiji" ($perfIdx -ge 0 -and -not ($gate | Where-Object { $_.Index -eq $perfIdx }))
$aab = $gate | Where-Object { $_.Name -eq "Android Release AAB" }
Check "pravi fajl: AAB ima version/name" (-not [string]::IsNullOrEmpty($aab.VersionName)) "($($aab.VersionName))"

# Scenarij iz reviewa: vlasnik podigne code u tri preseta, perf ostane na starom.
$bumped = $real
foreach ($p in $gate) { $bumped = Set-PresetCode $bumped $p.Index 925 }
$oldCodes = Get-OldGateCodes $bumped
$newCodes = Get-NewGateCodes $bumped
Check "podignut code u 3 preseta, perf star: stara kapija pada (dokaz N-03)" ($oldCodes.Count -eq 2) "(stara vidi: $($oldCodes -join ', '))"
Check "podignut code u 3 preseta, perf star: nova kapija pušta code 925" ($newCodes.Count -eq 1 -and $newCodes[0] -eq 925) "(nova vidi: $($newCodes -join ', '))"

# Kapija ostaje zaključana: različit code među tri preseta i dalje pada.
$mixed = Set-PresetCode $real $aab.Index 925
$mixedCodes = Get-NewGateCodes $mixed
Check "samo AAB podignut: nova kapija vidi dva code-a (pada)" ($mixedCodes.Count -eq 2) "($($mixedCodes -join ', '))"
$perfOnly = Set-PresetCode $real $perfIdx 925
Check "samo perf podignut: nova kapija vidi jedan code" ((Get-NewGateCodes $perfOnly).Count -eq 1)

# Preimenovan, dupli ili bez version/code: greška, ne tiho preskakanje.
Expect-Throw "preimenovan 'Android Release APK'" ($real -replace '(?m)^name="Android Release APK"', 'name="Android APK stari"') "nema preset 'Android Release APK'"
Expect-Throw "perf preset nazvan kao AAB (dupli)" ($real -replace '(?m)^name="Android Phone Perf"', 'name="Android Release AAB"') "2 puta"
$noCode = [regex]::new("(?ms)(^\[preset\.$($aab.Index)\.options\]\s*$.*?)^version/code=\d+\r?\n").Replace($real, '${1}', 1)
Expect-Throw "AAB bez version/code" $noCode "nema version/code"

# Bez perf preseta kapija radi kao prije.
$noPerf = [regex]::new("(?ms)^\[preset\.$perfIdx\]\s*$.*?(?=^\[preset\.(?!$perfIdx\.)|\z)").Replace($real, '', 1)
$noPerf = [regex]::new("(?ms)^\[preset\.$perfIdx\.options\]\s*$.*?(?=^\[preset\.|\z)").Replace($noPerf, '', 1)
Check "bez perf preseta: perf obrisan iz kopije" ((Get-PresetIndex $noPerf "Android Phone Perf") -lt 0)
Check "bez perf preseta: tri preseta, jedan code" (((Get-GateAndroidPresetVersions $noPerf).Count -eq 3) -and ((Get-NewGateCodes $noPerf).Count -eq 1))

if ($failures -gt 0) { Write-Host "ANDROID PRESETS TEST FAIL: $failures"; exit 1 }
Write-Host "ANDROID PRESETS TEST OK"
exit 0

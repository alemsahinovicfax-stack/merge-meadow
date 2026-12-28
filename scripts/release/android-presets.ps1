# Android preseti koje gleda kapija (release-check.ps1, korak "Version code").
# Kapija čita version/code i version/name SAMO iz ova tri preseta, po imenu. Ostali Android
# preseti (npr. "Android Phone Perf": mjerni debug APK, paket com.mergemeadow.game.perf, nikad
# na Play) imaju svoj code i ne smiju blokirati izdavanje (review N-03, 2026-12-28).
# Preimenovan ili obrisan preset iz liste ne ispada tiho iz provjere: funkcija baca grešku.
#
#   . "$PSScriptRoot\release\android-presets.ps1"
#   $gate = Get-GateAndroidPresetVersions (Get-Content game\export_presets.cfg -Raw)
#
# Proba: scripts\release\android-presets-test.ps1 (bez Godota).

function Get-GateAndroidPresetNames {
    return @("Android Debug", "Android Release AAB", "Android Release APK")
}

# Vraća po jedan objekat { Name; Index; Code; VersionName } za svaki preset iz
# Get-GateAndroidPresetNames, istim redom. Baca grešku kad preset ne postoji, postoji dvaput
# ili nema version/code.
function Get-GateAndroidPresetVersions([string]$CfgText) {
    $names = @{}
    $codes = @{}
    $versionNames = @{}
    $kind = ""
    $idx = ""
    foreach ($line in ($CfgText -split "`r?`n")) {
        if ($line -match '^\[preset\.(\d+)\]\s*$') { $kind = "base"; $idx = $Matches[1]; continue }
        if ($line -match '^\[preset\.(\d+)\.options\]\s*$') { $kind = "options"; $idx = $Matches[1]; continue }
        if ($line -match '^\[') { $kind = ""; $idx = ""; continue }
        if ($kind -eq "base" -and $line -match '^name="(.*)"\s*$') {
            $names[$idx] = $Matches[1]
        } elseif ($kind -eq "options" -and $line -match '^version/code=(\d+)\s*$') {
            $codes[$idx] = [int]$Matches[1]
        } elseif ($kind -eq "options" -and $line -match '^version/name="(.*)"\s*$') {
            $versionNames[$idx] = $Matches[1]
        }
    }
    $out = @()
    foreach ($want in (Get-GateAndroidPresetNames)) {
        $found = @($names.Keys | Where-Object { $names[$_] -ceq $want })
        if ($found.Count -eq 0) { throw "export_presets.cfg nema preset '$want' - kapija ga traži po imenu (scripts\release\android-presets.ps1)." }
        if ($found.Count -gt 1) { throw "export_presets.cfg ima preset '$want' $($found.Count) puta." }
        $i = $found[0]
        if (-not $codes.ContainsKey($i)) { throw "Preset '$want' (preset.$i) nema version/code." }
        $out += [pscustomobject]@{ Name = $want; Index = [int]$i; Code = $codes[$i]; VersionName = [string]$versionNames[$i] }
    }
    return ,$out
}

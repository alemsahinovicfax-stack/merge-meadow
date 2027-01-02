# Android preseti koje gleda kapija (release-check.ps1, korak "Version code").
# Kapija čita version/code i version/name SAMO iz ova tri preseta, po imenu. Ostali Android
# preseti (npr. "Android Phone Perf": mjerni debug APK, paket com.mergemeadow.game.perf, nikad
# na Play) imaju svoj code i ne smiju blokirati izdavanje (review N-03, 2026-12-28).
# Preimenovan ili obrisan preset iz liste ne ispada tiho iz provjere: funkcija baca grešku.
#
#   . "$PSScriptRoot\release\android-presets.ps1"
#   $gate = Get-GateAndroidPresetVersions (Get-Content game\export_presets.cfg -Raw)
#
# Feature tagovi paketa (phone_perf, review N-08): Get-PackageCustomFeatures niže.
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

# Feature tagovi paketa (custom_features preseta): Godot ih upiše u assets/project.binary kao
# `_custom_features` (String "a,b"), a OS.has_feature() ih čita na telefonu. Mjerni APK mora
# imati `phone_perf` (inače Analytics šalje na ključ igre, review N-08); paket za Play ga ne smije
# imati (igra bi ugasila analitiku). Vraća listu tagova, prazno kad ih nema.
function Get-ProjectBinaryCustomFeatures([byte[]]$Bytes) {
    $name = [Text.Encoding]::ASCII.GetBytes("_custom_features")
    $text = [Text.Encoding]::GetEncoding(28591).GetString($Bytes)   # 1 bajt = 1 znak, indeksi isti
    $ix = $text.IndexOf("_custom_features", [StringComparison]::Ordinal)
    if ($ix -lt 0) { return ,@() }
    # Poslije imena: dužina vrijednosti (int32), tip Varianta (4 = String), dužina teksta, tekst.
    $at = $ix + $name.Length
    if ($at + 12 -gt $Bytes.Length) { throw "project.binary: _custom_features bez vrijednosti" }
    $type = [BitConverter]::ToInt32($Bytes, $at + 4)
    $len = [BitConverter]::ToInt32($Bytes, $at + 8)
    if ($type -ne 4 -or $len -lt 0 -or $at + 12 + $len -gt $Bytes.Length) { throw "project.binary: _custom_features nije String (tip $type)" }
    $value = [Text.Encoding]::UTF8.GetString($Bytes, $at + 12, $len)
    return ,@($value -split "," | ForEach-Object { $_.Trim() } | Where-Object { $_ })
}

# Feature tagovi koji mijenjaju analitiku (review N-08, N-33):
#   phone_perf - mjerni APK, analitika ugašena;
#   test_apk   - release APK za emulator i probu na telefonu: šalje, ali kao isDebug (Aptabase ga drži
#                u Debug prikazu, ne broji ga kao igrača).
# Paket za Play (AAB) ne smije imati nijedan: pravi igrači bi bili bez analitike ili u Debug prikazu.
function Get-AnalyticsTestFeatures { return @("phone_perf", "test_apk") }

# custom_features preseta po imenu (prazno kad ih nema). Baca grešku kad preseta nema.
function Get-PresetCustomFeatures([string]$CfgText, [string]$PresetName) {
    $kind = ""
    $idx = ""
    $names = @{}
    $feats = @{}
    foreach ($line in ($CfgText -split "`r?`n")) {
        if ($line -match '^\[preset\.(\d+)\]\s*$') { $kind = "base"; $idx = $Matches[1]; continue }
        if ($line -match '^\[') { $kind = ""; continue }
        if ($kind -eq "base" -and $line -match '^name="(.*)"\s*$') { $names[$idx] = $Matches[1] }
        elseif ($kind -eq "base" -and $line -match '^custom_features="(.*)"\s*$') { $feats[$idx] = $Matches[1] }
    }
    $found = @($names.Keys | Where-Object { $names[$_] -ceq $PresetName })
    if ($found.Count -ne 1) { throw "export_presets.cfg: preset '$PresetName' nađen $($found.Count) puta." }
    return ,@("$($feats[$found[0]])" -split "," | ForEach-Object { $_.Trim() } | Where-Object { $_ })
}

# Provjera preseta prije exporta (review N-33): AAB bez test tagova, release APK s test_apk.
# Vraća listu problema (prazno = u redu).
function Get-AnalyticsFeatureProblems([string]$CfgText) {
    $out = @()
    $aab = Get-PresetCustomFeatures $CfgText "Android Release AAB"
    $bad = @($aab | Where-Object { (Get-AnalyticsTestFeatures) -contains $_ })
    if ($bad.Count -gt 0) { $out += "preset 'Android Release AAB' ima custom_features $($bad -join ', ') - pravi igrači ne bi slali analitiku ili bi bili u Debug prikazu" }
    $apk = Get-PresetCustomFeatures $CfgText "Android Release APK"
    if ($apk -notcontains "test_apk") { $out += "preset 'Android Release APK' nema custom_features test_apk - release APK s emulatora / probe bi se brojao kao igrač (N-33)" }
    return ,$out
}

# Isto iz otvorenog APK / AAB zipa (assets/project.binary ili base/assets/project.binary).
function Get-PackageCustomFeatures([IO.Compression.ZipArchive]$Zip) {
    $entry = $Zip.Entries | Where-Object { $_.FullName -like "*assets/project.binary" } | Select-Object -First 1
    if (-not $entry) { throw "Paket nema assets/project.binary" }
    $ms = New-Object IO.MemoryStream
    $st = $entry.Open(); $st.CopyTo($ms); $st.Dispose()
    return ,(Get-ProjectBinaryCustomFeatures $ms.ToArray())
}

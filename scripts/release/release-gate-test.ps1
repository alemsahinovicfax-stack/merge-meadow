# Testovi same kapije (release-check.ps1, android-export.ps1, scripts\release\*.ps1) - bez Godota,
# bez telefona, bez pravog keystorea. Lazni paketi idu u TEMP i brisu se na kraju.
#
#   .\scripts\release\release-gate-test.ps1                 # sve
#   .\scripts\release\release-gate-test.ps1 -Only plugins   # samo jedan dio
#   .\scripts\release\release-gate-test.ps1 -Only env -From <folder>   # testiraj druge kopije
#       release-check.ps1 / android-export.ps1 (npr. staru verziju, da se vidi da test hvata bag)
#
# Pokreni poslije svake izmjene kapije. Kraj: "GATE TEST OK" (exit 0) ili "GATE TEST PAO" (exit 1).
# "env" dio prekida skripte kao Ctrl+C (PowerShell.Stop u istom procesu, kao kad ih pokreces iz
# terminala) i gleda sta je ostalo u env. Pravi APPDATA i env ovog procesa se vrate na kraju.

param(
    [ValidateSet("all", "plugins", "env")]
    [string]$Only = "all",
    [string]$From = (Split-Path $PSScriptRoot -Parent)
)

$scriptsDir = Split-Path $PSScriptRoot -Parent

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\android-plugins.ps1"
Add-Type -AssemblyName System.IO.Compression.FileSystem
Add-Type -AssemblyName System.IO.Compression

$script:checks = 0
$script:fails = 0
function Check([bool]$ok, [string]$what) {
    $script:checks++
    if ($ok) { Write-Host "  OK   $what" } else { Write-Host "  FAIL $what" -ForegroundColor Red; $script:fails++ }
}
function Section([string]$title) { Write-Host ""; Write-Host "=== $title ===" -ForegroundColor Cyan }

# Zip sa zadanim fajlovima (ime -> tekst); dex je samo tekst s imenima klasa, kapija trazi podnizove.
function New-FakePackage([string]$path, [hashtable]$files) {
    $fs = [IO.File]::Open($path, [IO.FileMode]::Create)
    $zip = New-Object IO.Compression.ZipArchive($fs, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($name in $files.Keys) {
            $w = New-Object IO.StreamWriter($zip.CreateEntry($name).Open(), [Text.Encoding]::GetEncoding(28591))
            $w.Write("dex`n035`0" + $files[$name]); $w.Dispose()
        }
    } finally { $zip.Dispose(); $fs.Dispose() }
}

function Write-File([string]$path, [string]$text) {
    New-Item -ItemType Directory -Force (Split-Path $path -Parent) | Out-Null
    [IO.File]::WriteAllText($path, $text, (New-Object Text.UTF8Encoding($true)))
}

# Pokrene skriptu u novom runspaceu ovog procesa (env je zajednicki, kao u terminalu). Kad se pojavi
# $marker, zaustavi je kao Ctrl+C; bez markera ceka kraj. $params: ime -> vrijednost ($true = switch).
# Vraca Stopped (prekinuta) i Error (tekst greske kojom je skripta pala, ili "").
function Invoke-Interrupted([string]$script, [hashtable]$params, [string]$marker, [int]$timeoutSec = 90) {
    $ps = [powershell]::Create()
    try {
        [void]$ps.AddCommand($script)
        foreach ($k in $params.Keys) {
            if ($params[$k] -is [bool]) { [void]$ps.AddParameter($k) } else { [void]$ps.AddParameter($k, $params[$k]) }
        }
        $h = $ps.BeginInvoke()
        $deadline = (Get-Date).AddSeconds($timeoutSec)
        $stopped = $false
        while (-not $h.IsCompleted -and (Get-Date) -lt $deadline) {
            if ($marker -and (Test-Path $marker)) { $ps.Stop(); $stopped = $true; break }
            Start-Sleep -Milliseconds 100
        }
        if (-not $stopped -and -not $h.IsCompleted) { $ps.Stop(); throw "$script nije zavrsio za $timeoutSec s" }
        $err = ""
        if (-not $stopped) { try { [void]$ps.EndInvoke($h) } catch { $err = $_.Exception.InnerException.Message; if (-not $err) { $err = $_.Exception.Message } } }
        if (-not $err -and $ps.Streams.Error.Count -gt 0) { $err = ($ps.Streams.Error | ForEach-Object { $_.ToString() }) -join " | " }
        return [pscustomobject]@{ Stopped = $stopped; Error = $err }
    } finally { $ps.Dispose() }
}

$envNames = @("MM_RELEASE_GATE", "GODOT_ANDROID_KEYSTORE_RELEASE_PATH", "GODOT_ANDROID_KEYSTORE_RELEASE_USER",
    "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD", "GRADLE_OPTS", "GODOT_PATH", "APPDATA", "MM_SELFTEST_HANG", "MM_SELFTEST_MARKER")
$envSaved = @{}
foreach ($k in $envNames) { $envSaved[$k] = [Environment]::GetEnvironmentVariable($k, "Process") }
function Reset-TestEnv {
    foreach ($k in $envNames) { [Environment]::SetEnvironmentVariable($k, $envSaved[$k], "Process") }
    foreach ($k in @("MM_RELEASE_GATE", "GODOT_ANDROID_KEYSTORE_RELEASE_PATH", "GODOT_ANDROID_KEYSTORE_RELEASE_USER", "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD")) {
        [Environment]::SetEnvironmentVariable($k, $null, "Process")
    }
}
function Get-TestEnv([string]$k) { return [Environment]::GetEnvironmentVariable($k, "Process") }


$tmp = Join-Path ([IO.Path]::GetTempPath()) ("mm_release_gate_test_" + [guid]::NewGuid().ToString("N").Substring(0, 8))
New-Item -ItemType Directory $tmp | Out-Null
try {
    if ($Only -in @("all", "plugins")) {
        Section "Android pluginovi u AAB-u (N-02)"
        $allDex = @($ReleaseAndroidPlugins | ForEach-Object { $_.Dex } | ForEach-Object { $_ })
        $allManifest = '<manifest><uses-permission android:name="android.permission.POST_NOTIFICATIONS" /><application>' +
            (($ReleaseAndroidPlugins | ForEach-Object { "<meta-data android:name=`"org.godotengine.plugin.v2.$($_.Name)`" />" }) -join "") + '</application></manifest>'
        $b23Dex = @($allDex | Where-Object { $_ -notmatch 'meadownotify|androidx/work' })
        $b23Manifest = $allManifest.Replace('<meta-data android:name="org.godotengine.plugin.v2.MeadowNotify" />', '').Replace('android.permission.POST_NOTIFICATIONS', 'android.permission.INTERNET')

        $full = Join-Path $tmp "full.aab"
        New-FakePackage $full @{ "base/dex/classes.dex" = ($allDex -join "`0") }
        Check (@(Get-AndroidPluginGaps $allManifest $full).Count -eq 0) "AAB sa sva tri plugina prolazi"

        $noNotify = Join-Path $tmp "b23.aab"
        New-FakePackage $noNotify @{ "base/dex/classes.dex" = ($b23Dex -join "`0") }
        $gaps = @(Get-AndroidPluginGaps $b23Manifest $noNotify)
        Check ($gaps.Count -eq 1 -and $gaps[0] -match '^MeadowNotify ' -and $gaps[0] -match 'MeadowNotifyPlugin' -and $gaps[0] -match 'POST_NOTIFICATIONS') "AAB bez MeadowNotify (kao build 23) pada, poruka imenuje plugin, klasu i dozvolu"

        $noPerm = $allManifest.Replace('android.permission.POST_NOTIFICATIONS', 'android.permission.INTERNET')
        $gaps = @(Get-AndroidPluginGaps $noPerm $full)
        Check ($gaps.Count -eq 1 -and $gaps[0] -match 'manifest: android.permission.POST_NOTIFICATIONS' -and $gaps[0] -notmatch 'dex:') "manifest bez POST_NOTIFICATIONS pada (podsjetnici bez dozvole ne stizu na Android 13+)"

        $noWorker = Join-Path $tmp "noworker.aab"
        New-FakePackage $noWorker @{ "base/dex/classes.dex" = (($allDex | Where-Object { $_ -notmatch 'ReminderWorker' }) -join "`0") }
        $gaps = @(Get-AndroidPluginGaps $allManifest $noWorker)
        Check ($gaps.Count -eq 1 -and $gaps[0] -match 'dex: Lcom/mergemeadow/meadownotify/ReminderWorker;') "dex bez ReminderWorker pada (WorkManager ne bi nasao klasu)"

        $split = Join-Path $tmp "multidex.aab"
        $half = [int][math]::Floor($allDex.Count / 2)
        New-FakePackage $split @{ "base/dex/classes.dex" = ($allDex[0..($half - 1)] -join "`0"); "base/dex/classes2.dex" = ($allDex[$half..($allDex.Count - 1)] -join "`0") }
        Check (@(Get-AndroidPluginGaps $allManifest $split).Count -eq 0) "klase razbacane po classes.dex + classes2.dex (multidex) prolaze"

        $other = Join-Path $tmp "otherdir.aab"
        New-FakePackage $other @{ "base/assets/classes.dex" = ($allDex -join "`0") }
        Check (@(Get-AndroidPluginGaps $allManifest $other).Count -eq $ReleaseAndroidPlugins.Count) "dex van base/dex/ (npr. u assets) se ne broji"

        $apk = Join-Path $tmp "release.apk"
        New-FakePackage $apk @{ "classes.dex" = ($allDex -join "`0") }
        Check (@(Get-AndroidPluginGaps $allManifest $apk).Count -eq 0) "APK raspored (classes.dex u korijenu) prolazi"
    }

    if ($Only -in @("all", "env")) {
        Section "Env poslije pada i Ctrl+C: kapija, keystore, APPDATA (N-05)"
        $marker = Join-Path $tmp "marker.txt"
        $presetsCfg = @"
[preset.0]

name="Android Debug"
platform="Android"

[preset.0.options]

version/code=23
version/name="1.0.4"

[preset.1]

name="Android Release AAB"
platform="Android"

[preset.1.options]

version/code=23
version/name="1.0.4"

[preset.2]

name="Android Release APK"
platform="Android"

[preset.2.options]

version/code=23
version/name="1.0.4"
"@
        $projectGodot = "config/version=`"1.0.4`"`nconfig/version_code=23`n"

        # Lazni repo za android-export.ps1: prava skripta, lazni Godot (.cmd) i lazni keystore cfg.
        $ra = Join-Path $tmp "repo_export"
        New-Item -ItemType Directory -Force (Join-Path $ra "scripts") | Out-Null
        Copy-Item (Join-Path $From "android-export.ps1") (Join-Path $ra "scripts")
        Copy-Item (Join-Path $scriptsDir "godot-lib.ps1") (Join-Path $ra "scripts")
        Copy-Item (Join-Path $scriptsDir "release") (Join-Path $ra "scripts") -Recurse
        Write-File (Join-Path $ra "scripts\sync-svg-src.ps1") "exit 0"
        Write-File (Join-Path $ra "game\project.godot") $projectGodot
        Write-File (Join-Path $ra "game\export_credentials\android_release.local.cfg") "path=C:\selftest\nema.keystore`nuser=selftest`npassword=selftest-lazna-lozinka`n"
        $fakeGodot = Join-Path $ra "fake_godot.cmd"
        [IO.File]::WriteAllText($fakeGodot, "@echo off`r`n>`"%MM_SELFTEST_MARKER%`" echo pw=%GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD% gradle=%GRADLE_OPTS%`r`nif `"%MM_SELFTEST_HANG%`"==`"export`" ping -n 31 127.0.0.1 >nul`r`nexit /b 1`r`n")
        $export = Join-Path $ra "scripts\android-export.ps1"
        $gradleBefore = "selftest-gradle-od-prije"

        function Start-ExportCase([string]$hang) {
            Reset-TestEnv
            Remove-Item $marker -ErrorAction SilentlyContinue
            $env:GODOT_PATH = $fakeGodot; $env:GRADLE_OPTS = $gradleBefore
            $env:MM_SELFTEST_MARKER = $marker; $env:MM_SELFTEST_HANG = $hang
        }
        $keystoreGone = { @("PATH", "USER", "PASSWORD") | ForEach-Object { Get-TestEnv "GODOT_ANDROID_KEYSTORE_RELEASE_$_" } | Where-Object { $_ } | Measure-Object | ForEach-Object { $_.Count -eq 0 } }

        Start-ExportCase ""
        $r = Invoke-Interrupted $export @{ Preset = "Apk" } ""
        $seen = if (Test-Path $marker) { (Get-Content $marker -Raw).Trim() } else { "" }
        Check ($seen -eq "pw=selftest-lazna-lozinka gradle=-Dorg.gradle.daemon=false" -and $r.Error -match "Export nije uspio") "export (lazni Godot) vidi lozinku iz cfg i GRADLE_OPTS dok radi, pa padne"
        Check (& $keystoreGone) "poslije pada exporta: keystore PATH/USER/PASSWORD nisu u env terminala"
        Check ((Get-TestEnv "GRADLE_OPTS") -eq $gradleBefore) "poslije pada exporta: GRADLE_OPTS je opet kakav je bio"

        Start-ExportCase "export"
        $stopped = (Invoke-Interrupted $export @{ Preset = "Apk" } $marker).Stopped
        Check $stopped "Ctrl+C usred exporta (proba je stvarno prekinula skriptu)"
        Check (& $keystoreGone) "poslije Ctrl+C usred exporta: lozinka keystorea nije u env terminala"
        Check ((Get-TestEnv "GRADLE_OPTS") -eq $gradleBefore) "poslije Ctrl+C usred exporta: GRADLE_OPTS je opet kakav je bio"

        Start-ExportCase ""
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = "C:\selftest\moj.keystore"; $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = "selftest-moja-lozinka"
        $r = Invoke-Interrupted $export @{ Preset = "Apk" } ""
        Check ($r.Error -match "Export nije uspio" -and (Get-TestEnv "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD") -eq "selftest-moja-lozinka" -and (Get-TestEnv "GODOT_ANDROID_KEYSTORE_RELEASE_PATH") -eq "C:\selftest\moj.keystore") "keystore env koji je korisnik sam postavio ostaje (skripta ga ne brise ni ne mijenja)"

        Start-ExportCase ""
        $r = Invoke-Interrupted $export @{ Preset = "Aab" } ""
        Check (-not (Test-Path $marker) -and $r.Error -match "samo kroz kapiju") "rucni -Preset Aab bez kapije je odbijen prije exporta (Godot nije pokrenut)"

        # Lazni repo za release-check.ps1: prava kapija, sve pod-skripte su lazne (bez Godota).
        $rr = Join-Path $tmp "repo_gate"
        New-Item -ItemType Directory -Force (Join-Path $rr "scripts") | Out-Null
        Copy-Item (Join-Path $From "release-check.ps1") (Join-Path $rr "scripts")
        Copy-Item (Join-Path $scriptsDir "godot-lib.ps1") (Join-Path $rr "scripts")
        Copy-Item (Join-Path $scriptsDir "release") (Join-Path $rr "scripts") -Recurse
        Write-File (Join-Path $rr "scripts\sync-svg-src.ps1") "exit 0"
        Write-File (Join-Path $rr "scripts\smoke-all.ps1") "exit 0"
        Write-File (Join-Path $rr "scripts\phone-like-run.ps1") "param([string]`$Smoke, [switch]`$NoExport)`n`"`$Smoke OK`""
        Write-File (Join-Path $rr "scripts\gut-run.ps1") "if (`$env:MM_SELFTEST_HANG -eq 'gut') { 'gut' | Set-Content `$env:MM_SELFTEST_MARKER; Start-Sleep 30 }`nexit 0"
        Write-File (Join-Path $rr "scripts\android-export.ps1") "`"gate=`$env:MM_RELEASE_GATE args=`$args`" | Set-Content `$env:MM_SELFTEST_MARKER`nif (`$env:MM_SELFTEST_HANG -eq 'export') { Start-Sleep 30 }`nexit 1"
        Write-File (Join-Path $rr "game\export_presets.cfg") $presetsCfg
        Write-File (Join-Path $rr "game\project.godot") $projectGodot
        Write-File (Join-Path $rr "game\scripts\autoload\analytics.gd") "const APP_KEY := `"A-EU-0000000000`"`n"
        Write-File (Join-Path $rr "docs\06-production\play-uploads.md") "| Datum | Code |`n|---|---|`n| 2026-12-17 | 20 |`n"
        $gate = Join-Path $rr "scripts\release-check.ps1"
        $realAppData = $envSaved["APPDATA"]

        function Start-GateCase([string]$hang) {
            Reset-TestEnv
            Remove-Item $marker -ErrorAction SilentlyContinue
            $env:MM_SELFTEST_MARKER = $marker; $env:MM_SELFTEST_HANG = $hang
        }

        Start-GateCase ""
        $r = Invoke-Interrupted $gate @{} ""
        $seen = if (Test-Path $marker) { (Get-Content $marker -Raw).Trim() } else { "" }
        Check ($seen -eq "gate=1 args=-Preset Aab") "kapija i dalje otvara AAB export: android-export dobije MM_RELEASE_GATE=1"
        Check ($null -eq (Get-TestEnv "MM_RELEASE_GATE")) "poslije pada exporta: MM_RELEASE_GATE nije u env terminala"

        Start-GateCase "export"
        $stopped = (Invoke-Interrupted $gate @{} $marker).Stopped
        Check $stopped "Ctrl+C usred AAB exporta (proba je stvarno prekinula kapiju)"
        Check ($null -eq (Get-TestEnv "MM_RELEASE_GATE")) "poslije Ctrl+C usred exporta: MM_RELEASE_GATE nije u env terminala"
        $leftGate = Get-TestEnv "MM_RELEASE_GATE"
        Remove-Item $marker -ErrorAction SilentlyContinue
        $env:GODOT_PATH = $fakeGodot; $env:MM_SELFTEST_HANG = ""
        $r = Invoke-Interrupted $export @{ Preset = "Aab" } ""
        Check (-not (Test-Path $marker) -and $r.Error -match "samo kroz kapiju") "poslije prekinute kapije rucni -Preset Aab iz istog terminala je odbijen (u env ostalo: MM_RELEASE_GATE=$leftGate)"

        Start-GateCase "gut"
        $stopped = (Invoke-Interrupted $gate @{} $marker).Stopped
        Check $stopped "Ctrl+C usred GUT testova (proba je stvarno prekinula kapiju)"
        Check ((Get-TestEnv "APPDATA") -eq $realAppData) "poslije Ctrl+C usred GUT-a: APPDATA je opet pravi (ne kopija za testove)"

        Start-GateCase ""
        $r = Invoke-Interrupted $gate @{ SkipSmokes = $true } ""
        $seen = if (Test-Path $marker) { (Get-Content $marker -Raw).Trim() } else { "" }
        Check ($seen -eq "gate= args=-Preset Aab -NoGate") "proba (-SkipSmokes) ne dobija MM_RELEASE_GATE, nego -NoGate"
        Reset-TestEnv
    }
} finally {
    Reset-TestEnv
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}

Write-Host ""
if ($script:fails -gt 0) {
    Write-Host "GATE TEST PAO - $($script:fails) od $($script:checks) provjera" -ForegroundColor Red
    exit 1
}
Write-Host "GATE TEST OK - $($script:checks) provjera" -ForegroundColor Green
exit 0

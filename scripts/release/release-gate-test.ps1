# Testovi same kapije (release-check.ps1, android-export.ps1, scripts\release\*.ps1) - bez Godota,
# bez telefona, bez pravog keystorea. Lazni paketi idu u TEMP i brisu se na kraju.
#
#   .\scripts\release\release-gate-test.ps1                 # sve
#   .\scripts\release\release-gate-test.ps1 -Only plugins   # samo jedan dio (plugins, env, rules, stage, workers)
#   .\scripts\release\release-gate-test.ps1 -Only env -From <folder>   # testiraj druge kopije
#       release-check.ps1 / android-export.ps1 (npr. staru verziju, da se vidi da test hvata bag)
#
# Pokreni poslije svake izmjene kapije. Kraj: "GATE TEST OK" (exit 0) ili "GATE TEST PAO" (exit 1).
# "env" dio prekida skripte kao Ctrl+C (PowerShell.Stop u istom procesu, kao kad ih pokreces iz
# terminala) i gleda sta je ostalo u env. Pravi APPDATA i env ovog procesa se vrate na kraju.

param(
    [ValidateSet("all", "plugins", "env", "rules", "stage", "workers")]
    [string]$Only = "all",
    [string]$From = (Split-Path $PSScriptRoot -Parent)
)

$scriptsDir = Split-Path $PSScriptRoot -Parent

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\android-plugins.ps1"
. "$PSScriptRoot\android-presets.ps1"
. "$PSScriptRoot\release-rules.ps1"
. "$PSScriptRoot\phone-checklist.ps1"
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
    # Zajedničko za "env" i "rules": marker lažnih skripti i preseti s tri Android preseta (23 / 1.0.4).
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
custom_features="test_apk"

[preset.2.options]

version/code=23
version/name="1.0.4"
"@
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
        Write-File (Join-Path $rr "scripts\stage-render-smokes.ps1") "exit 0"
        Write-File (Join-Path $rr "scripts\phone-like-run.ps1") "param([string]`$Smoke, [switch]`$NoExport)`n`"`$Smoke OK`""
        Write-File (Join-Path $rr "scripts\gut-run.ps1") "if (`$env:MM_SELFTEST_HANG -eq 'gut') { 'gut' | Set-Content `$env:MM_SELFTEST_MARKER; Start-Sleep 30 }`nexit 0"
        Write-File (Join-Path $rr "scripts\android-export.ps1") "`"gate=`$env:MM_RELEASE_GATE args=`$args`" | Set-Content `$env:MM_SELFTEST_MARKER`nif (`$env:MM_SELFTEST_HANG -eq 'export') { Start-Sleep 30 }`nexit 1"
        Write-File (Join-Path $rr "game\export_presets.cfg") $presetsCfg
        Write-File (Join-Path $rr "game\project.godot") $projectGodot
        Write-File (Join-Path $rr "game\scripts\autoload\analytics.gd") "const APP_KEY := `"A-EU-0000000000`"`n"
        Write-File (Join-Path $rr "game\data\audio\sounds.json") '{"sfx": {"tap": {"file": "tap.wav"}}}'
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

    if ($Only -in @("all", "rules")) {
        # Svako pravilo: jedan slučaj koji pada i jedan koji prolazi - prvo na funkciji, pa kroz pravu
        # kapiju u lažnom repou (zaseban proces, kao iz terminala; izlaz i exit kod se čitaju).
        Section "N-07: zvukovi s `"pending`""
        $pendJson = '{"sfx": {"tap": {"file": "a.wav"}, "journal_page": {"file": "b.wav", "pending": "ui-redesign"}}, "ambience": {"amb": {"pending": "ui-redesign"}}, "list": [{"pending": ""}]}'
        $pend = Get-PendingSounds $pendJson
        Check ($pend.Count -eq 2 -and ($pend -join ";") -match 'sfx/journal_page \(ui-redesign\)' -and ($pend -join ";") -match 'ambience/amb') "PADA: dva unosa s pending (sfx i ambience) nađena po imenu ($($pend -join '; '))"
        $clean = Get-PendingSounds '{"sfx": {"tap": {"file": "a.wav"}}, "music": {"m": {"file": "m.ogg", "pending": ""}}}'
        Check ($clean.Count -eq 0) "PROLAZI: bez pending (i prazno pending) - nema nalaza"

        Section "N-31: version code i ime verzije"
        $up = @([pscustomobject]@{ Date = "2026-12-22"; Code = 21; Version = "1.0.2" })
        $hist = @([pscustomobject]@{ date = "2026-12-24"; code = 22; version = "1.0.3"; bytes = 72825337; commit = "985565b" })
        $parsed = Get-PlayUploads "| Datum | Code | Verzija |`n|---|---|---|`n| 2026-12-11 | 20 | 1.0.1 |`n| 2026-11-17 (upisano kasnije) | 14 | 1.0.1 |`n| 2026-12-17 | 19 |`n"
        Check ($parsed.Count -eq 3 -and ($parsed | Where-Object { $_.Code -eq 14 }) -and ($parsed | Where-Object { $_.Code -eq 19 -and $_.Version -eq "" })) "play-uploads.md: red s tekstom poslije datuma i red bez kolone verzije se čitaju"
        Check ((Test-ReleaseVersion 21 "1.1" $up $hist "abc1234").Fail -match "nije veći od zadnjeg uploadanog \(21") "PADA: code = zadnji uploadan"
        Check ((Test-ReleaseVersion 22 "1.0.3" $up $hist "abc1234").Fail -match "već dobio AAB.*985565b.*iznad 22") "PADA: code 22 već ima AAB iz drugog commita (build 22, review N-31)"
        Check ((Test-ReleaseVersion 22 "1.0.3" $up $hist "").Fail -match "već dobio AAB") "PADA: isti code, commit nepoznat (van git repoa) - ne pušta"
        Check ((Test-ReleaseVersion 22 "1.0.3" $up $hist "985565b").Fail -eq "") "PROLAZI: isti code i isti commit (kapija ponovljena za isti AAB)"
        Check ((Test-ReleaseVersion 21 "1.1" @() @([pscustomobject]@{ code = 23; version = "1.1"; commit = "f00" }) "abc1234").Fail -match "već dobio AAB.*code 23") "PADA: niži code od AAB-a koji je već prošao (unazad)"
        Check ((Test-ReleaseVersion 23 "1.0.3" $up $hist "abc1234").Fail -match "isto kao kod code 22") "PADA: novi code, a isto ime verzije kao prethodni build"
        Check ((Test-ReleaseVersion 23 "1.0.2" $up $hist "abc1234").Fail -match "manje od '1.0.3'") "PADA: ime verzije manje od prethodnog"
        $ok = Test-ReleaseVersion 23 "1.1" $up $hist "abc1234"
        Check ($ok.Fail -eq "" -and $ok.Line -match "code 23" -and $ok.Line -match "code 22 / 1.0.3") "PROLAZI: 23 / 1.1 poslije 22 / 1.0.3 ($($ok.Line))"
        Check ((Compare-VersionName "1.1" "1.1.0") -eq 0 -and (Compare-VersionName "1.10" "1.9") -eq 1 -and (Compare-VersionName "1.0.3" "1.1") -eq -1) "ime verzije se poredi po brojevima (1.1 = 1.1.0, 1.10 > 1.9)"

        # Commit u istoriji: necommitane izmjene u game\ mijenjaju ID; docs i krajevi redova ne.
        $gr = Join-Path $tmp "gitrepo"
        Write-File (Join-Path $gr "game\a.gd") "extends Node`r`nvar x := 1`r`n"
        Write-File (Join-Path $gr "docs\release-history.json") "{}"
        $oldEap = $ErrorActionPreference; $ErrorActionPreference = "Continue"
        try {
            & git -C $gr init -q 2>$null; & git -C $gr -c core.autocrlf=false add -A 2>$null
            & git -C $gr -c user.name=t -c user.email=t@t -c commit.gpgsign=false commit -q -m init 2>$null
            $head = (& git -C $gr rev-parse --short HEAD 2>$null)
        } finally { $ErrorActionPreference = $oldEap }
        Check ($head -and (Get-GateCommit $gr) -eq $head) "čist repo: commit = $head"
        Write-File (Join-Path $gr "docs\release-history.json") '{"builds": []}'
        Write-File (Join-Path $gr "game\a.gd") "extends Node`nvar x := 1`n"
        Check ((Get-GateCommit $gr) -eq $head) "PROLAZI: izmjena u docs (kapija upisala istoriju) i samo krajevi redova u game\ - isti commit"
        Write-File (Join-Path $gr "game\a.gd") "extends Node`nvar x := 2`n"
        $d1 = Get-GateCommit $gr
        Check ($d1 -match "^$head-dirty\.[0-9a-f]{8}$" -and (Get-GateCommit $gr) -eq $d1) "necommitana izmjena u game\: $d1, isti sadržaj daje isti ID"
        Write-File (Join-Path $gr "game\a.gd") "extends Node`nvar x := 3`n"
        $d2 = Get-GateCommit $gr
        Check ($d2 -ne $d1 -and $d2 -match "-dirty\.") "PADA kao drugi AAB: drugačija necommitana izmjena daje drugi ID ($d2)"
        Check ((Get-GateCommit (Join-Path $tmp "nije_repo")) -eq "") "van git repoa: prazno (kapija tad ne pušta isti code)"

        Section "N-32: veličina AAB-a"
        $lim = [pscustomobject]@{ aab_max_mb = 103; aab_max_mb_razlog = "proba"; aab_warn_growth_pct = 20 }
        $s = Test-AabSize 104000000 $lim $hist 23
        Check ($s.Fail -match "104.0 MB, a granica je 103 MB") "PADA: AAB 104 MB preko granice 103 MB"
        $s = Test-AabSize 98000000 $lim $hist 23
        Check ($s.Fail -eq "" -and $s.Warn -match "\+34.6 %") "PROLAZI uz upozorenje: rast +34,6 % od builda 22 ($($s.Warn))"
        $s = Test-AabSize 75000000 $lim $hist 23
        Check ($s.Fail -eq "" -and $s.Warn -eq "" -and $s.Line -match "prethodni build code 22: 72.8 MB \(\+3.0 %\)") "PROLAZI: 75 MB, rast 3 %, bez upozorenja ($($s.Line))"
        $s = Test-AabSize 75000000 $lim $hist 22
        Check ($s.Line -match "nema veličine") "prvi build u istoriji: nema s čim poređenja, bez upozorenja"
        $realLimits = Get-ReleaseLimits (Join-Path $PSScriptRoot "release-limits.json")
        Check ($realLimits.aab_max_mb -ge 100 -and $realLimits.aab_max_mb -le 110 -and $realLimits.aab_warn_growth_pct -gt 0) "release-limits.json se čita (granica $($realLimits.aab_max_mb) MB, upozorenje $($realLimits.aab_warn_growth_pct) %)"

        Section "Istorija: upis reda na RELEASE OK (katalog #539)"
        # Kapija 1.1 (2. 1. 2027) prošla je sve korake pa pala na zadnjoj liniji: istorija je imala 2 builda,
        # a cijev Read | Where dala je cijeli niz kao jedan red, pa Sort-Object { [int]$_.code } pao.
        function New-HistEntry([int]$code, [string]$commit, [long]$bytes) {
            return [pscustomobject]@{ date = "2027-01-02"; code = $code; version = "1.$code"; bytes = $bytes; sha256 = "AB"; commit = $commit; flags = @() }
        }
        # Uvijek prvo u varijablu: @(Read-ReleaseHistory ...) bi dao niz s JEDNIM elementom (cijelim nizom).
        function Get-HistCodes([string]$p) { $hh = Read-ReleaseHistory $p; return (($hh | ForEach-Object { "$($_.code)" }) -join ",") }
        $hp2 = Join-Path $tmp "history\two.json"
        Write-File $hp2 '{"builds": [{"date":"2026-12-22","code":21,"version":"1.0.2","bytes":1,"sha256":"A","commit":"","flags":[]},{"date":"2026-12-24","code":22,"version":"1.0.3","bytes":2,"sha256":"B","commit":"985565b","flags":[]}]}'
        $err = ""; try { Add-ReleaseHistoryEntry $hp2 (New-HistEntry 23 "dcff907" 3) } catch { $err = $_.Exception.Message }
        Check ($err -eq "" -and (Get-HistCodes $hp2) -eq "21,22,23") "PROLAZI: istorija s 2 builda + novi = 21,22,23 (dobijeno: $(Get-HistCodes $hp2)) $err"
        $raw2 = Get-Content $hp2 -Raw -Encoding UTF8
        Check (-not ($raw2 -match '"builds":\s*\[\s*\[')) "upisani JSON nema niz u nizu (builds: [[...]])"
        $err = ""; try { Add-ReleaseHistoryEntry $hp2 (New-HistEntry 23 "dcff907" 4) } catch { $err = $_.Exception.Message }
        $h2 = Read-ReleaseHistory $hp2
        Check ($err -eq "" -and $h2.Count -eq 3 -and [long]$h2[2].bytes -eq 4) "PROLAZI: ista kapija ponovljena (isti code + commit) zamijeni red, ne doda drugi $err"
        $hp1 = Join-Path $tmp "history\one.json"
        Write-File $hp1 '{"builds": [{"date":"2026-12-22","code":21,"version":"1.0.2","bytes":1,"sha256":"A","commit":"","flags":[]}]}'
        $err = ""; try { Add-ReleaseHistoryEntry $hp1 (New-HistEntry 23 "dcff907" 3) } catch { $err = $_.Exception.Message }
        Check ($err -eq "" -and (Get-HistCodes $hp1) -eq "21,23") "PROLAZI: istorija s 1 buildom + novi = 21,23 $err"
        $hp0 = Join-Path $tmp "history\none.json"
        $err = ""; try { Add-ReleaseHistoryEntry $hp0 (New-HistEntry 23 "dcff907" 3) } catch { $err = $_.Exception.Message }
        $h0 = Read-ReleaseHistory $hp0
        Check ($err -eq "" -and (Get-HistCodes $hp0) -eq "23" -and $h0.Count -eq 1) "PROLAZI: bez fajla istorije = tačno jedan red $err"
        $hpr = Join-Path $tmp "history\real.json"
        $realHist = Join-Path (Split-Path $scriptsDir -Parent) "docs\06-production\release-history.json"
        Copy-Item $realHist $hpr
        $hr0 = Read-ReleaseHistory $hpr
        $nReal = $hr0.Count
        $err = ""; try { Add-ReleaseHistoryEntry $hpr (New-HistEntry 999 "selftest" 5) } catch { $err = $_.Exception.Message }
        $hr = Read-ReleaseHistory $hpr
        Check ($err -eq "" -and $hr.Count -eq $nReal + 1 -and "$($hr[-1].code)" -eq "999") "PROLAZI: kopija prave release-history.json ($nReal builda) + novi red se upiše $err"

        Section "N-33: test tagovi analitike"
        $cfgOk = "[preset.0]`nname=`"Android Release AAB`"`ncustom_features=`"`"`n[preset.0.options]`n[preset.1]`nname=`"Android Release APK`"`ncustom_features=`"test_apk`"`n[preset.1.options]`n"
        Check ((Get-AnalyticsFeatureProblems $cfgOk).Count -eq 0) "PROLAZI: AAB bez tagova, release APK s test_apk"
        $pr = Get-AnalyticsFeatureProblems ($cfgOk.Replace('custom_features="test_apk"', 'custom_features=""'))
        Check ($pr.Count -eq 1 -and $pr[0] -match "Release APK.*test_apk") "PADA: release APK bez test_apk (proba bi se brojala kao igrač)"
        $pr = Get-AnalyticsFeatureProblems ($cfgOk.Replace("Release AAB`"`ncustom_features=`"`"", "Release AAB`"`ncustom_features=`"test_apk`""))
        Check ($pr.Count -eq 1 -and $pr[0] -match "Release AAB.*test_apk") "PADA: AAB s test_apk (pravi igrači bi otišli u Debug)"
        $pr = Get-AnalyticsFeatureProblems ($cfgOk.Replace("Release AAB`"`ncustom_features=`"`"", "Release AAB`"`ncustom_features=`"phone_perf`""))
        Check ($pr.Count -eq 1 -and $pr[0] -match "phone_perf") "PADA: AAB s phone_perf (pravi igrači bez analitike)"
        $realCfg = Get-Content (Join-Path (Split-Path $scriptsDir -Parent) "game\export_presets.cfg") -Raw
        Check ((Get-AnalyticsFeatureProblems $realCfg).Count -eq 0) "pravi export_presets.cfg: AAB bez tagova, release APK s test_apk"

        Section "N-30: ručna lista za telefon"
        $g0 = Join-Path $tmp "game_no_redesign"
        New-Item -ItemType Directory -Force $g0 | Out-Null
        $lst = Get-PhoneChecklist $g0
        $redesignItems = @($lst | Where-Object { $_.Title -match "[Rr]edizajn" } | ForEach-Object { $_.Items } | ForEach-Object { $_ })
        $allItems = @($lst | ForEach-Object { $_.Items } | ForEach-Object { $_ })
        Check ($redesignItems.Count -eq 0 -and $allItems.Count -ge 30) "PROLAZI bez redizajna: $($allItems.Count) stavki, dio za redizajn prazan"
        $newText = (@($lst | Select-Object -First 1 | ForEach-Object { $_.Items }) -join " ")
        $g1 = Join-Path $tmp "game_shell_only"
        Write-File (Join-Path $g1 "scripts\ui\shop\shop_page.gd") "extends Node"
        $redesignItems = @(Get-PhoneChecklist $g1 | Where-Object { $_.Title -match "[Rr]edizajn" } | ForEach-Object { $_.Items } | ForEach-Object { $_ })
        Check ($redesignItems.Count -eq 0) "samo školjka Shopa (U0a, shop_page.gd): redizajn se ne uključi (izgleda kao stari Shop)"
        $g2 = Join-Path $tmp "game_u1"
        Write-File (Join-Path $g2 "scripts\ui\shop\season_sheet.gd") "extends Node"
        $on = @(Get-PhoneChecklist $g2 | Where-Object { $_.Title -match "[Rr]edizajn" -and @($_.Items).Count -gt 0 } | ForEach-Object { $_.Title })
        Check ($on.Count -eq 2 -and ($on -join ";") -match "Seasons \(U1\)" -and ($on -join ";") -match "Redizajn svuda") "samo U1 spojen (season_sheet.gd): uključi se Seasons i „svuda“, ostali dijelovi ne ($($on -join '; '))"
        $g3 = Join-Path $tmp "game_redesign"
        foreach ($m in "scripts\ui\shop\season_sheet.gd", "scripts\ui\shop\look_sheet.gd", "scripts\ui\shop\shop_booster_sheet.gd", "scripts\ui\boosts\boost_track_sheet.gd", "scripts\ui\journal\journal_album.gd") {
            Write-File (Join-Path $g3 $m) "extends Node"
        }
        $on = @(Get-PhoneChecklist $g3 | Where-Object { $_.Title -match "[Rr]edizajn" -and @($_.Items).Count -gt 0 })
        Check ($on.Count -eq 6) "cijeli redizajn u kodu (U1, U2, U3a, U3b, U4): 5 dijelova + „svuda“ ($(@($on | ForEach-Object { $_.Items }).Count) stavki)"
        Write-File (Join-Path $g3 "data\run_levels\levels.json") '{"second_wind": true}'
        $sw = (@(Get-PhoneChecklist $g3)[0].Items -join " ") -match "Second wind"
        Check ($sw -and -not ($newText -match "Second wind")) "Second wind u listi samo kad je uključen u levels.json"
        Check ($newText -match "Yes, please" -and $newText -match "RAM" -and $newText -match "Back") "nova lista ima obavještenja, mali RAM i Back"
        $f0 = @(Get-PhoneChecklist $g0 | Where-Object { $_.Title -match "^Novo u 1\.1" -and @($_.Items).Count -gt 0 })
        Check ($f0.Count -eq 0) "bez novog koda: nijedan dio Novo u 1.1 (Mochi, tap, Trail v2, N-46) se ne uključi"
        $g4 = Join-Path $tmp "game_1_1"
        Write-File (Join-Path $g4 "scripts\economy\companions.gd") "## stari save: `"mochi_unlock_seen`" ispada`nextends RefCounted`n"
        Write-File (Join-Path $g4 "scripts\autoload\game_state.gd") "const CLOCK_FIX_DAYS := 2`nvar tap_to_move: bool = true`n"
        Write-File (Join-Path $g4 "scripts\run\trail_decor_bag.gd") "extends RefCounted"
        Write-File (Join-Path $g4 "scripts\ui\wardrobe\wardrobe_trail.gd") "extends Node"
        $on4 = (@(Get-PhoneChecklist $g4 | Where-Object { @($_.Items).Count -gt 0 } | ForEach-Object { $_.Title }) -join ";")
        Check (($on4 -match "Mochi") -and ($on4 -match "tap lijevo") -and ($on4 -match "\(Trail\)") -and ($on4 -match "N-46") -and ($on4 -match "Garderobe") -and ($on4 -match "Redizajn svuda")) "kod 1.1 (Mochi izbačen, tap, Trail v2, N-46, Garderoba): svi ti dijelovi se uključe"
        Check ($on4 -notmatch "PriorityLoad") "Garderoba bez PriorityLoad (kod prije 292922b): dio Bina Looksa i Garderobe ostaje isključen"
        Write-File (Join-Path $g4 "scripts\visual\priority_load.gd") "extends RefCounted"
        $bina = @(Get-PhoneChecklist $g4 | Where-Object { $_.Title -match "^Bina Looksa i Garderobe" })
        $binaText = (@($bina | ForEach-Object { $_.Items }) -join " ")
        Check ($bina.Count -eq 1 -and @($bina[0].Items).Count -eq 3 -and $binaText -match "N-74" -and $binaText -match "N-75" -and $binaText -match "prvi run poslije Garderobe") "kod s PriorityLoad: dio Bina (N-74 tok, N-75 brzo listanje, prvi run poslije Garderobe) se uključi"
        $g5 = Join-Path $tmp "game_old_1_0"
        Write-File (Join-Path $g5 "scripts\economy\companions.gd") "var mochi_unlock_seen: bool = false`n"
        Write-File (Join-Path $g5 "scripts\autoload\game_state.gd") "var tap_to_move: bool = false`n"
        $f5 = @(Get-PhoneChecklist $g5 | Where-Object { $_.Title -match "^Novo u 1\.1" -and @($_.Items).Count -gt 0 })
        Check ($f5.Count -eq 0) "stari kod (Mochi tu, tap isključen, bez N-46 i Trail v2): dijelovi Novo u 1.1 ostaju isključeni"

        Section "Kapija u lažnom repou: novo pravilo pada / prolazi"
        # Lažni repo: prava kapija i scripts\release, lažne pod-skripte. Export: "fail" = exit 1;
        # "aab" = kopira $env:MM_SELFTEST_AAB na mjesto AAB-a (exit 0), pa kapija ide do manifesta.
        function New-RuleRepo([string]$dir, [string]$cfg, [string]$sounds, [string]$history, [string]$limits) {
            New-Item -ItemType Directory -Force (Join-Path $dir "scripts") | Out-Null
            Copy-Item (Join-Path $From "release-check.ps1") (Join-Path $dir "scripts")
            Copy-Item (Join-Path $scriptsDir "godot-lib.ps1") (Join-Path $dir "scripts")
            Copy-Item (Join-Path $scriptsDir "release") (Join-Path $dir "scripts") -Recurse
            if ($limits) { Write-File (Join-Path $dir "scripts\release\release-limits.json") $limits }
            Write-File (Join-Path $dir "scripts\sync-svg-src.ps1") "exit 0"
            Write-File (Join-Path $dir "scripts\smoke-all.ps1") "exit 0"
            Write-File (Join-Path $dir "scripts\stage-render-smokes.ps1") "exit 0"
            Write-File (Join-Path $dir "scripts\gut-run.ps1") "exit 0"
            Write-File (Join-Path $dir "scripts\phone-like-run.ps1") "param([string]`$Smoke, [switch]`$NoExport)`n`"`$Smoke OK`""
            Write-File (Join-Path $dir "scripts\android-export.ps1") ("`"export`" | Set-Content `$env:MM_SELFTEST_MARKER`n" +
                "if (`$env:MM_SELFTEST_AAB) { `$o = Join-Path (Split-Path `$PSScriptRoot -Parent) 'game\export\android'; New-Item -ItemType Directory -Force `$o | Out-Null; Copy-Item `$env:MM_SELFTEST_AAB (Join-Path `$o 'merge_meadow.aab'); exit 0 }`nexit 1")
            Write-File (Join-Path $dir "game\export_presets.cfg") $cfg
            Write-File (Join-Path $dir "game\project.godot") "config/version=`"1.1`"`nconfig/version_code=23`n"
            Write-File (Join-Path $dir "game\scripts\autoload\analytics.gd") "const APP_KEY := `"A-EU-0000000000`"`n"
            Write-File (Join-Path $dir "game\data\audio\sounds.json") $sounds
            Write-File (Join-Path $dir "docs\06-production\play-uploads.md") "| Datum | Code | Verzija |`n|---|---|---|`n| 2026-12-22 | 21 | 1.0.2 |`n"
            if ($history) { Write-File (Join-Path $dir "docs\06-production\release-history.json") $history }
            return (Join-Path $dir "scripts\release-check.ps1")
        }
        function Invoke-Gate([string]$gatePath, [string[]]$gateArgs = @(), [string]$aabPath = "") {
            Reset-TestEnv
            Remove-Item $marker -ErrorAction SilentlyContinue
            $env:MM_SELFTEST_MARKER = $marker
            $env:MM_SELFTEST_AAB = $aabPath
            $old = $ErrorActionPreference; $ErrorActionPreference = "Continue"
            try { $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $gatePath @gateArgs 2>&1 | Out-String; $code = $LASTEXITCODE }
            finally { $ErrorActionPreference = $old; Remove-Item Env:MM_SELFTEST_AAB -ErrorAction SilentlyContinue }
            return [pscustomobject]@{ Code = $code; Out = $out; Exported = (Test-Path $marker) }
        }
        function New-ProjectBinaryBytes([string]$features) {
            $ms = New-Object IO.MemoryStream
            $w = New-Object IO.BinaryWriter($ms)
            $w.Write([Text.Encoding]::ASCII.GetBytes("ECFG")); $w.Write([int]1)
            $txt = [Text.Encoding]::UTF8.GetBytes($features)
            $pad = (4 - ($txt.Length % 4)) % 4
            $w.Write([int]16); $w.Write([Text.Encoding]::ASCII.GetBytes("_custom_features"))
            $w.Write([int](8 + $txt.Length + $pad)); $w.Write([int]4); $w.Write([int]$txt.Length); $w.Write($txt); $w.Write((New-Object byte[] $pad))
            $w.Flush()
            return ,$ms.ToArray()
        }
        function New-FakeAab([string]$path, [string]$features) {
            $fs = [IO.File]::Open($path, [IO.FileMode]::Create)
            $zip = New-Object IO.Compression.ZipArchive($fs, [IO.Compression.ZipArchiveMode]::Create)
            try {
                $b = New-ProjectBinaryBytes $features
                $s = $zip.CreateEntry("base/assets/project.binary").Open(); $s.Write($b, 0, $b.Length); $s.Dispose()
                $w = New-Object IO.StreamWriter($zip.CreateEntry("base/assets/data/audio/sounds.json").Open()); $w.Write("{}"); $w.Dispose()
            } finally { $zip.Dispose(); $fs.Dispose() }
        }
        $cfgGate = $presetsCfg.Replace("1.0.4", "1.1")
        $soundsClean = '{"sfx": {"tap": {"file": "tap.wav"}}}'
        $soundsPending = '{"sfx": {"tap": {"file": "tap.wav"}, "journal_page": {"file": "p.wav", "pending": "ui-redesign"}}}'
        $hist22 = '{"builds": [{"date": "2026-12-24", "code": 22, "version": "1.0.3", "bytes": 72825337, "commit": "985565b"}]}'
        $hist23 = '{"builds": [{"date": "2026-12-28", "code": 23, "version": "1.1", "bytes": 72825337, "commit": "abc1234"}]}'
        $histTiny = '{"builds": [{"date": "2026-12-24", "code": 22, "version": "1.0.3", "bytes": 100, "commit": "985565b"}]}'
        $limBig = '{"aab_max_mb": 103, "aab_max_mb_razlog": "proba", "aab_warn_growth_pct": 20}'
        $limTiny = '{"aab_max_mb": 0.0001, "aab_max_mb_razlog": "proba: 100 B", "aab_warn_growth_pct": 20}'
        $aabClean = Join-Path $tmp "clean.aab"; New-FakeAab $aabClean ""
        $aabTest = Join-Path $tmp "testapk.aab"; New-FakeAab $aabTest "test_apk"
        $passedEarly = { param($r) $r.Exported -and $r.Out -match "Export AAB-a nije uspio" }

        $g = New-RuleRepo (Join-Path $tmp "r_ok") $cfgGate $soundsClean $hist22 $limBig
        $r = Invoke-Gate $g
        Check ((& $passedEarly $r) -and $r.Code -eq 1) "PROLAZI: 23 / 1.1, bez pending, preseti u redu, istorija s buildom 22 - kapija stigne do exporta"

        $g = New-RuleRepo (Join-Path $tmp "r_stage") $cfgGate $soundsClean $hist22 $limBig
        Write-File (Join-Path $tmp "r_stage\scripts\stage-render-smokes.ps1") "Write-Host '  FAIL looks_wardrobe_stage_parts_smoke prazna bina'; exit 1"
        $r = Invoke-Gate $g
        Check ($r.Code -eq 1 -and -not $r.Exported -and $r.Out -match "RELEASE BLOCKED: Smokeovi bine padaju na pravom rendereru") "PADA (bina): smokeovi bine u prozoru padaju - kapija stane prije paketa i AAB-a"

        $g = New-RuleRepo (Join-Path $tmp "r_pending") $cfgGate $soundsPending $hist22 $limBig
        $r = Invoke-Gate $g
        Check ($r.Code -eq 1 -and -not $r.Exported -and $r.Out -match "RELEASE BLOCKED: 1 zvukova s .pending.*sfx/journal_page.*N-07") "PADA (N-07): zvuk s pending obori kapiju prije testova"
        $r = Invoke-Gate $g @("-AllowPendingSounds")
        Check (& $passedEarly $r) "PROLAZI (N-07) uz -AllowPendingSounds (probni build): kapija stigne do exporta"

        $g = New-RuleRepo (Join-Path $tmp "r_code") $cfgGate $soundsClean $hist23 $limBig
        $r = Invoke-Gate $g
        Check ($r.Code -eq 1 -and -not $r.Exported -and $r.Out -match "version/code 23 je već dobio AAB.*abc1234") "PADA (N-31): code 23 već ima AAB iz drugog commita"
        $g = New-RuleRepo (Join-Path $tmp "r_name") $presetsCfg $soundsClean $hist22 $limBig
        Write-File (Join-Path $tmp "r_name\game\project.godot") "config/version=`"1.0.4`"`nconfig/version_code=23`n"
        $r = Invoke-Gate $g
        Check (& $passedEarly $r) "PROLAZI (N-31): 23 / 1.0.4 poslije 22 / 1.0.3"
        Write-File (Join-Path $tmp "r_name\game\export_presets.cfg") $presetsCfg.Replace("1.0.4", "1.0.3")
        Write-File (Join-Path $tmp "r_name\game\project.godot") "config/version=`"1.0.3`"`nconfig/version_code=23`n"
        $r = Invoke-Gate $g
        Check ($r.Code -eq 1 -and -not $r.Exported -and $r.Out -match "ime verzije '1.0.3' je isto kao kod code 22") "PADA (N-31): code 23 s imenom 1.0.3 kao build 22"

        $g = New-RuleRepo (Join-Path $tmp "r_preset") $cfgGate.Replace('custom_features="test_apk"', '') $soundsClean $hist22 $limBig
        $r = Invoke-Gate $g
        Check ($r.Code -eq 1 -and -not $r.Exported -and $r.Out -match "Release APK.*test_apk") "PADA (N-33): preset release APK bez test_apk, prije testova"
        $g = New-RuleRepo (Join-Path $tmp "r_pkg") $cfgGate $soundsClean $hist22 $limBig
        $r = Invoke-Gate $g @() $aabTest
        Check ($r.Code -eq 1 -and $r.Out -match "AAB ima feature test_apk") "PADA (N-33): AAB paket s test_apk u project.binary"
        $r = Invoke-Gate $g @() $aabClean
        Check ($r.Code -eq 1 -and $r.Out -notmatch "AAB ima feature" -and $r.Out -match "Android manifest") "PROLAZI (N-33, N-32): čist AAB prođe tagove i veličinu, stane tek na manifestu (lažni repo nema Gradle)"

        $g = New-RuleRepo (Join-Path $tmp "r_size") $cfgGate $soundsClean $hist22 $limTiny
        $r = Invoke-Gate $g @() $aabClean
        Check ($r.Code -eq 1 -and $r.Out -match "a granica je 0.0001 MB") "PADA (N-32): AAB preko granice iz release-limits.json"
        $g = New-RuleRepo (Join-Path $tmp "r_grow") $cfgGate $soundsClean $histTiny $limBig
        $r = Invoke-Gate $g @() $aabClean
        Check ($r.Code -eq 1 -and $r.Out -match "narastao" -and $r.Out -match "Android manifest") "PROLAZI uz upozorenje (N-32): rast naspram prethodnog builda se ispiše, kapija ide dalje"
        Reset-TestEnv
    }

    if ($Only -in @("all", "stage")) {
        Section "Bina na pravom rendereru (korak 2b, review krug 10)"
        $sp = "looks_wardrobe_stage_parts_smoke"
        $okParts = "${sp}: display Windows · stage art PriorityLoad thread job`n${sp}: first · pip_frost parts 14 · cached []`n${sp} OK`n"
        $r = Test-StageRenderOutput $sp $okParts 0
        Check $r.Ok "PROLAZI: smoke dijelova s putem s niti, 14 dijelova, OK linija"
        $r = Test-StageRenderOutput $sp ("ERROR: Parameter `"t`" is null.`n   at: texture_2d_initialize`n" + $okParts) 0
        Check (-not $r.Ok -and $r.Why -match 't.*is null') "PADA: Parameter t is null, i kad smoke javi OK"
        $r = Test-StageRenderOutput $sp ($okParts -replace 'parts 14', 'parts 0') 0
        Check (-not $r.Ok -and $r.Why -match 'prazna bina') "PADA: bina s 0 dijelova"
        $r = Test-StageRenderOutput $sp ($okParts -replace 'PriorityLoad thread job', 'BackgroundLoad queue (headless)') 0
        Check (-not $r.Ok -and $r.Why -match 'PriorityLoad') "PADA: bina nije išla putem s niti (telefonski put nije provjeren)"
        $r = Test-StageRenderOutput $sp ("CrashHandlerException: Program crashed with signal 11`n" + $okParts) 0
        Check (-not $r.Ok -and $r.Why -match 'pad Godota') "PADA: pad Godota (crash handler)"
        $r = Test-StageRenderOutput $sp "${sp}: display Windows · stage art PriorityLoad thread job`n" 1
        Check (-not $r.Ok -and $r.Why -eq 'exit 1') "PADA: smoke izađe s 1 (N-74: drugi pop-up ima manje dijelova)"
        $r = Test-StageRenderOutput "wardrobe_smoke" "wardrobe_smoke OK`n" 0
        Check $r.Ok "PROLAZI: wardrobe_smoke OK (put s niti se traži samo od smokea dijelova)"
        $r = Test-StageRenderOutput "wardrobe_smoke" "SCRIPT ERROR: x`nwardrobe_smoke OK`n" 0
        Check (-not $r.Ok -and $r.Why -match 'skripte') "PADA: SCRIPT ERROR i uz OK liniju"
        $r = Test-StageRenderOutput "wardrobe_touch_smoke" "wardrobe_touch_smoke: phone path true`n" 0
        Check (-not $r.Ok -and $r.Why -match 'nema linije') "PADA: bez linije OK"
        $r = Test-StageRenderOutput "wardrobe_smoke" "" -1 $false $true 50
        Check (-not $r.Ok -and $r.Why -match '50 MB') "PADA: izlaz preko capa"

        # Prava skripta koraka s lažnim Godotom (.cmd): fajl se piše, proces se ubija na capu i timeoutu.
        $stageScript = Join-Path $From "stage-render-smokes.ps1"
        $sg = Join-Path $tmp "stage_game"
        foreach ($s in "$sp", "wardrobe_smoke", "wardrobe_touch_smoke") { Write-File (Join-Path $sg "scripts\dev\$s.gd") "extends SceneTree" }
        # Lažni Godot bira ponašanje po env varijabli; ime smokea je u argumentima (res://scripts/dev/<ime>.gd).
        $fake = Join-Path $tmp "fake_godot.cmd"
        $cmdLines = @(
            '@echo off',
            'set ARGS=%*',
            'if "%MM_FAKE_STAGE%"=="flood" goto flood',
            'if "%MM_FAKE_STAGE%"=="hang" goto hang',
            'echo args %ARGS%',
            'echo %ARGS% | findstr /c:"-12000,-12000" >nul || (echo no offscreen position & exit /b 3)',
            'echo %ARGS% | findstr /c:"--rendering-driver opengl3" >nul || (echo not opengl3 & exit /b 3)',
            'echo %ARGS% | findstr /c:"--audio-driver Dummy" >nul || (echo no dummy audio & exit /b 3)',
            'echo %ARGS% | findstr /c:"--headless" >nul && (echo headless & exit /b 3)',
            'if "%MM_FAKE_STAGE%"=="tnull" echo ERROR: Parameter "t" is null.',
            'if "%MM_FAKE_STAGE%"=="late" type "%MM_FAKE_LATE%"',
            'echo %ARGS% | findstr /c:"looks_wardrobe_stage_parts_smoke" >nul && echo looks_wardrobe_stage_parts_smoke: display Windows · stage art PriorityLoad thread job',
            'echo %ARGS% | findstr /c:"looks_wardrobe_stage_parts_smoke" >nul && echo looks_wardrobe_stage_parts_smoke OK',
            'echo %ARGS% | findstr /c:"wardrobe_smoke.gd" >nul && echo wardrobe_smoke OK',
            'echo %ARGS% | findstr /c:"wardrobe_touch_smoke" >nul && echo wardrobe_touch_smoke OK',
            'exit /b 0',
            ':flood',
            'powershell -NoProfile -Command "$s = ''x'' * 1048576; while ($true) { [Console]::Out.WriteLine($s) }"',
            'exit /b 0',
            ':hang',
            'powershell -NoProfile -Command "Start-Sleep 120"',
            'exit /b 0'
        )
        [IO.File]::WriteAllText($fake, ($cmdLines -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
        # 10 MB izlaza, pa t is null: ispod capa, a iza prva 4 MB koja ocjena čita u memoriju.
        $env:MM_FAKE_LATE = Join-Path $tmp "late_output.txt"
        $lw = New-Object IO.StreamWriter($env:MM_FAKE_LATE)
        try { $mb = 'x' * 1048575; for ($i = 0; $i -lt 10; $i++) { $lw.WriteLine($mb) }; $lw.WriteLine('ERROR: Parameter "t" is null.') } finally { $lw.Dispose() }
        function Invoke-Stage([string]$mode, [string[]]$extra = @()) {
            $env:MM_FAKE_STAGE = $mode
            # Lažni Godot ne čeka čuvara laptopa (env MM_GODOT_GATE agenata).
            $gateEnv = $env:MM_GODOT_GATE; Remove-Item Env:\MM_GODOT_GATE -ErrorAction SilentlyContinue
            # Folder kruga (New-SmokeRunRoot, TEMP) ide u folder ovog testa: padovi ostave log, a on se briše na kraju.
            $tmpEnv = $env:TMP; $tempEnv = $env:TEMP; $env:TMP = $tmp; $env:TEMP = $tmp
            try {
                $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $stageScript -GameDir $sg -GodotExe $fake @extra 2>&1 | Out-String
                return [pscustomobject]@{ Code = $LASTEXITCODE; Out = $out }
            } finally {
                Remove-Item Env:\MM_FAKE_STAGE -ErrorAction SilentlyContinue
                if ($gateEnv) { $env:MM_GODOT_GATE = $gateEnv }
                $env:TMP = $tmpEnv; $env:TEMP = $tempEnv
            }
        }
        function Get-OwnGodotCount { @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'Start-Sleep 120|1048576' }).Count }

        $r = Invoke-Stage "ok"
        Check ($r.Code -eq 0 -and $r.Out -match '3/3 OK') "PROLAZI: 3 smokea, opengl3 u prozoru van ekrana, Dummy zvuk, bez --headless (lažni Godot provjeri argumente)"
        $r = Invoke-Stage "tnull"
        Check ($r.Code -eq 1 -and $r.Out -match 'FAIL looks_wardrobe_stage_parts_smoke.*is null' -and $r.Out -match '0/3 OK') "PADA: t is null u izlazu Godota obori sva 3"
        $r = Invoke-Stage "ok" @("-Repeat", "2")
        Check ($r.Code -eq 0 -and $r.Out -match '6/6 OK') "PROLAZI: -Repeat 2 pusti svaki smoke po dva puta"
        $r = Invoke-Stage "late" @("-Smokes", "wardrobe_smoke")
        Check ($r.Code -eq 1 -and $r.Out -match 'FAIL wardrobe_smoke.*is null') "PADA: t is null poslije 10 MB izlaza (ispod capa) - greška se traži kroz cijeli log"
        Remove-Item Env:\MM_FAKE_LATE -ErrorAction SilentlyContinue
        Remove-Item (Join-Path $sg "scripts\dev\wardrobe_touch_smoke.gd")
        $r = Invoke-Stage "ok"
        Check ($r.Code -eq 1 -and $r.Out -match 'FAIL wardrobe_touch_smoke - nema') "PADA: smoke koji fali u buildu (stari kod bez Garderobe)"
        $t0 = Get-Date
        $r = Invoke-Stage "flood" @("-Smokes", "wardrobe_smoke", "-CapMB", "5")
        $sec = ((Get-Date) - $t0).TotalSeconds
        Check ($r.Code -eq 1 -and $r.Out -match 'preko 5 MB' -and $sec -lt 60) "PADA: izlaz preko capa (5 MB) - proces ubijen za $([int]$sec) s, ne čeka kraj"
        $r = Invoke-Stage "hang" @("-Smokes", "wardrobe_smoke", "-TimeoutSec", "4")
        Check ($r.Code -eq 1 -and $r.Out -match 'timeout') "PADA: Godot koji visi - timeout"
        Start-Sleep -Seconds 1
        Check ((Get-OwnGodotCount) -eq 0) "poslije capa i timeouta ne ostaje nijedan proces lažnog Godota (cijelo stablo ubijeno)"
    }

    if ($Only -in @("all", "workers")) {
        Section "smoke-all: broj radnika po slobodnom RAM-u (katalog #526)"
        . (Join-Path $From "godot-lib.ps1")
        # Pravilo bez procesa: -Workers N > env MM_SMOKE_WORKERS > auto floor((MB - 400) / 600), 1-4.
        $pw = { param($r, $e, $f) (Get-SmokeWorkerPlan -Requested $r -EnvValue $e -FreeMB $f) }
        $p = & $pw 0 "" 700;   Check ($p.Workers -eq 1 -and $p.Source -eq "auto") "auto: 700 MB slobodno -> 1 radnik (Docker drži RAM)"
        $p = & $pw 0 "" 1600;  Check ($p.Workers -eq 2) "auto: 1600 MB -> 2"
        $p = & $pw 0 "" 2800;  Check ($p.Workers -eq 4) "auto: 2800 MB -> 4"
        $p = & $pw 0 "" 16000; Check ($p.Workers -eq 4) "auto: 16 GB -> najviše 4"
        $p = & $pw 0 "" -1;    Check ($p.Workers -eq 1) "auto: RAM nepoznat -> 1"
        $p = & $pw 0 "1" 16000; Check ($p.Workers -eq 1 -and $p.Source -eq "env") "env MM_SMOKE_WORKERS=1 ima prednost pred autom"
        $p = & $pw 0 "abc" 1600; Check ($p.Workers -eq 2 -and $p.Source -eq "auto") "env koji nije broj -> auto"
        $p = & $pw 1 "4" 16000; Check ($p.Workers -eq 1 -and $p.Source -eq "param") "-Workers 1 (retry kapije) pobijedi env 4"

        # Prava smoke-all.ps1 i godot-lib.ps1 u lažnom repou, lažni Godot (.cmd) koji javi OK za sva 3 smokea.
        $wr = Join-Path $tmp "workers_repo"
        New-Item -ItemType Directory -Force (Join-Path $wr "scripts") | Out-Null
        Copy-Item (Join-Path $From "smoke-all.ps1") (Join-Path $wr "scripts")
        Copy-Item (Join-Path $From "godot-lib.ps1") (Join-Path $wr "scripts")
        foreach ($s in "wa_smoke", "wb_smoke", "wc_smoke") { Write-File (Join-Path $wr "game\scripts\dev\$s.gd") "extends SceneTree" }
        $wfake = Join-Path $tmp "fake_smoke_godot.cmd"
        $wLines = @('@echo off', 'echo wa_smoke OK', 'echo wb_smoke OK', 'echo wc_smoke OK', 'exit /b 0')
        [IO.File]::WriteAllText($wfake, ($wLines -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
        function Invoke-SmokeAll([string]$envWorkers, [string[]]$extra = @()) {
            $old = $env:MM_SMOKE_WORKERS
            if ($envWorkers -ne "") { $env:MM_SMOKE_WORKERS = $envWorkers } else { Remove-Item Env:\MM_SMOKE_WORKERS -ErrorAction SilentlyContinue }
            $env:GODOT_PATH = $wfake
            $tmpEnv = $env:TMP; $tempEnv = $env:TEMP; $env:TMP = $tmp; $env:TEMP = $tmp
            try {
                $out = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $wr "scripts\smoke-all.ps1") -CleanSave @extra 2>&1 | Out-String
                return [pscustomobject]@{ Code = $LASTEXITCODE; Out = $out }
            } finally {
                if ($null -ne $old) { $env:MM_SMOKE_WORKERS = $old } else { Remove-Item Env:\MM_SMOKE_WORKERS -ErrorAction SilentlyContinue }
                $env:GODOT_PATH = $envSaved["GODOT_PATH"]
                $env:TMP = $tmpEnv; $env:TEMP = $tempEnv
            }
        }
        $r = Invoke-SmokeAll "1"
        Check ($r.Code -eq 0 -and $r.Out -match 'smoke-all: workers = 1 \(MM_SMOKE_WORKERS=1\)' -and $r.Out -match '3 testova, 1 radnika' -and $r.Out -match '3/3 OK') "bez -Workers, env MM_SMOKE_WORKERS=1 -> 1 radnik (ispis linije, 3/3 OK)"
        $r = Invoke-SmokeAll "9"
        Check ($r.Code -eq 0 -and $r.Out -match 'workers = 3 \(MM_SMOKE_WORKERS=9, 3 smoke' -and $r.Out -match '3 testova, 3 radnika') "env 9 sa 3 smokea -> 3 radnika (ne više nego testova)"
        $r = Invoke-SmokeAll "4" @("-Workers", "1")
        Check ($r.Code -eq 0 -and $r.Out -match '3 testova, 1 radnika' -and $r.Out -notmatch 'smoke-all: workers') "-Workers 1 radi kao prije i uz env 4 (retry kapije)"
        $r = Invoke-SmokeAll ""
        $m = [regex]::Match($r.Out, 'smoke-all: workers auto = (\d+) \(free (-?\d+) MB')
        $autoOk = $false
        if ($m.Success) {
            $want = [math]::Min(3, (Get-SmokeWorkerPlan -EnvValue "" -FreeMB ([long]$m.Groups[2].Value)).Workers)
            $autoOk = ([int]$m.Groups[1].Value -eq $want) -and $r.Out -match "3 testova, $want radnika"
        }
        Check ($r.Code -eq 0 -and $autoOk) "bez -Workers i bez env: auto po slobodnom RAM-u ($(if ($m.Success) { "$($m.Groups[1].Value) radnik(a), $($m.Groups[2].Value) MB" } else { 'nema linije workers auto' }))"

        # Pozivaoci u kapiji: glavni krug bez -Workers (auto), ponavljanje palih s -Workers 1.
        $rc = Get-Content (Join-Path $From "release-check.ps1") -Raw
        $main = [regex]::Match($rc, '(?m)^\s*\$smokeOut = .*smoke-all\.ps1.*$').Value
        Check ($main -ne "" -and $main -notmatch '-Workers') "release-check: glavni smoke-all krug bez -Workers (auto)"
        Check ($rc -match '(?m)^\s*\$retryOut = .*smoke-all\.ps1"\) -CleanSave -Workers 1 ') "release-check: ponavljanje palih ostaje -Workers 1"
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

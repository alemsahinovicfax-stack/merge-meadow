# KAPIJA prije svakog uploada na Google Play (FIX-TEL 2026-11).
# Pravi AAB i pada na PRVOJ grešci. Upload ide samo kad na kraju piše "RELEASE OK".
# Zašto postoji: build 1.0.1 (code 10) je otišao na Play bez skinova i Nibbsa, s rasporedom
# za jedan omjer ekrana i skrolom koji ne radi prstom - ništa od toga se nije vidjelo u editoru.
#
#   .\scripts\release-check.ps1              # sve: testovi + testovi iz paketa + AAB
#   .\scripts\release-check.ps1 -Matrix      # + slike svih stranica na 6 omjera (otvara prozore)
#   .\scripts\release-check.ps1 -SkipSmokes  # samo za probu skripte - NE za pravi upload
#   .\scripts\release-check.ps1 -AllowPendingSounds  # PROBNI build (internal test) sa zvukovima "pending"
#
# Brze provjere na početku (prije ~20 min testova): verzija (N-31), project.godot, Aptabase ključ,
# zvukovi "pending" (N-07), feature tagovi analitike u presetima (N-33), granice veličine (N-32).
#
# Koraci:
#   1. kopije SVG teksta + svg_source_smoke          (fajl koji export ne nosi)
#   2. GUT + svi smoke testovi (tvoj save, pali ponovo na čistom)  (regresije logike)
#   2b. smokeovi bine na PRAVOM rendereru (opengl3, prozor van ekrana; stage-render-smokes.ps1)
#      headless ne vrti put s niti koji telefon koristi za binu (review krug 10, N-73, N-74)
#   3. export paketa + smoke testovi IZ PAKETA       (radi u editoru, ne radi u buildu)
#   4. version code > zadnji u play-uploads.md i > svaki AAB iz drugog commita koji je već prošao
#      kapiju (release-history.json); ime verzije veće od prethodnog (N-31)
#      + project.godot ista verzija, Aptabase ključ postavljen (RET-01)
#   5. AAB + provjera sadržaja                        (SVG tekst, data JSON, bez test fajlova,
#      bez test tagova analitike (N-33), veličina: granica i rast (N-32, release-limits.json))
#   6. lista "provjeri rukom na telefonu"             (scripts\release\phone-checklist.ps1, N-30)
# Na RELEASE OK kapija dopiše AAB u docs\06-production\release-history.json (commitaj ga).

param(
    [switch]$Matrix,
    [switch]$SkipSmokes,
    # Review N-07: zvukovi s "pending" u data\audio\sounds.json (igra ih ne pušta, a idu u AAB) obaraju
    # kapiju. Ova zastavica ih pušta SAMO za probni build (internal test); takav AAB ne ide u produkciju.
    [switch]$AllowPendingSounds
)

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\godot-lib.ps1"
. "$PSScriptRoot\release\android-presets.ps1"
. "$PSScriptRoot\release\release-rules.ps1"
. "$PSScriptRoot\release\phone-checklist.ps1"

$repo = Get-RepoRoot
$gameDir = Get-GameDir
$started = Get-Date

function Step([string]$title) { Write-Host ""; Write-Host "=== $title ===" -ForegroundColor Cyan }
function Fail([string]$msg) { Write-Host ""; Write-Host "RELEASE BLOCKED: $msg" -ForegroundColor Red; exit 1 }
function Run([string]$script, [string[]]$scriptArgs = @()) {
    # Out-Host: ispis pod-skripte ide na ekran, a funkcija vraca SAMO exit kod.
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot $script) @scriptArgs | Out-Host
    return $LASTEXITCODE
}

# Smoke testovi koji se pokreću IZ PAKETA (ne čitaju ništa iz projekta na disku).
# (phone_playtest_smoke nije ovdje: cita export_presets.cfg, kojeg u paketu nema.)
$packSmokes = @("svg_source_smoke", "touch_scroll_smoke", "shop_open_smoke")

# Brze provjere na početku (prije ~20 min testova).
$presetsEarly = Get-Content (Join-Path $gameDir "export_presets.cfg") -Raw
# Verzija iz tri Android preseta po imenu (Debug, Release AAB, Release APK); mjerni "Android
# Phone Perf" ima svoj paket i code i ne ide na Play (review N-03). Na Play ide AAB.
try { $gateEarly = Get-GateAndroidPresetVersions $presetsEarly } catch { Fail $_.Exception.Message }
$aabEarly = $gateEarly | Where-Object { $_.Name -eq "Android Release AAB" }
$name = $aabEarly.VersionName
$code = $aabEarly.Code
# Analitika i ekran verzije čitaju project.godot (export_presets.cfg nije u paketu) - moraju se slagati.
$project = Get-Content (Join-Path $gameDir "project.godot") -Raw
$projName = ([regex]::Match($project, '(?m)^config/version="([^"]+)"')).Groups[1].Value
$projCode = ([regex]::Match($project, '(?m)^config/version_code=(\d+)')).Groups[1].Value
if ($projName -ne $name -or $projCode -ne "$code") { Fail "project.godot ima verziju '$projName' code '$projCode', a export '$name' code $code - izjednači config/version i config/version_code u project.godot." }
# RET-01: prvi produkcijski build mora imati analitiku (prve sedmice se ne mogu izmjeriti naknadno).
$analytics = Get-Content (Join-Path $gameDir "scripts\autoload\analytics.gd") -Raw
if (-not [regex]::IsMatch($analytics, '(?m)^const APP_KEY := "A-(EU|US)-[A-Za-z0-9]+"')) { Fail "Nema Aptabase ključa u scripts\autoload\analytics.gd (const APP_KEY) - build bez analitike ne ide na Play." }
# N-31: code veći od uploadanih i od AAB-ova koji su već prošli kapiju (iz drugog commita); ime veće.
$uploadsPath = Join-Path $repo "docs\06-production\play-uploads.md"
$historyPath = Join-Path $repo "docs\06-production\release-history.json"
$uploadsEarly = if (Test-Path $uploadsPath) { Get-PlayUploads (Get-Content $uploadsPath -Raw -Encoding UTF8) } else { @() }
try { $history = Read-ReleaseHistory $historyPath } catch { Fail "docs\06-production\release-history.json nije ispravan JSON: $($_.Exception.Message)" }
$commit = Get-GateCommit $repo
$ver = Test-ReleaseVersion $code $name $uploadsEarly $history $commit
if ($ver.Fail) { Fail $ver.Fail }
# N-07: zvuk s "pending" igra ne pušta, a ide u AAB; smoke ga ne traži. Pada, osim za probni build.
$soundsPath = Join-Path $gameDir "data\audio\sounds.json"
if (-not (Test-Path $soundsPath)) { Fail "Nema data\audio\sounds.json." }
$pendingSounds = Get-PendingSounds (Get-Content $soundsPath -Raw -Encoding UTF8)
if ($pendingSounds.Count -gt 0) {
    $pendingText = "$($pendingSounds.Count) zvukova s `"pending`" u data\audio\sounds.json: $($pendingSounds -join ', ')"
    if (-not $AllowPendingSounds) {
        Fail "$pendingText. Igra ih ne pušta, a idu u AAB (review N-07). Ugradi ih i obriši `"pending`" (redizajn, korak UZ), ili ih izbaci iz kataloga i iz igre (npr. ambijent ako ga vlasnik ne želi); za PROBNI build (internal test, ne produkcija): -AllowPendingSounds."
    }
    Write-Warning "PROBNI BUILD (-AllowPendingSounds): $pendingText. Ovaj AAB je samo za internal test, NE za produkciju."
}
# N-33: AAB bez test tagova analitike, release APK s test_apk (inače se proba broji kao igrač).
$featureProblems = Get-AnalyticsFeatureProblems $presetsEarly
if ($featureProblems.Count -gt 0) { Fail "Feature tagovi analitike u export_presets.cfg: $($featureProblems -join '; ')." }
# N-32: granice veličine AAB-a (fajl se čita sad, da pokvaren JSON padne prije testova).
try { $limits = Get-ReleaseLimits (Join-Path $PSScriptRoot "release\release-limits.json") } catch { Fail $_.Exception.Message }

# Stari AAB se brise na pocetku pravog prolaza: ako kapija padne, u folderu ne ostaje
# merge_meadow.aab od ranije koji izgleda kao da je prosao.
if (-not $SkipSmokes) {
    Remove-Item (Join-Path $gameDir "export\android\merge_meadow.aab") -Force -ErrorAction SilentlyContinue
}

Step "1/6 SVG tekst za export"
if ((Run "sync-svg-src.ps1") -ne 0) { Fail "sync-svg-src.ps1 nije uspio." }
if ((Run "smoke-all.ps1" @("-Filter", "svg_source", "-CleanSave")) -ne 0) { Fail "svg_source_smoke pada - skinovi / Nibbs ne bi postojali u buildu." }

Step "2/6 GUT + smoke testovi"
if ($SkipSmokes) {
    Write-Warning "Smoke testovi PRESKOČENI (-SkipSmokes) - ovaj prolaz ne vrijedi za upload."
} else {
    # GUT pise u user:// (test atomarnog savea) - na kopiju, ne na pravi save igraca.
    # finally: i poslije Ctrl+C terminal opet vidi pravi APPDATA (inace igra iz njega cita kopiju).
    $realAppData = $env:APPDATA
    $gutAppData = Join-Path ([IO.Path]::GetTempPath()) "mm_release_gut_appdata"
    # #304: folder ostaje izmedju krugova - bez brisanja drugi GUT krece sa saveom prvog.
    if (Test-Path $gutAppData) { Remove-Item -Recurse -Force $gutAppData }
    New-Item -ItemType Directory -Force (Join-Path $gutAppData "Godot\app_userdata\Merge Meadow") | Out-Null
    try {
        $env:APPDATA = $gutAppData
        $gutCode = Run "gut-run.ps1"
    } finally {
        $env:APPDATA = $realAppData
    }
    if ($gutCode -ne 0) { Fail "GUT testovi padaju." }
    # Smoke testovi zavise od savea (stanje 2026-11-11): dio trazi napredak igraca, dio cist
    # save. Zato dva prolaza: kopija tvog savea, pa samo pali jos jednom na cistom saveu.
    # Build obara samo test koji padne u OBA. Otvoren zadatak: testovi s vlastitim saveom.
    $smokeOut = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "smoke-all.ps1") 2>&1 | Out-String
    Write-Host $smokeOut
    if ($LASTEXITCODE -ne 0) {
        $failed = @([regex]::Matches($smokeOut, '(?m)^\s*FAIL\s+(\S+)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
        if ($failed.Count -eq 0) { Fail "smoke-all.ps1 je pao bez liste testova." }
        Write-Host "  Ponavljam na cistom saveu: $($failed -join ', ')"
        $filter = "^(" + ($failed -join "|") + ")$"
        # Jedan radnik (2026-12-22, P13): testovi s mjerenjem vremena (field_harvest_fast_tap,
        # field_ready_cue, fix_tel6) na laptopu s 4 jezgre padaju i na cistom saveu kad rade dva
        # Godota zajedno; sami prolaze. Ponavljanje treba da odvoji pravi pad od opterecenja.
        $retryOut = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "smoke-all.ps1") -CleanSave -Workers 1 -Filter $filter 2>&1 | Out-String
        Write-Host $retryOut
        if ($LASTEXITCODE -ne 0) {
            $still = @([regex]::Matches($retryOut, '(?m)^\s*FAIL\s+(\S+)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
            Fail "Smoke testovi padaju i s tvojim i s cistim saveom: $($still -join ', ')"
        }
        Write-Host "  Svi pali testovi prolaze na cistom saveu (zavise od savea, nisu regresija)."
    }
}

Step "2b/6 Bina na pravom rendereru (opengl3, prozor van ekrana)"
if ($SkipSmokes) {
    Write-Warning "Smokeovi bine PRESKOČENI (-SkipSmokes) - ovaj prolaz ne vrijedi za upload."
} else {
    # Review krug 10 (2027-01-02): GUT i smoke-all su headless, a tamo bina ide starim putem
    # (BackgroundLoad, dummy renderer). Put s niti (PriorityLoad: slike bine iz niti, atlas dijelova,
    # dijeljeni keš, N-73 / N-74) vrti se samo s pravim rendererom, kao na telefonu.
    if ((Run "stage-render-smokes.ps1") -ne 0) { Fail "Smokeovi bine padaju na pravom rendereru (opengl3): prazna bina, Parameter t is null ili pad Godota - na telefonu bi bina bila ista. Logovi: TEMP\mm_smokes_*." }
}

Step "3/6 Testovi iz exportovanog paketa"
$first = $true
foreach ($smoke in $packSmokes) {
    $packArgs = @("-Smoke", $smoke)
    if (-not $first) { $packArgs += "-NoExport" }
    $first = $false
    $out = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "phone-like-run.ps1") @packArgs 2>&1 | Out-String
    $spaced = $smoke -replace '_', ' '
    if ($out -notmatch ("(" + [regex]::Escape($smoke) + "|" + [regex]::Escape($spaced) + ") OK") -or $out -match "SCRIPT ERROR|Parse Error") {
        Write-Host $out
        Fail "$smoke pada kad se igra pokrene IZ PAKETA - na telefonu bi bilo isto."
    }
    Write-Host "  OK   $smoke (iz paketa)"
}

if ($Matrix) {
    Step "Slike na 6 omjera ekrana"
    [void](Run "screen-matrix.ps1")
    Write-Host "  Pregledaj slike prije uploada: $([IO.Path]::GetTempPath())mm_matrix"
}

Step "4/6 Version code"
$presets = Get-Content (Join-Path $gameDir "export_presets.cfg") -Raw
# Samo tri preseta po imenu (scripts\release\android-presets.ps1; proba: android-presets-test.ps1).
try { $gatePresets = Get-GateAndroidPresetVersions $presets } catch { Fail $_.Exception.Message }
$codes = @($gatePresets | ForEach-Object { $_.Code } | Sort-Object -Unique)
if ($codes.Count -ne 1) { Fail "Android preseti imaju različit version/code: $(($gatePresets | ForEach-Object { "$($_.Name) $($_.Code)" }) -join ', ')." }
$code = $codes[0]
$name = ($gatePresets | Where-Object { $_.Name -eq "Android Release AAB" }).VersionName
$uploadsNow = if (Test-Path $uploadsPath) { Get-PlayUploads (Get-Content $uploadsPath -Raw -Encoding UTF8) } else { @() }
$ver = Test-ReleaseVersion $code $name $uploadsNow $history $commit
if ($ver.Fail) { Fail $ver.Fail }
Write-Host "  $($ver.Line)"

Step "5/6 AAB + sadržaj"
# android-export.ps1 pravi AAB samo uz MM_RELEASE_GATE=1 (postavlja ga jedino ova skripta).
# Proba (-SkipSmokes) nije prosla testove, pa dobija -NoGate i ime ..._UNCHECKED.aab.
# finally: MM_RELEASE_GATE nestaje i kad export padne ili ga prekine Ctrl+C - inace bi rucni
# "android-export.ps1 -Preset Aab" iz istog terminala prosao kapiju bez ijednog testa.
if ($SkipSmokes) {
    $aabArgs = @("-Preset", "Aab", "-NoGate")
    $aab = Join-Path $gameDir "export\android\merge_meadow_UNCHECKED.aab"
} else {
    $aabArgs = @("-Preset", "Aab")
    $aab = Join-Path $gameDir "export\android\merge_meadow.aab"
}
try {
    if (-not $SkipSmokes) { $env:MM_RELEASE_GATE = "1" }
    $exportCode = Run "android-export.ps1" $aabArgs
} finally {
    Remove-Item Env:MM_RELEASE_GATE -ErrorAction SilentlyContinue
}
if ($exportCode -ne 0) { Fail "Export AAB-a nije uspio." }
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::OpenRead($aab)
try {
    $entries = @($zip.Entries | ForEach-Object { $_.FullName })
    $aabFeatures = Get-PackageCustomFeatures $zip
} finally { $zip.Dispose() }
$dataWant = @(Get-ChildItem (Join-Path $gameDir "data") -Filter "*.json" -File -Recurse | ForEach-Object {
    "data/" + $_.FullName.Substring((Join-Path $gameDir "data").Length + 1).Replace('\', '/') })
$missing = @($dataWant | Where-Object { $rel = $_; -not ($entries | Where-Object { $_.EndsWith("/assets/$rel") }) })
if ($missing.Count -gt 0) { Fail "U AAB-u fale data fajlovi: $($missing -join ', ')" }
$testFiles = @($entries | Where-Object { $_ -match '/assets/(test|addons/gut)/' })
if ($testFiles.Count -gt 0) { Fail "U AAB-u su test fajlovi ($($testFiles.Count), npr. $($testFiles[0])) - dopuni exclude_filter." }
# Build 21 (10f5): dev skripte i alati ne idu na Play (APK preset ih zadrzava za testove iz paketa).
$devFiles = @($entries | Where-Object { $_ -match '/assets/(scripts/dev|tools)/' })
if ($devFiles.Count -gt 0) { Fail "U AAB-u su dev skripte / alati ($($devFiles.Count), npr. $($devFiles[0])) - exclude_filter AAB preseta mora imati scripts/dev/* i tools/*." }
# Review N-33: paket za Play bez test tagova analitike - pravi igrači šalju kao release.
$badFeatures = @($aabFeatures | Where-Object { (Get-AnalyticsTestFeatures) -contains $_ })
if ($badFeatures.Count -gt 0) { Fail "AAB ima feature $($badFeatures -join ', ') (project.binary) - pravi igrači ne bi slali analitiku ili bi bili u Debug prikazu. custom_features preseta 'Android Release AAB' mora biti prazan." }
# Review N-32: granica veličine i rast naspram prethodnog builda (scripts\release\release-limits.json).
$aabBytes = (Get-Item $aab).Length
$size = Test-AabSize $aabBytes $limits $history $code
if ($size.Fail) { Fail $size.Fail }
if ($size.Warn) { Write-Warning $size.Warn }
Write-Host "  $($size.Line)"
# Build 21 (10f1, 10f4): Android mora znati da je ovo IGRA (Android 16 tableti postuju zakljucanu
# orijentaciju samo za igre) i Auto Backup mora biti ukljucen. AAB manifest je protobuf, pa se
# cita tekstualni spojeni manifest release varijante koji je Gradle upravo napisao.
$gradleOut = Join-Path $gameDir "android\build\build\intermediates"
# Najnoviji release manifest (Gradle ga ne prepise ako se ulazi nisu mijenjali - tada je i dalje tacan).
$manifests = @(Get-ChildItem $gradleOut -Recurse -Filter "AndroidManifest.xml" -File -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -match 'Release' -and (Get-Content $_.FullName -Raw) -match 'appCategory=' } |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1)
if ($manifests.Count -eq 0) { Fail "Ne nalazim spojeni Android manifest release builda u $gradleOut - ne mogu provjeriti kategoriju i backup." }
foreach ($m in $manifests) {
    $xml = Get-Content $m.FullName -Raw
    if ($xml -notmatch 'android:appCategory="game"') { Fail "Manifest $($m.FullName) nema appCategory=game - package/app_category=2 u export_presets.cfg." }
    if ($xml -notmatch 'android:allowBackup="true"') { Fail "Manifest $($m.FullName) nema allowBackup=true - user_data_backup/allow=true u export_presets.cfg." }
}
# Android pluginovi (scripts\release\android-plugins.ps1): nasa klasa i Googleova biblioteka u dexu,
# v2 meta-data u manifestu. Bez plugina igra radi, ali funkcija tiho nestane: update s Playa
# (build 22 P15), prozor za ocjenu (build 23 K1), Pipovi podsjetnici + dozvola za obavjestenja (build 24 G5).
. "$PSScriptRoot\release\android-plugins.ps1"
$pluginGaps = @(Get-AndroidPluginGaps -ManifestText (Get-Content $manifests[0].FullName -Raw) -PackagePath $aab)
if ($pluginGaps.Count -gt 0) { Fail "Android plugin nije u AAB-u ($($manifests[0].FullName)): $($pluginGaps -join '; ')" }
$pluginNames = ($ReleaseAndroidPlugins | ForEach-Object { $_.Name }) -join " + "
$mb = Format-Mb $aabBytes
Write-Host "  AAB $mb MB, data JSON $($dataWant.Count) / $($dataWant.Count), bez test fajlova i dev skripti; manifest: igra, Auto Backup; pluginovi $pluginNames (dex + manifest)"

Step "6/6 Provjeri rukom na telefonu (internal test, ~2 h 50 min; može u 3 dijela)"
# Lista je u scripts\release\phone-checklist.ps1 (N-30): prvo novo u ovom buildu, pa stare stavke.
# Dio za redizajn Shopa / Journala se pokaže tek kad je redizajn u kodu.
foreach ($sec in (Get-PhoneChecklist $gameDir)) {
    Write-Host ""
    Write-Host "  -- $($sec.Title) --"
    foreach ($item in $sec.Items) { Write-Host "  [ ] $item" }
}
Write-Host ""
Write-Host "Poslije uploada (Play Console):"
@(
    "Simboli za rusenja: Godot_native_debug_symbols.4.7.stable.template_release.android.zip s https://github.com/godotengine/godot/releases/tag/4.7-stable -> scripts\symbols-trim.ps1 -Zip <zip> -> App bundle explorer -> verzija -> Downloads -> Native debug symbols -> Upload",
    "Red u docs\06-production\play-uploads.md (datum, code, verzija, traka) i commit docs\06-production\release-history.json (kapija je upisala ovaj AAB)"
) | ForEach-Object { Write-Host "  [ ] $_" }

$mins = [math]::Round(((Get-Date) - $started).TotalMinutes, 1)
Write-Host ""
if ($SkipSmokes) {
    Write-Host "PROBA GOTOVA ($mins min) - smoke testovi su preskočeni, ovo NIJE dozvola za upload." -ForegroundColor Yellow
    exit 2
}
# N-31 / N-32: ovaj AAB ulazi u istoriju (code je zauzet za drugi commit; veličina za sljedeće poređenje).
$flags = @()
if ($AllowPendingSounds -and $pendingSounds.Count -gt 0) { $flags += "AllowPendingSounds" }
Add-ReleaseHistoryEntry $historyPath ([pscustomobject]@{
    date = (Get-Date -Format "yyyy-MM-dd"); code = $code; version = $name; bytes = $aabBytes
    sha256 = (Get-FileHash $aab -Algorithm SHA256).Hash; commit = $commit; flags = $flags; izvor = "release-check.ps1"
})
if ($flags -contains "AllowPendingSounds") {
    Write-Host "RELEASE OK - PROBNI BUILD (zvukovi `"pending`") - samo internal test, NE promoviši u produkciju: $aab (verzija $name, code $code, $mins min)" -ForegroundColor Yellow
} else {
    Write-Host "RELEASE OK - $aab (verzija $name, code $code, $mins min)" -ForegroundColor Green
}
Write-Host "Poslije uploada dodaj red u docs\06-production\play-uploads.md i commitaj docs\06-production\release-history.json."
exit 0

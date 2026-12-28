# KAPIJA prije svakog uploada na Google Play (FIX-TEL 2026-11).
# Pravi AAB i pada na PRVOJ grešci. Upload ide samo kad na kraju piše "RELEASE OK".
# Zašto postoji: build 1.0.1 (code 10) je otišao na Play bez skinova i Nibbsa, s rasporedom
# za jedan omjer ekrana i skrolom koji ne radi prstom - ništa od toga se nije vidjelo u editoru.
#
#   .\scripts\release-check.ps1              # sve: testovi + testovi iz paketa + AAB
#   .\scripts\release-check.ps1 -Matrix      # + slike svih stranica na 6 omjera (otvara prozore)
#   .\scripts\release-check.ps1 -SkipSmokes  # samo za probu skripte - NE za pravi upload
#
# Koraci:
#   1. kopije SVG teksta + svg_source_smoke          (fajl koji export ne nosi)
#   2. GUT + svi smoke testovi (tvoj save, pali ponovo na čistom)  (regresije logike)
#   3. export paketa + smoke testovi IZ PAKETA       (radi u editoru, ne radi u buildu)
#   4. version code > zadnji u play-uploads.md        (Play odbija isti code)
#      + project.godot ista verzija, Aptabase ključ postavljen (RET-01)
#   5. AAB + provjera sadržaja                        (SVG tekst, data JSON, bez test fajlova)
#   6. lista "provjeri rukom na telefonu"

param(
    [switch]$Matrix,
    [switch]$SkipSmokes
)

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\godot-lib.ps1"
. "$PSScriptRoot\release\android-presets.ps1"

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
    $realAppData = $env:APPDATA
    $gutAppData = Join-Path ([IO.Path]::GetTempPath()) "mm_release_gut_appdata"
    New-Item -ItemType Directory -Force (Join-Path $gutAppData "Godot\app_userdata\Merge Meadow") | Out-Null
    $env:APPDATA = $gutAppData
    $gutCode = Run "gut-run.ps1"
    $env:APPDATA = $realAppData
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
$uploads = Join-Path $repo "docs\06-production\play-uploads.md"
$lastCode = 0
if (Test-Path $uploads) {
    foreach ($m in [regex]::Matches((Get-Content $uploads -Raw), '(?m)^\|\s*\d{4}-\d{2}-\d{2}\s*\|\s*(\d+)\s*\|')) {
        $lastCode = [math]::Max($lastCode, [int]$m.Groups[1].Value)
    }
}
if ($code -le $lastCode) { Fail "version/code $code nije veći od zadnjeg uploadanog ($lastCode, docs\06-production\play-uploads.md). Podigni ga u export_presets.cfg (sva tri Android preseta: Debug, Release AAB, Release APK)." }
Write-Host "  verzija $name, code $code (zadnji uploadan: $lastCode)"

Step "5/6 AAB + sadržaj"
# android-export.ps1 pravi AAB samo uz MM_RELEASE_GATE=1 (postavlja ga jedino ova skripta).
# Proba (-SkipSmokes) nije prosla testove, pa dobija -NoGate i ime ..._UNCHECKED.aab.
if ($SkipSmokes) {
    $aabArgs = @("-Preset", "Aab", "-NoGate")
    $aab = Join-Path $gameDir "export\android\merge_meadow_UNCHECKED.aab"
} else {
    $aabArgs = @("-Preset", "Aab")
    $aab = Join-Path $gameDir "export\android\merge_meadow.aab"
    $env:MM_RELEASE_GATE = "1"
}
$exportCode = Run "android-export.ps1" $aabArgs
Remove-Item Env:MM_RELEASE_GATE -ErrorAction SilentlyContinue
if ($exportCode -ne 0) { Fail "Export AAB-a nije uspio." }
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::OpenRead($aab)
try { $entries = @($zip.Entries | ForEach-Object { $_.FullName }) } finally { $zip.Dispose() }
$dataWant = @(Get-ChildItem (Join-Path $gameDir "data") -Filter "*.json" -File -Recurse | ForEach-Object {
    "data/" + $_.FullName.Substring((Join-Path $gameDir "data").Length + 1).Replace('\', '/') })
$missing = @($dataWant | Where-Object { $rel = $_; -not ($entries | Where-Object { $_.EndsWith("/assets/$rel") }) })
if ($missing.Count -gt 0) { Fail "U AAB-u fale data fajlovi: $($missing -join ', ')" }
$testFiles = @($entries | Where-Object { $_ -match '/assets/(test|addons/gut)/' })
if ($testFiles.Count -gt 0) { Fail "U AAB-u su test fajlovi ($($testFiles.Count), npr. $($testFiles[0])) - dopuni exclude_filter." }
# Build 21 (10f5): dev skripte i alati ne idu na Play (APK preset ih zadrzava za testove iz paketa).
$devFiles = @($entries | Where-Object { $_ -match '/assets/(scripts/dev|tools)/' })
if ($devFiles.Count -gt 0) { Fail "U AAB-u su dev skripte / alati ($($devFiles.Count), npr. $($devFiles[0])) - exclude_filter AAB preseta mora imati scripts/dev/* i tools/*." }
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
# Build 22 P15: azuriranje s Playa (AppUpdate) radi samo ako je plugin u buildu - nasa klasa i
# Googleova biblioteka u dexu, v2 meta-data u manifestu. Bez njega igra radi, ali nikad ne pita za update.
# Build 23 K1: isto za Googleov prozor za ocjenu (InAppReview, addons/play_in_app_review).
foreach ($m in $manifests) {
    $mx = Get-Content $m.FullName -Raw
    if ($mx -notmatch 'org\.godotengine\.plugin\.v2\.PlayAppUpdate') { Fail "Manifest $($m.FullName) nema plugin PlayAppUpdate - je li addons/play_app_update ukljucen u project.godot (editor_plugins)?" }
    if ($mx -notmatch 'org\.godotengine\.plugin\.v2\.PlayInAppReview') { Fail "Manifest $($m.FullName) nema plugin PlayInAppReview - je li addons/play_in_app_review ukljucen u project.godot (editor_plugins)?" }
}
$dexWant = @("Lcom/mergemeadow/playappupdate/PlayAppUpdatePlugin;", "Lcom/google/android/play/core/appupdate/AppUpdateManagerFactory;",
    "Lcom/mergemeadow/playinappreview/PlayInAppReviewPlugin;", "Lcom/google/android/play/core/review/ReviewManagerFactory;")
$dexFound = @{}
$zip = [IO.Compression.ZipFile]::OpenRead($aab)
try {
    foreach ($e in @($zip.Entries | Where-Object { $_.FullName -match '^base/dex/classes\d*\.dex$' })) {
        $ms = New-Object IO.MemoryStream
        $es = $e.Open(); $es.CopyTo($ms); $es.Dispose()
        $text = [Text.Encoding]::GetEncoding(28591).GetString($ms.ToArray())
        foreach ($w in $dexWant) { if ($text.Contains($w)) { $dexFound[$w] = $true } }
    }
} finally { $zip.Dispose() }
$dexMissing = @($dexWant | Where-Object { -not $dexFound.ContainsKey($_) })
if ($dexMissing.Count -gt 0) { Fail "U AAB-u (dex) fali: $($dexMissing -join ', ') - plugin za azuriranje ili ocjenu nije u buildu (android-plugins/play_app_update/build.ps1, android-plugins/play_in_app_review/build.ps1)." }
$mb = [math]::Round((Get-Item $aab).Length / 1MB, 1)
Write-Host "  AAB $mb MB, data JSON $($dataWant.Count) / $($dataWant.Count), bez test fajlova i dev skripti; manifest: igra, Auto Backup; pluginovi PlayAppUpdate + PlayInAppReview (dex + manifest)"

Step "6/6 Provjeri rukom na telefonu (internal test, ~5 min)"
@(
    "Pokretanje: JEDAN krem ekran s 3D Pipom u okrugloj znacki dok se igra ne ucita - bez tamnog ekrana, bez druge slike (probaj i s tamnim modom telefona)",
    "Ikona na pocetnom ekranu je nova 3D (Pip s cvijetom); u Android temama (mono) silueta zeca",
    "Home polje: spreman cvijet ima sjaj i iskrice koje trepere i svakih par sekundi zaigra; berba ih gasi odmah; izdanak ih nema",
    "Kraj runa: predjen level -> dugme 'Next level'; predjen level 25 -> 'Play again'; pad -> 'Retry'",
    "Home: Pip je NOVI (rig), 'Looks' dolje desno, Basket desno ispod Boostova, Level Path do dna ekrana",
    "Home: s otvorenog Level Patha potez lijevo / desno mijenja stranicu; povratak na Home pokazuje polje",
    "Boosts: level 1 trazi 5 prvog ljubicastog cvijeta, level 2 10 drugog, level 3 i 4 zlatni (2 pa 5)",
    "Boosts: dugme je ljubicasto za ljubicasti cvijet, zlatno za zlatni; portret cvijeta je velik",
    "Update s builda 14 ili starijeg: igra krece od tutorijala (jednokratni reset); drugi put se NE resetuje",
    "Home: roza tacka (ceka sanduk) je na uglu Play dugmeta, ne lebdi nasred polja; nema je kad su sanduci uzeti",
    "Journal: poslije runde Arene NEW je samo na cvijecu koje je stvarno novo",
    "Run: potez lijevo / desno daje mekan zvuk (desno visi ton)",
    "Reduce motion ukljucen: nista ne odskace, ne trese se, Pip stoji; prelazi kraci",
    "Poslije runa odmah skrol u Campu (i Arena -> Camp) - bez zastoja",
    "Telefon s kamerom u sredini: brojac sjemena, Settings naslov i HUD runa ispod kamere",
    "Settings > Reset tutorial: lekcije run / Home / Camp (oba taba) / Arena se pokazu i cekaju potez",
    "Level Path: 25 kamenova, peti pojas Blitz 21-25, veliki sanduk i zastavica na 25; sanduci daju novo cvijece",
    "Run: level 20-25 traje 2:00; Endless je gusci (vise prepreka i pickupa) i Pace jace steze",
    "Ormar: skinovi cijeli u slicicama, katanac jasan; Ormar / Boosts / Basket ulaze bez trzaja",
    "Shop > Looks: skinovi se vide; skrol prstom preko kartica i dugmadi; tap kupuje / javlja 'Need N more coins'",
    "Run: coin / sjeme / prepreka reaguju na dodir GLAVE; nalet vjetra se osjeti; pauza > 3, 2, 1",
    "Run u novoj sezoni: pokupi sjeme > Journal odmah pokaze tu vrstu (tier 1, NEW)",
    "Arena: tapkaj vrecu dok sjemenke lete - bez stekanja; pilula 'N / 200'; runda stane na 200",
    "Arena: Muncher je brzi; T3 ga zaledi 1 s; prvi T2 neke vrste otkljuca tier 2 u Journalu",
    "Camp: lista i Trade bar do dna; klikci i drzi Trade - bez stekanja; prag sezone 40 / 45 / 50",
    "Journal: ulazak bez zastoja; skrol do dna - 'Loading' pa redovi",
    "Okreni kroz svih 5 tabova 3 puta - bez zastoja; zatvori i otvori igru - napredak je tu"
) | ForEach-Object { Write-Host "  [ ] $_" }
Write-Host ""
Write-Host "Poslije uploada (Play Console):"
@(
    "Simboli za rusenja: Godot_native_debug_symbols.4.7.stable.template_release.android.zip s https://github.com/godotengine/godot/releases/tag/4.7-stable -> scripts\symbols-trim.ps1 -Zip <zip> -> App bundle explorer -> verzija -> Downloads -> Native debug symbols -> Upload",
    "Red u docs\06-production\play-uploads.md"
) | ForEach-Object { Write-Host "  [ ] $_" }

$mins = [math]::Round(((Get-Date) - $started).TotalMinutes, 1)
Write-Host ""
if ($SkipSmokes) {
    Write-Host "PROBA GOTOVA ($mins min) - smoke testovi su preskočeni, ovo NIJE dozvola za upload." -ForegroundColor Yellow
    exit 2
}
Write-Host "RELEASE OK - $aab (verzija $name, code $code, $mins min)" -ForegroundColor Green
Write-Host "Poslije uploada dodaj red u docs\06-production\play-uploads.md."
exit 0

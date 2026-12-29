# Headless Android export (Gradle build) - debug APK, release APK (emulator) ili release AAB (Play).
# Primjeri:
#   .\scripts\android-export.ps1 -Preset Aab      -> game\export\android\merge_meadow.aab
#   .\scripts\android-export.ps1 -Preset Apk      -> game\export\android\merge_meadow_release.apk
#   .\scripts\android-export.ps1 -Preset Debug    -> game\merge_meadow_debug.apk
#   .\scripts\android-export.ps1 -Preset PhonePerf -> game\export\android\merge_meadow_phone_perf.apk
#       (debug APK, paket com.mergemeadow.game.perf, glavna = dev scena za mjerenje redizajna;
#        pokreće ga scripts\phone-perf-run.ps1 — nikad na Play)
# Release potpis: env GODOT_ANDROID_KEYSTORE_RELEASE_PATH/_USER/_PASSWORD, inače
# game\export_credentials\android_release.local.cfg (gitignore; pravi ga keystore korak, vidi credentials.local.md).

#
# AAB je ZAKLJUCAN iza kapije: -Preset Aab radi samo kad ga pozove scripts\release-check.ps1
# (ona postavi MM_RELEASE_GATE=1). Rucno, bez provjera:
#   .\scripts\android-export.ps1 -Preset Aab -NoGate  -> game\export\android\merge_meadow_UNCHECKED.aab
# Taj fajl NE ide na Play. Apk i Debug (emulator) nisu zakljucani.

param(
    [ValidateSet("Aab", "Apk", "Debug", "PhonePerf")]
    [string]$Preset = "Aab",
    [switch]$NoGate
)

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\godot-lib.ps1"
. "$PSScriptRoot\release\android-presets.ps1"

$repo = Get-RepoRoot
$gameDir = Get-GameDir

$presets = @{
    Aab   = @{ Name = "Android Release AAB"; Out = "export\android\merge_meadow.aab"; Release = $true }
    Apk   = @{ Name = "Android Release APK"; Out = "export\android\merge_meadow_release.apk"; Release = $true }
    Debug = @{ Name = "Android Debug"; Out = "merge_meadow_debug.apk"; Release = $false }
    PhonePerf = @{ Name = "Android Phone Perf"; Out = "export\android\merge_meadow_phone_perf.apk"; Release = $false }
}
$p = $presets[$Preset]
if ($Preset -eq "Aab") {
    # Prije bilo kakvog brisanja: odbijen poziv ne smije dirati postojeci AAB.
    if ($NoGate) {
        $p.Out = "export\android\merge_meadow_UNCHECKED.aab"
        Write-Warning "AAB BEZ KAPIJE (-NoGate): nista nije provjereno. Izlaz je merge_meadow_UNCHECKED.aab i NE ide na Play."
    } elseif ($env:MM_RELEASE_GATE -ne "1") {
        throw "AAB za Play se pravi samo kroz kapiju: .\scripts\release-check.ps1 (testovi + testovi iz paketa + version code + sadrzaj). Za probni AAB bez provjera: -Preset Aab -NoGate."
    }
}
$outPath = Join-Path $gameDir $p.Out
New-Item -ItemType Directory -Force (Split-Path $outPath -Parent) | Out-Null
if (Test-Path $outPath) { Remove-Item $outPath -Force }

# Keystore iz cfg ide u env tek za sam export (dolje, try/finally). Env koji je korisnik sam
# postavio skripta ne dira.
$keyEnv = @{}
if ($p.Release -and -not $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD) {
    $cfg = Join-Path $gameDir "export_credentials\android_release.local.cfg"
    if (-not (Test-Path $cfg)) { throw "Release keystore nije podešen: nema $cfg ni GODOT_ANDROID_KEYSTORE_RELEASE_* env." }
    $kv = @{}
    foreach ($line in Get-Content $cfg) {
        if ($line -match '^\s*([a-z_]+)\s*=\s*(.*)$') { $kv[$Matches[1]] = $Matches[2].Trim() }
    }
    $keyEnv["GODOT_ANDROID_KEYSTORE_RELEASE_PATH"] = $kv["path"]
    $keyEnv["GODOT_ANDROID_KEYSTORE_RELEASE_USER"] = $kv["user"]
    $keyEnv["GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD"] = $kv["password"]
}

if ($p.Release) {
    # Googleov test App ID u releaseu = test reklame. OK za internal test, ne za produkciju.
    # Plugin briše postavku kad je jednaka defaultu (test ID), pa "nema postavke" = test.
    $proj = Get-Content (Get-GameProjectPath) -Raw
    if ($proj -notmatch 'general/android/app_id="ca-app-pub-(?!3940256099942544)\d+~\d+"') {
        Write-Warning "AdMob App ID je još Googleov TEST ID (project.godot admob/general/android/app_id) - upiši produkcijski prije Play production releasea."
    }
}

# Kopije SVG teksta (.svgsrc) - bez njih telefon nema skinove ni Nibbsa (greske-katalog #63).
& "$PSScriptRoot\sync-svg-src.ps1"

$godot = Get-GodotConsoleExecutable
$mode = if ($p.Release) { "--export-release" } else { "--export-debug" }
# Template samo kad fali ili je za drugu verziju Godota: ponovna instalacija usred scana
# editora zna oboriti export (exit -1 bez poruke, katalog #55).
$buildVersion = Join-Path $gameDir "android\.build_version"
$installArgs = @()
if (-not (Test-Path $buildVersion) -or (Get-Content $buildVersion -Raw).Trim() -ne "4.7.stable") {
    $installArgs = @("--install-android-build-template")
}
$log = Join-Path $gameDir "export\android\export_$($Preset.ToLower()).log"
New-Item -ItemType Directory -Force (Split-Path $log -Parent) | Out-Null

# Dodatni Android resursi koje Godot ne pravi sam (game/android_res, npr. oštar splash u
# drawable-xxxhdpi; pravi ih make_app_icons.gd). Template je gitignore, pa se kopiraju prije
# svakog exporta. Svježa instalacija templatea ide u istom pozivu kao export - tada se resursi
# kopiraju poslije i export se ponovi.
$extraRes = Join-Path $gameDir "android_res"
$templateRes = Join-Path $gameDir "android\build\res"
function Copy-ExtraAndroidRes {
    Get-ChildItem $extraRes -Directory | ForEach-Object {
        $dst = Join-Path $templateRes $_.Name
        New-Item -ItemType Directory -Force $dst | Out-Null
        Copy-Item (Join-Path $_.FullName "*") $dst -Force
    }
}
function Invoke-GodotExport([string[]]$extraArgs) {
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    # --verbose: bez njega Godot ne ispiše Gradle izlaz, pa pad (exit -1) ostaje bez razloga u logu.
    & $godot --headless --verbose --path $gameDir @extraArgs $mode $p.Name $outPath 2>&1 |
        Tee-Object -FilePath $log | Where-Object { $_ -match 'ERROR|error:|FAILED|BUILD|savepack|Export' } | ForEach-Object { Write-Host "  $_" }
    $exitCode = $LASTEXITCODE
    $ErrorActionPreference = $prevEap
    return $exitCode
}

Write-Host "[android] $($p.Name) -> $outPath"
Write-Host "[android] Godot: $godot"
# Keystore i GRADLE_OPTS su u env samo dok traje export. finally ih vraca na staro i kad export
# padne ili ga prekine Ctrl+C - lozinka ne ostaje u terminalu iz kojeg je skripta pozvana.
$envBefore = @{}
foreach ($k in @(@($keyEnv.Keys) + "GRADLE_OPTS")) { $envBefore[$k] = [Environment]::GetEnvironmentVariable($k, "Process") }
try {
    foreach ($k in $keyEnv.Keys) { [Environment]::SetEnvironmentVariable($k, $keyEnv[$k], "Process") }
    # Gradle daemon naslijedi stdout pipe Godota, pa Godot console omotač nikad ne izađe i drži log
    # (sljedeći export: "file is being used by another process", exit -1). Bez daemona build traje
    # ~20 s duže, ali skripta se uredno završi.
    $env:GRADLE_OPTS = "-Dorg.gradle.daemon=false"
    if (Test-Path $templateRes) { Copy-ExtraAndroidRes }
    $code = Invoke-GodotExport $installArgs
    if ($code -eq 0 -and $installArgs.Count -gt 0) {
        Write-Host "[android] Template svježe instaliran - dodajem android_res i ponavljam export"
        Copy-ExtraAndroidRes
        if (Test-Path $outPath) { Remove-Item $outPath -Force }
        $code = Invoke-GodotExport @()
    }
} finally {
    foreach ($k in $envBefore.Keys) { [Environment]::SetEnvironmentVariable($k, $envBefore[$k], "Process") }
}

if ($code -ne 0 -or -not (Test-Path $outPath)) {
    throw "Export nije uspio (exit $code). Log: $log"
}
# Cuvar: paket mora nositi SVG tekst koji kod cita (SvgSource). Ako ga nema, build je neupotrebljiv.
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::OpenRead($outPath)
try {
    $svgSrc = @($zip.Entries | Where-Object { $_.FullName -like "*data/svg_src/*.svgsrc" }).Count
    # AAB čuva imena resursa; APK (release) ih skraćuje (res/pK.png), pa se tamo traži PNG 1152 px.
    if ($outPath.EndsWith(".aab")) {
        $sharpSplash = @($zip.Entries | Where-Object { $_.FullName -like "*res/drawable-xxxhdpi*/splash_icon.*" }).Count
    } else {
        $sharpSplash = 0
        foreach ($e in @($zip.Entries | Where-Object { $_.FullName -like "res/*.png" })) {
            $hs = $e.Open(); $hdr = New-Object byte[] 24; $null = $hs.Read($hdr, 0, 24); $hs.Dispose()
            $w = ([int]$hdr[16] -shl 24) -bor ([int]$hdr[17] -shl 16) -bor ([int]$hdr[18] -shl 8) -bor [int]$hdr[19]
            if ($w -eq 1152) { $sharpSplash++ }
        }
    }
    $phoneScene = @($zip.Entries | Where-Object { $_.FullName -like "*assets/scripts/dev/redesign_phone_bench.tscn*" }).Count
    $features = Get-PackageCustomFeatures $zip
    $cl = $zip.Entries | Where-Object { $_.FullName -like "*assets/_cl_" } | Select-Object -First 1
    $clText = ""
    if ($cl) {
        $ms = New-Object IO.MemoryStream
        $st = $cl.Open(); $st.CopyTo($ms); $st.Dispose()
        $clText = [Text.Encoding]::ASCII.GetString($ms.ToArray())
    }
} finally { $zip.Dispose() }
# Ekran pri pokretanju: samo Androidov splash dok se igra ne učita (bez Godotove druge slike),
# i oštra 3D značka (bez nje telefon razvuče mutnu 432 px sliku).
if ($sharpSplash -lt 1) {
    throw "Export nema oštar splash (res/drawable-xxxhdpi/splash_icon) - pokreni make_app_icons.gd i provjeri game\android_res."
}
if ($clText -notmatch "--disable_godot_splash") {
    throw "Export pokazuje dva ekrana pri pokretanju - splash_screen/disable_godot_boot_splash=true u export_presets.cfg."
}
Write-Host "[android] Splash: jedan ekran, oštra značka (xxxhdpi)"
if ($Preset -eq "PhonePerf") {
    # Dev scena mora biti u paketu i biti glavna (command_line/extra_args preseta 'Android Phone Perf').
    if ($phoneScene -lt 1) { throw "PhonePerf APK nema scripts/dev/redesign_phone_bench.tscn (exclude_filter preseta?)." }
    if ($clText -notmatch "redesign_phone_bench\.tscn") { throw "PhonePerf APK ne pokreće dev scenu - command_line/extra_args preseta 'Android Phone Perf'." }
    # Review N-08: bez feature-a phone_perf autoload Analytics šalje mjerenja na ključ igre.
    if ($features -notcontains "phone_perf") { throw "PhonePerf APK nema feature phone_perf (custom_features preseta 'Android Phone Perf') - analitika bi slala na ključ igre." }
    Write-Host "[android] PhonePerf: dev scena u paketu i glavna, feature phone_perf (bez analitike; paket com.mergemeadow.game.perf)"
} elseif ($phoneScene -gt 0 -and $outPath.EndsWith(".aab")) {
    throw "AAB sadrži dev scenu za mjerenje (scripts/dev/redesign_phone_bench.tscn) - exclude_filter AAB preseta mora imati scripts/dev/*."
}
if ($Preset -ne "PhonePerf" -and $features -contains "phone_perf") {
    throw "Preset $($p.Name) ima feature phone_perf - igra iz tog paketa ne bi slala analitiku (custom_features u export_presets.cfg)."
}
# Review N-33: release APK (emulator, proba) šalje analitiku kao isDebug, da se ne broji kao igrač;
# AAB za Play ne smije imati tag, inače bi pravi igrači otišli u Debug prikaz.
if ($Preset -eq "Apk" -and $features -notcontains "test_apk") {
    throw "Release APK nema feature test_apk (custom_features preseta 'Android Release APK') - instalacija s emulatora / probe bi se u analitici brojala kao igrač (review N-33)."
}
if ($Preset -ne "Apk" -and $features -contains "test_apk") {
    throw "Preset $($p.Name) ima feature test_apk - igra iz tog paketa bi slala analitiku kao Debug (custom_features u export_presets.cfg)."
}
if ($Preset -eq "Apk") { Write-Host "[android] Release APK: feature test_apk (analitika kao isDebug, ne broji se kao igrač)" }
$svgWant = @(Get-ChildItem (Join-Path $gameDir "data\svg_src") -Filter "*.svgsrc" -File -Recurse).Count
if ($svgSrc -lt $svgWant -or $svgWant -eq 0) {
    throw "Export nema SVG tekst: $svgSrc od $svgWant .svgsrc fajlova u paketu (include_filter *.svgsrc u export_presets.cfg)."
}
Write-Host "[android] SVG tekst u paketu: $svgSrc / $svgWant"
$mb = [math]::Round((Get-Item $outPath).Length / 1MB, 1)
Write-Host "[android] OK - $outPath ($mb MB). Log: $log"

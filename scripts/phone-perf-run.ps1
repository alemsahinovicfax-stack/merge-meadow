# Mjerenje redizajna NA TELEFONU (docs/04-experience/ui-redesign/fps-budzet-godot.md § 10.1 / § 14) — jedna komanda.
#
#   .\scripts\phone-perf-run.ps1                       # export + install + sve grupe + Merge Hint prvo otvaranje
#   .\scripts\phone-perf-run.ps1 -RunLaptop            # isto + ista mjerenja na laptopu -> tabela laptop -> telefon
#   .\scripts\phone-perf-run.ps1 -LaptopDir <Out od redesign-bench.ps1>   # poređenje s postojećim laptop mjerenjem
#   .\scripts\phone-perf-run.ps1 -ExportOnly           # samo APK (bez telefona)
#   .\scripts\phone-perf-run.ps1 -SkipExport -Groups "empty,hint" -HintColdReps 0
#   .\scripts\phone-perf-run.ps1 -DryRun                # suhi hod: bez exporta, adb-a i Godota; config.json
#                                                       # svakog pokretanja + plan u <Out>\phone, provjera APK-a
#
# Šta radi:
# 1. android-export.ps1 -Preset PhonePerf -> game\export\android\merge_meadow_phone_perf.apk
#    (debug APK; paket com.mergemeadow.game.perf, ime "MM Perf"; glavna scena je dev scena
#    scripts/dev/redesign_phone_bench.tscn). Pravu igru (com.mergemeadow.game) i njen save NE dira.
#    AAB nikad: ovaj APK ne ide na Play. Export čeka >= -MinFreeMB slobodnog RAM-a.
# 2. adb install; umjetnost redizajna (-ArtDir, kao redesign-bench.ps1) ide u user://phone_perf/art aplikacije.
# 3. Svaka grupa (-Groups) i svako prvo otvaranje Merge Hinta (-HintColdVariants x -HintColdReps,
#    MM_HINT_COLD=1) je svoje pokretanje aplikacije (svjež proces, kao na laptopu). VRAM kompresija pečenih
#    bina i pejzaža (§ 10.10, -VramModes; MM_VRAM: etc2 / astc na telefonu, s3tc / bptc na laptopu) isto,
#    jedan format po procesu, naizmjenično. Između pokretanja
#    pauza -CoolSec i čekanje da baterija padne ispod -MaxTempC (pregrijan telefon sam spušta takt).
# 4. Iz telefona: <tag>.csv (isti format kao laptop), <tag>.json, logcat <tag>.log, <tag>.load.csv
#    (CPU aplikacije % svih jezgri) i <tag>.phone.csv (temperatura baterije, thermal status).
# 5. Tabele: phone_report.md (telefon) i, uz -RunLaptop / -LaptopDir, compare.md (laptop -> telefon,
#    redesign_bench_report.py --runs-b) + Merge Hint prvo otvaranje po procesu.
#
# Telefon: USB debugging uključen, otključan, ekran upaljen; ne dirati dok ekran aplikacije ne pozeleni.
# Emulator ne koristiti (laptop 6 GB). release-check se ovdje ne pokreće i nije potreban: ništa ne ide na Play.
param(
    [string[]]$Groups = @("empty,list,popup,base", "empty,looks,hint", "empty,journal,base"),
    [string]$HintColdVariants = "cold_tap,prebuilt_drawn_lift",
    [int]$HintColdReps = 3,
    [string]$VramModes = "none,etc2,astc",
    [string]$LaptopVramModes = "none,s3tc,bptc",
    [int]$VramReps = 3,
    [string]$VramGroup = "looks_stage,looks_run,journal_detail_idle,list_focus",
    [string]$VramVariants = "baked2_crop,baked_shader,baked_hidden,shader_focus",
    [int]$Reps = 3,
    [string]$Secs = "1.0",
    [string]$Size = "1080x2400",
    [string]$Phase = "2",
    [string]$Variants = "",
    [string]$ArtDir = "",
    [string]$Out = "",
    [string]$LaptopDir = "",
    [switch]$RunLaptop,
    [string]$Serial = "",
    [switch]$SkipExport,
    [switch]$ExportOnly,
    [switch]$Shots,
    [switch]$Uninstall,
    [switch]$DryRun,
    [int]$MinFreeMB = 2560,
    [int]$CoolSec = 30,
    [int]$MaxTempC = 38,
    [int]$TimeoutSec = 3600
)
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\godot-lib.ps1"
. "$PSScriptRoot\release\android-presets.ps1"
$repo = Split-Path -Parent $PSScriptRoot
$game = Join-Path $repo "game"
$pkg = "com.mergemeadow.game.perf"
$launcher = "com.godot.game.GodotAppLauncher"
$apk = Join-Path $game "export\android\merge_meadow_phone_perf.apk"
$remoteTmp = "/data/local/tmp/mm_perf"
if ($Out -eq "") { $Out = Join-Path $env:TEMP ("mm_phone_perf\" + (Get-Date -Format "yyyyMMdd-HHmmss")) }
if ($ArtDir -eq "") { $ArtDir = Join-Path $repo "design\ui-redesign\art" }
$phoneOut = Join-Path $Out "phone"
New-Item -ItemType Directory -Force $phoneOut | Out-Null
$progress = Join-Path $Out "progress.txt"
function Log([string]$m) {
    $line = "$(Get-Date -Format o) $m"
    $line | Out-File $progress -Append -Encoding utf8
    Write-Host $m
}
function Get-FreeMB { [int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024) }
function ConvertTo-IntOr([object]$v, [int]$def) {
    $t = ("$v").Trim()
    if ($t -match "^\d+$") { return [int]$t }
    return $def
}

# ── 1. Export ────────────────────────────────────────────────────────────────
if (-not $SkipExport -and -not $DryRun) {
    $waited = 0
    while ((Get-FreeMB) -lt $MinFreeMB) {
        if ($waited -ge 900) { throw "Nema $MinFreeMB MB slobodnog RAM-a ni poslije 15 min (export + Gradle trebaju puno RAM-a)." }
        if ($waited % 60 -eq 0) { Log "čekam RAM: slobodno $(Get-FreeMB) MB, treba $MinFreeMB MB" }
        Start-Sleep -Seconds 5
        $waited += 5
    }
    Log "export: Android Phone Perf (debug APK) -> $apk"
    & "$PSScriptRoot\android-export.ps1" -Preset PhonePerf
    if (-not (Test-Path $apk)) { throw "Nema APK-a poslije exporta: $apk" }
}
if (-not (Test-Path $apk)) {
    if (-not $DryRun) { throw "Nema APK-a: $apk (pokreni bez -SkipExport)." }
    Write-Warning "suho: nema APK-a ($apk) - pravi pokretanje bez -DryRun / -SkipExport"
} else {
    Log "APK: $apk ($([math]::Round((Get-Item $apk).Length / 1MB, 1)) MB)"
    # Provjera sadržaja (kao android-export.ps1): dev scena u paketu i glavna scena u _cl_.
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($apk)
    try {
        $hasScene = @($zip.Entries | Where-Object { $_.FullName -like "assets/scripts/dev/redesign_phone_bench.tscn*" }).Count -gt 0
        $cl = $zip.Entries | Where-Object { $_.FullName -eq "assets/_cl_" } | Select-Object -First 1
        $clText = ""
        if ($cl) { $rd = New-Object IO.BinaryReader($cl.Open()); $clText = [Text.Encoding]::UTF8.GetString($rd.ReadBytes([int]$cl.Length)); $rd.Close() }
        $features = Get-PackageCustomFeatures $zip
    } finally { $zip.Dispose() }
    if (-not $hasScene -or $clText -notmatch "redesign_phone_bench\.tscn") { throw "APK nije PhonePerf build (nema dev scene ili nije glavna): $apk" }
    # Review N-08: bez phone_perf autoload Analytics šalje mjerenja na ključ igre.
    if ($features -notcontains "phone_perf") { throw "APK nema feature phone_perf - analitika bi slala na ključ igre (preset 'Android Phone Perf'): $apk" }
    # Feature sam ne dokazuje da kod u paketu zna za njega (.gdc je komprimovan): APK stariji od
    # zadnje izmjene analitike (npr. 12:12 2026-12-28, prije N-08) bi slao. Takav se pravi ponovo.
    $anaCt = ""
    try { $anaCt = "$(& git -C $repo log -1 --format=%ct -- game/scripts/analytics game/scripts/autoload/analytics.gd)".Trim() } catch { }
    if ($anaCt -match '^\d+$') {
        $anaTime = [DateTimeOffset]::FromUnixTimeSeconds([long]$anaCt).LocalDateTime
        $apkTime = (Get-Item $apk).LastWriteTime
        if ($apkTime -lt $anaTime) {
            $msg = "APK ($($apkTime.ToString('yyyy-MM-dd HH:mm'))) je stariji od zadnje izmjene analitike ($($anaTime.ToString('yyyy-MM-dd HH:mm'))) - pokreni bez -SkipExport"
            if ($DryRun) { Write-Warning "suho: $msg (pravo pokretanje ga odbija)" } else { throw $msg }
        }
    } else {
        Write-Warning "git ne daje vrijeme zadnje izmjene analitike - provjeri da je APK izgrađen poslije nje"
    }
    Log "APK: dev scena u paketu i glavna, feature phone_perf (bez analitike)"
}
if ($ExportOnly) { Log "ExportOnly: gotovo."; exit 0 }
if ($DryRun) {
    # Suho: bez adb-a. Funkcije telefona ostaju definisane, ali se ne zovu (Invoke-PhoneJob izađe poslije config.json).
    function Invoke-Adb { }
    function Invoke-Sh([string]$cmd) { }
    $artOk = Test-Path (Join-Path $ArtDir "season_cards")
    Log "suho: umjetnost $ArtDir $(if ($artOk) { '(ima season_cards)' } else { '(NEMA season_cards - telefon bi crtao rezervu)' })"
} else {

# ── adb ──────────────────────────────────────────────────────────────────────
$adb = Join-Path $env:LOCALAPPDATA "Android\Sdk\platform-tools\adb.exe"
if (-not (Test-Path $adb)) {
    $c = Get-Command adb -ErrorAction SilentlyContinue
    if ($c) { $adb = $c.Source } else { throw "Nema adb-a (Android SDK platform-tools)." }
}
$serialArgs = @()
if ($Serial -ne "") { $serialArgs = @("-s", $Serial) }

function Invoke-Adb {
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try { $o = & $adb @serialArgs @args 2>&1 | ForEach-Object { "$_" } }
    finally { $ErrorActionPreference = $prev }
    $script:adbExit = $LASTEXITCODE
    return $o
}
function Invoke-Sh([string]$cmd) { return Invoke-Adb shell $cmd }
## Fajl iz aplikacije (run-as) bajt po bajt — PowerShell preusmjeravanje bi pokvarilo UTF-8 / PNG.
function Save-AppFile([string]$remote, [string]$local) {
    $a = @($serialArgs + @("exec-out", "run-as", $pkg, "cat", $remote))
    $p = Start-Process -FilePath $adb -ArgumentList $a -NoNewWindow -Wait -PassThru `
        -RedirectStandardOutput $local -RedirectStandardError "$local.adberr"
    $ok = ($p.ExitCode -eq 0) -and (Test-Path $local) -and ((Get-Item $local).Length -gt 0)
    if ((Test-Path "$local.adberr") -and (Get-Item "$local.adberr").Length -eq 0) { Remove-Item "$local.adberr" -Force }
    return $ok
}

$devs = @(Invoke-Adb devices | Where-Object { $_ -match "^\S+\s+device$" } | ForEach-Object { ($_ -split "\s+")[0] })
if ($Serial -eq "") {
    if ($devs.Count -eq 0) { throw "Nijedan telefon na adb-u (USB debugging, kabl, 'Allow USB debugging')." }
    if ($devs.Count -gt 1) { throw "Više uređaja na adb-u ($($devs -join ', ')) - izaberi -Serial." }
    $serialArgs = @("-s", $devs[0])
    $Serial = $devs[0]
} elseif ($devs -notcontains $Serial) { throw "Uređaj $Serial nije na adb-u." }
if ((Invoke-Sh "getprop ro.kernel.qemu") -match "1") { Write-Warning "Ovo je emulator: brojevi ne vrijede za telefon (i laptop ima samo 6 GB RAM-a)." }

$model = "$(Invoke-Sh 'getprop ro.product.manufacturer') $(Invoke-Sh 'getprop ro.product.model')".Trim()
$android = "$(Invoke-Sh 'getprop ro.build.version.release')"
$soc = "$(Invoke-Sh 'getprop ro.soc.model') $(Invoke-Sh 'getprop ro.board.platform')".Trim()
$ncpu = ConvertTo-IntOr (Invoke-Sh 'ls -d /sys/devices/system/cpu/cpu[0-9]* | wc -l') 8
if ($ncpu -lt 1) { $ncpu = 8 }
$wm = "$(Invoke-Sh 'wm size') $(Invoke-Sh 'wm density')"
@("serial $Serial", "model $model", "android $android", "soc $soc", "cpus $ncpu", "screen $wm", "apk $apk",
  "apk_sha256 $((Get-FileHash $apk -Algorithm SHA256).Hash)", "groups $($Groups -join ' | ')",
  "hint_cold $HintColdVariants x $HintColdReps", "reps $Reps secs $Secs size $Size phase $Phase variants $Variants",
  "art $ArtDir") | Out-File (Join-Path $Out "device.txt") -Encoding utf8
Log "telefon: $model (Android $android, $soc, $ncpu jezgri), $wm"

# ── 2. Install + umjetnost ───────────────────────────────────────────────────
$inst = Invoke-Adb install -r -t $apk
if (($inst -join " ") -match "INSTALL_FAILED_UPDATE_INCOMPATIBLE|signatures do not match") {
    # Drugi debug ključ (drugi računar): briše se SAMO mjerni paket, nikad prava igra.
    Log "drugi potpis mjernog paketa - uklanjam $pkg i instaliram ponovo"
    Invoke-Adb uninstall $pkg | Out-Null
    $inst = Invoke-Adb install -r -t $apk
}
if (($inst -join " ") -notmatch "Success") { throw "adb install nije uspio: $($inst -join ' ')" }
Log "instaliran $pkg"
Invoke-Sh "am force-stop $pkg" | Out-Null

$artOk = $false
if (Test-Path (Join-Path $ArtDir "season_cards")) {
    $want = @(Get-ChildItem (Join-Path $ArtDir "season_cards") -File).Count
    Invoke-Sh "rm -rf $remoteTmp; mkdir -p $remoteTmp" | Out-Null
    Log "šaljem umjetnost redizajna ($ArtDir) na telefon"
    $r = Invoke-Adb push $ArtDir "$remoteTmp/art"
    if ($adbExit -ne 0) { throw "adb push umjetnosti nije uspio: $($r -join ' ')" }
    Invoke-Sh "run-as $pkg sh -c 'rm -rf files/phone_perf/art; mkdir -p files/phone_perf/out; cp -r $remoteTmp/art files/phone_perf/art'" | Out-Null
    $have = ConvertTo-IntOr (Invoke-Sh "run-as $pkg sh -c 'ls files/phone_perf/art/season_cards | wc -l'") -1
    $artOk = ($have -eq $want)
    if (-not $artOk) { Write-Warning "Umjetnost na telefonu: $have od $want fajlova u season_cards - bench crta rezervu (nije uporedivo s laptopom koji ima umjetnost)." }
} else {
    Write-Warning "Umjetnost redizajna nije u $ArtDir (grana ui-art) - telefon i laptop crtaju rezervu. Postavi -ArtDir."
    Invoke-Sh "run-as $pkg sh -c 'mkdir -p files/phone_perf/out'" | Out-Null
}
}  # kraj: nije -DryRun

# ── 3. Pokretanja ────────────────────────────────────────────────────────────
function Get-PhoneState([string]$tag) {
    $cmd = "echo BT; dumpsys battery | grep -m1 temperature; echo TS; dumpsys thermalservice 2>/dev/null | grep -m1 'Thermal Status'; " +
        "for p in `$(pidof $pkg); do echo PID `$p; run-as $pkg cat /proc/`$p/stat; done; echo DN; run-as $pkg cat files/phone_perf/out/$tag.done 2>/dev/null; echo END"
    $lines = @(Invoke-Sh $cmd)
    $st = @{ temp = [double]::NaN; thermal = ""; pid = ""; ticks = -1L; done = "" }
    $sec = ""
    foreach ($l in $lines) {
        $t = $l.Trim()
        if ($t -in @("BT", "TS", "DN", "END")) { $sec = $t; continue }
        if ($t -match "^PID (\d+)$") { if ($st.pid -eq "") { $st.pid = $Matches[1] }; continue }
        switch ($sec) {
            "BT" { if ($t -match "temperature:\s*(\d+)") { $st.temp = [double]$Matches[1] / 10.0 } }
            "TS" { if ($t -match "Status:\s*(\d+)") { $st.thermal = $Matches[1] } }
            "DN" { if ($t -match "^-?\d+$") { $st.done = $t } }
        }
        if ($t -match "^\d+ \(.*\) \S+ (.*)$" -and $st.ticks -lt 0) {
            # /proc/<pid>/stat: polja poslije imena; utime i stime su 14. i 15. polje (od 1).
            $f = $Matches[1] -split "\s+"
            # Ostatak počinje 4. poljem (ppid): utime = indeks 10, stime = indeks 11.
            if ($f.Count -gt 11) { $st.ticks = [long]$f[10] + [long]$f[11] }
        }
    }
    return $st
}

function Wait-Cool([string]$tag) {
    $st = Get-PhoneState $tag
    $w = 0
    while (-not [double]::IsNaN($st.temp) -and $st.temp -gt $MaxTempC -and $w -lt 900) {
        if ($w % 60 -eq 0) { Log "telefon je topao ($($st.temp) C > $MaxTempC C) - čekam da se ohladi" }
        Start-Sleep -Seconds 15
        $w += 15
        $st = Get-PhoneState $tag
    }
    return $st
}

function Wait-Resumed {
    for ($i = 0; $i -lt 60; $i++) {
        $a = (Invoke-Sh "dumpsys activity activities | grep -E 'mResumedActivity|topResumedActivity'") -join " "
        if ($a -match [regex]::Escape($pkg)) { return $true }
        if ($i -eq 5) { Log "aplikacija nije u prvom planu - otključaj telefon i ostavi ekran upaljen" }
        Start-Sleep -Seconds 2
    }
    return $false
}

function Invoke-PhoneJob([string]$tag, [hashtable]$envs) {
    $cfg = @{ tag = $tag; env = $envs } | ConvertTo-Json -Depth 4
    $local = Join-Path $phoneOut "$tag.config.json"
    [IO.File]::WriteAllText($local, $cfg, (New-Object Text.UTF8Encoding $false))
    if ($DryRun) {
        $sum = ($envs.Keys | Sort-Object | ForEach-Object { "$_=$($envs[$_])" }) -join " "
        Log "suho: $tag | $sum"
        return $true
    }
    Invoke-Adb push $local "$remoteTmp/config.json" | Out-Null
    Invoke-Sh "run-as $pkg sh -c 'mkdir -p files/phone_perf/out; rm -f files/phone_perf/out/$tag.*; cp $remoteTmp/config.json files/phone_perf/config.json'" | Out-Null
    Invoke-Sh "am force-stop $pkg" | Out-Null
    Start-Sleep -Seconds $CoolSec
    $st0 = Wait-Cool $tag
    Invoke-Sh "input keyevent KEYCODE_WAKEUP; wm dismiss-keyguard" | Out-Null
    Invoke-Adb logcat -c | Out-Null
    $log = Join-Path $phoneOut "$tag.log"
    $lc = Start-Process -FilePath $adb -ArgumentList @($serialArgs + @("logcat", "-v", "time", "-s", "godot:V", "AndroidRuntime:E", "DEBUG:F", "libc:F")) `
        -NoNewWindow -PassThru -RedirectStandardOutput $log -RedirectStandardError "$log.adberr"
    Log "START $tag (baterija $($st0.temp) C, thermal $($st0.thermal))"
    Invoke-Sh "am start -n $pkg/$launcher" | Out-Null
    $resumed = Wait-Resumed
    $load = Join-Path $phoneOut "$tag.load.csv"
    $therm = Join-Path $phoneOut "$tag.phone.csv"
    "unix,cpu_godot,other_godot" | Out-File $load -Encoding ascii
    "unix,battery_c,thermal_status,pid" | Out-File $therm -Encoding ascii
    $start = Get-Date
    $lastTicks = -1L
    $lastT = $start
    $code = ""
    $gone = 0
    while ($true) {
        Start-Sleep -Seconds 5
        $now = Get-Date
        $st = Get-PhoneState $tag
        $u = [math]::Round(([DateTimeOffset]$now).ToUnixTimeMilliseconds() / 1000.0, 2)
        "$u,$($st.temp),$($st.thermal),$($st.pid)" | Out-File $therm -Append -Encoding ascii
        if ($st.ticks -ge 0) {
            $dt = ($now - $lastT).TotalSeconds
            if ($lastTicks -ge 0 -and $dt -gt 0) {
                # USER_HZ = 100: tikovi / 100 = sekunde CPU-a; % svih jezgri (kao laptop: % cijele mašine).
                $cpu = [math]::Round(100.0 * (($st.ticks - $lastTicks) / 100.0) / $dt / $ncpu, 1)
                "$u,$cpu,0" | Out-File $load -Append -Encoding ascii
            }
            $lastTicks = $st.ticks
            $lastT = $now
        }
        if ($st.done -ne "") { $code = $st.done; break }
        if ($st.pid -eq "") { $gone++ } else { $gone = 0 }
        if ($gone -ge 3) { $code = "crash"; break }
        if (($now - $start).TotalSeconds -gt $TimeoutSec) { $code = "timeout"; break }
    }
    Start-Sleep -Seconds 2
    if (-not $lc.HasExited) { Stop-Process -Id $lc.Id -Force }   # samo logcat koji je ova skripta pokrenula
    if ((Test-Path "$log.adberr") -and (Get-Item "$log.adberr").Length -eq 0) { Remove-Item "$log.adberr" -Force }
    $okCsv = Save-AppFile "files/phone_perf/out/$tag.csv" (Join-Path $phoneOut "$tag.csv")
    $null = Save-AppFile "files/phone_perf/out/$tag.json" (Join-Path $phoneOut "$tag.json")
    if ($Shots) {
        $shotDir = Join-Path $phoneOut "shots"
        New-Item -ItemType Directory -Force $shotDir | Out-Null
        foreach ($n in @(Invoke-Sh "run-as $pkg ls files/phone_perf/out/shots_$tag")) {
            $n = $n.Trim()
            if ($n -like "*.png") { $null = Save-AppFile "files/phone_perf/out/shots_$tag/$n" (Join-Path $shotDir $n) }
        }
    }
    $st1 = Get-PhoneState $tag
    "TARGET_PID 0`nDEVICE $model`nRESUMED $resumed`nTEMP_START $($st0.temp)`nTEMP_END $($st1.temp)`nTHERMAL_START $($st0.thermal)`nTHERMAL_END $($st1.thermal)`nEXIT $code" |
        Out-File (Join-Path $phoneOut "$tag.log.meta") -Encoding utf8
    Invoke-Sh "am force-stop $pkg" | Out-Null
    Log "END $tag exit=$code csv=$okCsv (baterija $($st0.temp) -> $($st1.temp) C)"
    if (Test-Path $log) { Get-Content $log -Encoding UTF8 | Select-String "SUM |greške skripti|RB ERR|FATAL|AndroidRuntime" | ForEach-Object { "  " + $_.Line } }
    return ($okCsv -and $code -eq "0")
}

$base = @{ MM_REPS = "$Reps"; MM_SECS = $Secs; MM_SIZE = $Size; MM_PHASE = $Phase }
if ($artOk) { $base["MM_ART_DIR"] = "user://phone_perf/art" }
$phoneRuns = @()
$failed = 0
$n = 0
foreach ($g in $Groups) {
    $n++
    $tag = "{0:D2}_{1}" -f $n, ($g -replace ",", "+")
    $e = $base.Clone()
    $e["MM_ONLY"] = $g
    if ($Variants -ne "") { $e["MM_VARIANTS"] = $Variants }
    if ($Shots) { $e["MM_SHOTS"] = "user://phone_perf/out/shots_$tag" }
    if (-not (Invoke-PhoneJob $tag $e)) { $failed++ }
    $phoneRuns += (Join-Path $phoneOut $tag)
}
# Merge Hint prvo otvaranje: svaka varijanta u svom procesu, redoslijed se okreće po ponavljanju (A/B naizmjenično).
$hv = @($HintColdVariants -split "," | Where-Object { $_ -ne "" })
for ($r = 0; $r -lt $HintColdReps; $r++) {
    for ($i = 0; $i -lt $hv.Count; $i++) {
        $v = $hv[($i + $r) % $hv.Count]
        $n++
        $tag = "{0:D2}_hint_cold_{1}_r{2}" -f $n, $v, ($r + 1)
        $e = $base.Clone()
        $e["MM_ONLY"] = "hint_open"
        $e["MM_VARIANTS"] = $v
        $e["MM_REPS"] = "1"
        $e["MM_HINT_COLD"] = "1"
        if (-not (Invoke-PhoneJob $tag $e)) { $failed++ }
        $phoneRuns += (Join-Path $phoneOut $tag)
    }
}
# VRAM kompresija pečenih bina i pejzaža (§ 10.10): jedan format po procesu, redoslijed se okreće po ponavljanju.
$vm = @($VramModes -split "," | Where-Object { $_ -ne "" })
for ($r = 0; $r -lt $VramReps; $r++) {
    for ($i = 0; $i -lt $vm.Count; $i++) {
        $mode = $vm[($i + $r) % $vm.Count]
        $n++
        $tag = "{0:D2}_vram_{1}_r{2}" -f $n, $mode, ($r + 1)
        $e = $base.Clone()
        $e["MM_ONLY"] = $VramGroup
        $e["MM_VARIANTS"] = $VramVariants
        $e["MM_REPS"] = "1"
        if ($mode -ne "none") { $e["MM_VRAM"] = $mode }
        if (-not (Invoke-PhoneJob $tag $e)) { $failed++ }
        $phoneRuns += (Join-Path $phoneOut $tag)
    }
}
if ($DryRun) {
    Log "suho: $n pokretanja na telefonu, config.json u $phoneOut"
    if ($RunLaptop) { Log "suho: -RunLaptop preskočen (laptop otvara prozor van ekrana; pokreni bez -DryRun)" }
    Write-Host "PHONE PERF DRY RUN OK: $n pokretanja"
    exit 0
}
Invoke-Sh "rm -rf $remoteTmp" | Out-Null
if ($Uninstall) { Invoke-Adb uninstall $pkg | Out-Null; Log "uklonjen $pkg" }

# ── 4. Laptop (ista mjerenja, isti commit) ───────────────────────────────────
$laptopRuns = @()
## Laptop: svaki redesign-bench.ps1 poziv ima svoj APPDATA (hladan keš shadera, user://shader_cache). Telefon
## poslije prvog pokretanja ima topao keš, pa se laptop pozivima za Hint / VRAM kopira keš iz grupnog mjerenja.
function Copy-LaptopCache([string]$from, [string]$to) {
    $src = Join-Path $from "appdata\Godot\app_userdata\Merge Meadow"
    $dst = Join-Path $to "appdata\Godot\app_userdata\Merge Meadow"
    New-Item -ItemType Directory -Force $dst | Out-Null
    foreach ($c in @("shader_cache", "rb_cache")) {
        if ((Test-Path "$src\$c") -and -not (Test-Path "$dst\$c")) { Copy-Item -Recurse "$src\$c" "$dst\$c" }
    }
}
if ($RunLaptop) {
    $lapOut = Join-Path $Out "laptop"
    $prevPhase = $env:MM_PHASE
    try {
        $env:MM_PHASE = $Phase
        $la = @{ Groups = $Groups; Reps = $Reps; Secs = $Secs; Size = $Size; Out = $lapOut; ArtDir = $ArtDir }
        if ($Variants -ne "") { $la["Variants"] = $Variants }
        Log "laptop: redesign-bench.ps1 -> $lapOut"
        & "$PSScriptRoot\redesign-bench.ps1" @la | Out-Null
        $env:MM_HINT_COLD = "1"
        $k = 0
        for ($r = 0; $r -lt $HintColdReps; $r++) {
            for ($i = 0; $i -lt $hv.Count; $i++) {
                $v = $hv[($i + $r) % $hv.Count]
                $k++
                $d = Join-Path $lapOut ("hc_{0:D2}_{1}_r{2}" -f $k, $v, ($r + 1))
                Copy-LaptopCache $lapOut $d
                & "$PSScriptRoot\redesign-bench.ps1" -Groups "hint_open" -Variants $v -Reps 1 -Secs $Secs -Size $Size -Out $d -ArtDir $ArtDir | Out-Null
            }
        }
        Remove-Item Env:MM_HINT_COLD -ErrorAction SilentlyContinue
        $lvm = @($LaptopVramModes -split "," | Where-Object { $_ -ne "" })
        for ($r = 0; $r -lt $VramReps; $r++) {
            for ($i = 0; $i -lt $lvm.Count; $i++) {
                $mode = $lvm[($i + $r) % $lvm.Count]
                $k++
                $d = Join-Path $lapOut ("vram_{0:D2}_{1}_r{2}" -f $k, $mode, ($r + 1))
                Copy-LaptopCache $lapOut $d
                if ($mode -ne "none") { $env:MM_VRAM = $mode } else { Remove-Item Env:MM_VRAM -ErrorAction SilentlyContinue }
                & "$PSScriptRoot\redesign-bench.ps1" -Groups $VramGroup -Variants $VramVariants -Reps 1 -Secs $Secs -Size $Size -Out $d -ArtDir $ArtDir | Out-Null
            }
        }
    } finally {
        $env:MM_PHASE = $prevPhase
        Remove-Item Env:MM_HINT_COLD -ErrorAction SilentlyContinue
        Remove-Item Env:MM_VRAM -ErrorAction SilentlyContinue
    }
    $LaptopDir = $lapOut
}
if ($LaptopDir -ne "") {
    $laptopRuns = @(Get-ChildItem $LaptopDir -Recurse -Filter "*.csv" -File |
        Where-Object { $_.Name -notmatch "\.(load|phone)\.csv$" -and $_.Name -ne "perf.csv" -and $_.FullName -notmatch "\\appdata\\" } |
        ForEach-Object { $_.FullName.Substring(0, $_.FullName.Length - 4) })
}

# ── 5. Tabele ────────────────────────────────────────────────────────────────
$okRuns = @($phoneRuns | Where-Object { Test-Path "$_.csv" })
$report = Join-Path $PSScriptRoot "perf\redesign_bench_report.py"
if ($okRuns.Count -gt 0) {
    & python $report --runs @okRuns --out (Join-Path $Out "phone_report.md") --rows-out (Join-Path $Out "phone_rows.csv")
    if ($laptopRuns.Count -gt 0) {
        & python $report --runs @laptopRuns --runs-b @okRuns --labels laptop telefon --out (Join-Path $Out "compare.md")
    }
}
Write-Host "Rezultati: $Out"
if ($failed -gt 0 -or $okRuns.Count -lt $phoneRuns.Count) { Write-Host "PHONE PERF: $failed pokretanja nije prošlo"; exit 1 }
Write-Host "PHONE PERF OK"
exit 0

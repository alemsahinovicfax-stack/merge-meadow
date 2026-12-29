# Redesign FPS bench (docs/04-experience/ui-redesign/fps-budzet-godot.md) — tiho, jedan Godot odjednom.
#
#   .\scripts\redesign-bench.ps1                                  # sve: 3 grupe, 3 ponavljanja
#   .\scripts\redesign-bench.ps1 -Groups "empty,list_focus" -Shots
#   .\scripts\redesign-bench.ps1 -Check -Groups "journal"        # headless provjera (bez GPU-a)
#   .\scripts\redesign-bench.ps1 -Scene -Groups "empty,base"      # isto kroz dev scenu za telefon (krug 5:
#       redesign_phone_bench.tscn kao glavna scena, ista jezgra) - provjera da scena mjeri kao bench
#
# - APPDATA = prazna kopija pod -Out (pravi save se ne dira; bench sam postavi stanje igre)
# - --rendering-driver opengl3 --audio-driver Dummy, prozor van ekrana (-12000,-12000), bez zvuka
#   (bez -Check otvara prozor: od 2026-12-28 samo kad vlasnik dozvoli prozore; -Check je headless)
# - čeka >= -MinFreeMB slobodnog RAM-a; ne gasi nijedan Godot (ni vlasnikovu igru)
# - env MM_GODOT_GATE=<json s "ok_godot">: prije svakog Godota čeka ok_godot = true (čuvar laptopa);
#   run koji je ugašen izvana (bez završnog reda) ponovi do 2 puta. Stanje pri startu ide u <log>.meta
#   (red GATE). Vrijedi i za redesign-first-draw.ps1 i phone-perf-run.ps1 -RunLaptop (zovu ovu skriptu).
# - typeperf svake sekunde (CPU ukupno, GPU 3D po procesu, slobodan RAM) -> <Out>\perf.csv
#   + petlja: CPU bench procesa i broj drugih Godot procesa -> <Out>\NN_grupa.load.csv
# Izvještaj: python scripts\perf\redesign_bench_report.py --runs <Out>\01_... --out report.md
param(
    [string[]]$Groups = @("empty,list,popup,base", "empty,looks,hint", "empty,journal,base"),
    [int]$Reps = 3,
    [string]$Secs = "1.0",
    [string]$Size = "1080x2400",
    [string]$Variants = "",
    [string]$Out = "",
    [string]$ArtDir = "",
    [switch]$Shots,
    [switch]$Check,
    [switch]$Scene,
    [int]$CheckFrames = 26,
    [int]$MinFreeMB = 1024,
    [int]$TimeoutSec = 3600
)
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\godot-lib.ps1"
$repo = Split-Path -Parent $PSScriptRoot
$game = Join-Path $repo "game"
$godot = Get-GodotConsoleExecutable
if ($Out -eq "") { $Out = Join-Path $env:TEMP ("mm_redesign_bench\" + (Get-Date -Format "yyyyMMdd-HHmmss")) }
if ($ArtDir -eq "") { $ArtDir = Join-Path $repo "design\ui-redesign\art" }
if (-not (Test-Path $ArtDir)) { Write-Warning "Umjetnost redizajna nije u $ArtDir (grana ui-art) — postavi -ArtDir." }
New-Item -ItemType Directory -Force $Out | Out-Null
$appdata = Join-Path $Out "appdata"
New-Item -ItemType Directory -Force $appdata | Out-Null
$progress = Join-Path $Out "progress.txt"

function Get-FreeMB { [int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024) }

# Kapija (opciono, env MM_GODOT_GATE = putanja do JSON-a s "ok_godot"): prije svakog Godota čeka
# ok_godot = true, npr. stanje čuvara laptopa koji gasi Godot agenata kad se laptop pregrije ili je
# baterija pri kraju. Fajl se prepisuje svakih ~15 s, pa nečitljiv JSON znači „pokušaj ponovo".
# Vraća stanje (JSON tekst) za .meta, da se vidi opterećenje pri startu mjerenja.
$gateFile = "$env:MM_GODOT_GATE"
function Wait-GodotGate {
    if ($gateFile -eq "" -or -not (Test-Path $gateFile)) { return "" }
    $waited = 0
    while ($true) {
        $raw = ""
        try { $raw = (Get-Content $gateFile -Raw -ErrorAction Stop).Trim(); $st = $raw | ConvertFrom-Json } catch { $st = $null }
        if ($st -and $st.ok_godot -eq $true) { return $raw }
        if ($waited -ge 7200) { throw "Kapija $gateFile ne pušta Godot ni poslije 2 h: $raw" }
        if ($waited % 300 -eq 0) { "$(Get-Date -Format o) čekam kapiju ($gateFile): $raw" | Out-File $progress -Append -Encoding utf8 }
        Start-Sleep -Seconds 15
        $waited += 15
    }
}

function Invoke-BenchGodot([string]$Log, [string]$Script, [bool]$Headless, [string[]]$EnvPairs) {
    $gateState = Wait-GodotGate
    $waited = 0
    while ((Get-FreeMB) -lt $MinFreeMB) {
        if ($waited -ge 900) { throw "Nema $MinFreeMB MB slobodnog RAM-a ni poslije 15 min." }
        Start-Sleep -Seconds 5
        $waited += 5
    }
    $gargs = @("--path", $game, "--rendering-driver", "opengl3", "--audio-driver", "Dummy")
    if ($Headless) { $gargs += "--headless" } else { $gargs += @("--position", "-12000,-12000") }
    if ($Script.EndsWith(".tscn")) { $gargs += $Script } else { $gargs += @("-s", $Script) }
    $saved = @{}
    $pairs = @("APPDATA=$appdata") + $EnvPairs
    try {
        foreach ($kv in $pairs) {
            $i = $kv.IndexOf("=")
            if ($i -lt 1) { throw "Neispravan env par: $kv" }
            $k = $kv.Substring(0, $i)
            $saved[$k] = [Environment]::GetEnvironmentVariable($k)
            [Environment]::SetEnvironmentVariable($k, $kv.Substring($i + 1))
        }
        $p = Start-Process -FilePath $godot -PassThru -WindowStyle Hidden -RedirectStandardOutput $Log -RedirectStandardError "$Log.err" `
            -ArgumentList ($gargs | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } })
    } finally {
        foreach ($k in $saved.Keys) { [Environment]::SetEnvironmentVariable($k, $saved[$k]) }
    }
    $null = $p.Handle   # bez ovoga je ExitCode prazan poslije Start-Process -PassThru (PowerShell 5.1)
    $target = $p.Id
    for ($k = 0; $k -lt 30; $k++) {
        $ch = Get-CimInstance Win32_Process -Filter "ParentProcessId=$($p.Id)" | Where-Object { $_.Name -like "Godot*" } | Select-Object -First 1
        if ($ch) { $target = [int]$ch.ProcessId; break }
        Start-Sleep -Milliseconds 100
    }
    "TARGET_PID $target" | Out-File "$Log.meta" -Encoding utf8
    if ($gateState -ne "") { "GATE $gateState" | Out-File "$Log.meta" -Append -Encoding utf8 }
    $load = [System.IO.Path]::ChangeExtension($Log, ".load.csv")
    "unix,cpu_godot,other_godot" | Out-File $load -Encoding ascii
    $ncpu = [Environment]::ProcessorCount
    $start = Get-Date
    $lastCpu = 0.0
    $lastT = $start
    while (-not $p.HasExited) {
        Start-Sleep -Milliseconds 1000
        try {
            $now = Get-Date
            $pp = Get-Process -Id $target -ErrorAction SilentlyContinue
            $cpuG = 0.0
            if ($pp) {
                $c = $pp.TotalProcessorTime.TotalSeconds
                $dt = ($now - $lastT).TotalSeconds
                if ($dt -gt 0 -and $lastCpu -gt 0) { $cpuG = [math]::Round(100.0 * ($c - $lastCpu) / $dt / $ncpu, 1) }
                $lastCpu = $c
            }
            $lastT = $now
            $others = @(Get-Process | Where-Object { $_.ProcessName -like "Godot*" -and $_.Id -ne $target -and $_.Id -ne $p.Id }).Count
            $u = [math]::Round(([DateTimeOffset]$now).ToUnixTimeMilliseconds() / 1000.0, 2)
            "$u,$cpuG,$others" | Out-File $load -Append -Encoding ascii
        } catch {}
        if (((Get-Date) - $start).TotalSeconds -gt $TimeoutSec) {
            Stop-Process -Id $p.Id -Force   # samo proces koji je ova skripta pokrenula
            "TIMEOUT" | Out-File "$Log.meta" -Append -Encoding utf8
            break
        }
    }
    $p.WaitForExit()
    "EXIT $($p.ExitCode)" | Out-File "$Log.meta" -Append -Encoding utf8
    return $p.ExitCode
}

$tp = $null
if (-not $Check) {
    $tp = Start-Process -FilePath "typeperf.exe" -PassThru -WindowStyle Hidden -ArgumentList @(
        '"\Processor(_Total)\% Processor Time"', '"\GPU Engine(*engtype_3D)\Utilization Percentage"', '"\Memory\Available MBytes"',
        "-si", "1", "-f", "CSV", "-o", ('"' + (Join-Path $Out "perf.csv") + '"'), "-y")
}
$failed = 0
$n = 0
try {
    foreach ($g in $Groups) {
        $n++
        $name = "{0:D2}_{1}" -f $n, ($g -replace ",", "+")
        $log = Join-Path $Out "$name.log"
        $envs = @("MM_ONLY=$g", "MM_ART_DIR=$ArtDir")
        if ($Check) {
            $envs += "MM_CHECK_FRAMES=$CheckFrames"
            $script = "res://scripts/dev/redesign_bench_check.gd"
        } else {
            $envs += @("MM_REPS=$Reps", "MM_SECS=$Secs", "MM_SIZE=$Size", "MM_OUT=$(Join-Path $Out "$name.csv")")
            if ($Shots) { $envs += "MM_SHOTS=$(Join-Path $Out "shots")" }
            if ($Variants -ne "") { $envs += "MM_VARIANTS=$Variants" }
            $script = if ($Scene) { "res://scripts/dev/redesign_phone_bench.tscn" } else { "res://scripts/dev/redesign_bench.gd" }
        }
        "$(Get-Date -Format o) START $name" | Out-File $progress -Append -Encoding utf8
        $code = Invoke-BenchGodot $log $script ([bool]$Check) $envs
        # Uz kapiju: proces koji je ugašen izvana (čuvar) nema završni red runnera - čekaj kapiju i ponovi.
        $tries = 1
        while ($code -ne 0 -and $gateFile -ne "" -and $tries -lt 3 -and
               -not (Select-String -Path $log -Pattern "greške skripti/motora tokom mjerenja|REDESIGN BENCH CHECK" -Quiet)) {
            "$(Get-Date -Format o) RETRY $name (exit=$code bez završnog reda - proces prekinut izvana)" | Out-File $progress -Append -Encoding utf8
            Copy-Item $log "$log.try$tries" -Force
            $tries++
            $code = Invoke-BenchGodot $log $script ([bool]$Check) $envs
        }
        "$(Get-Date -Format o) END $name exit=$code" | Out-File $progress -Append -Encoding utf8
        if ($code -ne 0) { $failed++ }
        Get-Content $log | Select-String "^SUM |greške skripti|CHECK (FAIL|ERR)|REDESIGN BENCH CHECK" | ForEach-Object { $_.Line }
    }
} finally {
    if ($tp -ne $null -and -not $tp.HasExited) { Stop-Process -Id $tp.Id -Force }
}
Write-Host "Rezultati: $Out"
if ($failed -gt 0) { Write-Host "REDESIGN BENCH: $failed grupa nije prošlo"; exit 1 }
Write-Host "REDESIGN BENCH OK"
exit 0

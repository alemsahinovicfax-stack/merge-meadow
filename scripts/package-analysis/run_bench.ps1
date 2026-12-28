# Pokreće game/scripts/dev/startup_memory_bench.gd van ekrana, bez zvuka, s APPDATA kopijom (pravi save
# se ne dira); mjeri zid, CPU vrijeme Godot procesa, vrh RAM-a procesa (working set) i opterećenje
# CPU-a cijelog laptopa tokom mjerenja (druge sesije). Rezultati: $env:TEMP\mm_package_perf\perf_<Tag>.{log,json}.
#   .\scripts\package-analysis\run_bench.ps1 -Tag before_home -Stop home -Tex
#   .\scripts\package-analysis\run_bench.ps1 -Tag after -Shots        # Home, run, Arena + slike
#   .\scripts\package-analysis\run_bench.ps1 -Tag init -Stop init     # samo engine + autoloadi
# -Env "MM_X=1,MM_Y=2": dodatne varijable za bench (npr. A/B prekidači).
# -Script res://scripts/dev/hub_run_transition_bench.gd: druga bench skripta; -Resolution 540x960: veći prozor
# (van ekrana); -Movie putanja.avi: Godot Movie Maker snima prozor (30 fps, tiho).
# -Affinity 1: Godot proces (dijete omotača) samo na tim logičkim jezgrama (bit maska; 1 = jedna jezgra) —
# grubo „sporiji telefon" (krug 5, hub_loot_prewarm_bench).
# Pravilo: jedan Godot proces, samo kad je slobodno >= 1 GB RAM-a.
# _console.exe je omotač: pravi Godot je njegovo dijete (Win32_Process ParentProcessId) — CPU i RAM se
# čitaju s djeteta.
# Okolina: APPDATA, MM_STOP, MM_TEX, MM_OUT, MM_SHOTS i varijable iz -Env važe samo dok skripta radi. Na kraju
# (finally, i kad skripta pukne ili se prekine) dobiju staru vrijednost, a one kojih nije bilo se brišu. Inače
# bi terminal ostao na scratch APPDATA, pa bi sljedeća igra ili smoke iz njega pisali tamo (review N-04).
param([string]$Tag, [string]$Stop = "", [switch]$Tex, [switch]$Shots, [switch]$Headless, [switch]$Game,
      [int]$QuitAfter = 0, [int]$TimeoutSec = 900,
      [string]$Env = "", [string]$Out = "", [string]$Script = "res://scripts/dev/startup_memory_bench.gd",
      [string]$Resolution = "64x64", [string]$Movie = "", [int]$Affinity = 0,
      [string]$Wt = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path)
$sp = if ($Out) { $Out } else { Join-Path $env:TEMP "mm_package_perf" }
New-Item -ItemType Directory -Force $sp | Out-Null
. (Join-Path $Wt "scripts\godot-lib.ps1")
$godot = Get-GodotConsoleExecutable
$appdata = Join-Path $sp "appdata_$Tag"
if (Test-Path $appdata) { Remove-Item -Recurse -Force $appdata }
New-Item -ItemType Directory -Force $appdata | Out-Null
$extraEnv = [ordered]@{}
foreach ($kv in ($Env -split ',')) {
    if ($kv -match '^\s*([A-Z_0-9]+)=(.*)$') { $extraEnv[$Matches[1]] = $Matches[2] }
}
$savedEnv = @{}
foreach ($name in (@("APPDATA", "MM_STOP", "MM_TEX", "MM_OUT", "MM_SHOTS") + @($extraEnv.Keys))) {
    if (-not $savedEnv.ContainsKey($name)) {
        $savedEnv[$name] = [Environment]::GetEnvironmentVariable($name, "Process")
    }
}
try {
    $env:APPDATA = $appdata
    $env:MM_STOP = $Stop
    $env:MM_TEX = if ($Tex) { "1" } else { "" }
    $env:MM_OUT = Join-Path $sp "perf_$Tag.json"
    foreach ($name in $extraEnv.Keys) { Set-Item -Path "env:$name" -Value $extraEnv[$name] }
    if ($Shots) {
        $shotDir = Join-Path $sp "shots_$Tag"
        New-Item -ItemType Directory -Force $shotDir | Out-Null
        $env:MM_SHOTS = $shotDir
    } else { $env:MM_SHOTS = "" }
    $gargs = @("--rendering-driver", "opengl3", "--audio-driver", "Dummy", "--position", "-12000,-12000",
              "--resolution", $Resolution, "--path", "`"$Wt\game`"", "-s", $Script)
    if ($Movie) { $gargs = @("--write-movie", "`"$Movie`"", "--fixed-fps", "30") + $gargs }
    # -Game: prava igra (glavna scena = hub), bez bench skripte — za pravo vrijeme starta (bench skripta
    # sama prevodi pola koda prije autoloada). Igra se mora sama ugasiti (privremena oznaka) ili -QuitAfter N frejmova.
    if ($Game) {
        $gargs = @("--rendering-driver", "opengl3", "--audio-driver", "Dummy", "--position", "-12000,-12000",
                  "--resolution", "64x64", "--path", "`"$Wt\game`"")
        if ($QuitAfter -gt 0) { $gargs += @("--quit-after", "$QuitAfter") }
    }
    if ($Headless) { $gargs = @("--headless") + $gargs }
    $log = Join-Path $sp "perf_$Tag.log"
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $p = Start-Process -FilePath $godot -ArgumentList $gargs -NoNewWindow -PassThru `
        -RedirectStandardOutput $log -RedirectStandardError (Join-Path $sp "perf_$Tag.err")
    $null = $p.Handle
    $child = $null
    $load = New-Object System.Collections.Generic.List[double]
    $peakWs = 0
    while (-not $p.HasExited -and $sw.Elapsed.TotalSeconds -lt $TimeoutSec) {
        if ($null -eq $child) {
            $c = Get-CimInstance Win32_Process -Filter "ParentProcessId = $($p.Id)" -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -like "Godot*" } | Select-Object -First 1
            if ($c) {
                try { $child = Get-Process -Id $c.ProcessId -ErrorAction Stop; $null = $child.Handle } catch { $child = $null }
                if ($child -and $Affinity -gt 0) {
                    try { $child.ProcessorAffinity = [IntPtr]$Affinity; $child.Refresh(); "AFFINITY Godot $($child.Id) = $($child.ProcessorAffinity)" } catch { "AFFINITY nije postavljen: $_" }
                }
            }
        }
        if ($child -and -not $child.HasExited) {
            try { $child.Refresh(); if ($child.PeakWorkingSet64 -gt $peakWs) { $peakWs = $child.PeakWorkingSet64 } } catch {}
        }
        $cpu = Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'" -ErrorAction SilentlyContinue
        if ($cpu) { $load.Add([double]$cpu.PercentProcessorTime) }
        Start-Sleep -Milliseconds 700
    }
    $p.WaitForExit(5000) | Out-Null
    # Rok istekao (npr. bench zaglavio u fazi): ugasi SVOJ Godot (dijete pa omotač), inače ostane da vrti
    # CPU satima (2026-12-27: zaostali bench 2,5 h, katalog #129).
    $timedOut = -not $p.HasExited
    if ($timedOut) {
        if ($child -and -not $child.HasExited) { try { $child.Kill() } catch {} }
        try { $p.Kill() } catch {}
        $p.WaitForExit(5000) | Out-Null
        "RUN $Tag  ROK ISTEKAO ($TimeoutSec s) - Godot ugasen"
    }
    $sw.Stop()
    $cpuS = 0.0
    if ($child) { try { $cpuS = $child.TotalProcessorTime.TotalSeconds } catch {} }
    $avgLoad = if ($load.Count) { ($load | Measure-Object -Average).Average } else { -1 }
    $os = Get-CimInstance Win32_OperatingSystem
    "RUN $Tag  zid {0:N1} s  CPU Godot {1:N1} s  vrh RAM procesa {2:N0} MB  CPU laptopa prosjek {3:N0} %  slobodno RAM {4:N0} MB  exit {5}" -f `
        $sw.Elapsed.TotalSeconds, $cpuS, ($peakWs / 1MB), $avgLoad, ($os.FreePhysicalMemory / 1KB), $p.ExitCode
    $meta = @{ tag = $Tag; wall_s = $sw.Elapsed.TotalSeconds; cpu_s = $cpuS; peak_ws_mb = $peakWs / 1MB; host_load_pct = $avgLoad; env = $Env }
    $meta | ConvertTo-Json | Set-Content -Encoding utf8 (Join-Path $sp "perf_$Tag.meta.json")
    Get-Content $log | Select-String -Pattern "^(BOOTT|BOOT|MEM|FRAMES|TEX|  TEX|  SPIKE|  FONT|RUN|LOAD|RSTEX|  RSTEX|PHONE|TRANS|ATLAS|GLYPH|HUBBUILD|LOOTBUILD|PREWARM|ATTRIB|FONTKE|FONTNOVO|SLOW|LOOT |HUB |SUM )" | Select-Object -First 400 | ForEach-Object { $_.Line }
    Get-Content (Join-Path $sp "perf_$Tag.err"), $log | Select-String -Pattern "SCRIPT ERROR|Parse Error|Invalid call|Invalid access" | Select-Object -First 8 | ForEach-Object { $_.Line }
} finally {
    # Vrati okolinu pozivaoca (review N-04); $null briše varijablu koje prije nije bilo.
    foreach ($name in $savedEnv.Keys) { [Environment]::SetEnvironmentVariable($name, $savedEnv[$name], "Process") }
}

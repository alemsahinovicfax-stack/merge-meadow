# Pokreće game/scripts/dev/startup_memory_bench.gd van ekrana, bez zvuka, s APPDATA kopijom (pravi save
# se ne dira); mjeri zid i CPU vrijeme procesa. Rezultati: $env:TEMP\mm_package_perf\perf_<Tag>.{log,json}.
#   .\scripts\package-analysis\run_bench.ps1 -Tag before_home -Stop home -Tex
#   .\scripts\package-analysis\run_bench.ps1 -Tag after -Shots        # Home, run, Arena + slike
# Pravilo: jedan Godot proces, samo kad je slobodno >= 1 GB RAM-a.
# OTVORENO: CPU vrijeme je ~0 jer je _console.exe omotač (pravi exe je dijete); GUI exe direktno gubi stdout
# (godot-lib.ps1). Za CPU: naći dijete (Win32_Process ParentProcessId) i čitati njegov KernelModeTime+UserModeTime.
param([string]$Tag, [string]$Stop = "", [switch]$Tex, [switch]$Shots, [switch]$Headless,
      [string]$Wt = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path)
$sp = Join-Path $env:TEMP "mm_package_perf"
New-Item -ItemType Directory -Force $sp | Out-Null
. (Join-Path $Wt "scripts\godot-lib.ps1")
$godot = Get-GodotConsoleExecutable
$appdata = Join-Path $sp "appdata_$Tag"
if (Test-Path $appdata) { Remove-Item -Recurse -Force $appdata }
New-Item -ItemType Directory -Force $appdata | Out-Null
$env:APPDATA = $appdata
$env:MM_STOP = $Stop
$env:MM_TEX = if ($Tex) { "1" } else { "" }
$env:MM_OUT = Join-Path $sp "perf_$Tag.json"
if ($Shots) {
    $shots = Join-Path $sp "shots_$Tag"
    New-Item -ItemType Directory -Force $shots | Out-Null
    $env:MM_SHOTS = $shots
} else { $env:MM_SHOTS = "" }
$args = @("--rendering-driver", "opengl3", "--audio-driver", "Dummy", "--position", "-12000,-12000",
          "--resolution", "64x64", "--path", "`"$Wt\game`"", "-s", "res://scripts/dev/startup_memory_bench.gd")
if ($Headless) { $args = @("--headless") + $args }
$log = Join-Path $sp "perf_$Tag.log"
$sw = [Diagnostics.Stopwatch]::StartNew()
$p = Start-Process -FilePath $godot -ArgumentList $args -NoNewWindow -PassThru `
    -RedirectStandardOutput $log -RedirectStandardError (Join-Path $sp "perf_$Tag.err")
$null = $p.Handle
$p.WaitForExit(900000) | Out-Null
$sw.Stop()
$cpu = $p.TotalProcessorTime.TotalSeconds
"RUN $Tag  zid {0:N1} s  CPU {1:N1} s  exit {2}" -f $sw.Elapsed.TotalSeconds, $cpu, $p.ExitCode
Get-Content $log | Select-String -Pattern "^(BOOT|MEM|FRAMES|TEX|  TEX|  SPIKE|  FONT|RUN)" | Select-Object -First 120 | ForEach-Object { $_.Line }
Get-Content (Join-Path $sp "perf_$Tag.err"), $log | Select-String -Pattern "SCRIPT ERROR|Parse Error|Invalid call|Invalid access" | Select-Object -First 8 | ForEach-Object { $_.Line }

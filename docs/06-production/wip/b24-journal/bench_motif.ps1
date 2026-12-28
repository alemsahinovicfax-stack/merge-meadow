# Build 24 § 12.6: FPS A/B motiva plaćenih tema (premium_motif_bench.gd). Putanje ($wt, $scratch, $log) promijeni na svoje.
# Samo jedan ekran / više krugova: prije Godota postavi $env:MM_ONLY = "camp" (ili "home"), $env:MM_ROUNDS = "5", $env:MM_SEC = "15".
$ErrorActionPreference = "Stop"
$wt = "C:\Users\Alem\Desktop\Mobilna igra\.claude\worktrees\b24-journal-season-a60a0c"
. "$wt\scripts\godot-lib.ps1"
$godot = Get-GodotConsoleExecutable
$scratch = "C:\Users\Alem\AppData\Local\Temp\claude\s\577097424817\scratchpad\appdata_bench_motif"
if (Test-Path $scratch) { Remove-Item -Recurse -Force $scratch }
New-Item -ItemType Directory -Force $scratch | Out-Null
$env:APPDATA = $scratch
$log = "C:\Users\Alem\AppData\Local\Temp\claude\s\577097424817\scratchpad\bench_motif.log"
$prev = $ErrorActionPreference
$ErrorActionPreference = "Continue"
& $godot --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 --resolution 506x900 --path "$wt\game" -s res://scripts/dev/premium_motif_bench.gd *> $log
$ErrorActionPreference = $prev
Select-String -Path $log -Pattern "BENCH|SCRIPT ERROR|Parse Error" | ForEach-Object { $_.Line }

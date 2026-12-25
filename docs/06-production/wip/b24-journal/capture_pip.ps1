param([string]$Only = "", [string]$Script = "pip_field_life_capture.gd")
$ErrorActionPreference = "Stop"
$wt = "C:\Users\Alem\Desktop\Mobilna igra\.claude\worktrees\b24-journal-season-a60a0c"
. "$wt\scripts\godot-lib.ps1"
$godot = Get-GodotConsoleExecutable
$gameDir = Join-Path $wt "game"
$out = Join-Path $wt "docs\06-production\build-24\pip-polje-slike"
New-Item -ItemType Directory -Force $out | Out-Null
$matrix = [ordered]@{
    "16x9"   = @(1080, 1920)
    "20x9"   = @(1080, 2400)
    "tab4x3" = @(1440, 1920)
}
$scratch = "C:\Users\Alem\AppData\Local\Temp\claude\s\577097424817\scratchpad\appdata_capture_pip"
foreach ($tag in $matrix.Keys) {
    if ($Only -and $tag -ne $Only) { continue }
    if (Test-Path $scratch) { Remove-Item -Recurse -Force $scratch }
    New-Item -ItemType Directory -Force $scratch | Out-Null
    $env:APPDATA = $scratch
    $env:MM_OUT = $out
    $env:MM_TAG = $tag
    $w = $matrix[$tag][0]; $h = $matrix[$tag][1]
    $scale = [double]$env:MM_WIN_H / $h; if (-not $env:MM_WIN_H) { $scale = 900.0 / $h }
    $res = "{0}x{1}" -f [int]($w * $scale), [int]($h * $scale)
    Write-Host "[capture] $tag ($w x $h) window $res"
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    & $godot --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 --path $gameDir --resolution $res --script "res://scripts/dev/$Script" 2>&1 |
        Where-Object { $_ -match 'SCRIPT|captured|Parse|@ ' } | ForEach-Object { Write-Host "  $_" }
    $ErrorActionPreference = $prev
}
Write-Host "[capture] done: $out"

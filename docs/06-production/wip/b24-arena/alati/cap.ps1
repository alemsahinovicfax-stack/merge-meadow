param([string]$Tag = "run", [int]$TimeoutSec = 900, [switch]$NoWait, [Parameter(ValueFromRemainingArguments = $true)][string[]]$Rest)
# Headless Godot u worktreeu b24-arena: čeka resurse, APPDATA u scratch, --audio-driver Dummy, timeout.
$ErrorActionPreference = "Continue"
$scratch = "C:\Users\Alem\AppData\Local\Temp\claude\s\876434688425\scratchpad"
if (-not $NoWait) { & "$scratch\wait_godot.ps1" }
$appdata = "$scratch\appdata_$Tag"
if (Test-Path $appdata) { Remove-Item -Recurse -Force $appdata }
New-Item -ItemType Directory -Force "$appdata\Godot\app_userdata\Merge Meadow" | Out-Null
$godot = "C:\Users\Alem\Downloads\Godot_v4.7-stable_win64.exe\Godot_v4.7-stable_win64_console.exe"
$game = "C:\Users\Alem\Desktop\Mobilna igra\.claude\worktrees\b24-arena-c9892b\game"
$log = "$scratch\$Tag.log"
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $godot
$psi.Arguments = "--audio-driver Dummy --rendering-driver opengl3 --position -12000,-12000 --resolution 360x640 --path `"$game`" " + ($Rest -join " ")
$psi.UseShellExecute = $false
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.CreateNoWindow = $true
$psi.EnvironmentVariables["APPDATA"] = $appdata
$p = New-Object System.Diagnostics.Process
$p.StartInfo = $psi
[void]$p.Start()
$so = $p.StandardOutput.ReadToEndAsync(); $se = $p.StandardError.ReadToEndAsync()
Write-Host "[gd] $Tag pid $($p.Id): $($psi.Arguments)"
if (-not $p.WaitForExit($TimeoutSec * 1000)) { try { & taskkill /T /F /PID $p.Id | Out-Null } catch {}; Write-Host "[gd] TIMEOUT" }
$text = $so.Result + "`n" + $se.Result
Set-Content -Path $log -Value $text -Encoding utf8
Write-Host "[gd] exit $($p.ExitCode), log $log"

# Jedan Godot posao (smoke ili --import), bezbjedno za laptop s drugim sesijama:
#  - ceka kapiju cuvara (C:\Users\Alem\mm-watchdog\state.json: ok_godot = true, reserved_for prazan)
#    i >= 1400 MB slobodnog RAM-a (kao kapija; cuvar gasi agent Godote ispod 800 MB);
#  - ispis Godota ide DIREKTNO u fajl (cmd > log), nikad u memoriju; posao se ubija (taskkill /T)
#    kad log ili Godotov user://logs predje 50 MB ili istekne rok;
#  - svaki put prazan APPDATA (cist save), reduce_motion iskljucen kao u smoke-all;
#  - headless (= --audio-driver Dummy), bez prozora.
# Primjeri:
#   .\run_smoke.ps1 -Name run_pickups_smoke
#   .\run_smoke.ps1 -Name run_pickups_smoke -FrameDelayMs 80
#   .\run_smoke.ps1 -Import
param(
    [string]$Name = "",
    [int]$FrameDelayMs = 0,
    [switch]$Import,
    [int]$TimeoutSec = 600,
    [int]$MaxLogMB = 50,
    [string]$LogDir = "",
    [int]$GateWaitMin = 240
)
$ErrorActionPreference = "Stop"
$wt = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..\..")).Path
. (Join-Path $wt "scripts\godot-lib.ps1")
$godot = Get-GodotConsoleExecutable
$gameDir = Get-GameDir
$state = "C:\Users\Alem\mm-watchdog\state.json"
if (-not $LogDir) { $LogDir = Join-Path $env:TEMP "mm_b23h_runs" }
New-Item -ItemType Directory -Force $LogDir | Out-Null

function Test-Gate {
    $free = [int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024)
    $ok = $true; $why = ""
    if (Test-Path $state) {
        try {
            $s = Get-Content $state -Raw -Encoding utf8 | ConvertFrom-Json
            if (-not $s.ok_godot) { $ok = $false; $why = "ok_godot=false (agent_godot=$($s.agent_godot))" }
            if ($s.reserved_for) { $ok = $false; $why = "reserved_for=$($s.reserved_for)" }
        } catch { $ok = $false; $why = "state.json unreadable" }
    }
    if ($free -lt 1400) { $ok = $false; $why = "free RAM ${free} MB" }
    return @($ok, $why, $free)
}

$deadline = (Get-Date).AddMinutes($GateWaitMin)
$lastWhy = ""
while ($true) {
    $g = Test-Gate
    if ($g[0]) { break }
    if ((Get-Date) -gt $deadline) { "GATE GAVE UP after $GateWaitMin min: $($g[1])"; exit 3 }
    if ($g[1] -ne $lastWhy) { "gate closed: $($g[1]) $(Get-Date -Format HH:mm:ss)"; $lastWhy = $g[1] }
    Start-Sleep -Seconds 20
}

$tag = if ($Import) { "import" } else { $Name }
$stamp = Get-Date -Format "MMdd_HHmmss"
$log = Join-Path $LogDir "${tag}_fd${FrameDelayMs}_$stamp.log"
$appdata = Join-Path $env:TEMP "mm_b23h_appdata_$PID"
if (Test-Path $appdata) { Remove-Item -Recurse -Force $appdata }
$userDir = Join-Path $appdata "Godot\app_userdata\Merge Meadow"
New-Item -ItemType Directory -Force $userDir | Out-Null

$delayArg = if ($FrameDelayMs -gt 0) { "--frame-delay $FrameDelayMs " } else { "" }
if ($Import) {
    $gArgs = "--headless --rendering-driver opengl3 --path `"$gameDir`" --import"
} else {
    $gArgs = "--headless --rendering-driver opengl3 $delayArg--path `"$gameDir`" --script res://scripts/dev/$Name.gd"
}
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = "cmd.exe"
$psi.Arguments = "/d /c `"`"$godot`" $gArgs > `"$log`" 2>&1`""
$psi.UseShellExecute = $false
$psi.CreateNoWindow = $true
$psi.EnvironmentVariables["APPDATA"] = $appdata
$t0 = Get-Date
"start $tag delay=$FrameDelayMs free=$($g[2])MB at $(Get-Date -Format HH:mm:ss) log: $log"
$proc = [System.Diagnostics.Process]::Start($psi)
$killed = ""
while (-not $proc.HasExited) {
    Start-Sleep -Milliseconds 1000
    $mb = 0
    if (Test-Path $log) { $mb = (Get-Item $log).Length / 1MB }
    $glogs = Join-Path $userDir "logs"
    if (Test-Path $glogs) { $mb = [math]::Max($mb, ((Get-ChildItem $glogs -File | Measure-Object Length -Sum).Sum / 1MB)) }
    if ($mb -gt $MaxLogMB) { $killed = "log over $MaxLogMB MB" }
    elseif (((Get-Date) - $t0).TotalSeconds -gt $TimeoutSec) { $killed = "timeout $TimeoutSec s" }
    if ($killed) {
        & taskkill /PID $proc.Id /T /F 2>&1 | Out-Null
        $proc.WaitForExit(10000) | Out-Null
        break
    }
}
$proc.WaitForExit()
$code = $proc.ExitCode
$sec = [int]((Get-Date) - $t0).TotalSeconds
Remove-Item -Recurse -Force $appdata -ErrorAction SilentlyContinue

# Kratak sazetak (log se cita sa diska, ne drzi se u memoriji).
if ($Import) {
    $res = if ($killed) { "FAIL ($killed)" } elseif ($code -ne 0) { "FAIL (exit $code)" } else { "OK" }
    "  $res import (${sec}s)"
    exit $(if ($res -eq "OK") { 0 } else { 1 })
}
$spaced = $Name -replace '_', ' '
$okRe = "(" + [regex]::Escape($Name) + "|" + [regex]::Escape($spaced) + ") OK"
$okLine = Select-String -Path $log -Pattern $okRe -Quiet
$scriptErr = Select-String -Path $log -Pattern "SCRIPT ERROR|Parse Error" -Quiet
$ok = (-not $killed) -and $code -eq 0 -and $okLine -and (-not $scriptErr)
$why = if ($killed) { $killed } elseif ($code -ne 0) { "exit $code" } elseif ($scriptErr) { "script error" } elseif (-not $okLine) { "no OK line" } else { "" }
"  {0} {1} fd={2} ({3}s) {4}" -f ($(if ($ok) { "OK  " } else { "FAIL" })), $Name, $FrameDelayMs, $sec, $why
Select-String -Path $log -Pattern "SCRIPT ERROR|Parse Error|ERROR: |_smoke:|FAILED" | Select-Object -First 8 | ForEach-Object { "  > " + $_.Line.Trim() }
exit $(if ($ok) { 0 } else { 1 })

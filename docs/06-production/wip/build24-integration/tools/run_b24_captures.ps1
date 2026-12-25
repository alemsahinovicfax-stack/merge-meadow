$ErrorActionPreference = 'Continue'
. "C:\Users\Alem\Desktop\Mobilna igra\.claude\worktrees\quizzical-boyd-46890b\scripts\godot-lib.ps1"
$g = Get-GodotConsoleExecutable
$wt = "C:\Users\Alem\Desktop\Mobilna igra\.claude\worktrees\quizzical-boyd-46890b"
$sp = "C:\Users\Alem\AppData\Local\Temp\claude\s\278255353012\scratchpad"
$env:APPDATA = "$sp\appdata_b24"
$shots = "$wt\docs\06-production\build-24\integracija-slike"
New-Item -ItemType Directory -Force $shots | Out-Null
$env:MM_OUT = $shots

function Wait-Ram([string]$what) {
    $t0 = Get-Date
    while ($true) {
        $free = [math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 2)
        if ($free -ge 1.0) { "[$what] start with $free GB free after $([int]((Get-Date) - $t0).TotalSeconds) s"; return $true }
        if (((Get-Date) - $t0).TotalMinutes -gt 40) { "[$what] SKIP: RAM stayed under 1 GB for 40 min"; return $false }
        Start-Sleep -Seconds 15
    }
}

$runs = @(
    @{ tag = "analytics_v2_smoke"; headless = $true; script = "analytics_v2_smoke.gd" },
    @{ tag = "pip_16x9"; res = "506x900"; script = "build24_pip_gift_capture.gd" },
    @{ tag = "home_16x9"; res = "506x900"; script = "build24_home_capture.gd" },
    @{ tag = "home_19.5x9"; res = "415x900"; script = "build24_home_capture.gd" },
    @{ tag = "home_21x9"; res = "386x900"; script = "build24_home_capture.gd" }
)
foreach ($r in $runs) {
    if (-not (Wait-Ram $r.tag)) { continue }
    $env:MM_TAG = $r.tag
    $log = "$sp\cap_$($r.tag).log"
    if ($r.headless) {
        & $g --headless --audio-driver Dummy --path "$wt\game" -s "res://scripts/dev/$($r.script)" *> $log
    } else {
        & $g --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 --resolution $r.res --path "$wt\game" -s "res://scripts/dev/$($r.script)" *> $log
    }
    "== $($r.tag) exit $LASTEXITCODE"
    Select-String -Path $log -Pattern 'FAIL|OVERLAP|NOTE|reasons|tab \d dot|visible:|gift \+|after gift|idle variants|OK$|smoke:|SCRIPT ERROR|Parse Error|ERROR' | ForEach-Object { $_.Line }
}
"ALL DONE"

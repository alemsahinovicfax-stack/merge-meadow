# Jedan smoke, jedan Godot (headless, Dummy zvuk preko smoke-all), cist save, 1 radnik.
# Pravilo: Godot se pali tek kad je slobodno >= 1 GB RAM-a; inace ceka do 20 min pa odustane.
# Primjer: .\run_one.ps1 -Name journal_claim_smoke -FrameDelayMs 80
param([string]$Name, [int]$FrameDelayMs = 0, [string]$Log = "")
$wt = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..\..")).Path
$free = 0; $n = 0
for ($i = 0; $i -lt 80; $i++) {
    $free = [int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024)
    $n = (Get-Process -Name "Godot_v4.7-stable_win64" -ErrorAction SilentlyContinue | Measure-Object).Count
    if ($free -ge 1024) { break }
    "free=${free}MB godot=$n waiting"
    Start-Sleep -Seconds 15
}
if ($free -lt 1024) { "GAVE UP: free RAM stayed under 1 GB for 20 min"; exit 2 }
"start $Name delay=$FrameDelayMs free=${free}MB godot=$n at $(Get-Date -Format HH:mm:ss)"
Set-Location $wt
$out = & powershell -NoProfile -ExecutionPolicy Bypass -File "$wt\scripts\smoke-all.ps1" -CleanSave -Workers 1 -Filter "^$Name$" -FrameDelayMs $FrameDelayMs 2>&1 | Out-String
if ($Log) { $out | Set-Content -Encoding utf8 $Log }
($out -split "`n") | Select-String -Pattern "OK|FAIL|fail|ERROR|SCRIPT ERROR|Parse Error|log:" | Select-Object -Last 25 | ForEach-Object { $_.Line.TrimEnd() }
"end $(Get-Date -Format HH:mm:ss)"

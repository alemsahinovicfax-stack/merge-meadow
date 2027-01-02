# Jedan smoke N puta kroz scripts/smoke-all.ps1 (isti put kao pun krug integracije: godot.exe,
# -CleanSave -Workers 1), svaki put iza kapije cuvara. Broji "Parse Error" / "SCRIPT ERROR" u logu.
# smoke-all drzi ispis u memoriji — ovdje samo za JEDAN kratak smoke (log ~1 KB).
# Primjer: .\smoke_all_repeat.ps1 -Name arena_nav_lock_smoke -Count 6 -Env "MM_EXIT_DRAIN=0"
param(
    [string]$Name,
    [int]$Count = 5,
    [int]$FrameDelayMs = 0,
    [string[]]$Env = @(),
    [string]$Results = ""
)
$ErrorActionPreference = "Stop"
$wt = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..\..")).Path
$state = "C:\Users\Alem\mm-watchdog\state.json"
if (-not $Results) { $Results = Join-Path $env:TEMP "mm_b23h_results.txt" }
foreach ($kv in $Env) { $i = $kv.IndexOf("="); if ($i -gt 0) { Set-Item -Path ("env:" + $kv.Substring(0, $i)) -Value $kv.Substring($i + 1) } }
$tag = ($Env -join ",")
for ($n = 1; $n -le $Count; $n++) {
    $last = ""
    while ($true) {
        $free = [int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024)
        $ok = $free -ge 1400; $why = "free RAM ${free} MB"
        try {
            $s = Get-Content $state -Raw -Encoding utf8 | ConvertFrom-Json
            if (-not $s.ok_godot) { $ok = $false; $why = "ok_godot=false (agent_godot=$($s.agent_godot))" }
            if ($s.reserved_for) { $ok = $false; $why = "reserved_for=$($s.reserved_for)" }
        } catch { $ok = $false; $why = "state.json unreadable" }
        if ($ok) { break }
        if ($why -ne $last) { "gate closed: $why $(Get-Date -Format HH:mm:ss)"; $last = $why }
        Start-Sleep -Seconds 20
    }
    $t0 = Get-Date
    $out = & (Join-Path $wt "scripts\smoke-all.ps1") -Filter "^$Name$" -CleanSave -Workers 1 -FrameDelayMs $FrameDelayMs *>&1 | ForEach-Object { "$_" }
    $root = ($out | Where-Object { $_ -match "log: (.+)$" } | Select-Object -First 1) -replace '.*log: ', ''
    $log = Join-Path $root.Trim() "$Name.log"
    $pe = if (Test-Path $log) { @(Select-String -Path $log -Pattern "Parse Error|SCRIPT ERROR").Count } else { -1 }
    $okLine = if (Test-Path $log) { Select-String -Path $log -Pattern "$Name OK" -Quiet } else { $false }
    $sec = [int]((Get-Date) - $t0).TotalSeconds
    $res = if ($okLine -and $pe -eq 0) { "OK  " } else { "FAIL" }
    $why = if ($pe -gt 0) { "parse/script error x$pe" } elseif (-not $okLine) { "no OK line" } else { "" }
    $line = "  {0} {1} fd={2} ({3}s) {4} [smoke-all {5}]" -f $res, $Name, $FrameDelayMs, $sec, $why, $tag
    $line
    if ($pe -gt 0) { Select-String -Path $log -Pattern "Parse Error|Failed loading" | ForEach-Object { "  > " + $_.Line.Trim() } }
    "$(Get-Date -Format 'MM-dd HH:mm') inject=$(if ($tag) { $tag -replace '[=,]', '_' } else { '' }) $line" | Add-Content -Encoding utf8 $Results
}

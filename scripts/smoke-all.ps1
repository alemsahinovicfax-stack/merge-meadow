# Svi headless smoke testovi (game/scripts/dev/*_smoke.gd), paralelno.
# Svaki radnik ima svoj APPDATA (kopija user:// foldera) — pravi save se ne dira, pa je
# sigurno i prekinuti test koji visi. Settings u kopiji: reduce_motion = false (animacije rade).
#   .\scripts\smoke-all.ps1                 # svi; radnika po slobodnom RAM-u (1-4) ili env MM_SMOKE_WORKERS
#   .\scripts\smoke-all.ps1 -Filter iap     # samo oni čije ime sadrži "iap"
#   .\scripts\smoke-all.ps1 -Workers 2 -TimeoutSec 600   # tačno 2 radnika
#   .\scripts\smoke-all.ps1 -CleanSave       # prazan save (ne zavisi od tvog napretka)
#   .\scripts\smoke-all.ps1 -FrameDelayMs 80 # svaki frejm 80 ms duži: opterećen laptop bez pravog tereta
# Prolaz = exit 0 + "<ime> OK" u ispisu + nema "SCRIPT ERROR" / "Parse Error".

param(
    # 0 = auto (katalog #526): env MM_SMOKE_WORKERS, inače floor((slobodni MB - 400) / 600), 1-4.
    # -Workers N radi kao prije (retry kapije ide s -Workers 1).
    [int]$Workers = 0,
    [int]$TimeoutSec = 420,
    [string]$Filter = "",
    # Bez kopije pravog savea: testovi kreću od praznog user:// (kapija release-check.ps1).
    # S kopijom savea dio Camp testova zavisi od toga dokle je igrač stigao.
    [switch]$CleanSave,
    # Build 23 (d): Godot --frame-delay <ms> — svaki frejm spava toliko (kao 100 % CPU, greske-katalog
    # #95). Test koji čeka stanje mora proći i ovako; test koji čeka fiksno vrijeme pada.
    [int]$FrameDelayMs = 0
)

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\godot-lib.ps1"

$godot = Get-GodotConsoleExecutable
$gameDir = Get-GameDir
$smokes = @(Get-ChildItem (Join-Path $gameDir "scripts\dev") -Filter "*_smoke.gd" |
    Where-Object { -not $Filter -or $_.BaseName -match $Filter } | Sort-Object Name)
if ($smokes.Count -eq 0) { throw "Nema smoke testova za filter '$Filter'." }

$plan = Get-SmokeWorkerPlan -Requested $Workers
$Workers = $plan.Workers
if ($plan.Source -ne "param") {
    # Nema smisla praviti više radnika (APPDATA kopija) nego testova.
    $capNote = ""
    if ($Workers -gt $smokes.Count) { $Workers = $smokes.Count; $capNote = ", $($smokes.Count) smoke(s)" }
    if ($plan.Source -eq "env") { Write-Host "smoke-all: workers = $Workers (MM_SMOKE_WORKERS=$env:MM_SMOKE_WORKERS$capNote)" }
    else { Write-Host "smoke-all: workers auto = $Workers (free $($plan.FreeMB) MB$capNote)" }
}

# Svoj folder po krugu (ime s PID-om): dva kruga u istoj sekundi su dijelila APPDATA (katalog #241).
$runRoot = New-SmokeRunRoot
$userSrc = Join-Path $env:APPDATA "Godot\app_userdata\Merge Meadow"

function New-WorkerAppData([int]$i) {
    $appdata = Join-Path $runRoot "appdata_$i"
    $dst = Join-Path $appdata "Godot\app_userdata\Merge Meadow"
    New-Item -ItemType Directory -Force $dst | Out-Null
    if ((-not $CleanSave) -and (Test-Path $userSrc)) {
        # Dev prekidači (dev_flags.cfg "Test seeds", ads_debug.cfg) ostaju na defaultu koji testovi očekuju.
        Get-ChildItem $userSrc -File | Where-Object { $_.Extension -in ".json", ".cfg" -and $_.Name -notin "dev_flags.cfg", "ads_debug.cfg" } |
            ForEach-Object { Copy-Item $_.FullName $dst }
    }
    $settings = Join-Path $dst "settings.cfg"
    if (Test-Path $settings) {
        (Get-Content $settings) -replace '^reduce_motion\s*=.*$', 'reduce_motion=false' | Set-Content $settings -Encoding ascii
    }
    # Editor settings i export templateovi ostaju dostupni (Godot ih čita iz APPDATA\Godot).
    return $appdata
}

$appdatas = @(for ($i = 0; $i -lt $Workers; $i++) { New-WorkerAppData $i })
$queue = New-Object System.Collections.Queue
$smokes | ForEach-Object { $queue.Enqueue($_) }
$running = @{}
$results = New-Object System.Collections.Generic.List[object]
$started = Get-Date

$delayNote = if ($FrameDelayMs -gt 0) { ", frame delay $FrameDelayMs ms" } else { "" }
Write-Host "[smoke] $($smokes.Count) testova, $Workers radnika$delayNote, log: $runRoot"
while ($queue.Count -gt 0 -or $running.Count -gt 0) {
    for ($w = 0; $w -lt $Workers; $w++) {
        if ($running.ContainsKey($w) -or $queue.Count -eq 0) { continue }
        $smoke = $queue.Dequeue()
        if ($CleanSave) {
            # Svaki test krece od praznog user://: prethodni test u istom radniku ostavi svoj save.
            $userDir = Join-Path $appdatas[$w] "Godot\app_userdata\Merge Meadow"
            if (Test-Path $userDir) { Get-ChildItem $userDir -File -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue }
        }
        $out = Join-Path $runRoot "$($smoke.BaseName).log"
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $godot
        $delayArg = if ($FrameDelayMs -gt 0) { "--frame-delay $FrameDelayMs " } else { "" }
        $psi.Arguments = "--headless --rendering-driver opengl3 $delayArg--path `"$gameDir`" --script res://scripts/dev/$($smoke.Name)"
        $psi.UseShellExecute = $false
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.CreateNoWindow = $true
        $psi.EnvironmentVariables["APPDATA"] = $appdatas[$w]
        $proc = New-Object System.Diagnostics.Process
        $proc.StartInfo = $psi
        [void]$proc.Start()
        $running[$w] = @{
            Proc = $proc; Smoke = $smoke; Out = $out; Start = Get-Date
            StdOut = $proc.StandardOutput.ReadToEndAsync(); StdErr = $proc.StandardError.ReadToEndAsync()
        }
    }
    Start-Sleep -Milliseconds 400
    foreach ($w in @($running.Keys)) {
        $r = $running[$w]
        $timedOut = ((Get-Date) - $r.Start).TotalSeconds -gt $TimeoutSec
        if (-not $r.Proc.HasExited -and -not $timedOut) { continue }
        if ($timedOut -and -not $r.Proc.HasExited) { try { $r.Proc.Kill() } catch {} ; $r.Proc.WaitForExit(5000) | Out-Null }
        $text = $r.StdOut.Result + "`n" + $r.StdErr.Result
        Set-Content -Path $r.Out -Value $text -Encoding utf8
        $name = $r.Smoke.BaseName
        # Neki testovi pišu "shop smoke OK" (razmak umjesto _).
        $spaced = $name -replace '_', ' '
        $okLine = "(" + [regex]::Escape($name) + "|" + [regex]::Escape($spaced) + ") OK"
        $ok = (-not $timedOut) -and $r.Proc.ExitCode -eq 0 -and ($text -match $okLine) -and
            ($text -notmatch "SCRIPT ERROR|Parse Error")
        $why = if ($timedOut) { "timeout" } elseif ($r.Proc.ExitCode -ne 0) { "exit $($r.Proc.ExitCode)" } elseif ($text -match "SCRIPT ERROR|Parse Error") { "script error" } elseif (-not $ok) { "no OK line" } else { "" }
        $sec = [int]((Get-Date) - $r.Start).TotalSeconds
        $results.Add([pscustomobject]@{ Name = $name; Ok = $ok; Why = $why; Sec = $sec; Log = $r.Out })
        Write-Host ("  {0} {1} ({2}s) {3}" -f ($(if ($ok) { "OK  " } else { "FAIL" })), $name, $sec, $why)
        $running.Remove($w)
    }
}

$failed = @($results | Where-Object { -not $_.Ok })
$mins = [math]::Round(((Get-Date) - $started).TotalMinutes, 1)
Write-Host "[smoke] $($results.Count - $failed.Count)/$($results.Count) OK za $mins min."
if ($failed.Count -gt 0) {
    Write-Host "[smoke] Pali (logovi u $runRoot):"
    $failed | ForEach-Object { Write-Host "  $($_.Name): $($_.Why)" }
    exit 1
}
exit 0

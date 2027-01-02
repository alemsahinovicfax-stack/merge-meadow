# Smokeovi bine na PRAVOM rendereru (kapija release-check.ps1, korak 2b; review krug 10, 2027-01-02).
# Headless (GUT, smoke-all) ide starim putem (BackgroundLoad u dummy rendereru). Put s niti koji
# telefon koristi (PriorityLoad: slike bine iz niti, atlas dijelova, dijeljeni keš - N-73, N-74) vrti
# se samo s pravim rendererom. Zato ovdje: opengl3 u prozoru VAN EKRANA, zvuk Dummy, čist save.
#
#   .\scripts\stage-render-smokes.ps1                    # 3 smokea bine, po jednom
#   .\scripts\stage-render-smokes.ps1 -Repeat 3          # po 3 puta (kao ručna provjera Garderobe)
#   .\scripts\stage-render-smokes.ps1 -GateFile C:\Users\Alem\mm-watchdog\state.json   # agent: čekaj čuvara
# Bez -GateFile vrijedi env MM_GODOT_GATE (scripts\godot-gate.ps1), kao u redesign-bench.ps1: agent koji
# pusti kapiju s tim env-om čeka čuvara i ovdje. Vlasnik bez env-a: Godot kreće odmah.
#
# Prolaz (Test-StageRenderOutput u release\release-rules.ps1): exit 0, linija "<ime> OK", bez
# Parameter "t" is null, bez pada Godota, bez SCRIPT ERROR, nijedna bina s 0 dijelova, a smoke dijelova
# mora javiti put "PriorityLoad thread job" (inače nije provjeren telefonski put).
# Izlaz Godota ide pravo u fajl (cmd >), a proces se ubija cijelim stablom kad log pređe -CapMB
# (jednom je log u memoriji pojeo 5,6 GB) ili kad istekne -TimeoutSec.

param(
    [string]$GameDir = "",
    [string[]]$Smokes = @("looks_wardrobe_stage_parts_smoke", "wardrobe_smoke", "wardrobe_touch_smoke"),
    [int]$Repeat = 1,
    [int]$TimeoutSec = 300,
    [int]$CapMB = 50,
    # Agent: prije svakog Godota čekaj da čuvar pusti (ok_godot i prazan reserved_for). Vlasnik: prazno.
    [string]$GateFile = "$env:MM_GODOT_GATE",
    # Samo selftest: lažni "Godot" (.cmd) umjesto pravog.
    [string]$GodotExe = ""
)

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\godot-lib.ps1"
. "$PSScriptRoot\release\release-rules.ps1"
. "$PSScriptRoot\godot-gate.ps1"

if ($GameDir -eq "") { $GameDir = Get-GameDir }
$godot = if ($GodotExe -ne "") { $GodotExe } else { Get-GodotConsoleExecutable }
$runRoot = New-SmokeRunRoot
$capBytes = [int64]$CapMB * 1MB
$results = New-Object System.Collections.Generic.List[object]
$started = Get-Date
Write-Host "[stage] $($Smokes.Count) smokea x $Repeat, opengl3 u prozoru van ekrana, cap $CapMB MB, log: $runRoot"

$n = 0
foreach ($name in $Smokes) {
    for ($i = 1; $i -le $Repeat; $i++) {
        $n++
        $tag = if ($Repeat -gt 1) { "$name #$i" } else { $name }
        $script = Join-Path $GameDir "scripts\dev\$name.gd"
        if (-not (Test-Path -LiteralPath $script)) {
            $results.Add([pscustomobject]@{ Name = $tag; Ok = $false; Why = "nema scripts\dev\$name.gd u ovom buildu"; Sec = 0; Log = "" })
            Write-Host "  FAIL $tag - nema scripts\dev\$name.gd"
            continue
        }
        if ($GateFile -ne "") { [void](Wait-GodotGate -GateFile $GateFile -Progress (Join-Path $runRoot "gate.log")) }

        # Čist save po pokretanju: smoke ne čita ni ne piše pravi save igrača.
        $appdata = Join-Path $runRoot "appdata_$n"
        New-Item -ItemType Directory -Force (Join-Path $appdata "Godot\app_userdata\Merge Meadow") | Out-Null
        $log = Join-Path $runRoot ("{0}_{1}.log" -f $name, $i)

        $godotArgs = "--rendering-driver opengl3 --audio-driver Dummy --windowed --position -12000,-12000 --path `"$GameDir`" --script res://scripts/dev/$name.gd"
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $env:ComSpec
        # cmd piše stdout i stderr Godota pravo u fajl: ništa se ne skuplja u memoriji.
        $psi.Arguments = "/d /c `"`"$godot`" $godotArgs > `"$log`" 2>&1`""
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $psi.EnvironmentVariables["APPDATA"] = $appdata
        $proc = New-Object System.Diagnostics.Process
        $proc.StartInfo = $psi
        $t0 = Get-Date
        [void]$proc.Start()

        $timedOut = $false
        $capped = $false
        while (-not $proc.HasExited) {
            Start-Sleep -Milliseconds 500
            $size = 0
            if (Test-Path -LiteralPath $log) { $size = (Get-Item -LiteralPath $log).Length }
            if ($size -gt $capBytes) { $capped = $true }
            elseif (((Get-Date) - $t0).TotalSeconds -gt $TimeoutSec) { $timedOut = $true }
            if ($capped -or $timedOut) {
                # Cijelo stablo (cmd + Godot), samo ono koje je ova skripta pokrenula.
                & taskkill.exe /T /F /PID $proc.Id 2>&1 | Out-Null
                [void]$proc.WaitForExit(10000)
                break
            }
        }
        $proc.WaitForExit()
        $code = if ($capped -or $timedOut) { -1 } else { $proc.ExitCode }
        $sec = [int]((Get-Date) - $t0).TotalSeconds

        $text = ""
        if (Test-Path -LiteralPath $log) {
            # Cijeli log se ne čita u memoriju (do 50 MB): početak i kraj (OK linija, dijelovi bine), a
            # greške (t is null, pad, SCRIPT ERROR, 0 dijelova) Select-String traži red po red kroz cijeli fajl.
            $fs = [IO.File]::Open($log, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
            try {
                $part = [int64]4MB
                # Zarez: niz s JEDNIM parom (@(@(a, b)) PowerShell spljošti u [a, b]).
                if ($fs.Length -le 2 * $part) { $chunks = @(, @([int64]0, $fs.Length)) }
                else { $chunks = @(@([int64]0, $part), @(($fs.Length - $part), $part)) }
                foreach ($c in $chunks) {
                    $buf = New-Object byte[] ([int]$c[1])
                    [void]$fs.Seek($c[0], [IO.SeekOrigin]::Begin)
                    [void]$fs.Read($buf, 0, $buf.Length)
                    $text += [Text.Encoding]::UTF8.GetString($buf) + "`n"
                }
            } finally { $fs.Dispose() }
            $hits = @(Select-String -LiteralPath $log -Pattern 'Parameter "t" is null|CrashHandlerException|Program crashed|Segmentation fault|SCRIPT ERROR|Parse Error|\bparts 0\b' |
                Select-Object -First 20 | ForEach-Object { $_.Line })
            if ($hits.Count -gt 0) { $text += ($hits -join "`n") + "`n" }
        }
        $r = Test-StageRenderOutput -Name $name -Text $text -ExitCode $code -TimedOut $timedOut -Capped $capped -CapMB $CapMB
        $results.Add([pscustomobject]@{ Name = $tag; Ok = $r.Ok; Why = $r.Why; Sec = $sec; Log = $log })
        if ($r.Ok) { Write-Host ("  OK   {0} ({1}s)" -f $tag, $sec) }
        else { Write-Host ("  FAIL {0} ({1}s) {2} - log: {3}" -f $tag, $sec, $r.Why, $log) }
    }
}

$failed = @($results | Where-Object { -not $_.Ok })
$mins = [math]::Round(((Get-Date) - $started).TotalMinutes, 1)
Write-Host "[stage] $($results.Count - $failed.Count)/$($results.Count) OK za $mins min."
if ($failed.Count -gt 0) { exit 1 }
# Logovi prolaza se brišu; logovi pada ostaju za pregled.
Remove-Item -LiteralPath $runRoot -Recurse -Force -ErrorAction SilentlyContinue
exit 0

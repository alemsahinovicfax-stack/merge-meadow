# Proba kapije čuvara (scripts\godot-gate.ps1, review N-36): bez Godota, za par sekundi.
#   .\scripts\godot-gate-test.ps1
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\godot-gate.ps1"

$fails = 0
$total = 0
function Check([bool]$Ok, [string]$Name) {
    $script:total++
    if ($Ok) { Write-Host "  OK   $Name" } else { Write-Host "  FAIL $Name" -ForegroundColor Red; $script:fails++ }
}

$tmp = Join-Path ([IO.Path]::GetTempPath()) ("mm_godot_gate_test_" + [guid]::NewGuid().ToString("N").Substring(0, 8))
New-Item -ItemType Directory -Force $tmp | Out-Null
try {
    Write-Host "=== Odluka za jedno čitanje ==="
    Check (-not (Test-GodotGateState "").Go) "ČEKA: prazno (fajl fali ili ga čuvar upravo zamjenjuje)"
    Check (-not (Test-GodotGateState '{"time": "2026-12-29T05:00:00", "ok_godo').Go) "ČEKA: pola JSON-a"
    Check (-not (Test-GodotGateState '{"ok_godot": false, "reserved_for": ""}').Go) "ČEKA: ok_godot false"
    Check (-not (Test-GodotGateState '{"ok_godot": false, "critical": true}').Go) "ČEKA: kritično stanje (hibernacija)"
    Check (-not (Test-GodotGateState '{"ok_godot": "true"}').Go) "ČEKA: ok_godot kao tekst, ne true"
    Check (-not (Test-GodotGateState '{"util": 40}').Go) "ČEKA: nema ok_godot"
    $r = Test-GodotGateState '{"ok_godot": true, "reserved_for": "local_abc", "ok_reserved": true}'
    Check (-not $r.Go -and $r.Why -match "local_abc") "ČEKA: laptop rezervisan (reserved_for), i kad je ok_godot true ($($r.Why))"
    Check ((Test-GodotGateState '{"ok_godot": true, "reserved_for": "", "ok_reserved": true}').Go) "PUŠTA: ok_godot true, bez rezervacije"
    Check ((Test-GodotGateState '{"ok_godot": true, "util": 40}').Go) "PUŠTA: stari čuvar bez polja reserved_for"

    Write-Host "=== Čekanje na fajl ==="
    Check ((Wait-GodotGate "") -eq "") "bez MM_GODOT_GATE: nema kapije, odmah"
    $state = Join-Path $tmp "state.json"
    $progress = Join-Path $tmp "progress.txt"
    $threw = ""
    try { Wait-GodotGate $state $progress 2 1 | Out-Null } catch { $threw = $_.Exception.Message }
    Check ($threw -match "fali" -and (Test-Path $progress) -and ((Get-Content $progress -Raw) -match "fali")) "ČEKA kad fajl fali (ne pušta), pa poslije roka greška; razlog u progress"
    $ok = '{"time": "2026-12-29T05:00:00", "ok_godot": true, "reserved_for": ""}'
    $ok | Out-File $state -Encoding utf8
    Check ((Wait-GodotGate $state $progress 2 1) -eq $ok) "PUŠTA: fajl s BOM-om (Out-File utf8 u PS 5.1) i ok_godot true; vraća stanje za .meta"
    '{"ok_godot": true, "reserved_for": "local_abc"}' | Out-File $state -Encoding utf8
    $threw = ""
    try { Wait-GodotGate $state "" 2 1 | Out-Null } catch { $threw = $_.Exception.Message }
    Check ($threw -match "rezervisan") "ČEKA dok je rezervacija postavljena ($threw)"
    "" | Set-Content $state
    $job = Start-Job -ScriptBlock { param($p, $t) Start-Sleep -Seconds 2; Set-Content -LiteralPath $p -Value $t -Encoding UTF8 } -ArgumentList $state, $ok
    $got = ""
    try { $got = Wait-GodotGate $state "" 30 1 } finally { $job | Wait-Job | Remove-Job }
    Check ($got -eq $ok) "prazan fajl pa ispravno stanje: čeka, pa pušta kad čuvar upiše ok"

    $real = "C:\Users\Alem\mm-watchdog\state.json"
    if (Test-Path $real) {
        $raw = Get-Content $real -Raw
        $d = Test-GodotGateState $raw
        Check ($d.Go -or $d.Why -ne "") "pravo stanje čuvara se čita: $(if ($d.Go) { 'pušta' } else { 'čeka: ' + $d.Why })"
    }
} finally {
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}

if ($fails -gt 0) { Write-Host "GODOT GATE TEST PAO - $fails od $total provjera" -ForegroundColor Red; exit 1 }
Write-Host "GODOT GATE TEST OK - $total provjera" -ForegroundColor Green
exit 0

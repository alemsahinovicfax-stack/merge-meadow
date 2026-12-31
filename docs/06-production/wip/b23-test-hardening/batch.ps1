# Smokeovi jedan za drugim kroz run_smoke.ps1 (kapija cuvara, log u fajl, cist save).
# Stavke "ime[:frameDelayMs[:injekcija]]". Injekcija = namjerni bug iz ab_inject.py (A/B: test mora
# pasti); poslije svake stavke se kod igre vraca. Svaki ishod se dopisuje u -Results (prezivi prekid).
# Primjer: .\batch.ps1 -Items @("muncher_rig_smoke", "muncher_rig_smoke:80", "muncher_rig_smoke:0:thaw_short")
param([string[]]$Items, [string]$Results = "")
$sp = $PSScriptRoot
$wt = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..\..")).Path
if (-not $Results) { $Results = Join-Path $env:TEMP "mm_b23h_results.txt" }
$env:PYTHONIOENCODING = "utf-8"
foreach ($it in $Items) {
    $parts = $it.Split(":")
    $name = $parts[0]; $delay = 0; $inj = ""
    if ($parts.Count -gt 1 -and $parts[1]) { $delay = [int]$parts[1] }
    if ($parts.Count -gt 2) { $inj = $parts[2] }
    "=== $name delay=$delay inject=$inj"
    if ($inj) { python "$sp\ab_inject.py" apply $inj }
    try {
        $out = & "$sp\run_smoke.ps1" -Name $name -FrameDelayMs $delay
        $out
        $line = ($out | Where-Object { $_ -match "^\s+(OK|FAIL) " } | Select-Object -First 1)
        if (-not $line) { $line = ($out | Select-Object -Last 1) }
        "$(Get-Date -Format 'MM-dd HH:mm') inject=$inj $line" | Add-Content -Encoding utf8 $Results
    } finally {
        if ($inj) { python "$sp\ab_inject.py" restore }
    }
}
Set-Location $wt
"=== game diff (izvan dev/) poslije paketa - mora biti prazno:"
git diff --stat -- game ':!game/scripts/dev' ':!*.import'
"=== batch done $(Get-Date -Format HH:mm:ss)"

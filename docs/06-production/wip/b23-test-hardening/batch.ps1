# Smokeovi jedan za drugim: stavke "ime[:frameDelayMs[:injekcija]]".
# Injekcija = namjerni bug iz ab_inject.py (A/B: test mora pasti); poslije svakog se vraca.
# Primjer: .\batch.ps1 -Items @("muncher_rig_smoke", "muncher_rig_smoke:80", "muncher_rig_smoke:0:thaw_short")
param([string[]]$Items)
$sp = $PSScriptRoot
$wt = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..\..")).Path
$env:PYTHONIOENCODING = "utf-8"
foreach ($it in $Items) {
    $parts = $it.Split(":")
    $name = $parts[0]; $delay = 0; $inj = ""
    if ($parts.Count -gt 1 -and $parts[1]) { $delay = [int]$parts[1] }
    if ($parts.Count -gt 2) { $inj = $parts[2] }
    "=== $name delay=$delay inject=$inj"
    if ($inj) { python "$sp\ab_inject.py" apply $inj }
    try {
        $out = & "$sp\run_one.ps1" -Name $name -FrameDelayMs $delay
        $out
        $logdir = ($out | Select-String "log: (.*)$" | Select-Object -First 1).Matches.Groups[1].Value
        if ($logdir) {
            Get-Content (Join-Path $logdir.Trim() "$name.log") -ErrorAction SilentlyContinue |
                Select-String "ERROR: .*_smoke|SCRIPT ERROR|_smoke OK|_smoke:" | Select-Object -First 6 | ForEach-Object { "  > " + $_.Line }
        }
    } finally {
        if ($inj) { python "$sp\ab_inject.py" restore }
    }
}
Set-Location $wt
"=== game diff (izvan dev/) poslije paketa - mora biti prazno:"
git diff --stat -- game ':!game/scripts/dev'
"=== batch done $(Get-Date -Format HH:mm:ss)"

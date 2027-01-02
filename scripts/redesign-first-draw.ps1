# Prvo crtanje ekrana redizajna u svježem procesu (fps-budzet-godot.md § 10.6 / § 14.2), na laptopu.
#   .\scripts\redesign-first-draw.ps1 -ArtDir <ui-art>\design\ui-redesign\art
#   .\scripts\redesign-first-draw.ps1 -ArtDir <...> -Only "popup,hint" -Reps 5
#   .\scripts\redesign-first-draw.ps1 -ArtDir <...> -Only "popup,detail,stage" -Pre 0.6 -FirstSecs 2.0
#       (efekat se prvi put otvara na ekranu koji je već nacrtan; u 2,0 s uđe i drugo otvaranje)
# Uz env MM_GODOT_GATE (redesign-bench.ps1) svaki Godot čeka kapiju čuvara.
#
# OTVARA PROZOR (van ekrana, kroz redesign-bench.ps1): pokretati samo kad vlasnik dozvoli prozore.
#
# Svaki posao (ekran x varijanta): 1 sjeme (ne broji se; napravi GL keš shadera user://shader_cache), pa
# -Reps x (hladan keš, topao keš) naizmjenično, svako pokretanje svoj proces. Hladno = prazan APPDATA (kao prvo
# pokretanje igre poslije instalacije); toplo = keš shadera iz sjemena (kao svako sljedeće pokretanje).
# MM_FIRST=1: info dobije „prvi frejmovi (1,0 s poslije builda, bez zagrijavanja …)" - frejm 1, najgori,
# > 33 / > 16,7 ms; Merge Hint ima svoje (MM_HINT_COLD=1, MM_HINT_LINE_BOOT=1).
# -RbCache: folder pečene umjetnosti iz ranijeg mjerenja (<Out>\appdata\...\rb_cache) - samo štedi vrijeme.
param(
    [string]$ArtDir = "",
    [string]$Out = "",
    [int]$Reps = 3,
    [string]$Only = "",
    [string]$Secs = "0.5",
    [string]$RbCache = "",
    # -Pre <s>: MM_FIRST_PRE — ekran se toliko crta prije prvog otvaranja efekta (kao tap na stranici
    # koja je već na ekranu). -FirstSecs <s>: MM_FIRST_S (zadano 1,0), npr. 2,0 da uđe i drugo otvaranje.
    [string]$Pre = "",
    [string]$FirstSecs = ""
)
$ErrorActionPreference = "Stop"
$repo = Split-Path -Parent $PSScriptRoot
if ($Out -eq "") { $Out = Join-Path $env:TEMP ("mm_first_draw\" + (Get-Date -Format "yyyyMMdd-HHmmss")) }
if ($ArtDir -eq "") { $ArtDir = Join-Path $repo "design\ui-redesign\art" }
New-Item -ItemType Directory -Force $Out | Out-Null
$progress = Join-Path $Out "progress.txt"
function Log([string]$m) { "$(Get-Date -Format o) $m" | Out-File $progress -Append -Encoding utf8; Write-Host $m }

$jobs = @(
    @{ n = "popup";  only = "popup_open";     v = "prebuilt";            env = @{ MM_FIRST = "1" } },
    @{ n = "detail"; only = "journal_detail"; v = "baked_hide";          env = @{ MM_FIRST = "1" } },
    @{ n = "stage";  only = "looks_stage";    v = "baked2_crop";         env = @{ MM_FIRST = "1" } },
    @{ n = "hint";   only = "hint_open";      v = "prebuilt_drawn_lift"; env = @{ MM_HINT_COLD = "1"; MM_HINT_LINE_BOOT = "1" } }
)
if ($Only -ne "") { $jobs = @($jobs | Where-Object { ($Only -split ",") -contains $_.n }) }
foreach ($j in $jobs) {
    if ($Pre -ne "") { $j.env["MM_FIRST_PRE"] = $Pre }
    if ($FirstSecs -ne "") { $j.env["MM_FIRST_S"] = $FirstSecs }
}

function Initialize-AppData([string]$dst, [string]$shaderFrom) {
    $u = Join-Path $dst "appdata\Godot\app_userdata\Merge Meadow"
    New-Item -ItemType Directory -Force $u | Out-Null
    if ($RbCache -ne "" -and (Test-Path $RbCache) -and -not (Test-Path "$u\rb_cache")) { Copy-Item -Recurse $RbCache "$u\rb_cache" }
    if ($shaderFrom -ne "" -and -not (Test-Path "$u\shader_cache")) { Copy-Item -Recurse $shaderFrom "$u\shader_cache" }
}
function Invoke-FirstDraw([hashtable]$j, [string]$dst) {
    $saved = @{}
    foreach ($k in $j.env.Keys) { $saved[$k] = [Environment]::GetEnvironmentVariable($k); [Environment]::SetEnvironmentVariable($k, $j.env[$k]) }
    try {
        & "$PSScriptRoot\redesign-bench.ps1" -Groups $j.only -Variants $j.v -Reps 1 -Secs $Secs -Out $dst -ArtDir $ArtDir | Out-Null
        return $LASTEXITCODE
    } finally {
        foreach ($k in $saved.Keys) { [Environment]::SetEnvironmentVariable($k, $saved[$k]) }
    }
}

$failed = 0
foreach ($j in $jobs) {
    $seed = Join-Path $Out "$($j.n)_seed"
    Initialize-AppData $seed ""
    Log "$($j.n) sjeme"
    $c = Invoke-FirstDraw $j $seed
    if ($c -ne 0) { $failed++ }
    $cache = Join-Path $seed "appdata\Godot\app_userdata\Merge Meadow\shader_cache"
    if (-not (Test-Path $cache)) { Write-Warning "$($j.n): sjeme nije napravilo keš shadera ($cache) - toplo = hladno" }
    for ($r = 1; $r -le $Reps; $r++) {
        $order = if ($r % 2 -eq 1) { @("cold", "warm") } else { @("warm", "cold") }
        foreach ($m in $order) {
            $dst = Join-Path $Out "$($j.n)_${m}_r$r"
            Initialize-AppData $dst ($(if ($m -eq "warm") { $cache } else { "" }))
            $c = Invoke-FirstDraw $j $dst
            Log "$($j.n) $m r$r exit=$c"
            if ($c -ne 0) { $failed++ }
        }
    }
}

# Tabela: info „prvi frejmovi" / Merge Hint po poslu x keš (medijan, min-max).
$py = @'
import csv, glob, os, re, statistics as st, sys
out = sys.argv[1]
pat = {"frejm 1": r"frejm 1 ([\d.]+) ms", "najgori": r"najgori ([\d.]+) ms", ">33": r"> 33 ms: (\d+)",
       "tap": r"frejm tapa ([\d.]+) ms", "max poslije tapa": r"max u [\d.]+ s poslije ([\d.]+) ms",
       "prije tapa max": r"frejm prije tapa max ([\d.]+) ms"}
rows = {}
for f in glob.glob(os.path.join(out, "*_r*", "*.csv")):
    if f.endswith((".load.csv",)) or os.path.basename(f) == "perf.csv":
        continue
    job, mode = os.path.basename(os.path.dirname(f)).split("_")[:2]
    for r in csv.DictReader(open(f, encoding="utf-8")):
        if r.get("rm") not in ("0", "False", "false", ""):
            continue
        for k, rx in pat.items():
            m = re.search(rx, r["info"])
            if m:
                rows.setdefault((job, mode, k), []).append(float(m.group(1)))
lines = ["| posao | keš | mjera | medijan | min-max | n |", "|---|---|---|---|---|---|"]
for (job, mode, k), v in sorted(rows.items()):
    lines.append("| %s | %s | %s | %.1f | %.1f-%.1f | %d |" % (job, "hladan" if mode == "cold" else "topao", k, st.median(v), min(v), max(v), len(v)))
open(os.path.join(out, "first_draw.md"), "w", encoding="utf-8").write("\n".join(lines) + "\n")
print("\n".join(lines))
'@
$pyFile = Join-Path $Out "first_draw_table.py"
[IO.File]::WriteAllText($pyFile, $py, (New-Object Text.UTF8Encoding $false))
& python $pyFile $Out
Write-Host "Rezultati: $Out (first_draw.md)"
if ($failed -gt 0) { Write-Host "FIRST DRAW: $failed pokretanja nije prošlo"; exit 1 }
Write-Host "FIRST DRAW OK"
exit 0

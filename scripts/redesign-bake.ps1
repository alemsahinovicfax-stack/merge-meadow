# Pečenje SVG umjetnosti redizajna u PNG (U5 · Art) i uvoz s parametrima po grupi.
# Format manifesta: design/ui-redesign/bake/README.md. Alat: game/scripts/dev/redesign_bake.gd (headless).
#   .\scripts\redesign-bake.ps1                                   # svi manifesti design/ui-redesign/bake/*.json
#   .\scripts\redesign-bake.ps1 -Manifest design/ui-redesign/bake/journal.json
#   .\scripts\redesign-bake.ps1 -Manifest design/ui-redesign/bake/_probe/seasons.json -Out C:\tmp\probe `
#       -Measure -Report C:\tmp\probe\seasons.json -NoImport  # probno pečenje + mjerenje, ništa u igru
#   .\scripts\redesign-bake.ps1 -List                             # samo spisak slika iz manifesta
#   .\scripts\redesign-bake.ps1 -Prune                            # i obriši slike koje manifest više ne daje
# Koraci:
#  1. čeka čuvara laptopa (state.json: "ok_godot": true), pa Godot --headless --audio-driver Dummy peče
#     (APPDATA = prazan privremeni folder: pravi save se ne dira). Nečitljiv state.json = čekaj (N-36);
#     puno pečenje (bez -Only) pada na PNG koji manifest više ne daje, a uz -Prune ga obriše s .import (N-35);
#  2. za svaku sliku iz <out>/_bake.json upiše parametre uvoza u .import (novi fajl: kratak .import s
#     parametrima; postojeći: izmijeni [params] i obriše .md5 iz .godot/imported da se ponovo uveze);
#  3. Godot --import (headless) i provjera: svaki .import ima tražene parametre i uvezen fajl;
#  4. -RevertEolNoise: vrati praćene .import fajlove (i project.godot / default_bus_layout.tres) koje je
#     --import promijenio samo u kraju reda (svjež worktree). Radi to tek poslije ZADNJEG uvoza.
# Zadnji red: "REDESIGN BAKE OK ..." ili "REDESIGN BAKE FAIL ...".
# Nikad ne gasi tuđe Godot procese (ne zove godot-run / godot-watch / godot-open).

param(
    [string[]]$Manifest = @(),
    [string]$Out = "",
    [string]$Only = "",
    [switch]$Measure,
    [string]$Report = "",
    [switch]$NoImport,
    [switch]$List,
    [switch]$Prune,
    [switch]$RevertEolNoise,
    [int]$TimeoutSec = 3600,
    [string]$Gate = "C:\Users\Alem\mm-watchdog\state.json",
    [int]$GateWaitSec = 3600
)

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\godot-lib.ps1"

$repo = Get-RepoRoot
$game = Get-GameDir
$godot = Get-GodotConsoleExecutable
$inv = [System.Globalization.CultureInfo]::InvariantCulture

if ($Manifest.Count -eq 0) {
    $Manifest = @(Get-ChildItem (Join-Path $repo "design\ui-redesign\bake") -Filter "*.json" -File |
        Sort-Object Name | ForEach-Object { "design/ui-redesign/bake/" + $_.Name })
}
if ($Manifest.Count -eq 0) { throw "Nema manifesta u design/ui-redesign/bake." }

# Godot samo uz izričito "ok_godot": true. Sve što nije jasno (fajl se upravo piše / mijenja, pola JSON-a,
# nema polja) znači „čekaj i probaj opet" (review N-36). Dok traje rezervacija (reserved_for, npr. puni
# testovi integracije) čuvar svima ostalima daje ok_godot=false: to je ispravno, samo se čeka.
# Folder čuvara ne postoji (drugi računar): jedan red u ispisu, pa bez čekanja. -Gate "" isključi čekanje.
function Test-GateOnce {
    if (-not (Test-Path $Gate)) { return @{ Ok = $false; Why = "state.json trenutno ne postoji" } }
    try {
        $st = Get-Content $Gate -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
    } catch {
        return @{ Ok = $false; Why = "state.json nečitljiv" }
    }
    if ($null -eq $st) { return @{ Ok = $false; Why = "state.json prazan" } }
    $why = "ok_godot=$($st.ok_godot)"
    if ($st.reserved_for) { $why += ", rezervisano za $($st.reserved_for)" }
    return @{ Ok = ($st.ok_godot -eq $true); Why = $why }
}

function Wait-Gate {
    if (-not $Gate) { return }
    if (-not (Test-Path (Split-Path -Parent $Gate))) {
        Write-Host "[bake] čuvar nije nađen ($Gate), Godot bez čekanja"
        return
    }
    $waited = 0
    while ($true) {
        $g = Test-GateOnce
        if ($g.Ok) { return }
        if ($waited -ge $GateWaitSec) { throw "Čuvar laptopa ne daje Godot (${Gate}: $($g.Why)) ni poslije $GateWaitSec s." }
        if ($waited % 60 -eq 0) { Write-Host "[bake] čekam čuvara ($($g.Why))..." }
        Start-Sleep -Seconds 15
        $waited += 15
    }
}

function Invoke-Godot([string[]]$GodotArgs, [string]$Log) {
    Wait-Gate
    $appdata = Join-Path ([IO.Path]::GetTempPath()) ("mm_bake_appdata_" + [guid]::NewGuid().ToString("N").Substring(0, 8))
    New-Item -ItemType Directory -Force $appdata | Out-Null
    try {
        $saved = $env:APPDATA
        try {
            $env:APPDATA = $appdata
            $p = Start-Process -FilePath $godot -PassThru -WindowStyle Hidden -WorkingDirectory $repo `
                -RedirectStandardOutput $Log -RedirectStandardError "$Log.err" `
                -ArgumentList ($GodotArgs | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } })
        } finally {
            $env:APPDATA = $saved
        }
        $null = $p.Handle
        if (-not $p.WaitForExit($TimeoutSec * 1000)) {
            Stop-Process -Id $p.Id -Force   # samo proces koji je ova skripta pokrenula
            $null = $p.WaitForExit(15000)
            throw "Godot nije završio za $TimeoutSec s (log: $Log)."
        }
        return $p.ExitCode
    } finally {
        # i kad Godot ne završi na vrijeme (throw): privremeni APPDATA ne ostaje u %TEMP%
        Remove-Item -Recurse -Force $appdata -ErrorAction SilentlyContinue
    }
}

function Format-Param($v) {
    if ($v -is [bool]) { if ($v) { return "true" } else { return "false" } }
    if ($v -is [double] -or $v -is [single] -or $v -is [decimal]) { return ([double]$v).ToString("0.0###", $inv) }
    return [string]$v
}

function Read-ImportParams([string]$Path) {
    $params = @{}
    $in = $false
    foreach ($line in Get-Content $Path) {
        if ($line -match '^\[(.+)\]$') { $in = ($Matches[1] -eq "params"); continue }
        if ($in -and $line -match '^([^=]+)=(.*)$') { $params[$Matches[1]] = $Matches[2] }
    }
    return $params
}

function Test-ParamsMatch([hashtable]$Have, $Want) {
    foreach ($prop in $Want.PSObject.Properties) {
        $w = Format-Param $prop.Value
        $h = $Have[$prop.Name]
        if ($null -eq $h) { return $false }
        if ($h -ne $w) {
            $hd = 0.0; $wd = 0.0
            if (-not ([double]::TryParse($h, [Globalization.NumberStyles]::Float, $inv, [ref]$hd) -and
                      [double]::TryParse($w, [Globalization.NumberStyles]::Float, $inv, [ref]$wd) -and
                      [math]::Abs($hd - $wd) -lt 1e-6)) { return $false }
        }
    }
    return $true
}

function Set-ImportParams([string]$ImportPath, $Want) {
    if (-not (Test-Path $ImportPath)) {
        $lines = @("[remap]", "", 'importer="texture"', 'type="CompressedTexture2D"', "", "[params]", "")
        foreach ($prop in $Want.PSObject.Properties) { $lines += "$($prop.Name)=$(Format-Param $prop.Value)" }
        [IO.File]::WriteAllText($ImportPath, ($lines -join "`n") + "`n")
        return $true
    }
    $have = Read-ImportParams $ImportPath
    if (Test-ParamsMatch $have $Want) { return $false }
    $text = [IO.File]::ReadAllText($ImportPath)
    foreach ($prop in $Want.PSObject.Properties) {
        $key = [regex]::Escape($prop.Name)
        $val = Format-Param $prop.Value
        if ($text -match "(?m)^$key=") { $text = [regex]::Replace($text, "(?m)^$key=.*$", "$($prop.Name)=$val") }
        else { $text = $text.TrimEnd() + "`n$($prop.Name)=$val`n" }
    }
    [IO.File]::WriteAllText($ImportPath, $text)
    # Godot ponovo uvozi samo kad se promijeni izvor ili fali .md5 / uvezen fajl.
    foreach ($m in [regex]::Matches($text, 'imported/([^"/]+?-[0-9a-f]{32})\.')) {
        $md5 = Join-Path $game (".godot\imported\" + $m.Groups[1].Value + ".md5")
        Remove-Item $md5 -Force -ErrorAction SilentlyContinue
    }
    return $true
}

$logDir = Join-Path ([IO.Path]::GetTempPath()) ("mm_bake_" + (Get-Date -Format "yyyyMMdd_HHmmss"))
New-Item -ItemType Directory -Force $logDir | Out-Null

# 1. Pečenje
$bakeArgs = @("--headless", "--audio-driver", "Dummy", "--rendering-driver", "opengl3", "--path", $game,
    "-s", "res://scripts/dev/redesign_bake.gd", "--")
foreach ($m in $Manifest) { $bakeArgs += @("--manifest", $m) }
if ($Out) { $bakeArgs += @("--out", $Out) }
if ($Only) { $bakeArgs += @("--only", $Only) }
if ($Measure) { $bakeArgs += "--measure" }
if ($Report) { $bakeArgs += @("--report", $Report) }
if ($List) { $bakeArgs += "--list" }
if ($Prune) {
    if ($Only) { Write-Host "[bake] -Prune radi samo na punom pečenju (bez -Only): ovaj put ništa ne briše" }
    $bakeArgs += "--prune"
}
$bakeLog = Join-Path $logDir "bake.log"
Write-Host "[bake] Godot peče: $($Manifest -join ', ')"
$code = Invoke-Godot $bakeArgs $bakeLog
$bakeOut = @(Get-Content $bakeLog -ErrorAction SilentlyContinue)
$bakeOut | Where-Object { $_ -notmatch '^(Godot Engine|OpenGL|WARNING: .*admob)' } | ForEach-Object { Write-Host $_ }
$last = ($bakeOut | Where-Object { $_ -match '^BAKE (OK|FAIL)' } | Select-Object -Last 1)
if ($code -ne 0 -or -not $last -or $last -notmatch '^BAKE OK') {
    Get-Content "$bakeLog.err" -ErrorAction SilentlyContinue | Select-Object -Last 20 | ForEach-Object { Write-Host $_ }
    Write-Host "REDESIGN BAKE FAIL pečenje (exit $code, log $bakeLog)"
    exit 1
}
if ($List -or $NoImport -or $Out) {
    Write-Host "REDESIGN BAKE OK bez uvoza ($last)"
    exit 0
}

# 2. Parametri uvoza iz _bake.json
$targets = @()
foreach ($m in $Manifest) {
    $man = Get-Content (Join-Path $repo $m) -Raw | ConvertFrom-Json
    $outRoot = Join-Path $repo ($man.out -replace '/', '\')
    $metaPath = Join-Path $outRoot "_bake.json"
    if (-not (Test-Path $metaPath)) { Write-Host "REDESIGN BAKE FAIL nema $metaPath"; exit 1 }
    if (-not $outRoot.StartsWith($game, [StringComparison]::OrdinalIgnoreCase)) {
        Write-Host "[bake] $m : izlaz nije u game/, bez uvoza"
        continue
    }
    $meta = Get-Content $metaPath -Raw | ConvertFrom-Json
    foreach ($it in $meta.items.PSObject.Properties) {
        if ($Only -and $it.Name -notlike "*$Only*") { continue }
        $png = Join-Path $outRoot ($it.Name -replace '/', '\')
        $targets += [pscustomobject]@{ Png = $png; Import = "$png.import"; Params = $it.Value.params; Preset = $it.Value.import }
    }
}
$changed = 0
foreach ($t in $targets) { if (Set-ImportParams $t.Import $t.Params) { $changed++ } }
Write-Host "[bake] parametri uvoza: $($targets.Count) slika, izmijenjeno / novo $changed"

# 3. Uvoz (najviše 2 prolaza: ako Godot pri prvom uvozu ne preuzme parametre, ispravi ih i uvezi opet)
$bad = @()
for ($pass = 1; $pass -le 2; $pass++) {
    $impLog = Join-Path $logDir "import_$pass.log"
    Write-Host "[bake] Godot --import (prolaz $pass)..."
    $null = Invoke-Godot @("--headless", "--audio-driver", "Dummy", "--rendering-driver", "opengl3", "--path", $game, "--import") $impLog
    $bad = @()
    $fixed = 0
    foreach ($t in $targets) {
        if (-not (Test-Path $t.Import)) { $bad += "$($t.Png): nema .import"; continue }
        $text = [IO.File]::ReadAllText($t.Import)
        $have = Read-ImportParams $t.Import
        $dest = [regex]::Matches($text, '"(res://\.godot/imported/[^"]+)"') | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique
        $missing = @($dest | Where-Object { -not (Test-Path (Join-Path $game ($_.Substring(6) -replace '/', '\'))) })
        if (-not (Test-ParamsMatch $have $t.Params)) {
            if ($pass -eq 1) { $null = Set-ImportParams $t.Import $t.Params; $fixed++ }
            $bad += "$($t.Png): parametri uvoza se ne slažu"
        } elseif (@($dest).Count -eq 0 -or $missing.Count -gt 0) {
            $bad += "$($t.Png): fali uvezen fajl $($missing -join ', ')"
        }
    }
    if ($bad.Count -eq 0 -or $fixed -eq 0) { break }
    Write-Host "[bake] ispravljeno $fixed .import, ponovni uvoz"
}

# 4. Šum kraja reda iz --import (svjež worktree)
if ($RevertEolNoise) {
    $mod = @(git -C $repo ls-files -m -- "*.import" "game/project.godot" "game/default_bus_layout.tres")
    $reverted = 0
    foreach ($f in $mod) {
        git -C $repo diff --ignore-cr-at-eol --quiet -- $f
        if ($LASTEXITCODE -eq 0) { git -C $repo checkout -- $f; $reverted++ }
    }
    Write-Host "[bake] vraćeno $reverted fajlova promijenjenih samo u kraju reda"
}

if ($bad.Count -gt 0) {
    $bad | Select-Object -First 20 | ForEach-Object { Write-Host "  $_" }
    Write-Host "REDESIGN BAKE FAIL uvoz: $($bad.Count) od $($targets.Count) (logovi $logDir)"
    exit 1
}
Write-Host "REDESIGN BAKE OK $($targets.Count) slika uvezeno ($last)"
exit 0

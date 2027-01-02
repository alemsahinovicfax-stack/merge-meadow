# Slike svih stranica huba na matrici omjera ekrana (telefoni + tableti) - FIX-TEL.
# Otvara kratke prozore igre (ne headless: treba pravo crtanje), save ide na kopiju.
#   .\scripts\screen-matrix.ps1                 # sva matrica
#   .\scripts\screen-matrix.ps1 -Only 20x9      # samo jedan omjer
#   .\scripts\screen-matrix.ps1 -Script res://scripts/dev/<paket>_capture.gd -Offscreen
#       # snimak paketa redizajna (plan-ugradnje § 6.2, U0b): ista matrica, APPDATA kopija, MM_OUT/MM_TAG,
#       # druga dev skripta; -Offscreen = prozor van ekrana (-12000,-12000) i --audio-driver Dummy
# Slike: %TEMP%\mm_matrix\<omjer>_<stranica>.png

# FIX-TEL-6d: -SafeTop 110 simulira izrez kamere (px baze) - MM_SAFE_INSETS="110,0,0,0".
param([string]$Only = "", [string]$Out = "", [int]$SafeTop = 0,
    [string]$Script = "res://scripts/dev/screen_matrix_capture.gd", [switch]$Offscreen)

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\godot-lib.ps1"

$godot = Get-GodotConsoleExecutable
$gameDir = Get-GameDir
if (-not $Out) { $Out = Join-Path ([IO.Path]::GetTempPath()) "mm_matrix" }
New-Item -ItemType Directory -Force $Out | Out-Null

# Logička veličina (px baze) -> prozor skaliran da stane na laptop (visina 900).
$matrix = [ordered]@{
    "16x9"     = @(1080, 1920)
    "19.5x9"   = @(1080, 2340)
    "20x9"     = @(1080, 2400)
    "21x9"     = @(1080, 2520)
    "tab16x10" = @(1200, 1920)
    "tab4x3"   = @(1440, 1920)
}

$appdata = Join-Path $Out "appdata"
$dst = Join-Path $appdata "Godot\app_userdata\Merge Meadow"
New-Item -ItemType Directory -Force $dst | Out-Null
$userSrc = Join-Path $env:APPDATA "Godot\app_userdata\Merge Meadow"
if (Test-Path $userSrc) {
    Get-ChildItem $userSrc -File | Where-Object { $_.Extension -in ".json", ".cfg" -and $_.Name -notin "dev_flags.cfg", "ads_debug.cfg" } |
        ForEach-Object { Copy-Item $_.FullName $dst -Force }
}
$env:APPDATA = $appdata
$env:MM_OUT = $Out
if ($SafeTop -gt 0) { $env:MM_SAFE_INSETS = "$SafeTop,0,0,0" } else { Remove-Item Env:MM_SAFE_INSETS -ErrorAction SilentlyContinue }

$prevEap = $ErrorActionPreference
foreach ($tag in $matrix.Keys) {
    if ($Only -and $tag -ne $Only) { continue }
    $w = $matrix[$tag][0]; $h = $matrix[$tag][1]
    $scale = 900.0 / $h
    $res = "{0}x{1}" -f [int]($w * $scale), [int]($h * $scale)
    $env:MM_TAG = $tag
    Write-Host "[matrix] $tag ($w x $h) prozor $res"
    $ErrorActionPreference = "Continue"
    $gargs = @("--rendering-driver", "opengl3", "--path", $gameDir, "--resolution", $res)
    if ($Offscreen) { $gargs += @("--position", "-12000,-12000", "--audio-driver", "Dummy") }
    $gargs += @("--script", $Script)
    & $godot @gargs 2>&1 |
        Where-Object { $_ -match 'ERROR|captured|OK$' } | ForEach-Object { Write-Host "  $_" }
    $ErrorActionPreference = $prevEap
}
Write-Host "[matrix] slike: $Out"

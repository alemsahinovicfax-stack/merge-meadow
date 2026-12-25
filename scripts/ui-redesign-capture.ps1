# UI redizajn: snimci svih ekrana (game/scripts/dev/ui_redesign_capture.gd) u
# docs/04-experience/ui-redesign/snimci/{shop,journal,ostalo}/.
# Svaki dio je jedan kratak Godot proces van ekrana, bez zvuka; save je KOPIJA (nikad pravi save):
# prije svakog dijela se probni save ponovo kopira u scratch APPDATA.
#   .\scripts\ui-redesign-capture.ps1                          # shop + shop_iap + journal, obje veličine
#   .\scripts\ui-redesign-capture.ps1 -Parts journal -Sizes 1080x2400
#   .\scripts\ui-redesign-capture.ps1 -Parts other -Sizes 1080x2400
# Stanja kartica / redova i duge slike (MM_STATES=1) idu samo na veličini -StatesSize.
param(
    [string[]]$Parts = @("shop", "shop_iap", "journal"),
    [string[]]$Sizes = @("1080x2400", "1080x1920"),
    [string]$StatesSize = "1080x2400",
    [string]$SaveSrc = "",
    [string]$Out = ""
)

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\godot-lib.ps1"

$godot = Get-GodotConsoleExecutable
$gameDir = Get-GameDir
$repo = Get-RepoRoot
if (-not $Out) { $Out = Join-Path $repo "docs\04-experience\ui-redesign\snimci" }
if (-not $SaveSrc) { $SaveSrc = Join-Path ([IO.Path]::GetTempPath()) "mm_preview_b23\appdata\Godot\app_userdata\Merge Meadow" }
if (-not (Test-Path (Join-Path $SaveSrc "player_save.json"))) { throw "Nema probnog savea u $SaveSrc" }
New-Item -ItemType Directory -Force $Out | Out-Null

$scratch = Join-Path ([IO.Path]::GetTempPath()) "mm_ui_redesign_appdata"
$userDir = Join-Path $scratch "Godot\app_userdata\Merge Meadow"
$env:APPDATA = $scratch
$env:MM_OUT = $Out

function Reset-SaveCopy {
    if (Test-Path $userDir) { Remove-Item $userDir -Recurse -Force }
    New-Item -ItemType Directory -Force $userDir | Out-Null
    foreach ($f in "player_save.json", "settings.cfg", "dev_flags.cfg") {
        $src = Join-Path $SaveSrc $f
        if (Test-Path $src) { Copy-Item $src $userDir -Force }
    }
    # Animacije uključene (vlasnikov pravi settings ima reduce motion ON).
    $cfg = Join-Path $userDir "settings.cfg"
    if (Test-Path $cfg) {
        (Get-Content $cfg) -replace '^reduce_motion=.*$', 'reduce_motion=false' | Set-Content $cfg -Encoding ascii
    }
}

$prevEap = $ErrorActionPreference
foreach ($part in $Parts) {
    foreach ($size in $Sizes) {
        Reset-SaveCopy
        $env:MM_PART = $part
        $env:MM_SIZE = $size
        $env:MM_STATES = if ($size -eq $StatesSize) { "1" } else { "0" }
        Write-Host "[ui-capture] $part $size states=$($env:MM_STATES)"
        $ErrorActionPreference = "Continue"
        & $godot --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 --resolution 64x64 `
            --path $gameDir --script res://scripts/dev/ui_redesign_capture.gd 2>&1 |
            Where-Object { $_ -match 'SCRIPT ERROR|ERROR:|captured|MISS|ui_redesign_capture' } |
            ForEach-Object { Write-Host "  $_" }
        $ErrorActionPreference = $prevEap
    }
}
Write-Host "[ui-capture] slike: $Out"

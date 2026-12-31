# Merge Meadow — pokreni GUT test suite headless, jednom, pa izađi.
# Cursor/Claude terminal: .\scripts\gut-run.ps1
# Koristi game/.gutconfig.json (dirs: res://test/unit). Exit kod != 0 znači pao neki test.
#
# #304: GUT piše u user:// (grantovi, atomarni save) — nikad u pravi save. Kad je APPDATA pravi
# (%APPDATA% = Roaming), krug ide na svjež privremeni folder koji se poslije briše. Kad je pozivalac
# dao svoj (release-check.ps1, smoke), koristi se taj. game/test/save_guard.gd prekine krug koji bi
# ipak išao na pravi folder; GUT tada izlazi sa 0, pa se i to čita iz ispisa.
# #413: test skripta koja se ne parsira (npr. zastario keš klasa ili poziv funkcije koje nema) GUT
# preskoči uz upozorenje „Ignoring script … does not extend GutTest" i krug ostane zelen — sada exit 5.

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\godot-lib.ps1"

$godot = Get-GodotExecutable
$gameDir = Get-GameDir

function Get-NormPath([string]$path) {
    if ([string]::IsNullOrWhiteSpace($path)) { return "" }
    return $path.Trim().TrimEnd('\', '/').Replace('/', '\').ToLowerInvariant()
}

$callerAppData = $env:APPDATA
$ownAppData = $null
$realRoaming = [Environment]::GetFolderPath('ApplicationData')
if ((Get-NormPath $env:APPDATA) -eq "" -or (Get-NormPath $env:APPDATA) -eq (Get-NormPath $realRoaming)) {
    $ownAppData = Join-Path ([IO.Path]::GetTempPath()) ("mm_gut_appdata_" + [guid]::NewGuid().ToString("N").Substring(0, 8))
    New-Item -ItemType Directory -Force (Join-Path $ownAppData "Godot\app_userdata\Merge Meadow") | Out-Null
    Write-Host "[gut] Scratch APPDATA (deleted after the run): $ownAppData"
}

Write-Host "[gut] Running GUT suite (headless)..."
# GUT sam vraca 0 i kad test padne (2026-11-14: kapija je propustila build s jednim palim testom),
# pa se ishod cita i iz ispisa.
$failed = $false
$refused = $false
$ran = 0
$skipped = @()
try {
    if ($ownAppData) { $env:APPDATA = $ownAppData }
    & $godot --headless --rendering-driver opengl3 --audio-driver Dummy --path $gameDir -s res://addons/gut/gut_cmdln.gd -gexit | ForEach-Object {
        $line = "$_"
        if ($line -match '----\s*\d+\s+failing tests\s*----' -or $line -match 'Failing Tests\s+[1-9]') { $failed = $true }
        if ($line -match 'MM GUT REFUSED' -or $line -match 'pre-run abort') { $refused = $true }
        if ($line -match 'Ignoring script (\S+) because it does not extend GutTest') { $skipped += $Matches[1] }
        if ($line -match '^\s*(\x1b\[[0-9;]*m)*Tests\s+(\d+)') { $ran = [int]$Matches[2] }
        Write-Output $line
    }
    $code = $LASTEXITCODE
} finally {
    $env:APPDATA = $callerAppData
    if ($ownAppData) { Remove-Item -Recurse -Force $ownAppData -ErrorAction SilentlyContinue }
}
if ($refused) {
    Write-Host "[gut] REFUSED: the run would write the real save (see the line above)."
    exit 3
}
if ($ran -le 0) {
    Write-Host "[gut] No test ran - the run is not green."
    exit 4
}
if ($skipped.Count -gt 0) {
    Write-Host ("[gut] Test scripts did not load and were skipped (parse error): " + (($skipped | Sort-Object -Unique) -join ", "))
    exit 5
}
if ($failed -and $code -eq 0) { $code = 1 }
exit $code

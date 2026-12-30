# Proba Get-GodotExecutable (scripts\godot-lib.ps1): bez Godota, za sekundu.
#   .\scripts\godot-lib-test.ps1
# Jedan kandidat mora vratiti cijelu putanju, ne prvo slovo (Where-Object bez @(...) vraca string).
$ErrorActionPreference = "Stop"
. "$PSScriptRoot\godot-lib.ps1"

$fails = 0
$total = 0
function Check([bool]$Ok, [string]$Name) {
    $script:total++
    if ($Ok) { Write-Host "  OK   $Name" } else { Write-Host "  FAIL $Name" -ForegroundColor Red; $script:fails++ }
}

$tmp = Join-Path ([IO.Path]::GetTempPath()) ("mm_godot_lib_test_" + [guid]::NewGuid().ToString("N"))
$oldProfile = $env:USERPROFILE
$oldPath = $env:GODOT_PATH
$systemGodot = Test-Path "C:\Godot\Godot_v4.7-stable_win64.exe"
try {
    New-Item -ItemType Directory -Force (Join-Path $tmp "Desktop") | Out-Null
    $fake = Join-Path $tmp "fake_godot.exe"
    Set-Content -LiteralPath $fake -Value "x"
    $env:USERPROFILE = $tmp

    # 1. Samo GODOT_PATH (Desktop i Downloads prazni): cijela putanja.
    $env:GODOT_PATH = $fake
    $got = Get-GodotExecutable
    Check ($got -eq $fake) "jedan kandidat (GODOT_PATH) daje cijelu putanju ($got)"

    # 2. Samo exe na Desktopu: cijela putanja.
    $env:GODOT_PATH = ""
    $desk = Join-Path $tmp "Desktop\Godot_v4.7-stable_win64.exe"
    Set-Content -LiteralPath $desk -Value "x"
    $got = Get-GodotExecutable
    Check ($got -eq $desk) "jedan kandidat (Desktop) daje cijelu putanju ($got)"

    # 3. Dva kandidata: prvi po redu (GODOT_PATH ispred Desktopa).
    $env:GODOT_PATH = $fake
    $got = Get-GodotExecutable
    Check ($got -eq $fake) "dva kandidata: GODOT_PATH ima prednost ($got)"

    # 4. Nijedan kandidat: greska (preskoceno ako na masini postoji C:\Godot).
    if (-not $systemGodot) {
        $env:GODOT_PATH = ""
        Remove-Item -LiteralPath $desk -Force
        $threw = $false
        try { Get-GodotExecutable | Out-Null } catch { $threw = $true }
        Check $threw "nijedan kandidat: baca gresku"
    }
} finally {
    $env:USERPROFILE = $oldProfile
    $env:GODOT_PATH = $oldPath
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}

if ($fails -gt 0) { Write-Host "GODOT LIB TEST PAO - $fails od $total provjera" -ForegroundColor Red; exit 1 }
Write-Host "GODOT LIB TEST OK - $total provjera" -ForegroundColor Green
exit 0

# K2 / K3: snima store video kadrove i sirove K3 slike (game/scripts/dev/store_video.gd) Godot Movie Makerom.
#
# Tiho i sigurno:
#   - prozor igre van ekrana, --audio-driver Dummy (Movie Maker zvuk piše u AVI, iz zvučnika se ne čuje);
#   - save iz KOPIJE (APPDATA preusmjeren), pravi save se ne dira;
#   - ne gasi tuđe Godot procese (ne koristi godot-run.ps1 / godot-open.ps1), čeka >= 1 GB slobodnog RAM-a;
#   - game/override.cfg (viewport stretch → 1080×1920) postoji samo dok snima i briše se i kad pukne.
#
# Primjer:
#   .\scripts\store-media\record.ps1                      # svi dijelovi u jedan AVI
#   .\scripts\store-media\record.ps1 -Parts "arena,home" -Name fix1  # samo neki dijelovi, poseban AVI
#
# Izlaz (-OutDir, zadano marketing/store-media/work): <Name>.avi, <Name>.log (oznake REC), raw/*.png (K3).
# edit_video.py za svaki dio uzme najnoviji log koji ga ima. Montaža: scripts/store-media/edit_video.py.

param(
    [string]$Parts = "",
    [string]$Name = "store_video",
    [string]$OutDir = "",
    [string]$AppData = "",
    [int]$WaitMinutes = 60,
    [int]$MinFreeMB = 1024
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "..\godot-lib.ps1")
$repo = Get-RepoRoot
$game = Join-Path $repo "game"
if (-not $OutDir) { $OutDir = Join-Path $repo "marketing\store-media\work" }
New-Item -ItemType Directory -Force $OutDir | Out-Null
$OutDir = (Resolve-Path $OutDir).Path

# Kopija savea: nikad pravi %APPDATA%.
$realAppData = [Environment]::GetFolderPath("ApplicationData")
if (-not $AppData) { $AppData = Join-Path $env:TEMP "mm_store_media_appdata" }
$copyUser = Join-Path $AppData "Godot\app_userdata"
if (-not (Test-Path (Join-Path $copyUser "Merge Meadow"))) {
    New-Item -ItemType Directory -Force $copyUser | Out-Null
    $src = Join-Path $realAppData "Godot\app_userdata\Merge Meadow"
    if (Test-Path $src) { Copy-Item -Recurse -Force $src $copyUser }
}
if ((Resolve-Path $AppData).Path -eq (Resolve-Path $realAppData).Path) {
    throw "AppData je pravi %APPDATA% — snimaj samo iz kopije."
}

# Čekaj RAM (drugi Godot procesi se ne diraju).
$deadline = (Get-Date).AddMinutes($WaitMinutes)
while ($true) {
    $free = [int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1KB)
    if ($free -ge $MinFreeMB) { break }
    if ((Get-Date) -gt $deadline) { throw "Nema $MinFreeMB MB slobodnog RAM-a ni poslije $WaitMinutes min (sada $free MB)." }
    Write-Host "Čekam RAM: $free MB slobodno (treba $MinFreeMB)..."
    Start-Sleep -Seconds 20
}

$godot = Get-GodotConsoleExecutable
$override = Join-Path $game "override.cfg"
if (Test-Path $override) { throw "game/override.cfg već postoji — obriši ga ručno (nikad ga ne commitati)." }
$avi = Join-Path $OutDir "$Name.avi"
$log = Join-Path $OutDir "$Name.log"
$err = Join-Path $OutDir "$Name.err.log"
$oldAppData = $env:APPDATA
try {
    [IO.File]::WriteAllText($override, "[display]`r`n`r`nwindow/stretch/mode=`"viewport`"`r`n")
    $env:APPDATA = $AppData
    $env:MM_SHOT = $Parts
    $env:MM_OUT = $OutDir
    $env:MM_GUIDE = "0"
    # Start-Process u PowerShellu 5.1 ne stavlja navodnike sam (putanja ima razmak: „Mobilna igra“).
    $godotArgs = @(
        "--rendering-driver", "opengl3", "--audio-driver", "Dummy",
        "--position", "-12000,-12000", "--path", "`"$game`"",
        "--write-movie", "`"$avi`"", "--fixed-fps", "30",
        "-s", "res://scripts/dev/store_video.gd"
    ) -join " "
    $t0 = Get-Date
    $p = Start-Process -FilePath $godot -ArgumentList $godotArgs -NoNewWindow -PassThru -Wait `
        -RedirectStandardOutput $log -RedirectStandardError $err
    $sec = [int]((Get-Date) - $t0).TotalSeconds
    Write-Host "Godot izašao s kodom $($p.ExitCode) za $sec s"
} finally {
    $env:APPDATA = $oldAppData
    Remove-Item -Force -ErrorAction SilentlyContinue $override
    Remove-Item Env:MM_SHOT, Env:MM_OUT, Env:MM_GUIDE -ErrorAction SilentlyContinue
}
if (Test-Path $override) { throw "game/override.cfg nije obrisan!" }

Select-String -Path $log -Pattern "^REC |^STILL |store_video" | ForEach-Object { $_.Line }
if (Test-Path $avi) {
    & ffprobe -v error -select_streams v:0 -show_entries stream=width,height,r_frame_rate,nb_frames -of csv=p=0 $avi
}
exit $p.ExitCode

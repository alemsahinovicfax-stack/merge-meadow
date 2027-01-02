# Zajednička logika za godot-open.ps1 i godot-watch.ps1

function Get-RepoRoot {
    return Split-Path -Parent $PSScriptRoot
}

function Get-GodotExecutable {
    # @(...) oko cijelog pipelinea: s jednim kandidatom Where-Object vraća string, pa bi [0] dao „C".
    $candidates = @(@(
        $env:GODOT_PATH,
        "$env:USERPROFILE\Desktop\Godot_v4.7-stable_win64.exe",
        "$env:USERPROFILE\Downloads\Godot_v4.7-stable_win64.exe",
        "C:\Godot\Godot_v4.7-stable_win64.exe"
    ) | Where-Object { $_ -and (Test-Path $_) })

    if (-not $candidates) {
        throw @"
Godot exe nije pronađen. Postavi putanju:
  `$env:GODOT_PATH = 'C:\putanja\Godot_v4.7-stable_win64.exe'
ili kopiraj exe u Desktop ili C:\Godot\
"@
    }
    return $candidates[0]
}

function Get-GodotConsoleExecutable {
    # Console varijanta piše log u stdout (GUI exe ga na Windowsu gubi) — za export i testove.
    $gui = Get-GodotExecutable
    $candidates = @(@(
        ($gui -replace '\.exe$', '_console.exe'),
        "$env:USERPROFILE\Downloads\Godot_v4.7-stable_win64.exe\Godot_v4.7-stable_win64_console.exe"
    ) | Where-Object { $_ -and (Test-Path $_ -PathType Leaf) })
    if ($candidates) { return $candidates[0] }
    return $gui
}

function Get-GameProjectPath {
    return Join-Path (Get-RepoRoot) "game\project.godot"
}

function Get-GameDir {
    return Join-Path (Get-RepoRoot) "game"
}

# Novi folder za jedan krug smokeova (smoke-all.ps1). Ime ima i PID: dva kruga pokrenuta u istoj
# sekundi (druga sesija, drugi worktree) su dobijala isti folder, pa i isti APPDATA radnika - jedan
# test je čitao save dok ga je drugi pisao (katalog #241). Petlja: isti proces dva puta u sekundi.
function New-SmokeRunRoot {
    param([string]$Base = [IO.Path]::GetTempPath())
    $stamp = "mm_smokes_{0}_{1}" -f (Get-Date -Format "yyyyMMdd_HHmmss"), $PID
    $root = Join-Path $Base $stamp
    $n = 1
    while (Test-Path -LiteralPath $root) {
        $n++
        $root = Join-Path $Base "${stamp}_$n"
    }
    New-Item -ItemType Directory -Force $root | Out-Null
    return $root
}

# Slobodan RAM u MB (Win32_OperatingSystem.FreePhysicalMemory je u KB); -1 kad se ne da pročitati.
function Get-FreePhysicalMemoryMB {
    try { return [long][math]::Floor((Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).FreePhysicalMemory / 1024) }
    catch {
        try { return [long][math]::Floor((Get-WmiObject Win32_OperatingSystem -ErrorAction Stop).FreePhysicalMemory / 1024) }
        catch { return [long]-1 }
    }
}

# Koliko Godota smoke-all.ps1 pusti odjednom (katalog #526). Kapija zove smoke-all bez -Workers;
# ranije je to bilo uvijek 4, pa s malo slobodnog RAM-a (Docker drugog projekta) laptop ode u swap
# i čuvar ubija Godote. Redoslijed: -Workers N (> 0) kao prije > env MM_SMOKE_WORKERS (cijeli
# broj > 0) > auto = floor((slobodni MB - 400) / 600), najmanje 1, najviše 4. Nepoznat RAM -> 1.
# -FreeMB samo za test (-2 = izmjeri). Vraća { Workers; Source = param | env | auto; FreeMB }.
function Get-SmokeWorkerPlan {
    param([int]$Requested = 0, [string]$EnvValue = $env:MM_SMOKE_WORKERS, [long]$FreeMB = -2)
    if ($Requested -gt 0) { return [pscustomobject]@{ Workers = $Requested; Source = "param"; FreeMB = [long]-1 } }
    $n = 0
    if ($EnvValue -and [int]::TryParse($EnvValue.Trim(), [ref]$n) -and $n -gt 0) {
        return [pscustomobject]@{ Workers = $n; Source = "env"; FreeMB = [long]-1 }
    }
    if ($FreeMB -eq -2) { $FreeMB = Get-FreePhysicalMemoryMB }
    $w = if ($FreeMB -lt 0) { 1 } else { [int][math]::Floor(($FreeMB - 400) / 600) }
    $w = [math]::Max(1, [math]::Min(4, $w))
    return [pscustomobject]@{ Workers = [int]$w; Source = "auto"; FreeMB = $FreeMB }
}

function Test-WatchedGameFile {
    param([string]$Path)
    if ($Path -match '[\\/]\.godot[\\/]') { return $false }
    if ($Path -match '[\\/]\.import[\\/]') { return $false }
    return $Path -match '\.(gd|tscn|godot|cfg|svg)$'
}

function Stop-GodotProcess {
    $names = @(
        "Godot_v4.7-stable_win64",
        "Godot_v4.7-stable_win64_console"
    )
    foreach ($name in $names) {
        Get-Process -Name $name -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    }
}

function Get-GodotBaseArgs {
    # Relativna putanja "game" (bez razmaka) + radni direktorij = repo root.
    # Start-Process ne citira ArgumentList, pa izbjegavamo razmak iz "Mobilna igra".
    return @("--rendering-driver", "opengl3", "--path", "game")
}

function Start-GodotEditor {
    $godot = Get-GodotExecutable
    $godotArgs = @(Get-GodotBaseArgs)
    Write-Host "[godot] Editor: $godot"
    Write-Host "[godot] Project: $(Get-GameProjectPath)"
    Start-Process -FilePath $godot -ArgumentList $godotArgs -WorkingDirectory (Get-RepoRoot)
}

function Start-GodotPlay {
    param([string]$Scene = "")

    $godot = Get-GodotExecutable
    $godotArgs = @(Get-GodotBaseArgs)
    if ($Scene) {
        $godotArgs += $Scene
    }
    Write-Host "[godot] Play: $(if ($Scene) { $Scene } else { 'main scene' })"
    Write-Host "[godot] Exe: $godot"
    Start-Process -FilePath $godot -ArgumentList $godotArgs -WorkingDirectory (Get-RepoRoot)
}

function Start-GodotForeground {
  param([string[]]$ExtraArgs = @())

    $godot = Get-GodotExecutable
    $godotArgs = @("--rendering-driver", "opengl3")
    if ($ExtraArgs.Count -gt 0) {
        $godotArgs += $ExtraArgs
    } elseif (Test-Path (Get-GameProjectPath)) {
        $godotArgs += "--path", (Get-GameDir)
        Write-Host "Project: $(Get-GameProjectPath)"
    }
    Write-Host "Godot (OpenGL): $godot"
    & $godot @godotArgs
}

function Invoke-GodotImport {
    <# Headless import — obavezno nakon novog PNG/SVG u game/assets/ (inače load() = null). #>
    $godot = Get-GodotExecutable
    Write-Host "[godot] Import assets (headless)..."
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    & $godot --headless --rendering-driver opengl3 --path (Get-GameDir) --import 2>&1 | Out-Null
    $ErrorActionPreference = $prevEap
    # Godot --import ponekad vrati nenulti exit iako je import uspio.
}

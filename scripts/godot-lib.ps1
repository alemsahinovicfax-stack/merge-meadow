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

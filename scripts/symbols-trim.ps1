# Simboli za rušenja (native debug symbols) za Play Console — build 21 (10f6).
#
# Godot daje simbole za svaki stable izdanje na GitHubu:
#   https://github.com/godotengine/godot/releases/tag/4.7-stable
#   → Godot_native_debug_symbols.4.7.stable.template_release.android.zip (~780 MB, sve 4 arhitekture)
# Igra ide samo za arm64-v8a i armeabi-v7a (export_presets.cfg), pa ova skripta napravi manji zip
# samo s te dvije, s folderima arhitektura u korijenu (kako Play Console traži).
#
#   .\scripts\symbols-trim.ps1 -Zip "$env:USERPROFILE\Downloads\Godot_native_debug_symbols.4.7.stable.template_release.android.zip"
#
# Rezultat: game\export\android\native_debug_symbols_4.7_arm.zip → Play Console → App bundle explorer →
# izaberi verziju (npr. 21) → Downloads → Native debug symbols → Upload.
# Simboli vrijede samo uz SLUŽBENE export šablone iste verzije (4.7-stable) — to koristimo.

param(
    [Parameter(Mandatory = $true)][string]$Zip,
    [string[]]$Abis = @("arm64-v8a", "armeabi-v7a"),
    [string]$Out = ""
)

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\godot-lib.ps1"

if (-not (Test-Path $Zip -PathType Leaf)) { throw "Nema fajla: $Zip" }
if (-not $Out) { $Out = Join-Path (Get-GameDir) "export\android\native_debug_symbols_4.7_arm.zip" }
New-Item -ItemType Directory -Force (Split-Path -Parent $Out) | Out-Null
if (Test-Path $Out) { Remove-Item $Out -Force }

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$src = [IO.Compression.ZipFile]::OpenRead($Zip)
$dst = [IO.Compression.ZipFile]::Open($Out, [IO.Compression.ZipArchiveMode]::Create)
$kept = @{}
try {
    foreach ($e in $src.Entries) {
        if ($e.FullName.EndsWith("/") -or $e.FullName.EndsWith("\")) { continue }
        # Neki alati za zip pišu "\" umjesto "/".
        $parts = $e.FullName -split "[\\/]"
        # Folder arhitekture može biti u korijenu ili ugniježđen (npr. <ime>/arm64-v8a/lib.so).
        $idx = -1
        for ($i = 0; $i -lt $parts.Count - 1; $i++) { if ($Abis -contains $parts[$i]) { $idx = $i; break } }
        if ($idx -lt 0) { continue }
        $rel = ($parts[$idx..($parts.Count - 1)]) -join "/"
        $entry = $dst.CreateEntry($rel, [IO.Compression.CompressionLevel]::Optimal)
        $in = $e.Open(); $outStream = $entry.Open()
        try { $in.CopyTo($outStream) } finally { $outStream.Dispose(); $in.Dispose() }
        $kept[$parts[$idx]] = 1 + [int]$kept[$parts[$idx]]
    }
} finally {
    $dst.Dispose()
    $src.Dispose()
}

$missing = @($Abis | Where-Object { -not $kept.ContainsKey($_) })
if ($missing.Count -gt 0) { throw "U zipu nema foldera za: $($missing -join ', ') — je li to pravi zip simbola?" }
$mb = [math]::Round((Get-Item $Out).Length / 1MB, 1)
$kept.GetEnumerator() | ForEach-Object { Write-Host ("  {0}: {1} fajl(ova)" -f $_.Key, $_.Value) }
Write-Host "SYMBOLS OK - $Out ($mb MB)"

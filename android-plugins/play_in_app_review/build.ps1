# Builds the PlayInAppReview Android plugin (AAR) and copies it into the Godot addon.
#   .\android-plugins\play_in_app_review\build.ps1
#   .\android-plugins\play_in_app_review\build.ps1 -GodotLib C:\path\godot-lib.template_release.aar
# Needs: JDK 17 and the Android SDK (the same ones Godot's Android export uses, read from the
# Godot editor settings), and Godot's library from game/android/build (Project > Install Android
# Build Template) or -GodotLib.
# Output: game/addons/play_in_app_review/bin/PlayInAppReview-release.aar and -debug.aar (commit both).

param([string]$GodotLib = "")

$ErrorActionPreference = "Stop"
$here = $PSScriptRoot
$repo = Resolve-Path (Join-Path $here "..\..")
$addonBin = Join-Path $repo "game\addons\play_in_app_review\bin"

# JDK + SDK from the Godot editor settings, unless already set.
$settings = Get-ChildItem (Join-Path $env:APPDATA "Godot") -Filter "editor_settings-4*.tres" -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
function Read-GodotSetting([string]$key) {
    if (-not $settings) { return "" }
    $m = Select-String -Path $settings.FullName -Pattern ("^export/android/" + $key + ' = "(.*)"$') | Select-Object -First 1
    if (-not $m) { return "" }
    return $m.Matches[0].Groups[1].Value.Replace("\\", "\")
}
if (-not $env:JAVA_HOME) { $env:JAVA_HOME = Read-GodotSetting "java_sdk_path" }
if (-not $env:ANDROID_HOME) { $env:ANDROID_HOME = Read-GodotSetting "android_sdk_path" }
if (-not $env:JAVA_HOME -or -not (Test-Path $env:JAVA_HOME)) { throw "JDK 17 not found (JAVA_HOME or Godot editor setting export/android/java_sdk_path)." }
if (-not $env:ANDROID_HOME -or -not (Test-Path $env:ANDROID_HOME)) { throw "Android SDK not found (ANDROID_HOME or export/android/android_sdk_path)." }
if (-not $GodotLib) { $GodotLib = Join-Path $repo "game\android\build\libs\release\godot-lib.template_release.aar" }
if (-not (Test-Path $GodotLib)) { throw "Missing $GodotLib - install the Android build template in Godot first, or pass -GodotLib." }

Push-Location $here
try {
    & .\gradlew.bat --no-daemon assembleRelease assembleDebug ("-PgodotLib=" + ((Resolve-Path $GodotLib).Path -replace '\\', '/'))
    if ($LASTEXITCODE -ne 0) { throw "Gradle build failed ($LASTEXITCODE)." }
} finally {
    Pop-Location
}

New-Item -ItemType Directory -Force $addonBin | Out-Null
foreach ($variant in @("release", "debug")) {
    $aar = Get-ChildItem (Join-Path $here "build\outputs\aar") -Filter ("*-" + $variant + ".aar") | Select-Object -First 1
    if (-not $aar) { throw "No $variant AAR in build\outputs\aar." }
    Copy-Item $aar.FullName (Join-Path $addonBin ("PlayInAppReview-" + $variant + ".aar")) -Force
}
Get-ChildItem $addonBin -Filter "*.aar" | ForEach-Object { "{0}  {1} bytes" -f $_.Name, $_.Length }

# Builds the MeadowNotify Android plugin (AAR, build 24 G5) and copies it into the Godot addon.
#   .\android-plugins\meadow_notify\build.ps1
# Needs: JDK 17 and the Android SDK (the same ones Godot's Android export uses, read from the
# Godot editor settings), and game/android/build (Project > Install Android Build Template).
# Output: game/addons/meadow_notify/bin/MeadowNotify-release.aar and -debug.aar (commit both).

$ErrorActionPreference = "Stop"
$here = $PSScriptRoot
$repo = Resolve-Path (Join-Path $here "..\..")
$addonBin = Join-Path $repo "game\addons\meadow_notify\bin"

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
$godotLib = Join-Path $repo "game\android\build\libs\release\godot-lib.template_release.aar"
if (-not (Test-Path $godotLib)) { throw "Missing $godotLib - install the Android build template in Godot first." }

Push-Location $here
try {
    & .\gradlew.bat --no-daemon assembleRelease assembleDebug
    if ($LASTEXITCODE -ne 0) { throw "Gradle build failed ($LASTEXITCODE)." }
} finally {
    Pop-Location
}

New-Item -ItemType Directory -Force $addonBin | Out-Null
foreach ($variant in @("release", "debug")) {
    $aar = Get-ChildItem (Join-Path $here "build\outputs\aar") -Filter ("*-" + $variant + ".aar") | Select-Object -First 1
    if (-not $aar) { throw "No $variant AAR in build\outputs\aar." }
    Copy-Item $aar.FullName (Join-Path $addonBin ("MeadowNotify-" + $variant + ".aar")) -Force
}
Get-ChildItem $addonBin -Filter "*.aar" | ForEach-Object { "{0}  {1} bytes" -f $_.Name, $_.Length }

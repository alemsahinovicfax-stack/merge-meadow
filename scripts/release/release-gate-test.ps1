# Testovi same kapije (release-check.ps1, android-export.ps1, scripts\release\*.ps1) - bez Godota,
# bez telefona, bez pravog keystorea. Lazni paketi idu u TEMP i brisu se na kraju.
#
#   .\scripts\release\release-gate-test.ps1                 # sve
#   .\scripts\release\release-gate-test.ps1 -Only plugins   # samo jedan dio
#
# Pokreni poslije svake izmjene kapije. Kraj: "GATE TEST OK" (exit 0) ili "GATE TEST PAO" (exit 1).

param(
    [ValidateSet("all", "plugins")]
    [string]$Only = "all"
)

$ErrorActionPreference = "Stop"
. "$PSScriptRoot\android-plugins.ps1"
Add-Type -AssemblyName System.IO.Compression.FileSystem
Add-Type -AssemblyName System.IO.Compression

$script:checks = 0
$script:fails = 0
function Check([bool]$ok, [string]$what) {
    $script:checks++
    if ($ok) { Write-Host "  OK   $what" } else { Write-Host "  FAIL $what" -ForegroundColor Red; $script:fails++ }
}
function Section([string]$title) { Write-Host ""; Write-Host "=== $title ===" -ForegroundColor Cyan }

# Zip sa zadanim fajlovima (ime -> tekst); dex je samo tekst s imenima klasa, kapija trazi podnizove.
function New-FakePackage([string]$path, [hashtable]$files) {
    $fs = [IO.File]::Open($path, [IO.FileMode]::Create)
    $zip = New-Object IO.Compression.ZipArchive($fs, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($name in $files.Keys) {
            $w = New-Object IO.StreamWriter($zip.CreateEntry($name).Open(), [Text.Encoding]::GetEncoding(28591))
            $w.Write("dex`n035`0" + $files[$name]); $w.Dispose()
        }
    } finally { $zip.Dispose(); $fs.Dispose() }
}

$tmp = Join-Path ([IO.Path]::GetTempPath()) ("mm_release_gate_test_" + [guid]::NewGuid().ToString("N").Substring(0, 8))
New-Item -ItemType Directory $tmp | Out-Null
try {
    if ($Only -in @("all", "plugins")) {
        Section "Android pluginovi u AAB-u (N-02)"
        $allDex = @($ReleaseAndroidPlugins | ForEach-Object { $_.Dex } | ForEach-Object { $_ })
        $allManifest = '<manifest><uses-permission android:name="android.permission.POST_NOTIFICATIONS" /><application>' +
            (($ReleaseAndroidPlugins | ForEach-Object { "<meta-data android:name=`"org.godotengine.plugin.v2.$($_.Name)`" />" }) -join "") + '</application></manifest>'
        $b23Dex = @($allDex | Where-Object { $_ -notmatch 'meadownotify|androidx/work' })
        $b23Manifest = $allManifest.Replace('<meta-data android:name="org.godotengine.plugin.v2.MeadowNotify" />', '').Replace('android.permission.POST_NOTIFICATIONS', 'android.permission.INTERNET')

        $full = Join-Path $tmp "full.aab"
        New-FakePackage $full @{ "base/dex/classes.dex" = ($allDex -join "`0") }
        Check (@(Get-AndroidPluginGaps $allManifest $full).Count -eq 0) "AAB sa sva tri plugina prolazi"

        $noNotify = Join-Path $tmp "b23.aab"
        New-FakePackage $noNotify @{ "base/dex/classes.dex" = ($b23Dex -join "`0") }
        $gaps = @(Get-AndroidPluginGaps $b23Manifest $noNotify)
        Check ($gaps.Count -eq 1 -and $gaps[0] -match '^MeadowNotify ' -and $gaps[0] -match 'MeadowNotifyPlugin' -and $gaps[0] -match 'POST_NOTIFICATIONS') "AAB bez MeadowNotify (kao build 23) pada, poruka imenuje plugin, klasu i dozvolu"

        $noPerm = $allManifest.Replace('android.permission.POST_NOTIFICATIONS', 'android.permission.INTERNET')
        $gaps = @(Get-AndroidPluginGaps $noPerm $full)
        Check ($gaps.Count -eq 1 -and $gaps[0] -match 'manifest: android.permission.POST_NOTIFICATIONS' -and $gaps[0] -notmatch 'dex:') "manifest bez POST_NOTIFICATIONS pada (podsjetnici bez dozvole ne stizu na Android 13+)"

        $noWorker = Join-Path $tmp "noworker.aab"
        New-FakePackage $noWorker @{ "base/dex/classes.dex" = (($allDex | Where-Object { $_ -notmatch 'ReminderWorker' }) -join "`0") }
        $gaps = @(Get-AndroidPluginGaps $allManifest $noWorker)
        Check ($gaps.Count -eq 1 -and $gaps[0] -match 'dex: Lcom/mergemeadow/meadownotify/ReminderWorker;') "dex bez ReminderWorker pada (WorkManager ne bi nasao klasu)"

        $split = Join-Path $tmp "multidex.aab"
        $half = [int][math]::Floor($allDex.Count / 2)
        New-FakePackage $split @{ "base/dex/classes.dex" = ($allDex[0..($half - 1)] -join "`0"); "base/dex/classes2.dex" = ($allDex[$half..($allDex.Count - 1)] -join "`0") }
        Check (@(Get-AndroidPluginGaps $allManifest $split).Count -eq 0) "klase razbacane po classes.dex + classes2.dex (multidex) prolaze"

        $other = Join-Path $tmp "otherdir.aab"
        New-FakePackage $other @{ "base/assets/classes.dex" = ($allDex -join "`0") }
        Check (@(Get-AndroidPluginGaps $allManifest $other).Count -eq $ReleaseAndroidPlugins.Count) "dex van base/dex/ (npr. u assets) se ne broji"

        $apk = Join-Path $tmp "release.apk"
        New-FakePackage $apk @{ "classes.dex" = ($allDex -join "`0") }
        Check (@(Get-AndroidPluginGaps $allManifest $apk).Count -eq 0) "APK raspored (classes.dex u korijenu) prolazi"
    }
} finally {
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}

Write-Host ""
if ($script:fails -gt 0) {
    Write-Host "GATE TEST PAO - $($script:fails) od $($script:checks) provjera" -ForegroundColor Red
    exit 1
}
Write-Host "GATE TEST OK - $($script:checks) provjera" -ForegroundColor Green
exit 0

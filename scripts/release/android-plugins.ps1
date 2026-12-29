# Android pluginovi koje kapija (release-check.ps1, korak "AAB + sadržaj") traži u AAB-u.
# Bez plugina igra radi, ali funkcija tiho nestane:
#   PlayAppUpdate   - build 22 P15, igra nikad ne pita za update
#   PlayInAppReview - build 23 K1, nema Googleovog prozora za ocjenu
#   MeadowNotify    - build 24 G5, nema Pipovih podsjetnika ni dozvole za obavještenja (review N-02)
# Manifest: tekstualni spojeni manifest release varijante (AAB manifest je protobuf).
# Dex: imena klasa kako stoje u dexu (Lpaket/Klasa;).
#
#   . "$PSScriptRoot\release\android-plugins.ps1"
#   $gaps = @(Get-AndroidPluginGaps $manifestText $aabPath)   # prazno = svi pluginovi su tu
#
# Proba: scripts\release\release-gate-test.ps1 -Only plugins (bez Godota).

$ReleaseAndroidPlugins = @(
    @{
        Name     = "PlayAppUpdate"
        Manifest = @("org.godotengine.plugin.v2.PlayAppUpdate")
        Dex      = @("Lcom/mergemeadow/playappupdate/PlayAppUpdatePlugin;", "Lcom/google/android/play/core/appupdate/AppUpdateManagerFactory;")
        Fix      = "addons/play_app_update u project.godot (editor_plugins); AAR: android-plugins/play_app_update/build.ps1"
    },
    @{
        Name     = "PlayInAppReview"
        Manifest = @("org.godotengine.plugin.v2.PlayInAppReview")
        Dex      = @("Lcom/mergemeadow/playinappreview/PlayInAppReviewPlugin;", "Lcom/google/android/play/core/review/ReviewManagerFactory;")
        Fix      = "addons/play_in_app_review u project.godot (editor_plugins); AAR: android-plugins/play_in_app_review/build.ps1"
    },
    @{
        Name     = "MeadowNotify"
        Manifest = @("org.godotengine.plugin.v2.MeadowNotify", "android.permission.POST_NOTIFICATIONS")
        Dex      = @("Lcom/mergemeadow/meadownotify/MeadowNotifyPlugin;", "Lcom/mergemeadow/meadownotify/ReminderWorker;", "Landroidx/work/WorkManager;")
        Fix      = "addons/meadow_notify u project.godot (editor_plugins); AAR: android-plugins/meadow_notify/build.ps1"
    }
)

# Šta od pluginova fali u paketu: jedna poruka po pluginu (pozivalac ih omota u @()); ništa = sve je tu.
# $PackagePath: AAB (dex u base/dex/) ili APK (dex u korijenu).
function Get-AndroidPluginGaps([string]$ManifestText, [string]$PackagePath) {
    $wantDex = @($ReleaseAndroidPlugins | ForEach-Object { $_.Dex } | ForEach-Object { $_ })
    $found = @{}
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($PackagePath)
    try {
        foreach ($e in @($zip.Entries | Where-Object { $_.FullName -match '^(base/dex/)?classes\d*\.dex$' })) {
            $ms = New-Object IO.MemoryStream
            $es = $e.Open(); $es.CopyTo($ms); $es.Dispose()
            $text = [Text.Encoding]::GetEncoding(28591).GetString($ms.ToArray())
            foreach ($w in $wantDex) { if ($text.Contains($w)) { $found[$w] = $true } }
        }
    } finally { $zip.Dispose() }
    $gaps = @()
    foreach ($p in $ReleaseAndroidPlugins) {
        $miss = @($p.Manifest | Where-Object { -not $ManifestText.Contains($_) } | ForEach-Object { "manifest: $_" })
        $miss += @($p.Dex | Where-Object { -not $found.ContainsKey($_) } | ForEach-Object { "dex: $_" })
        if ($miss.Count -gt 0) { $gaps += "$($p.Name) ($($miss -join ', ')) - $($p.Fix)" }
    }
    return $gaps
}

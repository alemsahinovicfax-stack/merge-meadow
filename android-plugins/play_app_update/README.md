# PlayAppUpdate — Godot 4 Android plugin (v2)

Google Play In-App Updates (immediate flow) for Merge Meadow. Our own plugin around Google's
`com.google.android.play:app-update` library; no third-party Godot plugin.

- Java: `src/main/java/com/mergemeadow/playappupdate/PlayAppUpdatePlugin.java`
- Build: `.\android-plugins\play_app_update\build.ps1` → `game/addons/play_app_update/bin/PlayAppUpdate-{release,debug}.aar` (commit both)
- Export: `game/addons/play_app_update/export_plugin.gd` adds the AAR and `app-update` to the Gradle build
- Game logic (when to ask, when to block): `game/scripts/autoload/app_update.gd`
- Docs: `docs/06-production/build-22/P15-azuriranje.md`

GDScript API (`Engine.get_singleton("PlayAppUpdate")`):

| Method | Answer (signal) |
|---|---|
| `check_update()` | `update_checked(availability, immediate_allowed, staleness_days, version_code, install_status)` or `update_check_failed(error_code, message)` |
| `start_immediate_update()` | `update_flow_result(result, activity_result)` — result 0 ok · 1 canceled · 2 failed · 3 not started |

When changing the library version, change it in both `build.gradle` (`appUpdateVersion`) and
`export_plugin.gd` (`APP_UPDATE_LIBRARY`).

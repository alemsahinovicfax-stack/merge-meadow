# MeadowNotify — Godot 4 Android plugin (v2)

Local reminders from Pip for Merge Meadow (build 24, G5). Our own plugin around AndroidX
WorkManager and NotificationCompat; no third-party Godot plugin, no server, nothing leaves the phone.

- Java: `src/main/java/com/mergemeadow/meadownotify/MeadowNotifyPlugin.java` (API) and
  `ReminderWorker.java` (the WorkManager job that posts the notification)
- Build: `.\android-plugins\meadow_notify\build.ps1` → `game/addons/meadow_notify/bin/MeadowNotify-{release,debug}.aar` (commit both)
- Export: `game/addons/meadow_notify/export_plugin.gd` adds the AAR and `androidx.work:work-runtime` to the Gradle build
- Game logic (opt-in, when to ask, at most one a day): `game/scripts/autoload/reminders.gd`, `game/scripts/economy/reminder_policy.gd`
- Docs: `docs/06-production/build-24/notifikacije.md`

GDScript API (`Engine.get_singleton("MeadowNotify")`):

| Method | Answer |
|---|---|
| `are_enabled()` | `bool`: Android lets the game post notifications now |
| `needs_permission()` | `bool`: Android 13+ and `POST_NOTIFICATIONS` not granted |
| `request_permission()` | signal `permission_result(granted)` |
| `open_settings()` | opens Android's notification settings for the game |
| `schedule(id, delay_sec, title, body)` | one reminder after `delay_sec`; the same `id` replaces the earlier one |
| `cancel_all()` | drops every scheduled reminder and the one on screen |
| `show_now(title, body)` | posts one right away (manual test only) |

WorkManager version: 2.7.0, the one the AdMob SDK already brings into the game. When changing
it, change it in both `build.gradle` (`workVersion`) and `export_plugin.gd` (`WORK_LIBRARY`).

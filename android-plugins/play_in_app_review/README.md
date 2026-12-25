# PlayInAppReview — Godot 4 Android plugin (v2)

Google Play In-App Review for Merge Meadow. Our own plugin around Google's
`com.google.android.play:review` library; no third-party Godot plugin.

- Java: `src/main/java/com/mergemeadow/playinappreview/PlayInAppReviewPlugin.java`
- Build: `.\android-plugins\play_in_app_review\build.ps1` → `game/addons/play_in_app_review/bin/PlayInAppReview-{release,debug}.aar` (commit both)
- Export: `game/addons/play_in_app_review/export_plugin.gd` adds the AAR and `review` to the Gradle build
- Game logic (when to ask): `game/scripts/autoload/in_app_review.gd`
- Docs: `docs/06-production/build-23/K1-ocjena-i-tehnika.md`

GDScript API (`Engine.get_singleton("PlayInAppReview")`):

| Method | Answer (signal) |
|---|---|
| `request_review()` | `review_flow_finished(result, error_code, message)` — result 0 flow ended · 1 request failed · 2 launch failed · 3 not started |

Play decides whether the card is really shown (quota) and never tells the app whether the
player rated. Google's rules: no reward for a rating, no "Do you like the game?" question before
the card, never call it from a button.

When changing the library version, change it in both `build.gradle` (`reviewVersion`) and
`export_plugin.gd` (`REVIEW_LIBRARY`).

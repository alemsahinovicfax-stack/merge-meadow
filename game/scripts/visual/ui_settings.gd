class_name UiSettings
extends RefCounted

## Settings — design_handoff_settings_fixes · D. Sve mjere u px baze 1080 × 1920, prenos 1:1.
## Isti obrazac kao ui_journal.gd / ui_shop_v2.gd: konstante, keširani StyleBoxFlat, bez _draw.
## Kontrole se pomjeraju samo transformom (position / scale), ništa se ne crta po frejmu.

# --- Boje (postojeće: ui_palette / ui_chrome / ui_shop_v2 / ui_popups) ---
const PAGE_BG := Color("#FFF8F0")
const BAR_BG := Color("#2A2233")            # = hub header
const BAR_RULE := Color(1.0, 0.973, 0.941, 0.55)
const INK := Color("#2D3436")
const SUB_INK := Color("#555C5E")           # 7,0 : 1 na bijelo
const CARD := Color("#FFFFFF")
const CARD_SHADOW := Color(0.102, 0.102, 0.078, 0.22)
const SEP := Color(0.176, 0.204, 0.212, 0.10)
const ON := Color("#A8E6CF")                # mint (Wearing / Claimed)
const OFF := Color("#E3DCD3")
const THUMB := Color("#FFFFFF")
const THUMB_MUTED := Color("#F1EAE0")
const BUSY := Color("#EAD2FF")
const FAIL := Color("#FFCCD5")
const DEV_BG := Color("#F1EAE0")

# --- Ekran ---
const BAR_H := 140
const BAR_RULE_H := 3
const TITLE_FONT := 56
const CLOSE := Vector2(120, 120)
const CLOSE_POS := Vector2(950, 10)         # mjesto zupčanika u hub headeru
const PAD := Vector2(24, 40)                # lijevo/desno, vrh liste
const LIST_BOTTOM := 120
const SECTION_GAP := 44
const SECTION_TITLE_FONT := 44
const SECTION_TITLE_GAP := 16
const CARD_R := 36
const CARD_EDGE := 4
const CARD_SHADOW_Y := 10
const CARD_PAD := Vector2(32, 12)
const ROW_PAD_Y := 12
const SEP_H := 3
const LABEL_FONT := 44
const SUB_FONT := 36
const VERSION_FONT := 36
const IN_SEC := 0.24                        # ulaz: y 1920 → 0, cubic-out
const OUT_SEC := 0.20

# --- Slider ---
const MUTE := Vector2(120, 120)
const MUTE_R := 28
const SLIDER_W := 672
const SLIDER_HIT_H := 120
const TRACK_H := 32
const TRACK_Y := 44
const TRACK_R := 16
const THUMB_D := 76
const THUMB_Y := 22
const VALUE_W := 120
const VALUE_FONT := 56
const SAVE_DEBOUNCE := 0.3

# --- Toggle ---
const TOGGLE := Vector2(168, 96)
const KNOB_D := 76
const KNOB_INSET := 6
const KNOB_TRAVEL := 72
const TOGGLE_SEC := 0.15
const ROW_MIN_H := 120
const LINK_ROW_H := 132

# --- Dugmad ---
const BUTTON_H := 120
const BUTTON_R := 60
const BUTTON_SHADOW_Y := 8
const PRESS_SEC := 0.08
const RESULT_POP := 1.06
const RESULT_SEC := 0.22
const CHIP_H := 72

const S := {
	"title": "Settings",
	"sound": "Sound", "music": "Music", "sfx": "Sound effects", "vibration": "Vibration", "off": "Off",
	"gameplay": "Gameplay", "reduce_motion": "Reduce motion",
	"reduce_motion_sub": "Fewer bounces and sparkles. Pip shows feelings with his face.",
	"tap_to_move": "Tap to move",
	"tap_to_move_sub": "In a run, tap the left or right side to move one lane. Swipes still work.",
	"reminders": "Reminders", "reminders_sub": "A gentle note from Pip, at most once a day.",
	"rarity_shapes": "Rarity shapes", "rarity_shapes_sub": "Shows a shape next to each rarity color.",
	"left_handed": "Left-handed",
	"left_handed_sub": "Pause on the left and progress on the right in a run. Pip on the right in the Arena.",
	"purchases": "Purchases", "restore": "Restore purchases", "restoring": "Restoring",
	"restored": "✓ Restored", "checked": "✓ Checked", "failed": "Didn’t go through",
	"restore_idle_sub": "Brings back Remove Ads and Starter Pack on this device.",
	"restore_busy_sub": "Talking to the store…", "restore_done_sub": "Remove Ads is back on.",
	"restore_none_sub": "Nothing to restore on this account.",
	"restore_fail_sub": "Check your connection, then tap again.",
	"remove_ads": "Remove Ads", "ads_on": "Ads on", "ads_off": "✓ Ads off",
	"ads_bought": "Bought on this account", "ads_not": "Not bought",
	"privacy": "Privacy & help", "privacy_choices": "Privacy choices", "privacy_choices_sub": "How ads may use your data",
	"privacy_policy": "Privacy policy", "support": "Contact support", "support_sub": "Opens your email app",
	"rate": "Rate Merge Meadow", "rate_sub": "Tell us what you think on Google Play",
	"credits": "Credits", "version": "Merge Meadow · Version %s",
	"dev": "Developer", "dev_tag": "Debug build",
	"dev_unlock": "Unlock all seasons", "dev_reset_seasons": "Reset seasons",
	"dev_coins": "+1000 coins", "dev_reset_tutorial": "Reset tutorial",
	"dev_level_up": "Level +5", "dev_level_reset": "Level 1",
	"dev_test_bag_on": "Test seeds: on", "dev_test_bag_off": "Test seeds: off",
	"dev_ump_eea_on": "Consent as EU: on", "dev_ump_eea_off": "Consent as EU: off",
	"dev_ump_reset": "Reset ad consent",
	"stats": "Your stats", "stats_day": "Day %d", "stats_since": "since %s", "stats_version": "Version %s",
	"stats_back": "Came back", "stats_days": "Days played: %d of %d", "stats_first_days": "First 14 days",
	"stats_play": "Play", "stats_sessions": "sessions", "stats_minutes": "minutes", "stats_runs": "runs",
	"stats_furthest": "Furthest", "stats_levels": "%s · %d / 25",
	"stats_tutorial": "Tutorial done", "stats_endless": "Endless unlocked", "stats_merge": "First merge",
	"stats_on_day": "day %d", "stats_not_yet": "not yet", "stats_play_time": "%d:%02d of play",
	"stats_yes": "✓", "stats_no": "No", "stats_later": "Later", "stats_unknown": "?",
	"stats_copy": "Copy for the developer", "stats_copied": "Copied", "stats_ads_copy": "Copy ads info",
	"stats_copy_sub": "Copies one line of text. Nothing leaves your phone unless you send it.",
}

# --- Ekran statistike (RET-01): 5 dodira na verziju za 3 s ---
const STATS_TAPS := 5
const STATS_TAP_WINDOW := 3.0
const STATS_RETENTION_DAYS: Array[int] = [1, 3, 7, 14, 30]
const STATS_STRIP_DAYS := 14
const STATS_CHIP := Vector2(168, 132)
const STATS_CELL := Vector2(120, 60)
const STATS_ROW_H := 64
const STATS_NUMBER_FONT := 56
const VERSION_ROW_H := 96

enum Restore { IDLE, BUSY, DONE, NONE, FAIL }

const PRIVACY_URL := "https://alemsahinovicfax-stack.github.io/merge-meadow/"
const SUPPORT_MAIL := "mailto:mergemeadow.support@gmail.com?subject=Merge%20Meadow%20support"
## Build 21 · g3: ocjena na Playu — Android otvara Play Store aplikaciju, inače (ili ako ne uspije) web.
const RATE_MARKET := "market://details?id=com.mergemeadow.game"
const RATE_WEB := "https://play.google.com/store/apps/details?id=com.mergemeadow.game"
## Restore bez odgovora prodavnice ovoliko dugo = „Didn't go through".
const RESTORE_TIMEOUT := 20.0
const CREDITS: Array = [
	["Merge Meadow", "Design and code by the Merge Meadow team."],
	["Engine", "Godot Engine — MIT license."],
	["Font", "Nunito — SIL Open Font License."],
	["Thank you", "For playing, and for every bloom you keep."],
]

const SETTINGS_PATH := "user://settings.cfg"
const RealSaveGuard := preload("res://scripts/autoload/real_save_guard.gd")
## Build 24 (G5): Pipovi podsjetnici (autoload Reminders). Isključeni dok igrač ne pristane;
## `asked` = igra je jednom pitala (više ne pita); `denied` = Android dozvola odbijena.
const K_REMINDERS := "reminders"
const K_REMINDERS_ASKED := "reminders_asked"
const K_REMINDERS_DENIED := "reminders_denied"
## Run tap (2026-12-29): „Tap to move" je po defaultu uključen. `tap_to_move_chosen` = igrač je sam
## dirao prekidač u Settings — samo tada vrijedi snimljena vrijednost (i isključeno ostaje isključeno).
## Bez zastavice je uključeno: `_save` snima cijeli rječnik, pa `tap_to_move: false` iz starijeg
## settings.cfg ne znači da ga je igrač isključio (katalog #430).
const K_TAP := "tap_to_move"
const K_TAP_CHOSEN := "tap_to_move_chosen"
const DEFAULTS := {
	"music": 80, "music_mute": false, "sfx": 100, "sfx_mute": false,
	"vibration": true, "reduce_motion": false, K_TAP: true, K_TAP_CHOSEN: false,
	K_REMINDERS: false, K_REMINDERS_ASKED: false, K_REMINDERS_DENIED: false,
	# Build 24 · K10 (Q9): znak oblika uz boju rijetkosti, po defaultu uključen.
	"rarity_shapes": true,
	# Build 24 · K11: mod za ljevake, po defaultu isključen.
	"left_handed": false,
}

## Build 24 · K11: čvorovi čiji raspored zavisi od moda za ljevake (Arena, run) — `on_left_handed_changed`.
const LEFT_HANDED_GROUP := "left_handed_layout"

static var _styles: Dictionary = {}


static func _cached(key: String, make: Callable) -> StyleBoxFlat:
	if not _styles.has(key):
		_styles[key] = make.call()
	return _styles[key]


static func box(bg: Color, radius: int, edge: int = 0, edge_color: Color = INK, shadow_y: int = 0, dashed: bool = false) -> StyleBoxFlat:
	var key := "%s|%d|%d|%s|%d|%s" % [bg.to_html(), radius, edge, edge_color.to_html(), shadow_y, dashed]
	return _cached(key, func() -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = bg
		s.set_corner_radius_all(radius)
		if edge > 0:
			s.border_color = edge_color
			s.set_border_width_all(edge)
		if shadow_y > 0:
			s.shadow_color = CARD_SHADOW
			s.shadow_size = 1   # isto kao UiJournal.golden_plaque_style: tvrda sjena
			s.shadow_offset = Vector2(0, shadow_y)
		s.anti_aliasing = true
		return s)


## StyleBoxFlat nema isprekidan rub — Dev kartica = DEV_BG + rub 4 ink (oznaka „Debug build“ nosi razliku).
static func section_card(dev: bool) -> StyleBoxFlat:
	return box(DEV_BG if dev else CARD, CARD_R, CARD_EDGE, INK, 0 if dev else CARD_SHADOW_Y)


static func restore_style(state: Restore) -> StyleBoxFlat:
	match state:
		Restore.BUSY: return box(BUSY, BUTTON_R, 4)
		Restore.DONE, Restore.NONE: return box(ON, BUTTON_R, 4)
		Restore.FAIL: return box(FAIL, BUTTON_R, 4, INK, BUTTON_SHADOW_Y)
	return box(CARD, BUTTON_R, 4, INK, BUTTON_SHADOW_Y)


static func restore_text(state: Restore) -> Array[String]:
	match state:
		Restore.BUSY: return [S.restoring, S.restore_busy_sub]
		Restore.DONE: return [S.restored, S.restore_done_sub]
		Restore.NONE: return [S.checked, S.restore_none_sub]
		Restore.FAIL: return [S.failed, S.restore_fail_sub]
	return [S.restore, S.restore_idle_sub]


## Slider: vrijednost 0–100 → x palca (position.x) i scale.x ispune. Bez _draw.
static func thumb_x(value: int) -> float:
	return float(value) / 100.0 * float(SLIDER_W - THUMB_D)


static func fill_scale(value: int) -> float:
	return clampf(float(value) / 100.0, 0.0, 1.0)


static func value_from_x(local_x: float) -> int:
	return roundi(clampf((local_x - THUMB_D * 0.5) / float(SLIDER_W - THUMB_D), 0.0, 1.0) * 100.0)


static func knob_x(on: bool) -> float:
	return float(KNOB_INSET + (KNOB_TRAVEL if on else 0))


## 0–100 → dB za AudioServer (0 → mute). Kriva je kvadratna (sluh je logaritamski): 80 → −3,9 dB,
## 50 → −12, 25 → −24 — linearna amplituda je na 50 % zvučala skoro kao puna (−6 dB) a sva
## promjena bila pri dnu. Glasnoća tema u katalogu je postavljena za default 80.
static func volume_db(value: int, muted: bool) -> float:
	if muted or value <= 0:
		return -80.0
	var k := float(value) / 100.0
	return linear_to_db(k * k)


static func load_settings(path: String = SETTINGS_PATH) -> Dictionary:
	var cfg := ConfigFile.new()
	var out := DEFAULTS.duplicate()
	if cfg.load(path) == OK:
		for k in DEFAULTS:
			out[k] = cfg.get_value("settings", k, DEFAULTS[k])
	out[K_TAP] = tap_to_move_of(out)
	return out


## Run tap: snimljena vrijednost vrijedi samo ako je igrač sam dirao prekidač; inače uključeno.
static func tap_to_move_of(values: Dictionary) -> bool:
	if bool(values.get(K_TAP_CHOSEN, false)):
		return bool(values.get(K_TAP, true))
	return true


static func save_settings(values: Dictionary, path: String = SETTINGS_PATH) -> void:
	if RealSaveGuard.writes_blocked():
		return
	var cfg := ConfigFile.new()
	for k in values:
		cfg.set_value("settings", k, values[k])
	cfg.save(path)


## Verzija iz project.godot (application/config/version).
static func version_text() -> String:
	return S.version % str(ProjectSettings.get_setting("application/config/version", "0.1.0"))


## Primijeni odmah (i na startu igre iz autoload-a).
static func apply(values: Dictionary) -> void:
	for pair in [["Music", "music"], ["SFX", "sfx"]]:
		var bus := AudioServer.get_bus_index(pair[0])
		if bus >= 0:
			AudioServer.set_bus_volume_db(bus, volume_db(int(values[pair[1]]), bool(values[pair[1] + "_mute"])))
			AudioServer.set_bus_mute(bus, bool(values[pair[1] + "_mute"]) or int(values[pair[1]]) == 0)
	GameState.vibration_enabled = bool(values.vibration)
	GameState.tap_to_move = bool(values.get(K_TAP, true))
	var rm_was := bool(GameState.reduce_motion)
	GameState.reduce_motion = bool(values.reduce_motion)   # UiPip čita Pip.reduce_motion iz ovoga
	# FIX-TEL-6b: prekidač u Settings djeluje odmah i na Pipove koji već dišu.
	if rm_was != GameState.reduce_motion:
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			tree.call_group("ui_pip", "on_reduce_motion_changed")
			tree.call_group(NotifyDot.GROUP, "on_reduce_motion_changed")
	# Build 24 · K10: znak rijetkosti — svaki čvor koji ga crta je u grupi i odmah se precrta.
	var shapes := bool(values.get("rarity_shapes", true))
	if shapes != UiPalette.rarity_shapes:
		UiPalette.rarity_shapes = shapes
		var tree2 := Engine.get_main_loop() as SceneTree
		if tree2 != null:
			tree2.call_group(UiPalette.RARITY_MARK_GROUP, "queue_redraw")
	# Build 24 · K11: mod za ljevake — otvorena Arena (hub stranica) se odmah presloži.
	var lh := bool(values.get("left_handed", false))
	if lh != GameState.left_handed:
		GameState.left_handed = lh
		var tree3 := Engine.get_main_loop() as SceneTree
		if tree3 != null:
			tree3.call_group(LEFT_HANDED_GROUP, "on_left_handed_changed")


static func vibrate(ms: int = 30) -> void:
	if GameState.vibration_enabled:
		Input.vibrate_handheld(ms)

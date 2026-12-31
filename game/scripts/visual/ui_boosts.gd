class_name UiBoosts
extends RefCounted

## U3b · tokeni i tekstovi pregleda 4 traka (Auto Merge, Magnet, Twin Seeds, Loot Boost) — Shop ›
## Boosters i Home › Boosts (shop-boosters/spec.md § 1, § 2, § 2b, § 4; plan-ugradnje § 6.6b).
## Brojevi se čitaju iz funkcija igre (GameState / UiCamp / UiHomeField), nikad ne prepisuju.

# --- Mjere (px igre) ---

## Pozornica pregleda (Arena / staza).
const STAGE := Vector2(984, 880)
const STAGE_RADIUS := 32
const STAGE_BORDER := 6
const STAGE_SHADOW_Y := 10
## Najmanja visina pozornice na niskim ekranima (dno ostaje: Pip i sjemenke se vide).
const STAGE_MIN_H := 600.0
## Oznaka „Country Bloom · Arena" / „Reduce motion" na pozornici.
const STAGE_CHIP_H := 64.0
const STAGE_CHIP_PX := 34
const STAGE_CHIP_PAD := 18.0
## Traka napretka petlje (dno pozornice).
const TICKER_H := 10.0

## Zaglavlje sheeta: ikona 124, naslov 64, opis 38.
const HEAD_ICON := 124.0
const HEAD_ICON_RADIUS := 34
const TITLE_PX := 64
const DESC_PX := 38
const SHEET_PAD_X := 48.0
## Čipovi nivoa: 4 u redu, 156 visoki.
const LVL_H := 156.0
const LVL_GAP := 14.0
const LVL_RADIUS := 30
const LVL_NUM_PX := 46
const LVL_SMALL_PX := 34
const LVL_NEXT_H := 44.0
const LVL_NEXT_PX := 30
const LVL_CHECK_D := 52.0
## Red „Preview: …" ispod nivoa i sitni red ispod dugmeta.
const SAY_PX := 36
const FINE_PX := 34
const FINE_LINES := 2
## Dugme kupovine u sheetu (puna širina).
const BUY_H := 140.0

## Vinjeta na Shop kartici: jedan frejm pozornice.
const VIGNETTE := Vector2(980, 300)
const VIGNETTE_TAG_H := 72.0
const VIGNETTE_TAG_PX := 36
const PREVIEW_PILL_H := 72.0
const PREVIEW_PILL_PX := 36
## Crtice nivoa na Shop kartici (ispod opisa).
const DASH := Vector2(56, 14)
const DASH_GAP := 10.0

# --- Boje ---

const OWNED := Color("#A8E6CF")
const OWNED_SOFT := Color("#DCF5EC")
const OK_INK := Color("#2E7A5E")
const NEXT_PILL := Color("#FFB88C")
const CHIP_BG := Color(1.0, 0.973, 0.941, 0.94)
const TICKER_BG := Color(0.176, 0.204, 0.212, 0.18)
const TICKER_FG := Color(0.176, 0.204, 0.212, 0.5)
const RUN_BG := Color("#2F4A33")
const ARENA_BG := Color("#B4D497")
const ICON_BG := {"automerge": Color("#DCF0F0"), "magnet": Color("#FDE3DE"), "twin": Color("#E2F3E8"), "loot": Color("#F1E6DA")}

# --- Tekstovi (engleski, spec § 2 „Tekstovi") ---

const DESC := {
	"automerge": "Merges a matching pair for you, in the Arena",
	"magnet": "Pulls nearby pickups to Pip, in runs",
	"twin": "A seed can drop as a pair, in runs",
	"loot": "More coins & seeds at the end of every run",
}
## Opis na Shop kartici (kraći, bez „in runs").
const CARD_SUB := {
	"automerge": "Merges a matching pair for you",
	"magnet": "Pulls nearby pickups to Pip",
	"twin": "A seed can drop as a pair",
	"loot": "More coins & seeds every run",
}
const S_OFF := "Off"
const S_OFF_LOWER := "off"
const S_NEXT := "Next"
const S_PREVIEW := "Preview"
const S_ARENA := "Arena"
const S_RUN := "Run"
const S_RM := "Reduce motion"
const S_SAME_PRICE_SHOP := "Same price as in Boosts on Home."
const S_SAME_PRICE_HOME := "Same price as in the Shop."
const S_TOP_LEVEL := "Top level. Each season has its own %s level."
const S_TOP_LEVEL_SHORT := "Top level"
## Krug 8 · zaglavlje Home Boosts sheeta.
const S_SHEET_TITLE := "Boosts"
const S_LEVELS_FOR := "Levels for "
const S_UPGRADE_TO := "Upgrade to Lv %d: %s."
const S_PREVIEW_SAY := "Preview: Lv %d, %s · Now %s"
const S_TWIN_COUNT := "%d %s in %d %s"
const S_LOOT_LINE := "This run: %d coins, %d seeds · with %s: %d and %d"
const S_LOOT_FROM := "from %d"

## Odakle je pregled otvoren (red ispod dugmeta).
const FROM_SHOP := "shop"
const FROM_HOME := "home"

## Reduce motion: smjena mirnih slika (spec § 4).
const RM_STEP_SEC := 2.4


static func track_name(track: String) -> String:
	return UiCamp.boost_name(track)


static func max_level() -> int:
	return UiCamp.UP_LEVELS


# --- Vrijednosti nivoa (iz igre) ---

static func magnet_reach(level: int) -> int:
	return int(GameState.get_magnet_radius_for_level(level))


static func twin_percent(level: int) -> int:
	return int(round(UiCamp.twin_chance(level) * 100.0))


static func loot_mult(level: int) -> float:
	return GameState.get_loot_multiplier_for_level(level)


static func loot_text(level: int) -> String:
	return "×%s" % str(UiHomeField.loot_multiplier(level))


static func merge_every(level: int) -> int:
	return int(UiCamp.auto_merge_interval(level))


## „every 6s" / „reach 95" / „8% pairs" / „loot ×1.25" — oznaka na vinjeti poslije „Lv N · ".
static func level_text(track: String, level: int) -> String:
	match track:
		"automerge":
			return "every %ds" % merge_every(level)
		"magnet":
			return "reach %d" % magnet_reach(level)
		"twin":
			return "%d%% pairs" % twin_percent(level)
	return "loot %s" % loot_text(level)


## Oznaka na vinjeti kartice: „Lv 2 · every 6s" / „Off".
static func tag_text(track: String, level: int) -> String:
	return "Lv %d · %s" % [level, level_text(track, level)] if level > 0 else S_OFF


## Mali red na čipu nivoa: „every 8s" / „reach 95" / „8%" / „×1.25".
static func chip_small(track: String, level: int) -> String:
	match track:
		"automerge":
			return "every %ds" % merge_every(level)
		"magnet":
			return "reach %d" % magnet_reach(level)
		"twin":
			return "%d%%" % twin_percent(level)
	return loot_text(level)


## Šta nivo radi, riječima pregleda: „a pair every 4s" / „reach 260" / „16% of seeds drop as a pair" /
## „loot ×1.25 at run end".
static func what_text(track: String, level: int) -> String:
	match track:
		"automerge":
			return "a pair every %ds" % merge_every(level)
		"magnet":
			return "reach %d" % magnet_reach(level)
		"twin":
			return "%d%% of seeds drop as a pair" % twin_percent(level)
	return "loot %s at run end" % loot_text(level)


## „Now …": trenutni nivo igrača; Lv 0 = „off", osim Magneta (osnovni domet radi i bez boosta).
static func now_text(track: String, level: int) -> String:
	if level <= 0:
		return "reach %d" % magnet_reach(0) if track == "magnet" else S_OFF_LOWER
	return chip_small(track, level)


## „Preview: Lv 3, a pair every 4s · Now every 8s".
static func preview_say(track: String, selected: int, owned: int) -> String:
	return S_PREVIEW_SAY % [selected, what_text(track, selected), now_text(track, owned)]


## Prvi dio reda ispod dugmeta: „Upgrade to Lv 2: reach 150." (Auto Merge: „a pair every 6s").
static func upgrade_to_text(track: String, level: int) -> String:
	var what := "a pair every %ds" % merge_every(level) if track == "automerge" else level_text(track, level)
	return S_UPGRADE_TO % [level, what]


static func top_level_text(track: String) -> String:
	return S_TOP_LEVEL % track_name(track)


## Ime sezone za oznaku pozornice i naslov sheeta.
static func season_name(season_id: String) -> String:
	var def := GameState.get_season_def(season_id)
	return def.display_name if def != null else season_id.capitalize()


## „Country Bloom · Arena" / „Country Bloom · Run".
static func stage_label(track: String, season_id: String) -> String:
	return "%s · %s" % [season_name(season_id), S_ARENA if track == "automerge" else S_RUN]


## Red „Uses flowers saved for <sezona>." za JEDAN trak (odluka 17): isti uslov kao
## GameState.upgrade_uses_kept_flowers, samo za ovaj trak — cvijet nivoa je ★3, rezerva > 0,
## kupovina se može platiti, a poslije nje stash pada ispod rezerve. Prazno = ne treba.
static func kept_note(track: String, season_id: String) -> String:
	var level := GameState.get_upgrade_level(track, season_id)
	if level >= UiCamp.UP_LEVELS:
		return ""
	if GameState.upgrade_button_state(track, season_id) != UiCamp.UP_CAN:
		return ""
	var flower := GameState.upgrade_flower_type(season_id, level)
	if flower.is_empty() or flower != GameState.star3_type_id_for_season(season_id):
		return ""
	var reserve := GameState.upgrade_flower_reserve(flower)
	if reserve <= 0:
		return ""
	var have := int(GameState.garden_crystal_stash.get(flower, 0))
	if have - UiCamp.upgrade_flower_cost(level) >= reserve:
		return ""
	var next_id := GameState.next_locked_free_id()
	if next_id.is_empty():
		return ""
	return UiHomeField.S_UPGRADE_USES_KEPT % season_name(next_id) + "."


## Cijeli red ispod dugmeta (spec § 2 Tekstovi).
static func fine_text(track: String, season_id: String, from: String) -> String:
	var level := GameState.get_upgrade_level(track, season_id)
	if level >= UiCamp.UP_LEVELS:
		return top_level_text(track)
	var kept := kept_note(track, season_id)
	var tail := kept if not kept.is_empty() else (S_SAME_PRICE_HOME if from == FROM_HOME else S_SAME_PRICE_SHOP)
	return "%s %s" % [upgrade_to_text(track, level + 1), tail]


## Kupovina nivoa — iste funkcije kao Home (nivo je isti na oba mjesta). true = kupljeno.
static func try_buy(track: String) -> bool:
	match track:
		"magnet":
			return GameState.try_upgrade_magnet("")
		"loot":
			return GameState.try_upgrade_multiplier("")
		"twin":
			return GameState.try_upgrade_twin()
		"automerge":
			return GameState.try_upgrade_automerge()
	return false

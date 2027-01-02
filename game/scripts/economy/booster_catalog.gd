class_name BoosterCatalog
extends RefCounted

## Shop · Boosters katalog (U3a, spec shop-boosters § 5): jedini izvor sekcija i redova taba
## Boosters. Novi booster = jedan red ovdje (+ scenarij pozornice ako ima sheet).
##   SECTIONS — redom kako se crtaju; sekcija bez ijedne vidljive kartice se ne crta.
##   ROWS     — id reda, sekcija, `kind`:
##     once    — kupi se jednom, zauvijek (Merge Hint; `booster` = id iz MonetizationConfig)
##     levels  — nivoi po sezoni (4 traka iz U3b; `track` iz GameState.UPGRADE_TRACKS). Kartice
##               pravi U3b: `TRACK_CARD.make_shop_card(track) -> Control`, samo ako fajl postoji
##     repeat  — ponovljivo (Loot Burst; nestane kad su sve besplatne sezone otvorene)
##   `preview` — scenarij sheeta: "hint" (Merge Hint, U3a), "auto" / "run" (U3b), "" = nema sheeta.
## Primjer boostera sa zalihom (`stock`) iz mockupa ostaje vani (spec § 1).
## Čisti podaci: bez GameState / IAPManager, pa ga GUT i smokeovi čitaju bez autoloada.

const TRACK_CARD := "res://scripts/ui/boosts/boost_track_card.gd"
const TRACK_CARD_FACTORY := "make_shop_card"

const KIND_ONCE := "once"
const KIND_LEVELS := "levels"
const KIND_REPEAT := "repeat"

const SECTION_ARENA := "arena"
const SECTION_RUN := "run"
const SECTION_SEASON := "season"

const SECTIONS: Array[Dictionary] = [
	{"id": SECTION_ARENA, "title": "Arena helpers", "icon": "res://assets/ui/arena/icon_target.svg"},
	{"id": SECTION_RUN, "title": "Run boosts", "icon": "res://assets/ui/chrome/icon_seed.svg"},
	{"id": SECTION_SEASON, "title": "Season boosts", "icon": "res://assets/ui/chrome/icon_flower.svg"},
]

const ROWS: Array[Dictionary] = [
	{"id": "merge_hint", "section": SECTION_ARENA, "kind": KIND_ONCE, "booster": "merge_hint", "preview": "hint"},
	{"id": "auto_merge", "section": SECTION_ARENA, "kind": KIND_LEVELS, "track": "automerge", "preview": "auto"},
	{"id": "magnet", "section": SECTION_RUN, "kind": KIND_LEVELS, "track": "magnet", "preview": "run"},
	{"id": "loot_boost", "section": SECTION_RUN, "kind": KIND_LEVELS, "track": "loot", "preview": "run"},
	{"id": "twin_seeds", "section": SECTION_RUN, "kind": KIND_LEVELS, "track": "twin", "preview": "run"},
	{"id": "loot_burst", "section": SECTION_SEASON, "kind": KIND_REPEAT, "booster": "loot_burst", "preview": ""},
]


static func section_ids() -> Array[String]:
	var out: Array[String] = []
	for s in SECTIONS:
		out.append(str(s["id"]))
	return out


static func section(section_id: String) -> Dictionary:
	for s in SECTIONS:
		if str(s["id"]) == section_id:
			return s
	return {}


static func rows_in(section_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in ROWS:
		if str(r["section"]) == section_id:
			out.append(r)
	return out


static func row(row_id: String) -> Dictionary:
	for r in ROWS:
		if str(r["id"]) == row_id:
			return r
	return {}


static func row_ids() -> Array[String]:
	var out: Array[String] = []
	for r in ROWS:
		out.append(str(r["id"]))
	return out


## Red kataloga za booster iz MonetizationConfig (merge_hint / loot_burst); "" ako ga nema.
static func row_for_booster(booster_id: String) -> String:
	for r in ROWS:
		if str(r.get("booster", "")) == booster_id:
			return str(r["id"])
	return ""


## Red kataloga za trak iz GameState.UPGRADE_TRACKS; "" ako ga nema.
static func row_for_track(track: String) -> String:
	for r in ROWS:
		if str(r.get("track", "")) == track:
			return str(r["id"])
	return ""


## Ima li red sheet s pregledom (tap na karticu van dugmeta).
static func has_preview(row_id: String) -> bool:
	return not str(row(row_id).get("preview", "")).is_empty()

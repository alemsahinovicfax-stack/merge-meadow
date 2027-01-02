## Berba cvijeća na Home polju (FIX-TEL-7c, 2026-12-09). Owned by GameState as `field_harvest`.
##
## Izrasli ★3 cvijet se bere tapom: coini po rijetkosti (2 / 3 / 5). Ubrano mjesto pamti trenutak
## i broj runova u tom trenutku; rast je izveden (ništa ne otkucava): korak = 1 run koji vrijedi za
## polje ILI STEP_SEC sekundi, zbraja se. Build 21 (10a): run vrijedi samo kad je level pređen ili je
## Endless trajao 2+ min (GameState.run_counts_for_field) — pad više ne pomjera polje. Faza 0 = sivi ★1 izdanak, 1 = ★2 pupoljak, READY (2) = ★3, bere se.
## FIX-TEL-8b: uz coine berba sa šansom SEED_CHANCE daje 1 sjeme vrste ubranog cvijeta (u korpu).
## FIX-TEL-9c (2026-12-10): BEZ dnevnih stropova (vlasnik: „ne želim limite"). Bug „cvijeće ne
## pušta ništa" su bili upravo stropovi 7c / 8b (60 coina, 6 sjemena dnevno — poslije ~4 runa u
## danu svaka berba je davala 0). Sada: coini uvijek kad je mjesto izraslo; sjeme 60 % po berbi,
## ali svako mjesto (sezona + indeks) najviše JEDNOM dnevno (seed_days). Bacanje je injektabilno
## (seed_roll) za testove.
## Plan: docs/06-production/plan-fix-tel-7c-cvijece-polje.md, plan-fix-tel-8b-polje-berba.md,
## plan-fix-tel-9c-polje-pip.md.
class_name FieldHarvestDomain
extends RefCounted

const READY := 2
const STEP_SEC := 7200
const COINS_BY_RARITY := {1: 2, 2: 3, 3: 5}
## Šansa da berba da i sjeme te vrste (sim ekonomije: economy_sim.gd, FIX-TEL-8b / 9c).
const SEED_CHANCE := 0.6

## season_id → {"spot_index": [pick_unix, runs_total_at_pick]}
var picked: Dictionary = {}
## Runovi koji vrijede za polje (pređen level, Endless 2+ min) od uvođenja berbe. Do builda 21 se
## brojao svaki kraj runa (i pad) — stari zapisi [pick_unix, runs] ostaju tačni, broj samo sporije raste.
var runs_total: int = 0
## FIX-TEL-9c: season_id → {"spot_index": "YYYY-MM-DD"} — dan kad je mjesto zadnji put pustilo sjeme.
var seed_days: Dictionary = {}
## Oblačić „korpa puna" se pokaže jednom po danu.
var bag_note_day: String = ""
## Test: func() -> float u [0, 1); prazno = randf(). Ne čuva se u saveu.
var seed_roll: Callable = Callable()

## Untyped on purpose — see cosmetics.gd for why.
var _owner: Variant


func _init(owner: Variant) -> void:
	_owner = owner


func reset() -> void:
	picked = {}
	runs_total = 0
	seed_days = {}
	bag_note_day = ""


## Stari save (7c: day / coins / cap_note; 8b: seeds_day / seeds) — ti ključevi su bili samo
## brojači dnevnih stropova; ovdje se ne čitaju (strop više ne postoji), ništa se ne gubi.
func apply_from_save(data: Dictionary) -> void:
	reset()
	var raw: Variant = data.get("field_harvest", {})
	if not raw is Dictionary:
		return
	var d := raw as Dictionary
	runs_total = maxi(0, int(d.get("runs", 0)))
	bag_note_day = str(d.get("bag_note", ""))
	picked = _clean_spots(d.get("picked", {}), true)
	seed_days = _clean_spots(d.get("seed_days", {}), false)


## {season: {spot: v}} iz JSON-a; pick = [unix, runs] parovi, inače dan kao tekst.
static func _clean_spots(raw: Variant, pairs: bool) -> Dictionary:
	var out: Dictionary = {}
	if not raw is Dictionary:
		return out
	for season_id in raw:
		var spots: Variant = raw[season_id]
		if not spots is Dictionary:
			continue
		var clean: Dictionary = {}
		for key in spots:
			var v: Variant = spots[key]
			if pairs:
				if v is Array and (v as Array).size() >= 2:
					clean[str(key)] = [int(v[0]), int(v[1])]
			elif (v is String or v is StringName) and not str(v).is_empty():
				clean[str(key)] = str(v)
		if not clean.is_empty():
			out[str(season_id)] = clean
	return out


func to_save_dict() -> Dictionary:
	return {"field_harvest": {
		"runs": runs_total,
		"bag_note": bag_note_day,
		"picked": picked.duplicate(true),
		"seed_days": seed_days.duplicate(true),
	}}


func note_run() -> void:
	runs_total += 1


static func coins_for_rarity(rarity: int) -> int:
	return int(COINS_BY_RARITY.get(clampi(rarity, 1, 3), 2))


func is_picked(season_id: String, spot: int) -> bool:
	return (picked.get(season_id, {}) as Dictionary).has(str(spot))


## Broj koraka rasta od berbe (run + puni STEP_SEC intervali).
func steps(season_id: String, spot: int, now: int) -> int:
	var rec: Variant = (picked.get(season_id, {}) as Dictionary).get(str(spot))
	if not rec is Array:
		return READY
	var runs := maxi(0, runs_total - int(rec[1]))
	var secs := maxi(0, now - int(rec[0]))
	return runs + int(secs / STEP_SEC)


## 0 = sivi ★1, 1 = ★2, READY = ★3 spreman.
func stage(season_id: String, spot: int, now: int) -> int:
	return mini(READY, steps(season_id, spot, now))


## Sekunde do sljedećeg koraka (samo sat; run ga preskoči). 0 kad je spreman.
func secs_to_next(season_id: String, spot: int, now: int) -> int:
	if stage(season_id, spot, now) >= READY:
		return 0
	var rec: Array = (picked[season_id] as Dictionary)[str(spot)]
	var secs := maxi(0, now - int(rec[0]))
	return STEP_SEC - (secs % STEP_SEC)


## Runova do spremnog (bez sata).
func runs_to_ready(season_id: String, spot: int, now: int) -> int:
	return maxi(0, READY - steps(season_id, spot, now))


## Ima li sezona ubrano mjesto koje još raste (izdanak / pupoljak) — za liniju na plijenu poslije pada.
func has_growing(season_id: String, now: int) -> bool:
	for key in (picked.get(season_id, {}) as Dictionary):
		if stage(season_id, int(key), now) < READY:
			return true
	return false


## Bere spremno mjesto: vraća coine po rijetkosti (uvijek, bez stropa) ili -1 ako nije spremno.
## Coine u novčanik dodaje pozivalac (GameState).
func pick(season_id: String, spot: int, rarity: int, now: int) -> int:
	if stage(season_id, spot, now) < READY:
		return -1
	var spots: Dictionary = picked.get(season_id, {})
	spots[str(spot)] = [now, runs_total]
	picked[season_id] = spots
	return coins_for_rarity(rarity)


## Mjesto danas još nije pustilo sjeme. Datum vraćen unazad nije novi dan (review N-16).
func can_drop_seed(season_id: String, spot: int, today: String) -> bool:
	return ActivityLog.is_new_day(str((seed_days.get(season_id, {}) as Dictionary).get(str(spot), "")), today)


## Bacanje za sjeme uz berbu (poslije uspješnog pick): SEED_CHANCE, samo ako mjesto danas još
## nije pustilo sjeme. Ništa ne bilježi — dan se upiše tek kad sjeme uđe u korpu (note_seed),
## da puna korpa ne „potroši" današnje sjeme tog mjesta.
func roll_seed(season_id: String, spot: int, today: String) -> bool:
	if not can_drop_seed(season_id, spot, today):
		return false
	var r := float(seed_roll.call()) if seed_roll.is_valid() else randf()
	return r < SEED_CHANCE


func note_seed(season_id: String, spot: int, today: String) -> void:
	var spots: Dictionary = seed_days.get(season_id, {})
	spots[str(spot)] = today
	seed_days[season_id] = spots


## Review N-46: dani sjemena poslije dana `after` (sat je bio ispred) postanu `to` — inače bi mjesto
## čekalo da kalendar stigne do tog dana.
func clamp_seed_days_after(after: int, to: String) -> void:
	for season_id in seed_days.keys():
		var days: Dictionary = seed_days[season_id]
		for key in days.keys():
			if ActivityLog.day_number(str(days[key])) > after:
				days[key] = to


## true jednom dnevno — za oblačić „Basket full" kad sjeme nije stalo u korpu.
func take_bag_note(today: String) -> bool:
	if bag_note_day == today:
		return false
	bag_note_day = today
	return true


## Spremna mjesta se brišu iz zapisa; dani sjemena prije današnjeg isto (save ostaje mali). Dan poslije
## današnjeg (sat vraćen unazad, N-16) ostaje — inače bi mjesto opet pustilo sjeme.
func prune(now: int, today: String = "") -> void:
	for season_id in picked.keys():
		var spots: Dictionary = picked[season_id]
		for key in spots.keys():
			if stage(str(season_id), int(key), now) >= READY:
				spots.erase(key)
		if spots.is_empty():
			picked.erase(season_id)
	if today.is_empty():
		return
	for season_id in seed_days.keys():
		var days: Dictionary = seed_days[season_id]
		for key in days.keys():
			if ActivityLog.is_new_day(str(days[key]), today):
				days.erase(key)
		if days.is_empty():
			seed_days.erase(season_id)

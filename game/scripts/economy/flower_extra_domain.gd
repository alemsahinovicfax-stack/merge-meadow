## Build 21 (P10 / 10b + g4): koje cvijeće igrač smije prodati. Prije je ovo bilo privatno u
## Campu (`_reserve_map`); sada je ovdje jer tačka na Campu u footeru mora raditi i kad Camp
## stranica nije učitana. Owned by GameState as `flower_extra_domain`.
##
## Po vrsti cvijeta: `čuvaš` = cvijeće za sljedeći nivo svakog boosta (Magnet / Loot Boost /
## Twin Seeds) u svakoj otključanoj sezoni + ★3 prethodne besplatne sezone za sljedeću besplatnu
## sezonu. `višak = imaš − čuvaš` (Recommended to sell), `rezerva = min(imaš, čuvaš)`
## (Not recommended to sell). Prodaja je i dalje meka — ništa se ne zaključava tvrdo.
##
## Tačka „novi višak" (odluka vlasnika 2026-12-21): `seen` = višak po vrsti kad ga je igrač
## zadnji put vidio (save ključ `camp_flowers_seen`). Tačka gori kad neka vrsta ima više viška
## nego što je viđeno; kad višak padne, zapamćeni broj se spusti, pa sljedeći rast opet pali tačku.
class_name FlowerExtraDomain
extends RefCounted

const SAVE_KEY := "camp_flowers_seen"
## Cilj čipa rezerve kad ga čuvaju 2+ boosta (UiCamp.S_BOOSTS).
const BOOSTS_TARGET := "Boosts"

var seen: Dictionary = {}

## Untyped on purpose — see cosmetics.gd for why.
var _owner: Variant
var _map_sig: String = ""
var _map: Dictionary = {}
var _new_key: String = ""
var _new_val: bool = false


func _init(owner: Variant) -> void:
	_owner = owner


func apply_from_save(data: Dictionary) -> void:
	seen = SaveDictUtils.parse_string_int_dict(data.get(SAVE_KEY, {}))
	invalidate()


func to_save_dict() -> Dictionary:
	return {SAVE_KEY: seen.duplicate()}


## Testovi / dev: zaboravi keš (npr. kad se sezone otključaju bez promjene potpisa).
func invalidate() -> void:
	_map_sig = ""
	_new_key = ""


# --- Rezerva ---

## Mapa rezervi po vrsti (keš). Vrijednost: {type_id, need, season_need, season_id, season_name,
## boost_need, tracks, sheet_season_id, who, plural, target}. Ne mijenjati vraćeni rječnik.
func reserve_map() -> Dictionary:
	var sig := _signature()
	if sig != _map_sig:
		_map_sig = sig
		_map = _build_map()
	return _map


## Rezerva zavisi od sezona i nivoa boostova, ne od stasha — potpis je od hasheva (jeftino, jer
## se `refresh_top_bar` zove ~10× u sekundi dok igrač drži Trade).
func _signature() -> String:
	var seasons: Variant = _owner.seasons_domain
	return "%d|%d|%d|%d|%d|%s" % [
		(_owner.season_upgrades as Dictionary).hash(),
		(seasons.unlocked as Array).hash(),
		(seasons.owned_paid as Array).hash(),
		int(_owner.magnet_level),
		int(_owner.multiplier_level),
		str(_owner.active_season_id),
	]


func _build_map() -> Dictionary:
	var out := {}
	var season := _season_reserve()
	var season_type := str(season.get("type_id", ""))
	if not season_type.is_empty():
		out[season_type] = _entry(season_type, season, [], 0)
	var tracks_by_type := {}
	var need_by_type := {}
	var tint_by_type := {}
	for sid in _owner.list_playable_season_ids():
		for track in _owner.UPGRADE_TRACKS:
			var level := int(_owner.get_upgrade_level(track, sid))
			if level >= UiCamp.UP_LEVELS:
				continue
			var type_id := str(_owner.upgrade_flower_type(sid, level))
			if type_id.is_empty():
				continue
			if not tracks_by_type.has(type_id):
				tracks_by_type[type_id] = []
				need_by_type[type_id] = 0
				tint_by_type[type_id] = str(sid)
			var tracks: Array = tracks_by_type[type_id]
			if not tracks.has(track):
				tracks.append(track)
			need_by_type[type_id] = int(need_by_type[type_id]) + UiCamp.upgrade_flower_cost(level)
	for type_id in tracks_by_type:
		var base: Dictionary = season if season_type == str(type_id) else {}
		var e := _entry(str(type_id), base, tracks_by_type[type_id], int(need_by_type[type_id]))
		e["sheet_season_id"] = tint_by_type[type_id]
		out[str(type_id)] = e
	return out


## ★3 tip i broj koji sljedeća besplatna sezona traži (npr. 40 Harvest Pumpkin za Frost Orchard).
func _season_reserve() -> Dictionary:
	var next_id := str(_owner.next_locked_free_id())
	if next_id.is_empty():
		return {}
	var def: SeasonDef = _owner.get_season_def(next_id)
	if def == null or def.t3_flowers_required <= 0:
		return {}
	var prev := str(_owner.previous_free_id_for(next_id))
	if prev.is_empty():
		return {}
	var type_id := str(_owner.star3_type_id_for_season(prev))
	if type_id.is_empty():
		return {}
	return {
		"type_id": type_id,
		"need": def.t3_flowers_required,
		"season_id": next_id,
		"season_name": def.display_name,
	}


func _entry(type_id: String, season: Dictionary, tracks: Array, boost_need: int) -> Dictionary:
	var season_need := int(season.get("need", 0))
	var season_name := str(season.get("season_name", ""))
	var who: Array = UiCamp.reserve_who(season_name, tracks)
	var target := season_name
	if target.is_empty():
		target = UiCamp.boost_name(str(tracks[0])) if tracks.size() == 1 else BOOSTS_TARGET
	return {
		"type_id": type_id,
		"need": season_need + boost_need,
		"season_need": season_need,
		"season_id": str(season.get("season_id", "")),
		"season_name": season_name,
		"boost_need": boost_need,
		"tracks": tracks.duplicate(),
		"sheet_season_id": "",
		"who": str(who[0]),
		"plural": bool(who[1]),
		"target": target,
	}


func need_of(type_id: String) -> int:
	return int((reserve_map().get(type_id, {}) as Dictionary).get("need", 0))


func _have(type_id: String) -> int:
	return int(_owner.garden_crystal_stash.get(type_id, 0))


func extra(type_id: String) -> int:
	return maxi(0, _have(type_id) - need_of(type_id))


func kept(type_id: String) -> int:
	return mini(_have(type_id), need_of(type_id))


# --- Liste za Camp ---

## Recommended to sell: {type_id, count (= višak), have, display_name, rarity, price}; vrijednost
## (zlatne prve), pa ime.
func extra_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in _owner.get_garden_crystal_entries():
		var type_id := str(e.get("type_id", ""))
		var n := extra(type_id)
		if n <= 0:
			continue
		var d: Dictionary = e.duplicate()
		d["have"] = _have(type_id)
		d["count"] = n
		d["price"] = int(_owner.crystal_exchange_coins_for_type(type_id))
		out.append(d)
	out.sort_custom(_by_value)
	return out


static func _by_value(a: Dictionary, b: Dictionary) -> bool:
	var pa := int(a.get("price", 0))
	var pb := int(b.get("price", 0))
	if pa != pb:
		return pa > pb
	return str(a.get("display_name", "")).naturalnocasecmp_to(str(b.get("display_name", ""))) < 0


## Not recommended to sell: {type_id, count (= rezerva), have, need, display_name, rarity, reserve};
## prvo cvijeće koje čuvaju boostovi, a ★3 za sljedeću sezonu zadnji (FIX-TEL-9e redoslijed).
func kept_entries() -> Array[Dictionary]:
	var map := reserve_map()
	var boost_part: Array[Dictionary] = []
	var season_part: Array[Dictionary] = []
	for e in _owner.get_garden_crystal_entries():
		var type_id := str(e.get("type_id", ""))
		var info: Dictionary = map.get(type_id, {})
		if info.is_empty():
			continue
		var n := kept(type_id)
		if n <= 0:
			continue
		var d: Dictionary = e.duplicate()
		d["have"] = _have(type_id)
		d["need"] = int(info.get("need", 0))
		d["count"] = n
		d["reserve"] = info
		if int(info.get("season_need", 0)) > 0:
			season_part.append(d)
		else:
			boost_part.append(d)
	boost_part.append_array(season_part)
	return boost_part


## Zbir za Sell all extra: {coins, flowers, kinds}.
func extra_totals() -> Dictionary:
	var coins := 0
	var flowers := 0
	var kinds := 0
	for e in extra_entries():
		var n := int(e.get("count", 0))
		coins += n * int(e.get("price", 0))
		flowers += n
		kinds += 1
	return {"coins": coins, "flowers": flowers, "kinds": kinds}


## Sell all extra (g4): proda SAV višak svih vrsta. Nikad ne dira rezervu ni vreću sjemena.
## Vraća {coins, flowers, kinds}; coini su već dodani u novčanik. Poslije je sav višak „viđen".
func sell_all() -> Dictionary:
	var coins := 0
	var flowers := 0
	var kinds := 0
	for e in extra_entries():
		var type_id := str(e.get("type_id", ""))
		var n := extra(type_id)
		if n <= 0:
			continue
		var taken := int(_owner.crystal_stash_domain.take_many(type_id, n))
		if taken <= 0:
			continue
		coins += taken * int(_owner.crystal_exchange_coins_for_type(type_id))
		flowers += taken
		kinds += 1
	if coins > 0:
		_owner._add_coins(coins, "camp")
		_owner.note_analytics("camp_sale", {"flowers": flowers, "seeds": 0})
	mark_seen()
	return {"coins": coins, "flowers": flowers, "kinds": kinds}


# --- Tačka „novi višak" ---

## P11-C: samo aktivna sezona — tačka ne svijetli za višak koji se u Campu ne vidi.
func current_extras() -> Dictionary:
	var out := {}
	for type_id in _owner.garden_crystal_stash:
		if not _owner.in_active_season(str(type_id)):
			continue
		var n := extra(str(type_id))
		if n > 0:
			out[str(type_id)] = n
	return out


func has_new() -> bool:
	var key := "%d|%s|%d" % [(_owner.garden_crystal_stash as Dictionary).hash(), _signature(), seen.hash()]
	if key == _new_key:
		return _new_val
	var cur := current_extras()
	_lower_seen(cur)
	var on := false
	for type_id in cur:
		if int(cur[type_id]) > int(seen.get(type_id, 0)):
			on = true
			break
	_new_key = "%d|%s|%d" % [(_owner.garden_crystal_stash as Dictionary).hash(), _signature(), seen.hash()]
	_new_val = on
	return on


## Višak koji je pao (prodaja, boost, nova sezona) spusti zapamćeni broj — inače bi novih par
## komada poslije prodaje ostalo „viđeno".
func _lower_seen(cur: Dictionary) -> void:
	for type_id in seen.keys():
		var n := int(cur.get(type_id, 0))
		if n <= 0:
			seen.erase(type_id)
		elif n < int(seen[type_id]):
			seen[type_id] = n


func mark_seen() -> bool:
	var cur := current_extras()
	if cur == seen:
		return false
	seen = cur
	_new_key = ""
	return true

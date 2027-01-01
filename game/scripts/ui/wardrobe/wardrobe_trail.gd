class_name WardrobeTrail
extends RefCounted

## Ormar · Trail: više ukrasa uključeno odjednom (redizajn 2027-01, garderoba-plan § 3.5).
## Tanak šav prema API-ju grane `claude/trail-decor-v2` (spec trail-ukrasi-v2 § 4):
##   GameState.set_trail_enabled(id, on) -> bool · get_enabled_trail_ids() -> Array[String]
##   GameState.is_trail_enabled(id) · trail_season_of(id) · signal trail_enabled_changed(ids)
## Dok tog API-ja nema (has_method / has_signal), Trail radi kao stari slot s jednom stvari:
## uključi = obuci samo taj ukras, isključi = skini ga. Kad trail-decor-v2 uđe, ništa se ovdje ne mijenja.

const SLOT := "trail"

## Testovi: zamjena za GameState s API-jem trail-decor-v2 (null = pravi GameState).
static var api: Object = null


static func _gs() -> Object:
	return api if api != null else GameState


## Pravi API s više uključenih postoji (trail-decor-v2 spojen).
static func multi() -> bool:
	return _gs().has_method("set_trail_enabled") and _gs().has_method("get_enabled_trail_ids")


## Uključeni ukrasi, redom uključivanja (bez API-ja: nošeni ukras slota, ako ga ima).
static func enabled_ids() -> Array[String]:
	var out: Array[String] = []
	if multi():
		for v in (_gs().call("get_enabled_trail_ids") as Array):
			out.append(str(v))
		return out
	var cur := GameState.get_equipped_cosmetic(SLOT)
	if not cur.is_empty():
		out.append(cur)
	return out


static func is_on(item_id: String) -> bool:
	if item_id.is_empty():
		return false
	if _gs().has_method("is_trail_enabled"):
		return bool(_gs().call("is_trail_enabled", item_id))
	return enabled_ids().has(item_id)


## Prekidač jednog ukrasa. `false` = ništa se nije promijenilo (nije tvoj, već je tako).
static func set_on(item_id: String, on: bool) -> bool:
	if item_id.is_empty() or not GameState.owns_cosmetic(item_id) or is_on(item_id) == on:
		return false
	if multi():
		return bool(_gs().call("set_trail_enabled", item_id, on))
	# Bez API-ja: slot s jednom stvari — isti put kao Looks (apply_wardrobe sa svim slotovima, F3 / Q-04).
	var pending := {}
	for s in CosmeticCatalog.slot_ids():
		var eq := GameState.get_equipped_cosmetic(str(s))
		if not eq.is_empty():
			pending[str(s)] = eq
	if on:
		pending[SLOT] = item_id
	else:
		pending.erase(SLOT)
	return not GameState.apply_wardrobe(pending).is_empty()


## Sezona ukrasa ("" = opšti; sezonski se vidi samo u runu svoje sezone).
static func season_of(item_id: String) -> String:
	if _gs().has_method("trail_season_of"):
		return str(_gs().call("trail_season_of", item_id))
	return ""


## Signal promjene: pravi `trail_enabled_changed` ako postoji (uz njega uvijek ide i cosmetics_changed).
static func connect_changed(target: Callable) -> void:
	if _gs().has_signal("trail_enabled_changed") and not _gs().is_connected("trail_enabled_changed", target):
		_gs().connect("trail_enabled_changed", target)

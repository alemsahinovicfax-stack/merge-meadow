extends RefCounted

## Build 24 · § 12.5 (D7): „najbolji nalaz" runa — sjeme koje Pip poslije runa drži na Home polju.
## Izbor: najveća rijetkost (★), pa najviše komada, pa ime (abecedno), pa id. Plijen bez sjemena → {}.
## Bez čvorova i bez GameStatea (ime se može dati kao Callable), pa ga GUT testira direktno.

const S_BEST_FIND := "Best find: %s ×%d"


## {type_id, count, rarity} ili {} kad u vreći nema nijednog sjemena.
static func pick(bag: Dictionary, name_of: Callable = Callable()) -> Dictionary:
	var best := {}
	var best_name := ""
	for key in bag:
		var type_id := str(key)
		var n := int(bag[key])
		if type_id.is_empty() or n <= 0:
			continue
		var rarity := SeedCatalog.rarity(type_id)
		var nm := _name(type_id, name_of)
		if best.is_empty() or _better(rarity, n, nm, type_id, best, best_name):
			best = {"type_id": type_id, "count": n, "rarity": rarity}
			best_name = nm
	return best


static func _better(rarity: int, n: int, nm: String, type_id: String, best: Dictionary, best_name: String) -> bool:
	if rarity != int(best["rarity"]):
		return rarity > int(best["rarity"])
	if n != int(best["count"]):
		return n > int(best["count"])
	if nm != best_name:
		return nm.naturalnocasecmp_to(best_name) < 0
	return type_id < str(best["type_id"])


static func _name(type_id: String, name_of: Callable) -> String:
	if name_of.is_valid():
		return str(name_of.call(type_id))
	var named := SeedCatalog.display_name(type_id)
	return named if not named.is_empty() else type_id.capitalize()


## Tekst oblačića na tap: „Best find: Barn Tulip ×3".
static func bubble_text(find: Dictionary, name_of: Callable = Callable()) -> String:
	if find.is_empty():
		return ""
	return S_BEST_FIND % [_name(str(find["type_id"]), name_of), int(find["count"])]

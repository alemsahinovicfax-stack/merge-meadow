class_name WardrobeTrail
extends RefCounted

## Ormar · Trail: više ukrasa uključeno odjednom (redizajn 2027-01, garderoba-plan § 3.5), preko API-ja
## Trail v2 (trail-ukrasi-v2 § 4, `claude/trail-decor-v2` @ fcadea8). Isti prekidač koristi i Shop › Looks
## (`set_trail_enabled`), pa Ormar i Looks uvijek pokazuju isto.
## Promjenu Ormar čita iz `cosmetics_changed`: `trail_enabled_changed` uvijek ide odmah poslije njega
## (Cosmetics._emit_changed), pa drugi slušalac samo udvostruči osvježavanje.
## Koristi GameState: `-s` smoke ga ne smije imenovati statički (greske-katalog #250, #497).

const SLOT := "trail"


## Uključeni ukrasi, redom uključivanja (svih sezona).
static func enabled_ids() -> Array[String]:
	return GameState.get_enabled_trail_ids()


static func is_on(item_id: String) -> bool:
	return not item_id.is_empty() and GameState.is_trail_enabled(item_id)


## Prekidač jednog ukrasa. `false` = ništa se nije promijenilo (nije tvoj, nije Trail, već je tako).
## Snima „uskoro" (F3), kao tap na karticu.
static func set_on(item_id: String, on: bool) -> bool:
	if item_id.is_empty():
		return false
	return GameState.set_trail_enabled(item_id, on)


## Sezona ukrasa ("" = opšti; sezonski se vidi samo u runu svoje sezone).
static func season_of(item_id: String) -> String:
	return GameState.trail_season_of(item_id)

extends RefCounted

## Sonda Journala (U0a ju je napravio za ember_fen_smoke; vlasnik poslije U4). U4 mijenja Journal →
## mijenja SAMO ovu sondu. Bez autoloada i UI klasa (preload iz smokea prije autoloada).

const UI_JOURNAL := "res://scripts/visual/ui_journal.gd"


## Grupe sezona kako ih Journal slaže (aktivna prva): [{sid, entries}, …].
static func ordered_groups(gs: Node, active_sid: String) -> Array:
	var entries: Variant = gs.call("get_collection_journal_entries")
	return (load(UI_JOURNAL) as Script).call("order_seasons", entries, active_sid)


static func group_sid(group: Dictionary) -> String:
	return str(group.get("sid", ""))


static func group_size(group: Dictionary) -> int:
	return (group.get("entries", []) as Array).size()


static func refresh(journal: Node) -> void:
	journal.call("refresh_for_meta_hub")


## Sezone na stranici Journala, redom (id-evi).
static func season_order(journal: Node) -> Array:
	return journal.call("season_order")

extends RefCounted

## Sonda Journala (U0a ju je napravio za ember_fen_smoke; vlasnik poslije U4). U4 mijenja Journal →
## mijenja SAMO ovu sondu. Bez autoloada i UI klasa (preload iz smokea prije autoloada).

const UI_JOURNAL := "res://scripts/visual/ui_journal.gd"


## Stranice knjige kako ih igrač vidi (U4): prva je stranica na kojoj se Album otvori (spec Journala
## § 3.2: aktivna s NEW → prva s NEW → prva s nagradom → aktivna), pa ostale redom knjige.
## [{sid, entries}, …].
static func ordered_groups(gs: Node, active_sid: String) -> Array:
	var entries: Variant = gs.call("get_collection_journal_entries")
	var uj := load(UI_JOURNAL) as Script
	var pages: Array = uj.call("book_pages", entries)
	var entry := str(uj.call("entry_page", pages, active_sid, ""))
	var out: Array = []
	for p in pages:
		if str(p["sid"]) == entry:
			out.push_front(p)
		else:
			out.append(p)
	return out


static func group_sid(group: Dictionary) -> String:
	return str(group.get("sid", ""))


static func group_size(group: Dictionary) -> int:
	return (group.get("entries", []) as Array).size()


static func refresh(journal: Node) -> void:
	journal.call("refresh_for_meta_hub")


## Sezone Journala kako ih igrač vidi (id-evi): trenutna stranica Albuma, pa ostale redom knjige.
static func season_order(journal: Node) -> Array:
	var order: Array = journal.call("season_order")
	var cur := str(journal.call("sticky_season_id"))
	if order.has(cur):
		order.erase(cur)
		order.push_front(cur)
	return order

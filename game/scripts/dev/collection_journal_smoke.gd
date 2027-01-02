extends SceneTree

## Bug-021/026 — kartice Journala: tier, zaključano / u boji; kept_tier=2 i =3.
## U4 (redizajn): knjiga ima stranicu po sezoni (besplatne po redu, pa teme), ulazna stranica po
## spec § 3.2, ponovni ulazak ne gradi ništa iznova, Seasons ima red po sezoni, Blooms pločicu po
## cvijetu (svih 48), novi napredak ne pravi nove čvorove. ★3 iz Loot Bursta je u Albumu i popravka
## starih saveova (★3 u stashu bez Albuma).


var _backup: String = ""


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _quit(code: int) -> void:
	CampSmokeUtil.restore_save(self, _backup)
	quit(code)


func _fail(msg: String) -> void:
	push_error("collection_journal_smoke: %s" % msg)
	_quit(1)


func _gs() -> Node:
	return get_root().get_node_or_null("GameState")


func _wait_built(journal: Node) -> void:
	for _i in 240:
		await process_frame
		if not bool(journal.call("is_building")):
			break
	await process_frame
	await process_frame


func _open(gs: Node) -> Control:
	var err := change_scene_to_file("res://scenes/ui/collection_journal.tscn")
	if err != OK:
		return null
	for _w in 3:
		await process_frame
	var journal := current_scene as Control
	if journal != null:
		await _wait_built(journal)
	return journal


## Kartica cvijeta: stranica njegove sezone u Albumu (bez animacije).
func _card(journal: Node, type_id: String) -> Node:
	var sid := SeedCatalog.season_id_for(type_id)
	var album: Node = journal.call("album")
	album.call("open_page", sid, "", false)
	await _wait_built(journal)
	return journal.call("card_for", type_id)


func _assert_tier(card: Node, kept: int) -> String:
	if card == null:
		return "missing card"
	if bool(card.call("is_locked")):
		return "a discovered flower should not be locked"
	if int(card.call("shown_tier")) != kept:
		return "card tier %d, want %d" % [int(card.call("shown_tier")), kept]
	var art: TextureRect = card.call("get_art")
	if art == null or art.texture == null:
		return "card art missing"
	if art.texture != FlowerAssets.get_texture(str(card.call("get_type_id")), kept):
		return "card art should be the T%d texture" % kept
	return ""


func _ids(nodes: Array) -> Array[int]:
	var out: Array[int] = []
	for n in nodes:
		out.append((n as Object).get_instance_id())
	out.sort()
	return out


func _run() -> void:
	var gs := _gs()
	if gs == null:
		push_error("collection_journal_smoke: GameState missing")
		_quit(1)
		return

	# --- kept_tier=2 ---
	gs.set("discovered_blooms", {"clover": true})
	gs.set("collection_kept_tiers", {"clover": 2})
	gs.set("collection_journal_pending", {})
	var journal := await _open(gs)
	if journal == null:
		return _fail("journal load failed")
	var entries: Array = gs.call("get_collection_journal_entries")
	var catalog_ids: Array = SeedCatalog.all_type_ids()
	if entries.size() != catalog_ids.size():
		return _fail("entries %d != catalog %d" % [entries.size(), catalog_ids.size()])
	for e in entries:
		if str(e["type_id"]) == "frost_snowdrop" and str(e["state"]) != "locked":
			return _fail("frost_snowdrop state %s expected locked" % str(e["state"]))
	if int(journal.call("total_season_count")) != 8:
		return _fail("the book should have 8 season pages, got %d" % int(journal.call("total_season_count")))
	# Redoslijed knjige: besplatne sezone po redu, pa teme (spec § 3.1); festival samo s podacima.
	var order: Array = journal.call("season_order")
	var seen_paid := false
	var last := -1
	for sid in order:
		var def: Object = load("res://scripts/seasons/season_catalog.gd").call("get_def", str(sid))
		if bool(def.call("is_paid")):
			seen_paid = true
		elif seen_paid:
			return _fail("free season %s after a theme pack: %s" % [str(sid), str(order)])
		elif int(def.get("order")) < last:
			return _fail("free seasons out of order: %s" % str(order))
		else:
			last = int(def.get("order"))
	# Ulazna stranica (spec § 3.2): bez NEW i nagrada → aktivna sezona.
	var album: Node = journal.call("album")
	if str(album.call("current_season_id")) != str(gs.get("active_season_id")):
		return _fail("entry page should be the active season %s, got %s" % [str(gs.get("active_season_id")), str(album.call("current_season_id"))])
	var msg := _assert_tier(await _card(journal, "clover"), 2)
	if not msg.is_empty():
		return _fail("kept=2: %s" % msg)
	var locked_card: Node = await _card(journal, "frost_snowdrop")
	if locked_card == null or not bool(locked_card.call("is_locked")):
		return _fail("frost_snowdrop card should be locked (???)")

	# --- kept_tier=3: nova scena ---
	gs.set("collection_kept_tiers", {"clover": 3})
	journal = await _open(gs)
	msg = _assert_tier(await _card(journal, "clover"), 3)
	if not msg.is_empty():
		return _fail("kept=3: %s" % msg)

	# --- Bug-028: stash_garden_crystal diže kept_tier na 3 ---
	gs.set("discovered_blooms", {"clover": true})
	gs.set("collection_kept_tiers", {"clover": 2})
	gs.set("collection_journal_pending", {})
	gs.set("garden_crystal_stash", {})
	gs.call("stash_garden_crystal", "clover")
	var kept_after: Dictionary = gs.get("collection_kept_tiers")
	if int(kept_after.get("clover", 0)) != 3:
		return _fail("stash should set kept_tier=3 got %s" % str(kept_after.get("clover")))
	journal = await _open(gs)
	msg = _assert_tier(await _card(journal, "clover"), 3)
	if not msg.is_empty():
		return _fail("stash→T3: %s" % msg)
	album = journal.call("album")

	# Ponovni ulazak s istim podacima NE gradi stranicu iznova (štekanje pri svakom swipeu na Journal):
	# ista stranica, iste kartice, gotova odmah u frejmu ulaska.
	journal.call("on_meta_page_left")
	await process_frame
	journal.call("refresh_for_meta_hub")
	await _wait_built(journal)
	var page: Node = album.call("current_page")
	var before := _ids(page.call("cards"))
	var page_id := page.get_instance_id()
	journal.call("on_meta_page_left")
	await process_frame
	journal.call("refresh_for_meta_hub")
	page = album.call("current_page")
	if page.get_instance_id() != page_id or not bool(page.call("is_built")):
		return _fail("revisit should find the same page already built")
	if _ids(page.call("cards")) != before:
		return _fail("revisit rebuilt the cards")
	# Spec § 3.2: povratak u Journal u istoj sesiji vraća stranicu na kojoj je igrač bio.
	var other := str(order[2])
	album.call("open_page", other, "", false)
	await _wait_built(journal)
	journal.call("on_meta_page_left")
	await process_frame
	journal.call("refresh_for_meta_hub")
	if str(album.call("current_season_id")) != other:
		return _fail("coming back in the same session should keep page %s, got %s" % [other, str(album.call("current_season_id"))])

	# Seasons: red po sezoni; Blooms: pločica po cvijetu.
	journal.call("select_tab", "seasons", false)
	await process_frame
	var contents: Node = journal.call("contents")
	for sid in order:
		if contents.call("row_for", str(sid)) == null:
			return _fail("Seasons should have a row for %s" % str(sid))
	journal.call("select_tab", "blooms", false)
	await process_frame
	var index: Node = journal.call("index")
	var tiles: Array = []
	for id in catalog_ids:
		var t: Node = index.call("tile_for", str(id))
		if t == null:
			return _fail("Blooms should have a tile for %s" % str(id))
		tiles.append(t)
	if tiles.size() != 48:
		return _fail("Blooms should show 48 tiles, got %d" % tiles.size())
	# Novi napredak (cvijet više u Albumu) mijenja brojače — pločice i redovi ostaju isti čvorovi.
	var tiles_before := _ids(tiles)
	journal.call("on_meta_page_left")
	await process_frame
	var kept_more: Dictionary = (gs.get("collection_kept_tiers") as Dictionary).duplicate()
	kept_more["daisy"] = 3
	gs.set("collection_kept_tiers", kept_more)
	journal.call("prewarm")
	await _wait_built(journal)
	journal.call("refresh_for_meta_hub")
	journal.call("select_tab", "blooms", false)
	await process_frame
	var tiles_after: Array = []
	for id in catalog_ids:
		tiles_after.append(index.call("tile_for", str(id)))
	if tiles_after.has(null) or _ids(tiles_after) != tiles_before:
		return _fail("new progress rebuilt the Blooms tiles")
	journal.call("select_tab", "album", false)
	journal.call("on_meta_page_left")
	await process_frame

	# Loot Burst (Shop): ★3 ide u stash I u Album (bug Crystal Peony 2026-10-06).
	gs.call("reset_seasons_to_s1")
	gs.set("collection_kept_tiers", {})
	gs.set("collection_journal_pending", {})
	gs.set("garden_crystal_stash", {})
	var burst: Dictionary = gs.get("boosters").call("grant_loot_burst")
	var flower := str(burst.get("flower", ""))
	var kept_burst: Dictionary = gs.get("collection_kept_tiers")
	if flower.is_empty() or int(kept_burst.get(flower, 0)) != 3:
		return _fail("Loot Burst %s should be kept T3 in the Album, got %s" % [flower, str(kept_burst)])
	if not (gs.get("collection_journal_pending") as Dictionary).has(flower):
		return _fail("Loot Burst flower should be NEW in the Journal")
	# Stari save: ★3 u stashu bez Albuma → popravi se pri učitavanju.
	gs.set("collection_kept_tiers", {})
	gs.set("garden_crystal_stash", {"crystal_peony": 5})
	gs.call("_repair_album_from_stash")
	if int((gs.get("collection_kept_tiers") as Dictionary).get("crystal_peony", 0)) != 3:
		return _fail("stash ★3 without Album should be repaired to T3")
	# ★3 potrošen na otključavanje (stash prazan): otključan Lantern znači da je igrač
	# imao Crystal Peony (Frost ★3), a otključan Frost — Pumpkin (CB ★3).
	var unlocked_ids: Array[String] = ["country_bloom", "frost_orchard", "lantern_meadow"]
	gs.set("unlocked_seasons", unlocked_ids)
	gs.set("collection_kept_tiers", {})
	gs.set("garden_crystal_stash", {})
	gs.call("_repair_album_from_stash")
	var repaired: Dictionary = gs.get("collection_kept_tiers")
	if int(repaired.get("crystal_peony", 0)) != 3 or int(repaired.get("pumpkin", 0)) != 3:
		return _fail("unlocked seasons should put the spent ★3 in the Album, got %s" % str(repaired))

	print("collection_journal_smoke OK")
	_quit(0)

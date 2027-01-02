extends SceneTree

## Build 24 · K10 — znak rijetkosti (tačka / romb / kristal) na svakom mjestu iz
## dizajn-sljedeci-talas § 8.10, u PRAVOM hubu. Šta je nacrtano bilježi UiPalette (probe:
## id čvora → rijetkost), pa smoke vidi i znakove koji se crtaju u `_draw`, ne samo čvorove.
##   1. Camp: Seeds i Flowers čipovi (okvir crteža), Trade bar izabrane vrste, kartica sezone
##   2. Journal: otkriveni red ima znak svoje rijetkosti ispred imena (ne preko slova), zaključan nema
##   3. Shop portret cvijeta
##   4. Popupi: čip nagrade, „You need more seeds!“ pločica, cijena boosta (Home polje → Boosts)
##   5. Korpa: dugme na polju (izabrana vrsta) i pločica u pickeru
##   6. Level Path: disk ispod sanduka
##   7. Home kartica sezone: diskovi rostera
##   8. Arena i run: nijedan znak (namjerno)
##   9. Settings → Gameplay „Rarity shapes“: red postoji, po defaultu uključen; dodir prstom ga
##      isključi → nigdje se ništa ne crta (bez ponovnog otvaranja ekrana); ponovo → znakovi su tu
## Headless: godot --headless --path game -s res://scripts/dev/rarity_marks_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SID := "country_bloom"
const CHIP := "res://scripts/ui/popup/reward_chip.gd"
const NEED_TILE := "res://scripts/ui/popup/need_seed_tile.gd"
const PORTRAIT := "res://scripts/ui/shop_flower_portrait.gd"
const SETTINGS_CFG := "user://settings.cfg"

var _backup := ""
var _settings_backup := ""
var _failed := false
var _gs: Node
var _hub: Node
## Mjesto → čvorovi koji crtaju znak (za korak 9).
var _places: Dictionary = {}
var _journal_row: Node = null


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	if FileAccess.file_exists(SETTINGS_CFG):
		_settings_backup = FileAccess.get_file_as_string(SETTINGS_CFG)
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("rarity_marks_smoke: %s" % msg)
	print("rarity_marks_smoke FAIL: %s" % msg)


func _check(ok: bool, msg: String) -> bool:
	if not ok:
		_fail(msg)
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _page(index: int) -> Node:
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node_or_null("Page_%d" % index)


## Precrta grupu znakova i vrati probe svjež (id → rijetkost).
func _redraw_all() -> void:
	UiPalette.rarity_marks_drawn.clear()
	call_group(UiPalette.RARITY_MARK_GROUP, "queue_redraw")
	await _frames(3)


func _drawn(n: Node) -> int:
	return int(UiPalette.rarity_marks_drawn.get(n.get_instance_id(), 0)) if n != null else 0


func _expect(place: String, n: Node, rarity: int) -> void:
	if not _check(n != null, "%s: node missing" % place):
		return
	_check(n.is_in_group(UiPalette.RARITY_MARK_GROUP), "%s: %s is not in the rarity mark group (toggle would not redraw it)" % [place, n.name])
	_check(_drawn(n) == rarity, "%s: mark rarity %d drawn on %s, want %d" % [place, _drawn(n), n.name, rarity])
	if not _places.has(place):
		_places[place] = []
	(_places[place] as Array).append(weakref(n))


func _quit() -> void:
	UiPalette.rarity_mark_probe = false
	UiPalette.rarity_marks_drawn.clear()
	UiPalette.rarity_shapes = true
	if _settings_backup.is_empty():
		if FileAccess.file_exists(SETTINGS_CFG):
			DirAccess.remove_absolute(SETTINGS_CFG)
	else:
		var f := FileAccess.open(SETTINGS_CFG, FileAccess.WRITE)
		f.store_string(_settings_backup)
		f.close()
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("rarity_marks_smoke FAILED")
		quit(1)
		return
	print("rarity_marks_smoke OK")
	quit(0)


func _run() -> void:
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", true)
	_gs.set("_debug_leftover_bag_applied", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("clear_owned_paid_seasons")
	_gs.call("set_active_season", SID)
	_gs.set("seed_unlock_index", SeedUnlockConfig.chain_size() - 1)
	var found := {}
	for id in SeedCatalog.types_for_season(SID):
		found[id] = true
		_gs.call("record_seed_pickup_lifetime", id, 1)
	_gs.set("discovered_blooms", found)
	_gs.set("collection_kept_tiers", {"clover": 3, "daisy": 2, "tulip": 3, "sunflower": 2, "pumpkin": 3})
	_gs.set("seed_bag", {"clover": 13, "tulip": 6, "pumpkin": 9})
	_gs.set("garden_crystal_stash", {"clover": 3, "tulip": 2, "pumpkin": 5})
	_gs.set("loadout_type_id", "tulip")
	_gs.set("wallet_coins", 50)
	UiPalette.rarity_shapes = true
	UiPalette.rarity_mark_probe = true
	# UiSettings se ne imenuje: koristi GameState, a `-s` skripta ne smije (greske-katalog #108).
	var defaults: Dictionary = (load("res://scripts/visual/ui_settings.gd") as GDScript).get_script_constant_map().get("DEFAULTS", {})
	if not _check(bool(defaults.get("rarity_shapes", false)), "9: Rarity shapes must be on by default"):
		_quit()
		return
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		_quit()
		return
	await _frames(24)
	_hub = get_nodes_in_group("meta_hub")[0]

	await _case_camp()
	await _case_journal()
	await _case_shop()
	await _case_popups()
	await _case_home()
	await _case_level_path()
	await _case_no_arena_run()
	await _case_settings_toggle()
	var summary: PackedStringArray = []
	for place in _places:
		summary.append("%s ×%d" % [place, (_places[place] as Array).size()])
	print("rarity_marks_smoke: marks checked at %s" % ", ".join(summary))
	_quit()


func _case_camp() -> void:
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _frames(12)
	var camp := _page(MetaHubPages.CAMP)
	camp.call("refresh_for_meta_hub")
	await _frames(6)
	await _redraw_all()
	var seen := 0
	for chip in (camp.get("seed_bag_grid") as Node).get_children():
		if not chip.has_method("get_type_id"):
			continue
		var t := str(chip.call("get_type_id"))
		_expect("1 Camp Seeds", chip.find_child("ArtFrame", true, false), SeedCatalog.rarity(t))
		seen += 1
	_check(seen >= 3, "1: Seeds tab should show 3 chips (got %d)" % seen)
	camp.call("_on_seed_chip_pressed", "pumpkin")
	await _frames(4)
	await _redraw_all()
	_expect("1 Camp Trade bar", camp.find_child("TradeArt", true, false), 3)
	camp.call("_on_tab_pressed", UiCamp.TAB_FLOWERS)
	await _frames(6)
	await _redraw_all()
	var flowers := 0
	for grid_name in ["crystal_grid", "kept_grid"]:
		for chip in (camp.get(grid_name) as Node).get_children():
			if not chip.has_method("get_type_id"):
				continue
			_expect("1 Camp Flowers", chip.find_child("ArtFrame", true, false), SeedCatalog.rarity(str(chip.call("get_type_id"))))
			flowers += 1
	_check(flowers >= 3, "1: Flowers tab should show 3 chips (got %d)" % flowers)
	# Ikone tabova nemaju rijetkost → bez znaka.
	var frame_script: Script = load("res://scripts/camp/camp_art_frame.gd")
	for f in camp.find_children("*", "", true, false):
		if f.get_script() == frame_script and f.get("icon") != null:
			_check(_drawn(f) == 0, "1: tab icon %s must not carry a rarity mark" % f.name)
	var card: Node = camp.get_node("%SeasonLinkCard")
	var hero: Node = card.get("flower_art")
	if hero != null and (hero as CanvasItem).is_visible_in_tree() and not str(hero.get("type_id")).is_empty():
		_expect("1 Camp season card", hero, SeedCatalog.rarity(str(hero.get("type_id"))))
	print("rarity_marks_smoke: Camp %d seed + %d flower chips" % [seen, flowers])


func _case_journal() -> void:
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	await create_timer(1.5).timeout
	var journal := _page(MetaHubPages.COLLECTION)
	# U4: kartice sezone SID su na njenoj stranici Albuma; znak je gore lijevo na ploči (K10).
	var album: Node = journal.call("album")
	album.call("open_page", SID, "", false)
	var t0 := Time.get_ticks_msec()
	while bool(journal.call("is_building")) and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	await _redraw_all()
	var on := 0
	var locked_seen := 0
	for card in (album.call("current_page") as Node).call("cards"):
		var t := str(card.call("get_type_id"))
		var mark := card.call("rarity_mark") as Control
		if not _check(mark != null, "2: Journal card %s has no RarityMark" % t):
			continue
		if found.has(t):
			_check(mark.is_visible_in_tree(), "2: discovered card %s shows its mark" % t)
			_expect("2 Journal", mark, SeedCatalog.rarity(t))
			var plate: Rect2 = card.call("plate_rect")
			var pr := Rect2((card as Control).get_global_transform() * plate.position, plate.size)
			var mr := _mark_rect(mark)
			_check(pr.grow(0.5).encloses(mr), "2: %s mark stays on the card plate (%s / %s)" % [t, mr, pr])
			if _journal_row == null:
				_journal_row = card
			on += 1
		elif not mark.is_visible_in_tree():
			locked_seen += 1
	_check(on >= 6, "2: all 6 Country Bloom cards carry a mark (got %d)" % on)
	# Sve kartice Country Bloom su otkrivene: zaključane („???") su na stranici zaključane sezone.
	for p in album.call("pages"):
		var sid := str((p as Dictionary).get("sid", ""))
		if sid == SID or bool((p as Dictionary).get("playable", true)):
			continue
		album.call("open_page", sid, "", false)
		t0 = Time.get_ticks_msec()
		while bool(journal.call("is_building")) and Time.get_ticks_msec() - t0 < 8000:
			await process_frame
		await _redraw_all()
		for card in (album.call("current_page") as Node).call("cards"):
			var mark := card.call("rarity_mark") as Control
			if (card as Control).visible and bool(card.call("is_locked")) and mark != null and not mark.is_visible_in_tree():
				locked_seen += 1
		break
	album.call("open_page", SID, "", false)
	_check(locked_seen >= 1, "2: locked cards have no mark (none seen)")


func _mark_rect(mark: Control) -> Rect2:
	var side := float(mark.get("mark_size"))
	var r := mark.get_global_rect()
	if float(mark.get("inline_gap")) >= 0.0:
		return Rect2(Vector2(r.position.x + 1.0, r.get_center().y - side * 0.5), Vector2(side, side))
	return Rect2(r.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side)


var found: Dictionary:
	get:
		return _gs.get("discovered_blooms")


## Pravougaonik stvarnog teksta labele (ne cijele labele).
func _text_rect(lab: Control) -> Rect2:
	var l := lab as Label
	var font := l.get_theme_font("font")
	var px := l.get_theme_font_size("font_size")
	var w := font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var h := font.get_height(px)
	var r := l.get_global_rect()
	return Rect2(r.position + Vector2(0, (r.size.y - h) * 0.5), Vector2(minf(w, r.size.x), h))


func _case_shop() -> void:
	_hub.call("go_to_page", MetaHubPages.SHOP, false)
	await _frames(12)
	await _redraw_all()
	var shop := _page(MetaHubPages.SHOP)
	var portraits := 0
	for p in shop.find_children("*", "ShopFlowerPortrait", true, false):
		if str(p.get("type_id")).is_empty() or not (p as CanvasItem).is_visible_in_tree():
			continue
		_expect("3 Shop portrait", p, SeedCatalog.rarity(str(p.get("type_id"))))
		portraits += 1
	# Shop ne mora imati cvijet na ekranu (paket sezone / Loot Burst) — portret i van huba.
	var extra: Control = (load(PORTRAIT) as Script).new()
	extra.call("setup", "pumpkin", 148.0)
	get_root().add_child(extra)
	await _redraw_all()
	_expect("3 Shop portrait", extra, 3)
	extra.queue_free()
	print("rarity_marks_smoke: Shop %d portraits in the hub" % portraits)


func _case_popups() -> void:
	var holder := Control.new()
	get_root().add_child(holder)
	var chip: Control = (load(CHIP) as Script).new().setup("flower", "tulip", 3)
	holder.add_child(chip)
	var coin: Control = (load(CHIP) as Script).new().setup("coin", "", 10)
	holder.add_child(coin)
	var tile: Control = (load(NEED_TILE) as Script).new().setup("pumpkin", 2)
	holder.add_child(tile)
	await _redraw_all()
	_expect("4 Reward chip", chip, 2)
	_check(_drawn(coin) == 0, "4: coin chip has no rarity, so no mark")
	_expect("4 Need seed tile", tile, 3)
	holder.queue_free()
	await _frames(2)


## Cijena boosta na pravom Home polju (Boosts sheet se otvara samo na otvorenom polju).
func _case_boosts(home: Node) -> void:
	home.call("_open_upgrades_sheet")
	await create_timer(0.6).timeout
	await _redraw_all()
	var price_script: Script = load("res://scripts/ui/popup/upgrade_price_button.gd")
	var buttons := 0
	for b in home.find_children("*", "", true, false):
		if b.get_script() != price_script or not (b as CanvasItem).is_visible_in_tree():
			continue
		if str(b.get("flower_type")).is_empty():
			continue
		_expect("4 Boost price", b, int(b.get("flower_rarity")))
		buttons += 1
	_check(buttons >= 1, "4: Boosts sheet shows at least one price with a flower")
	home.call("_close_upgrades_sheet")
	await create_timer(0.5).timeout


func _case_home() -> void:
	var home := _page(MetaHubPages.MAIN)
	var stage: Node = home.get_node("%SeasonStage")
	stage.call("show_season", SID, false)
	await _frames(4)
	await _redraw_all()
	var veil := (stage.call("get_card_content") as Node).get_node("RosterVeil")
	var marks: PackedInt32Array = veil.get("marks")
	_check(marks.size() == 6 and marks.has(1) and marks.has(2) and marks.has(3), "7: Home card marks all six discs (%s)" % str(marks))
	# Probe drži zadnji nacrtan znak čvora — jedan od šest diskova.
	_expect("7 Home card", veil, int(marks[marks.size() - 1]) if marks.size() > 0 else 1)
	stage.call("open_season_field", SID, false)
	for _w in 240:
		if bool(stage.call("is_field_transitioning")):
			await create_timer(0.02).timeout
		else:
			break
	home.call("_refresh_basket_card")
	await _redraw_all()
	await _case_boosts(home)
	await _redraw_all()
	var basket := home.get("field_basket") as Node
	var bmark := basket.find_child("RarityMark", true, false) as Control
	_check(bmark != null and bmark.is_visible_in_tree(), "5: field basket shows the mark of the chosen seed")
	_expect("5 Basket button", bmark, 2)
	home.call("_open_basket_picker")
	await create_timer(0.5).timeout
	await _redraw_all()
	var tiles := 0
	for t in (home.get_node("%PickerList") as Node).get_children():
		if not t.has_method("is_chosen"):
			continue
		_expect("5 Basket picker", t, int(t.get("rarity")))
		tiles += 1
	_check(tiles >= 3, "5: picker lists the caught seeds (%d)" % tiles)
	home.call("_close_basket_picker")
	await create_timer(0.5).timeout


func _case_level_path() -> void:
	var home := _page(MetaHubPages.MAIN)
	var stage: Node = home.get_node("%SeasonStage")
	var d: Object = _gs.get("level_path_domain")
	d.reset()
	d.set_level(SID, 3)
	stage.call("open_level_path", false)
	await create_timer(0.5).timeout
	await _redraw_all()
	var path = stage.get("level_path")
	var labels := (path as Node).find_children("*", "", true, false).filter(func(x): return x.has_method("disc_color") and x.get("chest") != null)
	var marked := 0
	for lab in labels:
		if _drawn(lab) > 0:
			_check(_drawn(lab) == SeedCatalog.rarity(str(lab.call("reward_flower"))), "6: Level Path chest mark rarity")
			_expect("6 Level Path", lab, SeedCatalog.rarity(str(lab.call("reward_flower"))))
			marked += 1
	_check(marked >= 1, "6: Level Path shows the mark under a locked chest (labels %d)" % labels.size())
	stage.call("close_level_path", false)
	stage.call("close_season_field", false)
	await _frames(6)


func _case_no_arena_run() -> void:
	_hub.call("go_to_page", MetaHubPages.ARENA, false)
	await _frames(14)
	var arena := _page(MetaHubPages.ARENA)
	await _redraw_all()
	for id in UiPalette.rarity_marks_drawn:
		var n := instance_from_id(int(id)) as Node
		if n != null and arena.is_ancestor_of(n):
			_fail("8: Arena must not draw rarity marks (%s)" % n.get_path())
	# Run: pickup crta raritet samo bojom.
	var pickup := (load("res://scenes/run/seed_pickup.tscn") as PackedScene).instantiate() as Node2D
	get_root().add_child(pickup)
	pickup.call("setup", "pumpkin", 3)
	await _redraw_all()
	for n in pickup.find_children("*", "", true, false):
		_check(_drawn(n) == 0, "8: run pickup must not draw a rarity mark")
	pickup.queue_free()
	_hub.call("set_nav_locked", false)
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _frames(8)


func _case_settings_toggle() -> void:
	# Pravi put: zupčanik u headeru huba otvara Settings.
	(_hub.get_node("RootVBox/TopBar/Panel/HBox/SettingsButton") as Control).emit_signal("clicked")
	await create_timer(0.6).timeout
	var screen := _hub.get_node_or_null("SettingsScreen")
	if not _check(screen != null, "9: gear opens Settings"):
		return
	var row := screen.find_child("ToggleRow_rarity_shapes", true, false) as Control
	if not _check(row != null, "9: Settings → Gameplay has the Rarity shapes row"):
		return
	_check(row.get_parent() == screen.find_child("ToggleRow_tap_to_move", true, false).get_parent(), "9: the row sits in Gameplay next to Tap to move")
	(screen.get("_scroll") as ScrollContainer).ensure_control_visible(row)
	await _frames(4)
	_check(bool((screen.get("values") as Dictionary).get("rarity_shapes", false)), "9: Rarity shapes starts on")
	var texts: Array = []
	for l in row.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	_check(texts.has("Rarity shapes") and texts.has("Shows a shape next to each rarity color."), "9: row texts %s" % str(texts))
	# Dodir prstom isključi.
	var at := row.get_global_rect().get_center()
	for pressed in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.position = at
		ev.pressed = pressed
		root.push_input(ev, true)
		await _frames(3)
	_check(not UiPalette.rarity_shapes, "9: finger tap turns Rarity shapes off")
	UiPalette.rarity_marks_drawn.clear()
	await _frames(3)
	# Precrtavanje je pokrenuo UiSettings.apply (grupa) — ništa se ne smije nacrtati, nigdje.
	_check(UiPalette.rarity_marks_drawn.is_empty(), "9: with Rarity shapes off nothing draws a mark (%d drawn)" % UiPalette.rarity_marks_drawn.size())
	call_group(UiPalette.RARITY_MARK_GROUP, "queue_redraw")
	await _frames(3)
	_check(UiPalette.rarity_marks_drawn.is_empty(), "9: still nothing after a full redraw")
	if _journal_row != null and is_instance_valid(_journal_row):
		# Igrač ugasi prekidač pa otvori Journal: znak više ne gura ime udesno.
		_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
		await _frames(8)
		# U4: znak je na ploči kartice (ne u liniji imena), pa isključen samo ne crta ništa.
		var jm := _journal_row.call("rarity_mark") as Control
		_check(jm != null and UiPalette.rarity_marks_drawn.is_empty(), "9: Journal card mark draws nothing when off")
	screen.call("_on_toggle", "rarity_shapes")
	await _frames(3)
	_check(UiPalette.rarity_shapes, "9: toggle on again")
	var back := 0
	for place in _places:
		for ref in _places[place]:
			var n := (ref as WeakRef).get_ref() as Node
			if n != null and n.is_inside_tree() and (n as CanvasItem).is_visible_in_tree() and _drawn(n) > 0:
				back += 1
	_check(back >= 1, "9: marks are back on screen after turning the switch on (%d)" % back)
	screen.call("close")
	await create_timer(0.6).timeout

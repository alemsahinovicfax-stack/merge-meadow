extends SceneTree

## FIX-TEL-8d-1: raritet SAMO bojom (UiPalette: plava 1, ljubičasta 2, zlatna 3) na Campu, u
## Areni, u „You need more seeds!", na plaćenim pločicama sezone, u oblačiću Arene i na
## Boost dugmetu; nigdje ★ / ☆. Tier se ne boji (ikone tabova = neutralni krem).
##  1. Camp Seeds / Flowers: podloga chipa i okvir arta = boja rariteta vrste; tab ikone neutralne;
##     Season link hero cvijet u boji svog rariteta; nijedan vidljiv Label s ★ / ☆.
##  2. Arena: rim T1 / T2 za r1 / r2 / r3 = UiPalette (sva tri različita), hairline = deep;
##     sjemenke na polju nose raritet vrste; bake ima 12 različitih ključeva; prsten „spoji me"
##     nije nijedna boja rariteta; nijedan vidljiv Label s ★ / ☆.
##  3. Need tile: disk = rarity_bg_color vrste. Plaćene pločice: paid_tile_style(r) = UiPalette.
##  4. ArenaCue: disk sjemena = raritet vrste, disk korpe nije boja rariteta. PopupButton:
##     "epic" = raritet 2, "gold" = raritet 3.
## Pokretanje: godot --headless --path game -s scripts/dev/rarity_colors_camp_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const TYPES := {"clover": 1, "tulip": 2, "pumpkin": 3}

var _backup := ""
var _failed := false


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("rarity_colors_camp_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _same(a: Color, b: Color) -> bool:
	return a.is_equal_approx(b)


func _rarity_colors() -> Array[Color]:
	var out: Array[Color] = []
	for r in [1, 2, 3]:
		out.append(UiPalette.rarity_bg_color(r))
		out.append(UiPalette.rarity_edge_color(r))
		out.append(UiPalette.rarity_deep_color(r))
	return out


func _is_rarity_color(c: Color) -> bool:
	for rc in _rarity_colors():
		if _same(Color(c, 1.0), rc):
			return true
	return false


func _page(hub: Node, index: int) -> Node:
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node_or_null("Page_%d" % index)


func _no_star_labels(root: Node, where: String) -> void:
	for n in root.find_children("*", "Label", true, false):
		var lab := n as Label
		if not lab.is_visible_in_tree():
			continue
		if lab.text.find("★") >= 0 or lab.text.find("☆") >= 0:
			_fail("%s: visible label '%s' (%s) shows stars" % [where, lab.text, lab.name])


func _check_chips(grid: Node, kind: String) -> int:
	var seen := 0
	for chip in grid.get_children():
		if not chip.has_method("get_type_id"):
			continue
		var type_id := str(chip.call("get_type_id"))
		var r := SeedCatalog.rarity(type_id)
		var art := chip.find_child("ArtFrame", true, false)
		if art == null or int(art.get("rarity")) != r:
			_fail("%s %s art frame rarity should be %d" % [kind, type_id, r])
			continue
		var fs := UiCamp.art_frame_style(kind == "seed", 128.0, 28, 3, r)
		if not _same(fs.bg_color, UiPalette.rarity_bg_color(r)) or not _same(fs.border_color, UiPalette.rarity_deep_color(r)):
			_fail("%s %s art frame must use UiPalette rarity %d colors" % [kind, type_id, r])
		var sb := (chip as Control).get_theme_stylebox("panel") as StyleBoxFlat
		if str(chip.call("get_state")) == UiCamp.CHIP_IDLE and (sb == null or not _same(sb.bg_color, UiPalette.rarity_bg_color(r))):
			_fail("%s %s chip bg should be rarity %d color" % [kind, type_id, r])
		var err := CampSmokeUtil.chip_error(chip as Control, kind)
		if not err.is_empty():
			_fail(err)
		seen += 1
	return seen


func _run() -> void:
	var gs := get_root().get_node("GameState")
	gs.set("skip_debug_season_unlock", true)
	gs.set("tutorial_complete", true)
	gs.call("reset_seasons_to_s1")
	gs.set("seed_bag", {"clover": 13, "tulip": 6, "pumpkin": 9})
	gs.set("garden_crystal_stash", {"clover": 3, "tulip": 2, "pumpkin": 5})
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		_finish()
		return
	await _frames(20)
	var hub: Node = get_nodes_in_group("meta_hub")[0]

	# --- 1. Camp ---
	hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _frames(12)
	var camp := _page(hub, MetaHubPages.CAMP)
	camp.call("refresh_for_meta_hub")
	await _frames(6)
	if _check_chips(camp.get("seed_bag_grid"), "seed") < 3:
		_fail("Seeds tab should show clover / tulip / pumpkin chips")
	_no_star_labels(camp, "Camp Seeds")
	camp.call("_on_seed_chip_pressed", "tulip")
	await _frames(4)
	var trade_art := camp.find_child("TradeArt", true, false)
	if trade_art == null or int(trade_art.get("rarity")) != 2:
		_fail("Trade bar art should carry tulip rarity 2")
	camp.call("_on_tab_pressed", UiCamp.TAB_FLOWERS)
	await _frames(6)
	# Build 21 (P10): cvijeće je u dvije sekcije (višak gore, rezerva dole) — boje važe za obje.
	if _check_chips(camp.get("crystal_grid"), "flower") + _check_chips(camp.get("kept_grid"), "flower") < 3:
		_fail("Flowers tab should show clover / tulip / pumpkin chips")
	_no_star_labels(camp, "Camp Flowers")
	var tab_style := UiCamp.art_frame_style(false, 72.0, 22, 3)
	if not _same(tab_style.bg_color, UiPalette.TIER_FRAME_BG) or _is_rarity_color(tab_style.bg_color):
		_fail("tab icon frame must be the neutral tier cream")
	var frame_script: Script = load("res://scripts/camp/camp_art_frame.gd")
	for f in camp.find_children("*", "", true, false):
		if f.get_script() == frame_script and f.get("icon") != null and int(f.get("rarity")) != 0:
			_fail("tab icon %s must have no rarity color" % f.name)
	var card: Node = camp.get_node("%SeasonLinkCard")
	var hero: Node = card.get("flower_art")
	if hero != null and not str(hero.get("type_id")).is_empty():
		if int(hero.get("rarity")) != SeedCatalog.rarity(str(hero.get("type_id"))):
			_fail("Season link hero flower frame should use its rarity")
	else:
		_fail("Season link hero flower missing")

	# --- 3. Plaćene pločice ---
	for r in [1, 2, 3]:
		var ps := UiCamp.paid_tile_style(r)
		if not _same(ps.bg_color, UiPalette.rarity_bg_color(r)) or not _same(ps.border_color, UiPalette.rarity_edge_color(r)):
			_fail("paid tile rarity %d must use UiPalette" % r)

	# --- 2. Arena ---
	var bgs: Array[Color] = []
	for r in [1, 2, 3]:
		for tier in [1, 2]:
			var rim := UiArena.chip_rim_style(tier, r)
			if not _same(rim.bg_color, UiPalette.rarity_bg_color(r)) or not _same(rim.border_color, UiPalette.rarity_deep_color(r)):
				_fail("Arena rim T%d r%d must use UiPalette" % [tier, r])
		bgs.append(UiArena.chip_rim_style(1, r).bg_color)
		if not _same(UiArena.chip_hairline_style(r).border_color, UiPalette.rarity_deep_color(r)):
			_fail("Arena T2 hairline r%d must be the deep rarity color" % r)
	if _same(bgs[0], bgs[1]) or _same(bgs[1], bgs[2]) or _same(bgs[0], bgs[2]):
		_fail("Arena r1 / r2 / r3 rims must all differ")
	if _is_rarity_color(UiArena.HINT_RING):
		_fail("merge hint ring must not be a rarity color")
	var bake: GDScript = load("res://scripts/camp/arena_chip_bake.gd")
	var keys := {}
	for tier in [1, 2]:
		for r in [1, 2, 3]:
			for d in [false, true]:
				keys[bake.call("key", tier, r, d)] = true
	if keys.size() != int(bake.get_script_constant_map().get("VARIANTS", 0)):
		_fail("bake must have one variant per tier × rarity × drag (%d keys)" % keys.size())

	hub.call("go_to_page", MetaHubPages.ARENA, false)
	await _frames(20)
	var arena := _page(hub, MetaHubPages.ARENA)
	var ctrl: Node = arena
	if not ctrl.has_method("_on_bag_clicked"):
		for n in arena.find_children("*", "", true, false):
			if n.has_method("_on_bag_clicked"):
				ctrl = n
				break
	var entries := []
	var id := 7000
	for t in TYPES:
		for tier in [1, 2]:
			id += 1
			entries.append({"chip_id": id, "type_id": t, "tier": tier})
	var spawned: Array = ctrl.call("_spawn_poured_chips", entries)
	for chip in spawned:
		var want := int(TYPES[str(chip.get("type_id"))])
		if int(chip.get("_rarity")) != want:
			_fail("Arena chip %s should carry rarity %d" % [chip.get("type_id"), want])
	await _frames(4)
	_no_star_labels(arena, "Arena")
	ctrl.call("_clear_field_chips")

	# --- 3. Need tile ---
	gs.set("seed_bag", {"clover": 2, "tulip": 3, "pumpkin": 1})
	ctrl.call("_show_need_more_seeds_overlay")
	await _frames(4)
	var tiles: Array = ctrl.call("get_need_tiles")
	if tiles.size() != 3:
		_fail("need popup should show 3 tiles, got %d" % tiles.size())
	for tile in tiles:
		var t := str(tile.call("get_type_id"))
		var r := int(TYPES.get(t, 0))
		if not _same(tile.call("get_disc_color"), UiPalette.rarity_bg_color(r)):
			_fail("need tile %s disc should be rarity %d color" % [t, r])
	_no_star_labels(arena, "Need seeds popup")
	ctrl.call("_hide_need_more_overlay")

	# --- 4. Oblačić Arene + Boost ton ---
	var cue: GDScript = load("res://scripts/camp/arena_cue.gd")
	var rows: Array = cue.call("tutorial_rows")
	if _is_rarity_color(rows[0].get("disc", Color.BLACK)):
		_fail("basket disc in the Arena cue must not be a rarity color")
	if not _same(rows[1].get("disc", Color.BLACK), UiPalette.rarity_bg_color(SeedCatalog.rarity("clover"))):
		_fail("seed disc in the Arena cue must be the clover rarity color")
	var btn: Control = (load("res://scripts/ui/popup/popup_button.gd") as GDScript).new()
	get_root().add_child(btn)
	btn.call("configure", "primary", "×5")
	btn.set("tone", "epic")
	var epic: Array = btn.call("tone_colors")
	btn.set("tone", "gold")
	var gold: Array = btn.call("tone_colors")
	if epic.is_empty() or not _same(epic[0], UiPalette.rarity_bg_color(2)):
		_fail("PopupButton 'epic' tone must be rarity 2 color")
	if gold.is_empty() or not _same(gold[0], UiPalette.rarity_bg_color(3)):
		_fail("PopupButton 'gold' tone must be rarity 3 color")
	btn.queue_free()
	_finish()


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	print("rarity_colors_camp_smoke %s" % ("FAILED" if _failed else "OK"))
	quit(1 if _failed else 0)

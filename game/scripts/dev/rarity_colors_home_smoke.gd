extends SceneTree

## FIX-TEL-8d-2 (2026-12-09) — raritet samo bojom (UiPalette), bez zvjezdica, tier se ne boji:
##  1. Album: red r1/r2/r3 ima podlogu UiPalette.rarity_bg_color(r) i rub rarity_edge_color(r);
##     nema RarityStars labele ni ★/☆ u tekstu reda; T3 kristal je neutralan (TIER_FRAME_*),
##     uz natpis „T3“;
##  2. Home kartica sezone: disk svakog cvijeta = rarity_bg_color(raritet vrste); traka
##     zaključane sezone kaže „T3“, bez ★;
##  3. RewardChip: disk iza sjemena / cvijeta po raritetu; coin chip bez diska;
##  4. Shop portret (Season pack / Loot Burst) po raritetu;
##  5. Level Path: popup „Ime T3“ bez ★/☆; disk ispod sanduka po raritetu nagrade;
##  6. Vodič i opis Loot Bursta: bez ★/☆.
## Headless: godot --headless --path game -s res://scripts/dev/rarity_colors_home_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const SID := "country_bloom"
const CHIP := "res://scripts/ui/popup/reward_chip.gd"
const POPUPS := "res://scripts/visual/ui_popups.gd"
const PORTRAIT := "res://scripts/ui/shop_flower_portrait.gd"
const MONEY := "res://scripts/monetization/monetization_config.gd"

var _backup := ""
var _fails := 0
var _gs: Node


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_fails += 1
	push_error("rarity_colors_home_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _has_star(s: String) -> bool:
	return s.find("★") >= 0 or s.find("☆") >= 0


func _same(a: Color, b: Color) -> bool:
	return a.is_equal_approx(Color(b.r, b.g, b.b, a.a))


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("clear_owned_paid_seasons")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", true)
	_gs.call("set_active_season", SID)
	var found := {}
	for id in ["clover", "daisy", "buttercup", "tulip", "sunflower", "pumpkin"]:
		found[id] = true
	_gs.set("discovered_blooms", found)
	_gs.set("collection_kept_tiers", {"clover": 3, "daisy": 2, "tulip": 3, "sunflower": 2, "pumpkin": 3})

	var hub := (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	get_root().add_child(hub)
	await _frames(30)
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")

	await _check_album(hub, host)
	await _check_home(hub, host)
	_check_chips()
	_check_portraits()
	await _check_level_path(host)
	_check_texts()

	CampSmokeUtil.restore_save(self, _backup)
	if _fails == 0:
		print("rarity_colors_home_smoke OK")
	quit(_fails)


## Redovi albuma za vrste Country Blooma (sezona ima 6 vrsta).
func _cb_rows(journal: Node) -> int:
	var n := 0
	for row in journal.find_children("*", "CollectionJournalRow", true, false):
		if found_in_cb(str(row.call("get_type_id"))):
			n += 1
	return n


func _check_album(hub: Node, host: Node) -> void:
	hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	# Stanje, ne vrijeme (#115): stranica Journala se učitava u pozadini, a redove gradi jedan po 2
	# frejma — čekaj stranicu (rok 60 s), pa kraj gradnje sa svih 6 redova sezone (rok 30 s), ne 1,5 s.
	var page: Node = await SmokeWait.hub_page(MetaHubPages.COLLECTION, 60.0)
	if page == null:
		_fail("album: Journal page never loaded")
		return
	var journal := page as Control
	await SmokeWait.until(func() -> bool:
		return not bool(journal.call("is_building")) and _cb_rows(journal) >= 6, 30.0)
	var seen := {}
	var crystals := 0
	for row in journal.find_children("*", "CollectionJournalRow", true, false):
		var type_id := str(row.call("get_type_id"))
		if not found_in_cb(type_id):
			continue
		var r := SeedCatalog.rarity(type_id)
		seen[r] = true
		var panel := row.get_node("Panel") as PanelContainer
		var sb := panel.get_theme_stylebox("panel") as StyleBoxFlat
		if sb == null or not _same(sb.bg_color, UiPalette.rarity_bg_color(r)):
			_fail("album %s (r%d): row bg %s, want %s" % [type_id, r, sb.bg_color if sb else "none", UiPalette.rarity_bg_color(r)])
		elif not _same(sb.border_color, UiPalette.rarity_edge_color(r)):
			_fail("album %s: row edge %s, want %s" % [type_id, sb.border_color, UiPalette.rarity_edge_color(r)])
		if row.find_child("RarityStars", true, false) != null:
			_fail("album %s: RarityStars label still exists" % type_id)
		for lab in row.find_children("*", "Label", true, false):
			if (lab as Label).visible and _has_star((lab as Label).text):
				_fail("album %s: label '%s' shows a star" % [type_id, (lab as Label).text])
		var frames := row.find_children("Frame", "Panel", true, false)
		var kept := int((_gs.get("collection_kept_tiers") as Dictionary).get(type_id, 0))
		# FIX-TEL-9f: natpis „T3“ na trećem slotu izbačen — ne smije postojati nijedan.
		if row.find_child("TierTag", true, false) != null:
			_fail("album %s: the 'T3' tag must be gone (FIX-TEL-9f)" % type_id)
		for lab in row.find_children("*", "Label", true, false):
			if (lab as Label).visible and (lab as Label).text.strip_edges() == "T3":
				_fail("album %s: a label still reads 'T3'" % type_id)
		if kept >= 3:
			crystals += 1
			var fsb := (frames[2] as Panel).get_theme_stylebox("panel") as StyleBoxFlat
			if fsb == null or not _same(fsb.bg_color, UiPalette.TIER_FRAME_BG) or not _same(fsb.border_color, UiPalette.TIER_FRAME_EDGE):
				_fail("album %s: T3 crystal frame must be neutral (TIER_FRAME_*), got %s" % [type_id, fsb.bg_color if fsb else "none"])
	if seen.size() < 3:
		_fail("album: expected r1, r2 and r3 rows, saw %s" % str(seen.keys()))
	if crystals < 3:
		_fail("album: expected 3 kept T3 rows, got %d" % crystals)


func found_in_cb(type_id: String) -> bool:
	return type_id in ["clover", "daisy", "buttercup", "tulip", "sunflower", "pumpkin"]


func _check_home(hub: Node, host: Node) -> void:
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(12)
	var home := host.get_node("Page_%d" % MetaHubPages.MAIN)
	var stage: Node = home.get_node("%SeasonStage")
	stage.call("show_season", SID, false)
	await _frames(4)
	var content: Object = stage.call("get_card_content")
	var roster: Array = (content.get("data") as Dictionary).get("roster", []) as Array
	var colors: Array = content.call("disc_colors")
	if roster.size() != 6 or colors.size() != 6:
		_fail("home: expected 6 roster discs, got %d / %d" % [roster.size(), colors.size()])
	var rarities := {}
	for i in mini(roster.size(), colors.size()):
		var f := roster[i] as Dictionary
		var r := SeedCatalog.rarity(str(f.get("id", "")))
		rarities[r] = true
		if int(f.get("rarity", 0)) != r:
			_fail("home: roster %s carries rarity %s, catalog %d" % [f.get("id"), f.get("rarity"), r])
		if not _same(colors[i] as Color, UiPalette.rarity_bg_color(r)):
			_fail("home: disc %s is %s, want rarity color %s" % [f.get("id"), colors[i], UiPalette.rarity_bg_color(r)])
	if rarities.size() < 3:
		_fail("home: Country Bloom card should show all three rarity colors")
	# Zaključana Journey sezona: traka „N T3 from …“, čip „T3“ — bez ★.
	stage.call("show_season", "frost_orchard", false)
	await _frames(4)
	content = stage.call("get_card_content")
	for it in (content.get("data") as Dictionary).get("strip", []) as Array:
		var t := str((it as Dictionary).get("text", ""))
		if _has_star(t):
			_fail("home strip '%s' still has a star" % t)
	var strip_joined := " | ".join((content.get("data") as Dictionary).get("strip", []).map(func(x): return str(x.get("text", ""))))
	if strip_joined.find("T3 from") < 0:
		_fail("home: locked strip should say 'T3 from …', got '%s'" % strip_joined)
	stage.call("show_season", SID, false)
	await _frames(2)


func _check_chips() -> void:
	for id in ["clover", "tulip", "pumpkin"]:
		var r := SeedCatalog.rarity(id)
		var chip: Object = (load(CHIP) as Script).new().setup("seed", id, 3)
		if int(chip.call("art_rarity")) != r:
			_fail("chip %s: art rarity %d, want %d" % [id, int(chip.call("art_rarity")), r])
		var sb: StyleBoxFlat = (load(POPUPS) as Script).call("chip_art_disc", chip.call("art_rarity"))
		if not _same(sb.bg_color, UiPalette.rarity_bg_color(r)):
			_fail("chip %s: disc %s, want %s" % [id, sb.bg_color, UiPalette.rarity_bg_color(r)])
		chip.free()
	var coin: Object = (load(CHIP) as Script).new().setup("coin", "", 10)
	if int(coin.call("art_rarity")) != 0:
		_fail("coin chip must not get a rarity disc")
	coin.free()


func _check_portraits() -> void:
	for id in ["clover", "tulip", "pumpkin"]:
		var p: Object = (load(PORTRAIT) as Script).new()
		p.call("setup", id, 148.0)
		if not _same(p.call("disc_color"), UiPalette.rarity_bg_color(SeedCatalog.rarity(id))):
			_fail("shop portrait %s: disc %s" % [id, p.call("disc_color")])
		p.free()


func _check_level_path(host: Node) -> void:
	var stage: Node = host.get_node("Page_%d" % MetaHubPages.MAIN).get_node("%SeasonStage")
	var d: Object = _gs.get("level_path_domain")
	d.reset()
	d.set_level(SID, 22)
	stage.call("open_season_field", SID, false)
	await _frames(6)
	stage.call("open_level_path", false)
	await create_timer(0.4).timeout
	var path = stage.get("level_path")
	for n in [15, 20]:
		path.tap_reward(n)
		await create_timer(0.5).timeout
		var popup = path.get_popup()
		var line := str(popup.line_text())
		if _has_star(line) or popup.title_text().find("★") >= 0:
			_fail("level path popup %d: '%s' has a star" % [n, line])
		if not line.ends_with("T3"):
			_fail("level path popup %d: line should end with 'T3', got '%s'" % [n, line])
		popup.claim()
		await create_timer(1.8).timeout
	# Disk ispod sanduka (zaključana nagrada 25) u boji rariteta cvijeta nagrade.
	var labels := (path as Node).find_children("*", "", true, false).filter(func(x): return x.has_method("disc_color") and x.get("chest") != null)
	if labels.is_empty():
		_fail("level path: no chest labels found")
	for lab in labels:
		var flower := str(lab.call("reward_flower"))
		if not _same(lab.call("disc_color"), UiPalette.rarity_bg_color(SeedCatalog.rarity(flower))):
			_fail("level path chest %d: disc color wrong for %s" % [int(lab.get("chest").get("n")), flower])
	stage.call("close_level_path", false)
	stage.call("close_season_field", false)
	await _frames(4)


func _check_texts() -> void:
	var guide_src := FileAccess.get_file_as_string("res://scripts/ui/guide/guide_hub.gd")
	for line in guide_src.split("\n"):
		var code := line.strip_edges()
		if code.begins_with("#"):
			continue
		if _has_star(code):
			_fail("guide text has a star: %s" % code)
	var offers: Dictionary = (load(MONEY) as Script).get("IAP_PRODUCTS")
	for k in offers:
		var o := offers[k] as Dictionary
		if _has_star(str(o.get("description", ""))) or _has_star(str(o.get("title", ""))):
			_fail("offer %s text has a star" % k)

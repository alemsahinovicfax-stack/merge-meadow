extends SceneTree

## Build 22 (P12, vlasnik 2026-12-23): rep slova „g" u „Amber Magnolia" bio je odsječen (Camp chip
## i Trade bar). Tijesni fontovi (UiCamp.tight_font, UiStage.font, UiPopups.font …) imaju negativan
## spacing_top / spacing_bottom, pa je red Labela niži od glifova. Label s clip_text = true reže
## sve što viri iz njegovog recta (repovi g j p q y, kvačice velikih slova), a isto radi i predak
## s clip_contents. Pravilo: jednoredni tekst skraćuje text_overrun_behavior (UiTextLayout.ellipsize),
## nikad clip_text (greske-katalog, P12).
##
## Test hoda po pravom hubu na 4 ekrana (16:9, 20:9, 4:3 tablet = keep, 18:9): Home (kartice sezona,
## polje, Upgrades, Basket, Wardrobe, Level Path), Camp (Seeds, Flowers + Trade bar s „Amber Magnolia",
## traka rezerve, duh-chip, Sell all), Arena, Journal, Shop (svi tabovi), Settings, Run HUD + pauza.
## Za svaki vidljiv Label / Button: kutija glifa = red teksta proširen do PRAVOG ascent / descent
## fonta (bez negativnog spacinga; + pola outline-a) mora stati u clip rect samog Labela (ako reže)
## i svakog pretka koji reže (clip_contents / clip_children; ScrollContainer = vidljivi dio + sav
## sadržaj do kojeg se skrola; iznad njega se ne gleda, jer položaj zavisi od skrola). Tekst van
## ekrana ili cijeli van clip recta (druga stranica pagera, skrolano) se preskače.
## Pokretanje: godot --headless --path game -s res://scripts/dev/text_clip_audit_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const DEBUG_GD := "res://scripts/autoload/game_state_debug.gd"
## Settings na zatvaranju snimi settings.cfg (i Reduce motion iz testa) — vraća se na kraju.
const SETTINGS_CFG := "user://settings.cfg"
const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const SID := "amber_canopy"
## Headless prozor mijenja veličinu; GameState._apply_tall_screen bira keep / expand kao na telefonu.
const SIZES: Array[Vector2i] = [
	Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1440, 1920), Vector2i(1080, 2160),
]
const SEASONS: Array[String] = ["country_bloom", "frost_orchard", "lantern_meadow", SID]
const BAG := {"copper_leaf": 14, "maple_aster": 9, "russet_mallow": 6, "cider_dahlia": 5, "golden_oak_bloom": 4, "amber_magnolia": 3}
## Kao na slici vlasnika: Amber Magnolia 13 i Copper Leaf 46 (+ dvije vrste za drugi red).
const STASH := {"amber_magnolia": 13, "copper_leaf": 46, "cider_dahlia": 7, "golden_oak_bloom": 5}
## Duh-chip (Need N more …): vrsta koje nema u stashu.
const GHOST_FLOWER := "maple_aster"
const TOL := 0.5

var _backup := ""
var _failed := false
var _had_flags := false
var _flags_backup := ""
var _had_cfg := false
var _cfg_backup := ""
var _gs: Node
var _tag := ""
## ključ (node · ko reže) → {msg, screens, sizes}
var _findings: Dictionary = {}
var _checked := 0
var _screens := 0


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("text_clip_audit_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


## Nova scena (hub / run) na opterećenom računaru zna kasniti — čeka dok ne postoji `probe`.
func _wait_scene(probe: Callable, settle: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 15000:
		await process_frame
		var sc := current_scene
		if sc != null and sc.is_node_ready() and bool(probe.call(sc)):
			break
	await _wait(settle)


# --- audit ---

func _audit(screen: String) -> void:
	await _frames(3)
	_screens += 1
	_walk(root, screen, 1.0)


func _walk(n: Node, screen: String, alpha: float) -> void:
	if n.is_queued_for_deletion():
		return
	var a := alpha
	if n is CanvasItem:
		var ci := n as CanvasItem
		if not ci.visible:
			return
		a *= ci.modulate.a
		# Providan tekst (fade, skriven alfom) igrač ne vidi.
		if a * ci.self_modulate.a > 0.05:
			if n is Label:
				_check_label(n as Label, screen)
			elif n is Button:
				_check_button(n as Button, screen)
	elif n is CanvasLayer and not (n as CanvasLayer).visible:
		return
	elif n is Window and not (n as Window).visible:
		return
	for c in n.get_children():
		_walk(c, screen, a)


func _check_label(l: Label, screen: String) -> void:
	if l.text.strip_edges().is_empty():
		return
	var box := Rect2()
	var have := false
	for i in maxi(l.text.length(), l.get_total_character_count()):
		var r := l.get_character_bounds(i)
		if r.size.y <= 0.0:
			continue
		box = r if not have else box.merge(r)
		have = true
	if not have:
		return
	var font: Font = l.get_theme_font("font")
	var px := l.get_theme_font_size("font_size")
	var outline := l.get_theme_constant("outline_size")
	var ls := l.label_settings
	if ls != null:
		if ls.font != null:
			font = ls.font
		px = ls.font_size
		outline = ls.outline_size
	_check_text(l, screen, box, font, px, outline, l.clip_text)


## Button crta tekst sam (TextLine): red je visine fonta, centriran u sadržaju stylebox-a.
func _check_button(b: Button, screen: String) -> void:
	if b.text.strip_edges().is_empty():
		return
	var font := b.get_theme_font("font")
	var px := b.get_theme_font_size("font_size")
	var style := b.get_theme_stylebox("normal")
	var m := Rect2(0, 0, 0, 0)
	if style != null:
		m = Rect2(style.get_margin(SIDE_LEFT), style.get_margin(SIDE_TOP),
			style.get_margin(SIDE_RIGHT), style.get_margin(SIDE_BOTTOM))
	var h := font.get_height(px)
	var inner := Vector2(b.size.x - m.position.x - m.size.x, b.size.y - m.position.y - m.size.y)
	var w := minf(font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, inner.x)
	var x := m.position.x + (inner.x - w) * 0.5
	if b.alignment == HORIZONTAL_ALIGNMENT_LEFT:
		x = m.position.x
	elif b.alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		x = m.position.x + inner.x - w
	var box := Rect2(x, m.position.y + (inner.y - h) * 0.5, w, h)
	_check_text(b, screen, box, font, px, b.get_theme_constant("outline_size"), b.clip_text)


## Koliko glif smije izaći iznad / ispod reda: pravi ascent / descent fonta minus onaj s
## (negativnim) spacingom koji Label koristi za visinu reda.
func _glyph_grow(font: Font, px: int) -> Vector2:
	var base: Font = font
	while base is FontVariation:
		var next: Font = (base as FontVariation).base_font
		base = next if next != null else ThemeDB.fallback_font
		if base == font:
			break
	return Vector2(maxf(0.0, base.get_ascent(px) - font.get_ascent(px)),
		maxf(0.0, base.get_descent(px) - font.get_descent(px)))


func _xform_rect(xf: Transform2D, r: Rect2) -> Rect2:
	var out := Rect2(xf * r.position, Vector2.ZERO)
	for p in [Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		out = out.expand(xf * (p as Vector2))
	return out


## Rect u kojem predak pušta crtež djece. ScrollContainer: vidljivi dio + sav sadržaj do kojeg
## se može skrolati (tekst koji je trenutno skrolan van nije greška).
func _clip_rect(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var sc := c as ScrollContainer
	if sc == null:
		return r
	for ch in sc.get_children():
		var cc := ch as Control
		if cc == null or not cc.visible:
			continue
		var cr := cc.get_global_rect()
		if sc.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			var top := minf(r.position.y, cr.position.y)
			r = Rect2(r.position.x, top, r.size.x, maxf(r.end.y, cr.end.y) - top)
		if sc.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			var left := minf(r.position.x, cr.position.x)
			r = Rect2(left, r.position.y, maxf(r.end.x, cr.end.x) - left, r.size.y)
	return r


## [rect, opis] za sam node (ako reže) i svakog pretka koji reže, do prvog top_level / CanvasLayer.
## Iznad ScrollContainera se staje: tamo položaj teksta zavisi od skrola (red na dnu liste koji
## stranica reže pola je samo skrolan, ne odsječen).
func _clip_chain(c: Control, self_clip: bool) -> Array:
	var out: Array = []
	if self_clip:
		out.append([c.get_global_rect(), "%s.clip_text" % _node_name(c)])
	var cur: CanvasItem = c
	while not cur.top_level:
		var p := cur.get_parent()
		if not (p is CanvasItem):
			break
		cur = p as CanvasItem
		var pc := cur as Control
		if pc != null and (pc.clip_contents or pc.clip_children != CanvasItem.CLIP_CHILDREN_DISABLED):
			out.append([_clip_rect(pc), "%s.clip_contents" % _node_name(pc)])
		if pc is ScrollContainer:
			break
	return out


func _check_text(c: Control, screen: String, box: Rect2, font: Font, px: int, outline: int, self_clip: bool) -> void:
	if font == null or px <= 0:
		return
	var grow := _glyph_grow(font, px)
	var o := float(outline) * 0.5
	var glyph := Rect2(box.position.x, box.position.y - grow.x - o, box.size.x, box.size.y + grow.x + grow.y + 2.0 * o)
	var xf := c.get_global_transform()
	var line_g := _xform_rect(xf, box)
	var glyph_g := _xform_rect(xf, glyph)
	# Van ekrana (druga stranica pagera) ili cijeli van clip recta (skrolano / skriveno) — ne vidi se.
	var on_screen := _xform_rect(c.get_global_transform_with_canvas(), box)
	if not c.get_viewport().get_visible_rect().intersects(on_screen):
		return
	var clips := _clip_chain(c, self_clip)
	for entry in clips:
		if not (entry[0] as Rect2).intersects(line_g):
			return
	_checked += 1
	for entry in clips:
		var r: Rect2 = entry[0]
		var top_cut := r.position.y - glyph_g.position.y
		var bot_cut := glyph_g.end.y - r.end.y
		if top_cut <= TOL and bot_cut <= TOL:
			continue
		var parts: PackedStringArray = []
		if top_cut > TOL:
			parts.append("top %.0f px" % top_cut)
		if bot_cut > TOL:
			parts.append("bottom %.0f px" % bot_cut)
		var key := "%s (cut by %s)" % [_short_path(c), entry[1]]
		if not _findings.has(key):
			_findings[key] = {"msg": "\"%s\" %dpx, glyphs stick out %s" % [_text_of(c), px, ", ".join(parts)],
				"screens": [], "sizes": []}
		var f: Dictionary = _findings[key]
		for pair in [["screens", screen], ["sizes", _tag]]:
			if not (f[pair[0]] as Array).has(pair[1]):
				(f[pair[0]] as Array).append(pair[1])


func _text_of(c: Control) -> String:
	var t := str(c.get("text")).replace("\n", " ")
	return t if t.length() <= 40 else t.substr(0, 39) + "…"


func _node_name(n: Node) -> String:
	var nm := str(n.name)
	return n.get_class() if nm.begins_with("@") else nm


func _short_path(n: Node) -> String:
	var parts: PackedStringArray = []
	var cur := n
	while cur != null and cur != root and parts.size() < 4:
		parts.insert(0, _node_name(cur))
		cur = cur.get_parent()
	return "/".join(parts)


# --- ekrani ---

func _hub() -> Node:
	return current_scene


func _page(index: int) -> Node:
	var host: Node = _hub().get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node_or_null("Page_%d" % index)


func _go(index: int) -> Node:
	_hub().call("go_to_page", index, false)
	await _wait(0.6)
	return _page(index)


func _setup_state() -> void:
	_gs.set("reduce_motion", true)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	var unlocked: Array = _gs.get("seasons_domain").get("unlocked")
	for id in SEASONS:
		if not unlocked.has(id):
			unlocked.append(id)
	_gs.call("set_active_season", SID)
	_gs.call("mark_tutorial_complete")
	# Build 24 (J2): Shop se provjerava s redom „Free coins" (kako izgleda kad se mjesta uključe).
	_gs.get("rewarded_spots").call("set_switches", true, true)
	_gs.set("home_season_field_open", false)
	_gs.set("wallet_coins", 2400)
	_gs.set("seed_bag", BAG.duplicate())
	_gs.set("garden_crystal_stash", STASH.duplicate())
	# Journal s pravim imenima (ne samo „???"): prvih 8 redova + vrste iz Campa.
	var found: Dictionary = _gs.get("discovered_blooms")
	var entries: Array = _gs.call("get_collection_journal_entries")
	for i in mini(8, entries.size()):
		found[str((entries[i] as Dictionary).get("type_id", ""))] = true
	for tp in STASH:
		found[tp] = true


## Stanje, ne vrijeme (#115): sheet klizi najviše 1/30 s po frejmu (SheetSlide), pa na sporom
## laptopu poslije „0,6 s" još putuje — tekst koji tada viri ispod ruba stranice bi se brojao
## kao odsječen. Audit tek kad sheet stane.
func _sheet_still(home: Node, panel_prop: String) -> void:
	var panel := home.get(panel_prop) as Control
	await _wait(0.1)
	await SmokeWait.until(func() -> bool: return panel == null or not SheetSlide.is_running_on(panel), 10.0)
	await _wait(0.1)


func _audit_home() -> void:
	var home := await _go(MetaHubPages.MAIN)
	var stage: Node = home.get_node("%SeasonStage")
	for id in SEASONS:
		stage.call("show_season", id, false)
		await _wait(0.15)
		await _audit("home card %s" % id)
	stage.call("open_season_field", SID, false)
	await _wait(0.8)
	await _audit("home field")
	home.call("_open_upgrades_sheet")
	await _sheet_still(home, "upgrades_panel")
	await _audit("upgrades sheet")
	home.call("_close_upgrades_sheet")
	home.call("_open_basket_picker")
	await _sheet_still(home, "picker_panel")
	await _audit("basket picker")
	home.call("_close_basket_picker")
	# Build 23 · G1: modal Daily goals (Claim, bonus, „New goals tomorrow", red „Added from yesterday").
	var dg: Object = _gs.get("daily_goals")
	_gs.call("ensure_daily_goals")
	var goals: Array = dg.get("goals")
	if goals.size() == 3:
		goals[0]["p"] = int(goals[0]["t"])
		dg.set("carry", {"coins": 60, "seeds": 3, "type": ""})
	home.call("_open_daily_goals")
	await _wait(0.6)
	await _audit("daily goals")
	for g in goals:
		g["p"] = int(g["t"])
		g["c"] = true
	dg.set("bonus_claimed", true)
	var panel: Node = home.call("get_goals_panel")
	if panel != null:
		panel.call("sync")
	await _wait(0.2)
	await _audit("daily goals all claimed")
	home.call("close_daily_goals", false)
	await _wait(0.3)
	var wardrobe: Node = home.get("wardrobe_sheet")
	if wardrobe != null:
		wardrobe.call("open", SID, false)
		await _wait(0.8)
		await _audit("wardrobe")
		wardrobe.call("close", false)
		await _wait(0.4)
	else:
		_fail("Home has no wardrobe sheet")
	if bool(stage.call("open_level_path", false)):
		await _wait(0.8)
		await _audit("level path")
		stage.call("close_level_path", false)
		await _wait(0.4)
	stage.call("close_season_field", false)
	await _wait(0.4)


## Build 24 (§ 8.6): detalj cvijeta — najduža imena / rečenice sezone (repovi „g" u Magnolia).
func _audit_journal_detail() -> void:
	var journal := _page(MetaHubPages.COLLECTION)
	if journal == null or not journal.has_method("open_flower_detail"):
		_fail("journal detail: page or open_flower_detail missing")
		return
	for tp in ["amber_magnolia", "golden_oak_bloom", "copper_leaf"]:
		journal.call("open_flower_detail", tp, false)
		await _frames(3)
		if not bool(journal.call("is_flower_detail_open")):
			_fail("journal detail: %s did not open" % tp)
			continue
		await _audit("journal_detail_%s" % tp)
		journal.call("close_flower_detail", false)
		await _frames(2)


func _audit_camp() -> void:
	var camp := await _go(MetaHubPages.CAMP)
	camp.call("_on_tab_pressed", UiCamp.TAB_SEEDS)
	await _wait(0.3)
	camp.call("_on_seed_chip_pressed", "golden_oak_bloom")
	await _wait(0.3)
	await _audit("camp seeds")
	camp.call("_on_tab_pressed", UiCamp.TAB_FLOWERS)
	await _wait(0.3)
	camp.call("_on_crystal_chip_pressed", "amber_magnolia")
	await _wait(0.3)
	var bar: Node = camp.get("exchange_bar")
	if str(bar.call("get_selected_text")) != "Amber Magnolia":
		_fail("Trade bar should show Amber Magnolia, shows '%s'" % bar.call("get_selected_text"))
	await _audit("camp flowers")
	# Traka rezerve iznad dugmeta (rozo „… need N more of these").
	bar.call("apply_state", UiCamp.TRADE_WARN, {
		"kind": "flower", "type_id": "amber_magnolia", "label": "Amber Magnolia", "rarity": 3,
		"season_name": "Moonlit Warren", "need": 12, "left": 3, "count": 13,
	})
	await _wait(0.3)
	await _audit("camp trade warning")
	camp.call("_refresh_trade_bar")
	camp.call("prepare_missing_focus", {"flower_type": GHOST_FLOWER, "flower_need": 6, "flower_cost": 6})
	await _wait(0.3)
	await _audit("camp ghost chip")
	camp.call("clear_missing_highlight", false)
	await _wait(0.2)
	camp.call("open_sell_all_confirm")
	await _wait(0.6)
	await _audit("camp sell all")
	var modal: Node = camp.call("sell_all_modal")
	if modal != null:
		modal.call("close", false)
	await _wait(0.3)


func _audit_shop() -> void:
	var page := await _go(MetaHubPages.SHOP)
	var shop: Node = page if page.has_method("select_tab") else page.find_child("*Shop*", true, false)
	if shop == null or not shop.has_method("select_tab"):
		_fail("Shop screen not found")
		return
	for tab in (load("res://scripts/visual/ui_shop_v2.gd") as GDScript).call("visible_tabs"):
		shop.call("select_tab", str(tab), false)
		await _wait(0.5)
		await _audit("shop %s" % tab)


func _audit_settings() -> void:
	_hub().call("_on_settings_pressed")
	await _wait(0.8)
	await _audit("settings")
	var s: Node = _hub().get("_settings")
	if s != null and is_instance_valid(s):
		s.call("close")
	await _wait(0.6)


## Build 22 P15: ekran „Update needed" (AppUpdate s lažnim pluginom) preko huba.
func _audit_update_screen() -> void:
	var au := root.get_node("AppUpdate")
	var fake: Node = load("res://scripts/dev/fake_play_update.gd").new()
	root.add_child(fake)
	au.set("safe_check", func() -> bool: return true)
	au.call("set_backend", fake)
	au.call("request_check", true)
	fake.call("answer", 2, true, 9)
	await _frames(2)
	fake.call("flow", 1)
	await _wait(0.6)
	if au.call("screen") == null:
		_fail("update screen did not open for the audit")
	await _audit("update needed")
	fake.call("fail", -3)
	au.call("set_backend", null)
	au.set("safe_check", Callable())
	fake.queue_free()
	await _frames(2)


## Build 23 (b): poruka „Update the game" (save iz novije verzije) preko huba.
func _audit_save_newer_notice() -> void:
	var hub := _hub()
	_gs.set("save_from_newer", true)
	_gs.set("save_newer_notice_seen", false)
	hub.call("_show_save_newer_notice")
	await _wait(0.6)
	if hub.get_node_or_null("SaveNewerNotice") == null:
		_fail("save newer notice did not open for the audit")
	await _audit("save newer notice")
	hub.call("close_save_newer_notice")
	_gs.set("save_from_newer", false)
	await _wait(0.4)


func _audit_run() -> void:
	change_scene_to_file(RUN_SCENE)
	await _wait_scene(func(sc: Node) -> bool: return sc.has_method("_on_pause_pressed"), 2.0)
	await _audit("run hud")
	var run := current_scene
	if run != null and run.has_method("_on_pause_pressed"):
		run.call("_on_pause_pressed")
		await _wait(0.6)
		await _audit("run pause")


func _run() -> void:
	_gs = root.get_node("GameState")
	await process_frame
	# Razvojna vreća („Test seeds") bi u debug buildu prepisala vreću pri otvaranju Arene.
	var dbg = load(DEBUG_GD)
	_had_flags = FileAccess.file_exists(dbg.DEV_FLAGS_PATH)
	_flags_backup = FileAccess.get_file_as_string(dbg.DEV_FLAGS_PATH) if _had_flags else ""
	dbg.set_test_bag_enabled(false)
	_had_cfg = FileAccess.file_exists(SETTINGS_CFG)
	_cfg_backup = FileAccess.get_file_as_string(SETTINGS_CFG) if _had_cfg else ""
	var t0 := Time.get_ticks_msec()
	for size in SIZES:
		_tag = "%dx%d" % [size.x, size.y]
		root.size = size
		# Headless prozor ne javi uvijek size_changed (1920 → 2400 ostane keep) — isti poziv kao na startu.
		_gs.call("_apply_tall_screen")
		await _frames(2)
		_setup_state()
		_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
		await _wait_scene(func(sc: Node) -> bool: return sc.has_node("RootVBox/SwipePager"), 1.0)
		print("text_clip_audit_smoke: %s window, layout %s (root %s, aspect %d)" % [_tag, root.get_visible_rect().size, root.size, root.content_scale_aspect])
		await _audit_home()
		await _audit_camp()
		await _go(MetaHubPages.ARENA)
		await _audit("arena")
		await _go(MetaHubPages.COLLECTION)
		await _audit("journal")
		await _audit_journal_detail()
		await _audit_shop()
		await _audit_settings()
		await _audit_update_screen()
		await _audit_save_newer_notice()
		await _audit_run()
	print("text_clip_audit_smoke: %d screens, %d text nodes checked, %.0f s" % [
		_screens, _checked, float(Time.get_ticks_msec() - t0) / 1000.0])
	var keys := _findings.keys()
	keys.sort()
	for key in keys:
		var f: Dictionary = _findings[key]
		_fail("clipped glyphs: %s — %s · %s · %s" % [key, f["msg"], ", ".join(PackedStringArray(f["sizes"])),
			", ".join(PackedStringArray(f["screens"]))])
	if _checked < 200:
		_fail("only %d text nodes checked — the walk missed the hub" % _checked)

	_gs.set("garden_crystal_stash", {})
	_gs.set("reduce_motion", false)
	_gs.get("rewarded_spots").call("load_config")
	if _had_cfg:
		var c := FileAccess.open(SETTINGS_CFG, FileAccess.WRITE)
		c.store_string(_cfg_backup)
		c.close()
	elif FileAccess.file_exists(SETTINGS_CFG):
		DirAccess.remove_absolute(SETTINGS_CFG)
	var dbg_end = load(DEBUG_GD)
	if _had_flags:
		var f := FileAccess.open(dbg_end.DEV_FLAGS_PATH, FileAccess.WRITE)
		f.store_string(_flags_backup)
		f.close()
	elif FileAccess.file_exists(dbg_end.DEV_FLAGS_PATH):
		DirAccess.remove_absolute(dbg_end.DEV_FLAGS_PATH)
	# Hub u pozadini grije scene (BackgroundLoad); izlaz usred učitavanja ruši parse.
	var tw := Time.get_ticks_msec()
	while BackgroundLoad.in_progress() > 0 and Time.get_ticks_msec() - tw < 15000:
		await process_frame
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("text_clip_audit_smoke FAILED (%d clipped)" % _findings.size())
		quit(1)
		return
	print("text_clip_audit_smoke OK")
	quit(0)

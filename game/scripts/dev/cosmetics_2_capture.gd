extends SceneTree

## Build 24 · H3 (kozmetika paket 2): slike za docs/06-production/build-24/kozmetika-slike/.
##   MM_PART=rig   — svi skinovi × 5 pogleda + poza u Shopu + HUD glava (jedan list)
##   MM_PART=sig   — potpis svakog novog skina u 4 trenutka (pregled u Shopu, three_q)
##   MM_PART=run   — run odozgo: svaki skin na stazi, pa tri nove nijanse livade
##   MM_PART=shop  — Shop · Looks (NEW, tačka na tabu, kartice paketa 2, „Need N more coins")
##   MM_PART=album — Journal s Pressed Petals i Night Sky (+ Golden radi poređenja)
##   MM_PART=all (default)
## PNG ide u $MM_OUT s prefiksom $MM_TAG. Pokretanje BEZ --headless, prozor van ekrana
## (-12000,-12000), --audio-driver Dummy, APPDATA na praznom scratch folderu.

const SKINS := ["classic", "blossom", "sky", "knight", "frost", "lantern", "acorn", "honey", "gardener"]
const NEW_SKINS := ["frost", "lantern", "acorn", "honey", "gardener"]
const VIEWS := ["front", "three_q", "side", "back", "top"]
const CREAM := Color("#FFF8F0")
const GRID := Color("#EADFCF")

var _svp: SubViewport
var _out := ""
var _tag := ""
var _gs: Node


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(64, 64))
	DisplayServer.window_set_position(Vector2i(-12000, -12000))
	call_deferred("_run")


func _run() -> void:
	_gs = root.get_node_or_null("GameState")
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("user://")
	DirAccess.make_dir_recursive_absolute(_out)
	_tag = OS.get_environment("MM_TAG")
	if _tag.is_empty():
		_tag = "kozmetika"
	_svp = SubViewport.new()
	_svp.disable_3d = true
	_svp.transparent_bg = false
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_svp)
	var part := OS.get_environment("MM_PART")
	if part.is_empty():
		part = "all"
	if part in ["rig", "all"]:
		await _rig_sheet()
	if part in ["sig", "all"]:
		await _sig_sheet()
	if part in ["run", "all"]:
		await _run_part()
	if part in ["shop", "all"]:
		await _shop_part()
	if part in ["album", "all"]:
		await _album_part()
	quit(0)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _capture(file: String, crop: Rect2i = Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var img := _svp.get_texture().get_image()
	if crop.size.x > 0:
		img = img.get_region(crop)
	img.save_png(_out.path_join("%s_%s.png" % [_tag, file]))
	print("captured ", file)


func _clear() -> void:
	for c in _svp.get_children():
		c.queue_free()
	await _frames(3)


func _bg(size: Vector2) -> void:
	var bg := ColorRect.new()
	bg.color = CREAM
	bg.size = size
	_svp.add_child(bg)


func _label(text: String, pos: Vector2, px: int = 22) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", Color("#2D3436"))
	_svp.add_child(l)


func _pip(skin_key: String, view: String, box: float, feet: Vector2) -> UiPip:
	var p := UiPip.new()
	p.view = view
	p.skin = skin_key
	p.follow_equipped = false
	p.box_px = box
	p.position = feet
	_svp.add_child(p)
	return p


# ── rig: skinovi × pogledi ────────────────────────────────────────────────────
func _rig_sheet() -> void:
	await _clear()
	var cell := Vector2(190, 200)
	var cols := VIEWS.size() + 2
	_svp.size = Vector2i(int(160 + cell.x * cols), int(50 + cell.y * SKINS.size()))
	_bg(Vector2(_svp.size))
	for c in VIEWS.size():
		_label(str(VIEWS[c]), Vector2(160 + cell.x * c + 20, 10))
	_label("pose", Vector2(160 + cell.x * VIEWS.size() + 20, 10))
	_label("hud", Vector2(160 + cell.x * (VIEWS.size() + 1) + 20, 10))
	for r in SKINS.size():
		var key := str(SKINS[r])
		var y0 := 50.0 + cell.y * r
		_label(key, Vector2(10, y0 + cell.y * 0.45))
		var line := ColorRect.new()
		line.color = GRID
		line.position = Vector2(0, y0)
		line.size = Vector2(_svp.size.x, 2)
		_svp.add_child(line)
		for c in VIEWS.size():
			var v := str(VIEWS[c])
			var box := 120.0 if v == "top" else 170.0
			var feet := Vector2(160 + cell.x * c + cell.x * 0.5, y0 + cell.y - 12.0)
			if v == "top":
				feet = Vector2(160 + cell.x * c + cell.x * 0.5, y0 + cell.y * 0.5)
			var p := _pip(key, v, box, feet)
			p.still = true
		var pose_pip := _pip(key, "three_q", 170.0, Vector2(160 + cell.x * VIEWS.size() + cell.x * 0.5, y0 + cell.y - 12.0))
		pose_pip.pose(UiPip.pose_for_skin(key))
		var hud := TextureRect.new()
		hud.texture = UiPip.hud_texture(key)
		hud.position = Vector2(160 + cell.x * (VIEWS.size() + 1) + 40, y0 + 40)
		hud.size = Vector2(110, 110)
		hud.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_svp.add_child(hud)
	await _frames(8)
	await _capture("1_rig_svi_skinovi")


# ── potpis: 4 trenutka ────────────────────────────────────────────────────────
func _sig_sheet() -> void:
	await _clear()
	var cell := Vector2(230, 250)
	var times := [0.0, 0.35, 0.75, 1.1]
	_svp.size = Vector2i(int(160 + cell.x * times.size()), int(50 + cell.y * NEW_SKINS.size()))
	_bg(Vector2(_svp.size))
	for c in times.size():
		_label("t = %.2f s" % float(times[c]), Vector2(160 + cell.x * c + 50, 10))
	var pips: Array = []
	for r in NEW_SKINS.size():
		var key := str(NEW_SKINS[r])
		_label(key, Vector2(10, 50 + cell.y * r + cell.y * 0.45))
		for c in times.size():
			var p := _pip(key, "three_q", 170.0, Vector2(160 + cell.x * c + cell.x * 0.5, 50 + cell.y * (r + 1) - 16.0))
			pips.append([p, float(times[c]), key])
	await _frames(4)
	for row in pips:
		var p := row[0] as UiPip
		var sig := UiPip.signature_for_skin(str(row[2]))
		p.play(sig)
		p.body.seek(float(row[1]), true)
		p.body.pause()
	await _frames(6)
	await _capture("2_potpisi")


# ── run: Pip odozgo na stazi, nijanse livade ──────────────────────────────────
func _equip(slot_items: Dictionary) -> void:
	var cos: Object = _gs.get("cosmetics")
	var owned: Dictionary = {}
	for iid in CosmeticCatalog.all_ids():
		owned[iid] = true
	cos.set("owned", owned)
	cos.set("equipped", slot_items.duplicate())
	_gs.emit_signal("cosmetics_changed", CosmeticCatalog.slot_ids())


func _start_run(season: String) -> Node:
	_gs.set("active_season_id", season)
	_gs.set("tutorial_complete", true)
	_gs.set("run_level", 6)
	_gs.call("begin_campaign_run")
	var run := (load("res://scenes/run/run_scene.tscn") as PackedScene).instantiate()
	_svp.add_child(run)
	return run


func _run_part() -> void:
	_svp.size = Vector2i(1080, 1920)
	var cases: Array = []
	for key in NEW_SKINS:
		cases.append(["run_skin_%s" % key, {"pip_skin": "pip_%s" % key}, "country_bloom"])
	for m in ["meadow_moon", "meadow_peach", "meadow_mint"]:
		cases.append(["run_%s" % m, {"meadow_bg": m}, "country_bloom"])
		cases.append(["run_%s_frost" % m, {"meadow_bg": m}, "frost_orchard"])
	cases.append(["run_bez_nijanse", {}, "country_bloom"])
	for c in cases:
		await _clear()
		_equip(c[1] as Dictionary)
		var run := _start_run(str(c[2]))
		await _frames(30)
		await create_timer(2.0).timeout
		await _capture("3_" + str(c[0]), Rect2i(0, 900, 1080, 1020))


# ── Shop · Looks ──────────────────────────────────────────────────────────────
func _shop_part() -> void:
	_svp.size = Vector2i(1080, 1920)
	await _clear()
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {})
	cos.set("equipped", {})
	cos.set("looks_seen", 1)
	_gs.set("tutorial_complete", true)
	_gs.set("wallet_coins", 2600)
	var shop := (load("res://scenes/ui/shop_screen.tscn") as PackedScene).instantiate()
	_svp.add_child(shop)
	await _frames(30)
	shop.call("select_tab", "looks", false)
	await _frames(10)
	var page: ScrollContainer = shop.call("page_node", "looks")
	var box := page.get_child(0) as Control
	var shots := [["pip_frost", "a_skinovi"], ["pip_honey", "b_skinovi_2"], ["meadow_moon", "c_livade"], ["journal_pressed", "d_okviri"]]
	for sh in shots:
		var card := shop.call("get_cosmetic_card", str(sh[0])) as Control
		if card == null:
			continue
		page.scroll_vertical = int(maxf(0.0, card.get_global_rect().position.y - box.get_global_rect().position.y - 120.0))
		await _frames(6)
		await create_timer(1.2).timeout
		await _capture("4_shop_%s" % str(sh[1]))
	# Need N more coins na Gardeneru.
	var gardener := shop.call("get_cosmetic_card", "pip_gardener") as Control
	page.scroll_vertical = int(maxf(0.0, gardener.get_global_rect().position.y - box.get_global_rect().position.y - 120.0))
	await _frames(6)
	gardener.emit_signal("short_tapped", "pip_gardener")
	await _frames(4)
	await create_timer(0.4).timeout
	await _capture("4_shop_e_need_coins")
	shop.queue_free()
	await _frames(4)


# ── Journal s okvirima ────────────────────────────────────────────────────────
func _album_part() -> void:
	_svp.size = Vector2i(1080, 1920)
	for frame in ["journal_gold", "journal_pressed", "journal_night"]:
		await _clear()
		_equip({"journal_frame": frame})
		_gs.set("tutorial_complete", true)
		var j := (load("res://scenes/ui/collection_journal.tscn") as PackedScene).instantiate()
		_svp.add_child(j)
		await _frames(20)
		await create_timer(1.2).timeout
		await _capture("6_album_%s" % frame)
		j.queue_free()
		await _frames(4)

extends SceneTree

## Build 24 · kozmetika paket 3 (slot Trail): slike za docs/06-production/build-24/kozmetika-slike/.
##   MM_PART=run      — run u svih 8 sezona, svaki s ukrasom uz desni rub (s preprekama i pickupima)
##   MM_PART=anim     — svaki ukras: mirna poza (Reduce motion) + 4 trenutka pokreta (list)
##   MM_PART=shop     — Shop · Looks, sekcija Trail (NEW, cijene, „Need N more coins")
##   MM_PART=wardrobe — Ormar, tab Trail (No decor, veo, izabran ukras na pozornici)
##   MM_PART=all (default)
## PNG ide u $MM_OUT s prefiksom $MM_TAG. Pokretanje BEZ --headless, prozor van ekrana
## (-12000,-12000), --audio-driver Dummy, APPDATA na praznom scratch folderu.

const SEASONS := [
	"country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy",
	"moonlit_warren", "coral_tide", "starfall_glade", "ember_fen",
]
## Trail v2: po sezoni njen sezonski ukras (isti red kao SEASONS); opšti idu u Shop snimke.
const ITEMS := [
	"trail_scarecrow", "trail_iceberg", "trail_firefly_jar", "trail_acorn_house",
	"trail_moon_chimes", "trail_lighthouse", "trail_star_pinwheel", "trail_ember_brazier",
]

var _svp: SubViewport
var _out := ""
var _tag := ""
var _gs: Node


class _DecorSheet:
	extends Node2D

	var cells: Array = []

	func _draw() -> void:
		for c in cells:
			var def: Dictionary = c["def"]
			var tex: Array = c["tex"]
			var box: Rect2 = c["box"]
			draw_rect(c["bg"], Color("#2F4A33"))
			TrailDecorArt.draw(self, def, tex, box, TrailDecorArt.part_xform(def, float(c["t"]), bool(c["still"])),
				TrailDecorArt.part_visible(def, float(c["t"]), bool(c["still"])))


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(64, 64))
	DisplayServer.window_set_position(Vector2i(-12000, -12000))
	call_deferred("_run")


func _run() -> void:
	_gs = root.get_node_or_null("GameState")
	_gs.set("reduce_motion", false)
	_gs.set("tutorial_complete", true)
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("user://")
	DirAccess.make_dir_recursive_absolute(_out)
	_tag = OS.get_environment("MM_TAG")
	if _tag.is_empty():
		_tag = "k3"
	_svp = SubViewport.new()
	_svp.disable_3d = true
	_svp.transparent_bg = false
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_svp)
	var part := OS.get_environment("MM_PART")
	if part.is_empty():
		part = "all"
	if part in ["run", "all"]:
		await _run_part()
	if part in ["anim", "all"]:
		await _anim_part()
	if part in ["shop", "all"]:
		await _shop_part()
	if part in ["wardrobe", "all"]:
		await _wardrobe_part()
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


func _equip(slot_items: Dictionary) -> void:
	var cos: Object = _gs.get("cosmetics")
	var owned: Dictionary = {}
	for iid in CosmeticCatalog.all_ids():
		owned[iid] = true
	cos.set("owned", owned)
	cos.set("equipped", slot_items.duplicate())
	# Trail v2: run čita uključene ukrase (trail_enabled), ne equipped.
	var on: Array[String] = []
	if not str(slot_items.get("trail", "")).is_empty():
		on.append(str(slot_items["trail"]))
	cos.set("trail_on", on)
	cos.set("looks_seen", CosmeticCatalog.catalog_version())


# ── run: 8 sezona, ukras uz desni rub ─────────────────────────────────────────
func _run_part() -> void:
	_svp.size = Vector2i(1080, 1920)
	for i in SEASONS.size():
		var season: String = SEASONS[i]
		var item: String = ITEMS[i % ITEMS.size()]
		await _clear()
		_equip({"trail": item})
		_gs.set("active_season_id", season)
		_gs.set("run_level", 6)
		_gs.call("begin_campaign_run")
		var run := (load("res://scenes/run/run_scene.tscn") as PackedScene).instantiate()
		_svp.add_child(run)
		await _frames(30)
		var player := run.get_node("Player")
		var hit := Callable(run, "_on_player_hit_obstacle")
		if player.is_connected("hit_obstacle", hit):
			player.disconnect("hit_obstacle", hit)
		await create_timer(3.5).timeout
		# Bez statičkih tipova RunTrailDecor / WardrobeSheet (-s skripta se kompajlira prije autoloada).
		var decor: Node = run.get_node("TrailDecor")
		# Ukras odmah: pojavi se iznad ekrana, pa se pomjeri do sredine (run ide dalje sam).
		while bool(decor.call("is_active")):
			await process_frame
		decor.set("_until_next", 0.0)
		decor.call("add_scroll", 1.0)
		decor.call("add_scroll", 1080.0)
		await _frames(2)
		await _capture("1_run_%s_%s" % [season, item.trim_prefix("trail_")])
		run.queue_free()
		await _frames(4)


# ── pokret: mirna poza + 4 trenutka ───────────────────────────────────────────
func _anim_part() -> void:
	var cell := Vector2(200, 260)
	var times := [-1.0, 0.25, 0.5, 0.75, 1.0]
	_svp.size = Vector2i(int(cell.x * times.size()), int(cell.y * ITEMS.size()))
	await _clear()
	var sheet := _DecorSheet.new()
	for r in ITEMS.size():
		var def := CosmeticCatalog.get_trail_decor(str(ITEMS[r]))
		var tex := TrailDecorArt.load_textures(def)
		var sz := TrailDecorArt.size_of(def)
		var foot := TrailDecorArt.foot_of(def)
		var period := float(def.get("period", 2.0))
		for c in times.size():
			var o := Vector2(cell.x * c, cell.y * r)
			var t: float = float(times[c]) * period
			sheet.cells.append({
				"def": def, "tex": tex, "t": maxf(0.0, t), "still": float(times[c]) < 0.0,
				"bg": Rect2(o + Vector2(2, 2), cell - Vector2(4, 4)),
				"box": Rect2(o + Vector2(cell.x * 0.5 - sz.x * 0.5, cell.y - 16.0 - foot.y), sz),
			})
	_svp.add_child(sheet)
	sheet.queue_redraw()
	await _frames(4)
	await _capture("2_pokret")


# ── Shop · Looks, sekcija Trail ───────────────────────────────────────────────
func _shop_part() -> void:
	_svp.size = Vector2i(1080, 1920)
	await _clear()
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {})
	cos.set("equipped", {})
	cos.set("looks_seen", 2)
	_gs.set("wallet_coins", 2600)
	var shop := (load("res://scenes/ui/shop_screen.tscn") as PackedScene).instantiate()
	_svp.add_child(shop)
	await _frames(30)
	shop.call("select_tab", "looks", false)
	await _frames(10)
	var page: ScrollContainer = shop.call("page_node", "looks")
	var box := page.get_child(0) as Control
	for sh in [["trail_flower_arch", "a"], ["trail_iceberg", "b"]]:
		var card := shop.call("get_cosmetic_card", str(sh[0])) as Control
		page.scroll_vertical = int(maxf(0.0, card.get_global_rect().position.y - box.get_global_rect().position.y - 220.0))
		await _frames(30)
		await create_timer(0.8).timeout
		await _capture("3_shop_trail_%s" % str(sh[1]))
	var crystal := shop.call("get_cosmetic_card", "trail_crystal_post") as Control
	crystal.emit_signal("short_tapped", "trail_crystal_post")
	await _frames(4)
	await create_timer(0.4).timeout
	await _capture("3_shop_trail_c_need_coins")
	shop.queue_free()
	await _frames(4)


# ── Ormar, tab Trail ──────────────────────────────────────────────────────────
func _wardrobe_part() -> void:
	_svp.size = Vector2i(1080, 1920)
	await _clear()
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {"trail_paper_lanterns": true, "trail_windmill": true})
	cos.set("equipped", {})
	var w: Control = load("res://scripts/ui/wardrobe_sheet.gd").new()
	w.size = Vector2(1080, 1920)
	_svp.add_child(w)
	await _frames(4)
	w.call("open", "", false)
	w.call("select_slot", "trail")
	await _frames(20)
	await _capture("4_ormar_trail_prazno")
	w.call("pick", "trail", "trail_windmill")
	await _frames(20)
	await create_timer(0.6).timeout
	await _capture("4_ormar_trail_izabrano")
	w.queue_free()
	await _frames(4)

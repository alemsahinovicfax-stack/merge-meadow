extends SceneTree

## Build 24 · H3 (kozmetika paket 2): FPS A/B svakog animiranog izgleda naspram Classic.
##  · RUN  — run (Country Bloom) sa svakim skinom: prosjek / najgori frejm, draw pozivi, primitivi.
##           Classic se mjeri na početku i na kraju (koliko šumi mjerenje).
##  · SIG  — Shop · Looks: potpis skina u pregledu (ponavlja se svakih 1,5 s) naspram Blossoma.
##  · TINT — run s novim nijansama livade naspram bez nijanse.
##  · ALBUM — Album s Golden / Pressed Petals / Night Sky okvirom (ukrasi se crtaju jednom).
##  · HUB  — hub na Homeu gradi stranice u pozadini (Shop s karticama izgleda, atlasi skinova):
##           najgori frejm i frejmovi > 50 / 100 ms, pa ulazak u Shop. A/B: MM_PACK2=0 izbaci paket 2
##           iz kataloga (svaki slučaj u svom procesu — atlas keš je statičan).
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana, bez zvuka:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000
##         -s res://scripts/dev/cosmetics_2_bench.gd
## MM_SECONDS = sekundi po mjerenju (default 6), MM_PART = run | sig | tint | album | hub | all
## (hub nije u all).
## Save se vraća na kraju (CampSmokeUtil).

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const SHOP_SCENE := "res://scenes/ui/shop_screen.tscn"
const JOURNAL_SCENE := "res://scenes/ui/collection_journal.tscn"
const RUN_SKINS := ["", "pip_frost", "pip_lantern", "pip_acorn", "pip_honey", "pip_gardener", "pip_blossom", ""]
const SIG_ITEMS := ["pip_blossom", "pip_frost", "pip_lantern", "pip_acorn", "pip_honey", "pip_gardener", "pip_blossom"]
const TINTS := ["", "meadow_moon", "meadow_peach", "meadow_mint", ""]
const FRAMES := ["journal_gold", "journal_pressed", "journal_night", "journal_gold"]

var SECONDS := float(OS.get_environment("MM_SECONDS")) if OS.get_environment("MM_SECONDS") != "" else 6.0
var _backup: String = ""
var _gs: Node


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(540, 960))
	DisplayServer.window_set_position(Vector2i(-12000, -12000))
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _quit(code: int) -> void:
	CampSmokeUtil.restore_save(self, _backup)
	quit(code)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _equip(items: Dictionary) -> void:
	var cos: Object = _gs.get("cosmetics")
	var owned := {}
	for iid in CosmeticCatalog.all_ids():
		owned[iid] = true
	cos.set("owned", owned)
	cos.set("equipped", items.duplicate())
	cos.set("looks_seen", CosmeticCatalog.catalog_version())
	_gs.emit_signal("cosmetics_changed", CosmeticCatalog.slot_ids())


func _run() -> void:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_gs = get_root().get_node("GameState")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	var part := OS.get_environment("MM_PART")
	if part.is_empty():
		part = "all"
	if part in ["run", "all"]:
		for iid: String in RUN_SKINS:
			_equip({} if iid.is_empty() else {"pip_skin": iid})
			await _run_scene("country_bloom")
			await _measure("RUN %s" % ("classic" if iid.is_empty() else iid))
	if part in ["tint", "all"]:
		for iid: String in TINTS:
			_equip({} if iid.is_empty() else {"meadow_bg": iid})
			await _run_scene("country_bloom")
			await _measure("TINT %s" % ("none" if iid.is_empty() else iid))
	if part in ["sig", "all"]:
		await _sig_part()
	if part == "hub":
		await _hub_part()
	if part in ["album", "all"]:
		for iid: String in FRAMES:
			_equip({"journal_frame": iid})
			change_scene_to_file(JOURNAL_SCENE)
			await _frames(40)
			await _measure("ALBUM %s" % iid)
	_quit(0)


func _run_scene(season: String) -> void:
	_gs.set("active_season_id", season)
	_gs.set("run_level", 6)
	_gs.call("begin_campaign_run")
	change_scene_to_file(RUN_SCENE)
	await _frames(40)
	# Atlas skina se pravi u pozadini — mjeri tek kad je Pip nacrtan.
	await create_timer(1.0).timeout


func _sig_part() -> void:
	_equip({})
	change_scene_to_file(SHOP_SCENE)
	await _frames(40)
	var shop: Node = current_scene
	shop.call("select_tab", "looks", false)
	await _frames(20)
	for iid: String in SIG_ITEMS:
		var card := shop.call("get_cosmetic_card", iid) as Control
		if card == null:
			print("BENCH SIG %s: no card" % iid)
			continue
		var page: ScrollContainer = shop.call("page_node", "looks")
		var box := page.get_child(0) as Control
		page.scroll_vertical = int(maxf(0.0, card.get_global_rect().position.y - box.get_global_rect().position.y - 260.0))
		var preview := card.get("preview") as Control
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 5000 and preview.get("actor") == null:
			await process_frame
		var actor: Object = preview.get("actor")
		if actor == null:
			print("BENCH SIG %s: no Pip in the preview" % iid)
			continue
		await create_timer(0.5).timeout
		var key := UiPip.skin_key_from_look(CosmeticCatalog.get_pip_look(iid))
		var sig := UiPip.signature_for_skin(key)
		var pose := UiPip.pose_for_skin(key)
		var replay := func() -> void: actor.call("play_then_pose", sig, pose)
		await _measure("SIG %s (%s)" % [iid, sig], replay)


func _hub_part() -> void:
	var pack2 := OS.get_environment("MM_PACK2") != "0"
	if not pack2:
		var f := FileAccess.open(CosmeticCatalog.PATH, FileAccess.READ)
		var cat := JSON.parse_string(f.get_as_text()) as Dictionary
		cat["items"] = (cat["items"] as Array).filter(func(it: Dictionary) -> bool: return it.get("new_since") == null)
		CosmeticCatalog.load_from_dict(cat)
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {})
	cos.set("equipped", {})
	cos.set("looks_seen", 0)
	print("BENCH HUB catalog items %d" % CosmeticCatalog.all_ids().size())
	var t0 := Time.get_ticks_msec()
	_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
	while current_scene == null or not current_scene.has_method("go_to_page"):
		await process_frame
	await _frames(2)
	print("BENCH HUB hub loaded in %d ms" % (Time.get_ticks_msec() - t0))
	await _spikes("HUB home, pages build (pack2=%s)" % pack2, 10.0)
	_mem("after Home (pack2=%s)" % pack2)
	var hub: Node = current_scene
	hub.call("go_to_page", MetaHubPages.SHOP, false)
	await _spikes("HUB enter Shop (pack2=%s)" % pack2, 4.0)
	var shop: Node = hub.call("_find_shop") if hub.has_method("_find_shop") else null
	if shop == null:
		for n in hub.find_children("*", "", true, false):
			if n.has_method("page_node") and n.has_method("get_cosmetic_card"):
				shop = n
				break
	if shop != null:
		var page: ScrollContainer = shop.call("page_node", "looks")
		var scroll := func() -> void: page.scroll_vertical += 40
		await _spikes("HUB scroll Looks (pack2=%s)" % pack2, 4.0, scroll)
	_mem("after Shop (pack2=%s)" % pack2)
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _spikes("HUB back Home (pack2=%s)" % pack2, 3.0)


func _mem(label: String) -> void:
	var sizes: Array = []
	var atlas_mb := 0.0
	for k in UiPip._atlas:
		var tex: Texture2D = UiPip._atlas[k].get("texture")
		if tex != null:
			sizes.append("%s %dx%d" % [k, tex.get_width(), tex.get_height()])
			atlas_mb += tex.get_width() * tex.get_height() * 4.0 / 1048576.0
	print("BENCH MEM %-30s textures %6.1f MB  static %6.1f MB  Pip atlases %d = %5.1f MB  [%s]" % [
		label, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, sizes.size(), atlas_mb, ", ".join(sizes)
	])


## Trzanje: najgori frejm, broj frejmova > 50 / 100 ms i vrijeme preko 16,7 ms.
func _spikes(label: String, seconds: float, tick: Callable = Callable()) -> void:
	var frames := 0
	var worst := 0
	var over50 := 0
	var over100 := 0
	var lost := 0
	var start := Time.get_ticks_usec()
	var last := start
	while Time.get_ticks_usec() - start < int(seconds * 1000000.0):
		if tick.is_valid():
			tick.call()
		await process_frame
		var now := Time.get_ticks_usec()
		var dt := now - last
		last = now
		frames += 1
		worst = maxi(worst, dt)
		if dt > 50000:
			over50 += 1
		if dt > 100000:
			over100 += 1
		lost += maxi(0, dt - 16667)
	print("BENCH %-44s frames %4d  worst %7.1f ms  >50ms %3d  >100ms %3d  over budget %6.0f ms" % [
		label, frames, worst / 1000.0, over50, over100, lost / 1000.0
	])


## Prosjek / najgori frejm, draw pozivi i primitivi za SECONDS; `tick` se zove na 1,5 s (potpis).
func _measure(label: String, tick: Callable = Callable()) -> void:
	var total := 0
	var worst := 0
	var calls := 0.0
	var prims := 0.0
	var frames := 0
	var start := Time.get_ticks_usec()
	var last := start
	var next_tick := 0
	while Time.get_ticks_usec() - start < int(SECONDS * 1000000.0):
		if tick.is_valid() and Time.get_ticks_usec() - start >= next_tick:
			tick.call()
			next_tick += 1500000
		await process_frame
		frames += 1
		var now := Time.get_ticks_usec()
		var dt := now - last
		last = now
		total += dt
		worst = maxi(worst, dt)
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var avg := total / 1000.0 / maxf(1.0, float(frames))
	print("BENCH %-44s avg %6.2f ms (%5.0f fps)  worst %6.2f ms  draw calls %5.0f  primitives %7.0f" % [
		label, avg, 1000.0 / maxf(0.01, avg), worst / 1000.0, calls / frames, prims / frames
	])

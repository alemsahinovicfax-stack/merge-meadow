extends SceneTree

## Dev (audit b24, krug 3 i 5, 2026-12-28): posao koji se vrti, a igrač ga ne vidi.
## U svakom stanju (MM_STATES, zarezom; zadano sva) nabroji čvorove koji vrte _process /
## _physics_process, AnimationPlayer, čestice ili se iznova crtaju (signal draw), a NISU vidljivi:
##   hidden    — nije visible u stablu,
##   offscreen — pravougaonik van ekrana,
##   clipped   — van roditelja s clip_contents (red izvan skrol liste),
##   covered   — ispod neprozirnog prekrivača stanja (Settings, sheet).
## Uz to tweenovi (TWS): koliko ih stvarno napreduje, koliko su beskonačne petlje, rast broja (curenje).
## MM_TWEEN_ATTR=1: kome pripadaju beskonačne petlje (gasi podstablo po podstablo, TW / TWN).
## MM_MEASURE=1: trošak tog posla — „main" (ms glavnog threada do frame_pre_draw, kao FPS b24
## perf_suite / fps_attrib) i GPU SubViewporta (viewport_get_measured_render_time_gpu),
## naizmjenično sa i bez njega (process_mode DISABLED; za covered i visible=false, MM_COVER_HIDE=0
## bez toga), MM_PAIRS parova po MM_BLOCK frejmova, medijan. MM_ONLY=<dio imena skripte / klase>:
## samo ti čvorovi (npr. pip_gift_bubble.gd, AnimationPlayer).
## MM_MAIN=1: samo medijan main / GPU po stanju (A/B starog i novog fajla između pokretanja).
## Settings stanja: COVER (šta stoji ispod, najveći z), PIXEL (slika pokriveno ↔ otkriveno, MM_SHOTS =
## folder za PNG), RESTORE (process_mode braće vraćen poslije zatvaranja) — greske-katalog #153.
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana, APPDATA na kopiji savea:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##     -s res://scripts/dev/hidden_work_probe.gd
## Ispis: HID|stanje|razlog|putanja|skripta|zastave  ·  SUM|stanje|…  ·  COST|stanje|…  ·  MAIN|stanje|…
## Krug 5: i stanja van huba — run, pauza, Sound preko pauze, vodič u runu, loot (poraz s Revive,
## pobjeda) — scena se instancira u isti SubViewport (hub se tada oslobodi; stanja huba idu prva).
## Save se vraća na kraju (CampSmokeUtil). Nalazi: docs/05-technical/skriveni-posao-b24.md.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const HUB_SCENE := "res://scenes/meta/meta_hub.tscn"
const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const LOOT_SCENE := "res://scenes/ui/loot_screen.tscn"
## Guide preko load() u toku rada — statička referenca bi se kompajlirala prije autoloada (SceneRouter)
## i pokvarila HubPressable / PopupButton za cijelu sesiju.
const GUIDE_PATH := "res://scripts/ui/guide/guide.gd"
const ALL_STATES := ["arena", "camp", "journal", "shop_looks", "home_idle", "home_field", "level_path",
	"wardrobe_over_field", "settings_over_field", "settings_over_home",
	"arena_gate", "journal_detail", "shop_seasons", "shop_boosters", "shop_support", "camp_sell",
	"level_path_top", "run", "run_paused", "run_sound", "run_guide", "loot_fail", "loot_win"]

var _backup := ""
var _svp: SubViewport
var _gs: Node
var _hub: Node
## Šta se analizira: hub ili scena stanja (run, loot) u istom SubViewportu.
var _root_node: Node
var _scene: Node
var _main_t0 := -1
var _main_last := 0.0
var _draws: Dictionary = {}
var _counting := false
var _block := 120
var _pairs := 4


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _on_frame_start() -> void:
	if _main_t0 < 0:
		_main_t0 = Time.get_ticks_usec()


func _on_pre_draw() -> void:
	if _main_t0 >= 0:
		_main_last = float(Time.get_ticks_usec() - _main_t0) / 1000.0
		_main_t0 = -1


func _env_num(key: String, def: float) -> float:
	var v := OS.get_environment(key)
	return float(v) if not v.is_empty() else def


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _run() -> void:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	physics_frame.connect(_on_frame_start)
	process_frame.connect(_on_frame_start)
	RenderingServer.frame_pre_draw.connect(_on_pre_draw)
	_block = int(_env_num("MM_BLOCK", 120))
	_pairs = int(_env_num("MM_PAIRS", 4))
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("wallet_coins", 420)
	_gs.set("active_season_id", "country_bloom")
	_gs.set("seed_bag", {"clover": 24, "daisy": 20, "buttercup": 16, "tulip": 12})
	_svp = SubViewport.new()
	_svp.size = Vector2i(1080, 1920)
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	RenderingServer.viewport_set_measure_render_time(_svp.get_viewport_rid(), true)
	var states: Array = ALL_STATES
	var only := OS.get_environment("MM_STATES")
	if not only.is_empty():
		states = Array(only.split(","))
	for s in states:
		var ctx: Dictionary = await _enter(str(s))
		await _wait(1.5)
		if OS.get_environment("MM_MAIN") == "1":
			await _main_only(str(s))
		else:
			await _report(str(s), ctx)
			if OS.get_environment("MM_MEASURE") == "1":
				await _measure(str(s), ctx)
		await _leave(str(s), ctx)
	for n in [_hub, _scene]:
		if n != null and is_instance_valid(n):
			(n as Node).queue_free()
	await _frames(3)
	CampSmokeUtil.restore_save(self, _backup)
	print("hidden_work_probe done")
	quit(0)


func _page(index: int) -> Node:
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node_or_null("Page_%d" % index)


func _stage() -> Node:
	return _page(MetaHubPages.MAIN).get_node("%SeasonStage")


func _largest_scroll(n: Node) -> ScrollContainer:
	var best: ScrollContainer = null
	var stack: Array[Node] = [n]
	while not stack.is_empty():
		var c: Node = stack.pop_back()
		if c is ScrollContainer and (c as ScrollContainer).is_visible_in_tree():
			var sc := c as ScrollContainer
			if best == null or sc.size.y * sc.size.x > best.size.y * best.size.x:
				best = sc
		for ch in c.get_children():
			stack.append(ch)
	return best


func _scroll_middle(sc: ScrollContainer) -> void:
	if sc == null:
		return
	var bar := sc.get_v_scroll_bar()
	sc.scroll_vertical = int(maxf(0.0, (bar.max_value - sc.size.y) * 0.5))


func _is_scene_state(s: String) -> bool:
	return s.begins_with("run") or s.begins_with("loot")


func _use_hub() -> void:
	if _scene != null and is_instance_valid(_scene):
		_scene.queue_free()
		_scene = null
		await _frames(3)
	if _hub == null or not is_instance_valid(_hub):
		_hub = (load(HUB_SCENE) as PackedScene).instantiate()
		_svp.add_child(_hub)
		await _wait(6.0)
	_root_node = _hub


## Scena stanja: svaki put nova (hub se oslobodi — on bi inače radio uz nju).
func _use_scene(path: String) -> void:
	for n in [_hub, _scene]:
		if n != null and is_instance_valid(n):
			(n as Node).queue_free()
	_hub = null
	_scene = null
	await _frames(3)
	_scene = (load(path) as PackedScene).instantiate()
	_svp.add_child(_scene)
	_root_node = _scene


func _find_with_method(n: Node, method: String) -> Node:
	if n == null:
		return null
	if n.has_method(method):
		return n
	for c in n.get_children():
		var f := _find_with_method(c, method)
		if f != null:
			return f
	return null


func _modal_ctx(ctx: Dictionary, modal: Node) -> void:
	ctx.overlay = modal
	var panel: Control = (modal.get("panel") as Control) if modal != null else null
	ctx.cover = panel.get_global_rect() if panel != null else Rect2()


## Endless run bez sudara (prepreke prolaze kroz Pipa), da stanje traje koliko treba.
func _start_run() -> void:
	_gs.call("begin_endless_run")
	await _use_scene(RUN_SCENE)
	var player: Node = _scene.get("player")
	for conn in player.get_signal_connection_list("hit_obstacle"):
		player.disconnect("hit_obstacle", conn["callable"])
	await _wait(4.0)
	print("RUN|state %d|speed %.1f|world children %d" % [int(_scene.get("_state")), float(_scene.call("full_speed")),
		(_scene.get("world") as Node).get_child_count()])


## Ulaz u stanje; vrati {overlay: Control ili null, cover: Rect2 neprozirnog dijela}.
func _enter(s: String) -> Dictionary:
	var ctx := {"overlay": null, "cover": Rect2()}
	if not _is_scene_state(s):
		await _use_hub()
	if s.begins_with("shop_") and s != "shop_looks":
		_hub.call("go_to_page", MetaHubPages.SHOP, false)
		await _frames(10)
		var shop_p := _page(MetaHubPages.SHOP)
		shop_p.call("select_tab", s.substr(5), false)
		await _frames(10)
		_scroll_middle(shop_p.call("page_node", s.substr(5)) as ScrollContainer)
	match s:
		"arena":
			_hub.call("go_to_page", MetaHubPages.ARENA, false)
		"camp":
			_hub.call("go_to_page", MetaHubPages.CAMP, false)
			await _frames(10)
			_scroll_middle(_largest_scroll(_page(MetaHubPages.CAMP)))
		"journal":
			_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
			await _wait(1.5)
			_scroll_middle(_largest_scroll(_page(MetaHubPages.COLLECTION)))
		"shop_looks":
			_hub.call("go_to_page", MetaHubPages.SHOP, false)
			await _frames(10)
			var shop := _page(MetaHubPages.SHOP)
			shop.call("select_tab", "looks", false)
			await _frames(10)
			_scroll_middle(shop.call("page_node", "looks") as ScrollContainer)
		"home_idle":
			_hub.call("go_to_page", MetaHubPages.MAIN, false)
			await _frames(10)
			_stage().call("show_season", "country_bloom", false)
		"home_field":
			_hub.call("go_to_page", MetaHubPages.MAIN, false)
			await _frames(10)
			_stage().call("open_season_field", "country_bloom", false)
		"level_path":
			_hub.call("go_to_page", MetaHubPages.MAIN, false)
			await _frames(10)
			_stage().call("open_season_field", "country_bloom", false)
			await _frames(6)
			_stage().call("open_level_path", false)
		"wardrobe_over_field":
			_hub.call("go_to_page", MetaHubPages.MAIN, false)
			await _frames(10)
			_stage().call("open_season_field", "country_bloom", false)
			await _frames(6)
			var ws: Node = _page(MetaHubPages.MAIN).get("wardrobe_sheet")
			ws.call("open", "country_bloom", false)
			await _frames(6)
			var sheet := ws.call("sheet_node") as Control
			ctx.overlay = ws
			ctx.cover = sheet.get_global_rect() if sheet != null else Rect2()
		"settings_over_field":
			_hub.call("go_to_page", MetaHubPages.MAIN, false)
			await _frames(10)
			_stage().call("open_season_field", "country_bloom", false)
			await _frames(6)
			_snap_modes()
			_hub.call("_on_settings_pressed")
			await _wait(1.0)
			ctx.overlay = _hub.get("_settings")
			ctx.cover = Rect2(Vector2.ZERO, Vector2(_svp.size))
			_cover_check(s, ctx.overlay)
			await _pixel_check(s, ctx.overlay)
		"field_after_wardrobe":
			_hub.call("go_to_page", MetaHubPages.MAIN, false)
			await _frames(10)
			_stage().call("open_season_field", "country_bloom", false)
			await _frames(6)
			var ws2: Node = _page(MetaHubPages.MAIN).get("wardrobe_sheet")
			ws2.call("open", "country_bloom", false)
			await _wait(1.0)
			ws2.call("close", false)
		"settings_over_home":
			_hub.call("go_to_page", MetaHubPages.MAIN, false)
			await _frames(10)
			_stage().call("show_season", "country_bloom", false)
			await _frames(6)
			_snap_modes()
			_hub.call("_on_settings_pressed")
			await _wait(1.0)
			ctx.overlay = _hub.get("_settings")
			ctx.cover = Rect2(Vector2.ZERO, Vector2(_svp.size))
			_cover_check(s, ctx.overlay)
			await _pixel_check(s, ctx.overlay)
		"arena_gate":
			_hub.call("go_to_page", MetaHubPages.ARENA, false)
			await _frames(10)
			var arena := _find_with_method(_page(MetaHubPages.ARENA), "_show_arena_gate")
			arena.call("_show_arena_gate")
			await _wait(1.0)
			_modal_ctx(ctx, arena.get("need_more_overlay"))
		"journal_detail":
			_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
			await _wait(1.5)
			var jr := _find_with_method(_page(MetaHubPages.COLLECTION), "open_flower_detail")
			jr.call("open_flower_detail", "clover", false)
			await _wait(1.0)
			var det := jr.call("flower_detail") as Control
			ctx.overlay = det
			var sheet_d: Control = (det.call("sheet_node") as Control) if det != null else null
			ctx.cover = sheet_d.get_global_rect() if sheet_d != null else Rect2()
		"camp_sell":
			_hub.call("go_to_page", MetaHubPages.CAMP, false)
			await _frames(10)
			var camp := _find_with_method(_page(MetaHubPages.CAMP), "open_sell_all_confirm")
			camp.call("open_sell_all_confirm")
			await _wait(1.0)
			_modal_ctx(ctx, camp.call("sell_all_modal"))
		"level_path_top":
			_hub.call("go_to_page", MetaHubPages.MAIN, false)
			await _frames(10)
			_stage().call("open_season_field", "country_bloom", false)
			await _frames(6)
			_stage().call("open_level_path", false)
			await _wait(1.0)
			var lp_sc := _largest_scroll(_stage().get("level_path") as Node)
			if lp_sc != null:
				lp_sc.scroll_vertical = 0
		"run":
			await _start_run()
		"run_paused", "run_sound":
			await _start_run()
			_scene.call("_on_pause_pressed")
			await _wait(1.0)
			_modal_ctx(ctx, _scene.get("pause_overlay"))
			if s == "run_sound":
				_scene.call("open_sound_settings")
				await _wait(1.0)
				ctx.overlay = _scene.get("_sound_screen")
				ctx.cover = Rect2(Vector2.ZERO, Vector2(_svp.size))
				ctx.saved = _cover_list(s, ctx.overlay)
				await _pixel_check(s, ctx.overlay)
		"run_guide":
			await _start_run()
			var guide: Script = load(GUIDE_PATH)
			guide.set("force_enabled", 1)
			_scene.call("_guide_tip", "probe_run_tip", "Coins", "Grab coins to buy looks.", _scene.get("player"))
			await _wait(1.0)
			print("GUIDE|%s|running=%s|tree paused=%s" % [s, guide.call("is_running"), paused])
		"loot_fail", "loot_win":
			_gs.set("run_is_endless", false)
			_gs.call("finish_run", {"clover": 3, "daisy": 2}, 40, s == "loot_fail", 50.0, 0)
			await _use_scene(LOOT_SCENE)
			await _wait(3.0)
			if s == "loot_fail":
				print("LOOT|%s|shows_revive=%s" % [s, _scene.call("shows_revive")])
	await _frames(10)
	return ctx


func _leave(s: String, ctx: Dictionary) -> void:
	match s:
		"level_path":
			_stage().call("close_level_path", false)
			_stage().call("close_season_field", false)
		"home_field", "field_after_wardrobe":
			_stage().call("close_season_field", false)
		"wardrobe_over_field":
			(ctx.overlay as Node).call("close", false)
			await _frames(4)
			_stage().call("close_season_field", false)
		"settings_over_field":
			(ctx.overlay as Node).call("close")
			await _wait(0.8)
			_restore_check(s)
			_stage().call("close_season_field", false)
		"settings_over_home":
			(ctx.overlay as Node).call("close")
			await _wait(0.8)
			_restore_check(s)
		"camp", "journal":
			var sc := _largest_scroll(_page(MetaHubPages.CAMP if s == "camp" else MetaHubPages.COLLECTION))
			if sc != null:
				sc.scroll_vertical = 0
		"arena_gate", "camp_sell":
			(ctx.overlay as Node).call("close", false)
		"journal_detail":
			var jr := _find_with_method(_page(MetaHubPages.COLLECTION), "close_flower_detail")
			jr.call("close_flower_detail", false)
		"level_path_top":
			_stage().call("close_level_path", false)
			_stage().call("close_season_field", false)
		"run_sound":
			(ctx.overlay as Node).call("close")
			await _wait(0.8)
			var bad := PackedStringArray()
			for e in ctx.get("saved", []):
				if is_instance_valid(e[0]) and (e[0] as Node).process_mode != int(e[1]):
					bad.append(str(e[0].name))
			var po := _scene.get("pause_overlay") as Node
			print("RESTORE|%s|%s|run state %d|pause menu open %s" % [s, "ok" if bad.is_empty() else "MODE CHANGED " + ",".join(bad),
				int(_scene.get("_state")), po.call("is_open")])
		"run_guide":
			var guide: Script = load(GUIDE_PATH)
			if bool(guide.call("is_running")):
				(guide.get("active") as Node).call("skip")
			guide.set("force_enabled", -1)
			paused = false
	if _is_scene_state(s) and _scene != null and is_instance_valid(_scene):
		_scene.queue_free()
		_scene = null
		_root_node = null
	await _frames(10)


var _modes_before: Dictionary = {}


func _snap_modes() -> void:
	_modes_before.clear()
	for c in _hub.get_children():
		_modes_before[c.get_instance_id()] = c.process_mode


## Najveći apsolutni z vidljivog CanvasItema u podstablu (mora biti ispod Settingsa, z 200).
func _zmax(n: Node, base: int) -> int:
	var best := -100000
	var here := base
	if n is CanvasItem:
		var ci := n as CanvasItem
		if not ci.visible:
			return best
		here = base + ci.z_index if ci.z_as_relative else ci.z_index
		best = here
	if n is CanvasLayer:
		return best
	for c in n.get_children(true):
		best = maxi(best, _zmax(c, here))
	return best


func _cover_check(s: String, overlay: Node) -> void:
	if overlay == null or not overlay.has_method("covered_count"):
		print("COVER|%s|no covered_count (old settings_screen.gd)" % s)
		return
	var names := PackedStringArray()
	var zmax := -100000
	for c in _hub.get_children():
		if c == overlay:
			break
		if c is CanvasItem and c.process_mode == Node.PROCESS_MODE_DISABLED \
				and int(_modes_before.get(c.get_instance_id(), -1)) != Node.PROCESS_MODE_DISABLED:
			names.append(str(c.name))
			zmax = maxi(zmax, _zmax(c, 0))
	var others := PackedStringArray()
	for c in _hub.get_children():
		if c != overlay and not names.has(str(c.name)):
			others.append("%s(%s)" % [c.name, c.get_class()])
	print("COVER|%s|count %d|paused %s|zmax %d (settings z %d)|not paused %s" % [s, int(overlay.call("covered_count")),
		",".join(names), zmax, int((overlay as CanvasItem).z_index), ",".join(others)])


## Slika SubViewporta dok je Settings gore: pokriveno (hub stoji, ne crta se) ↔ otkriveno, isti frejm
## stanja — mora biti piksel po piksel isto (MM_SHOTS: putanja za PNG).
func _pixel_check(s: String, overlay: Node) -> void:
	if overlay == null or not overlay.has_method("covered_count") or int(overlay.call("covered_count")) == 0:
		return
	await RenderingServer.frame_post_draw
	var a := _svp.get_texture().get_image()
	overlay.call("_cover_below", false)
	await process_frame
	await RenderingServer.frame_post_draw
	var b := _svp.get_texture().get_image()
	overlay.call("_cover_below", true)
	await process_frame
	await RenderingServer.frame_post_draw
	var c := _svp.get_texture().get_image()
	var dmax := 0.0
	var ndiff := 0
	for y in range(0, a.get_height(), 2):
		for x in range(0, a.get_width(), 2):
			var d := maxf(maxf(absf(a.get_pixel(x, y).r - b.get_pixel(x, y).r), absf(a.get_pixel(x, y).g - b.get_pixel(x, y).g)),
				absf(a.get_pixel(x, y).b - b.get_pixel(x, y).b))
			d = maxf(d, absf(c.get_pixel(x, y).r - b.get_pixel(x, y).r))
			if d > 0.0:
				ndiff += 1
			dmax = maxf(dmax, d)
	var shots := OS.get_environment("MM_SHOTS")
	if not shots.is_empty():
		DirAccess.make_dir_recursive_absolute(shots)
		a.save_png(shots.path_join("%s_covered.png" % s))
		b.save_png(shots.path_join("%s_uncovered.png" % s))
	print("PIXEL|%s|covered vs uncovered vs covered: max %d/255, %d px differ (every 2nd px)" % [s, roundi(dmax * 255.0), ndiff])


## Šta Settings drži pokriveno (SettingsScreen._below) — za stanja van huba (run).
func _cover_list(s: String, overlay: Node) -> Array:
	var below: Array = overlay.get("_below") if overlay != null and "_below" in overlay else []
	var names := PackedStringArray()
	var saved: Array = []
	for e in below:
		if is_instance_valid(e[0]):
			names.append(str(_root_node.get_path_to(e[0])))
			saved.append([e[0], e[1]])
	print("COVER|%s|count %d|paused %s" % [s, below.size(), ",".join(names)])
	return saved


func _restore_check(s: String) -> void:
	var bad := PackedStringArray()
	for c in _hub.get_children():
		var id := c.get_instance_id()
		if _modes_before.has(id) and int(_modes_before[id]) != c.process_mode:
			bad.append(str(c.name))
	print("RESTORE|%s|%s" % [s, "ok" if bad.is_empty() else "MODE CHANGED " + ",".join(bad)])


func _ci_of(n: Node) -> CanvasItem:
	var p: Node = n
	while p != null and not (p is CanvasItem):
		p = p.get_parent()
	return p as CanvasItem


func _rect_of(ci: CanvasItem) -> Rect2:
	var p: Node = ci
	while p != null:
		if p is Control:
			return (p as Control).get_global_rect()
		p = p.get_parent()
	if ci is Node2D:
		var xf := (ci as Node2D).get_global_transform_with_canvas()
		if ci.has_method("get_rect"):
			return xf * (ci.call("get_rect") as Rect2)
		return Rect2(xf.origin - Vector2(2, 2), Vector2(4, 4))
	return Rect2()


func _reason(n: Node, ctx: Dictionary) -> String:
	var ci := _ci_of(n)
	if ci == null:
		return ""
	if not ci.is_visible_in_tree():
		return "hidden"
	var overlay: Node = ctx.overlay
	var cover: Rect2 = ctx.cover
	var r := _rect_of(ci)
	if overlay != null and n != overlay and not overlay.is_ancestor_of(n) and cover.has_area() \
			and r.has_area() and cover.encloses(r):
		return "covered"
	if not r.has_area():
		return ""
	if not r.intersects(Rect2(Vector2.ZERO, Vector2(_svp.size))):
		return "offscreen"
	var p := ci.get_parent()
	while p != null:
		if p is Control and (p as Control).clip_contents and (p as Control).is_visible_in_tree():
			if not r.intersects((p as Control).get_global_rect()):
				return "clipped"
		p = p.get_parent()
	return ""


func _all(n: Node, out: Array[Node]) -> void:
	out.append(n)
	for c in n.get_children(true):
		_all(c, out)


func _flags(n: Node) -> PackedStringArray:
	var f := PackedStringArray()
	if not n.can_process():
		return f
	if n.is_processing():
		f.append("proc")
	if n.is_physics_processing():
		f.append("phys")
	if n is AnimationPlayer and (n as AnimationPlayer).is_playing():
		f.append("anim:" + str((n as AnimationPlayer).current_animation))
	if n is AnimatedSprite2D and (n as AnimatedSprite2D).is_playing():
		f.append("sprite")
	if (n is GPUParticles2D and (n as GPUParticles2D).emitting) or (n is CPUParticles2D and (n as CPUParticles2D).emitting):
		f.append("particles")
	if n is Timer and not (n as Timer).is_stopped():
		f.append("timer")
	var d := int(_draws.get(n.get_instance_id(), 0))
	if d > 0:
		f.append("draws=%d" % d)
	return f


func _script_name(n: Node) -> String:
	var sc: Script = n.get_script()
	if sc != null:
		return sc.resource_path.get_file()
	return n.get_class()


func _running_tweens() -> int:
	var k := 0
	for t in get_processed_tweens():
		if t.is_valid() and t.is_running():
			k += 1
	return k


func _count_draws(frames: int) -> void:
	_draws.clear()
	var nodes: Array[Node] = []
	_all(_root_node, nodes)
	var conns: Array = []
	for n in nodes:
		if n is CanvasItem:
			var id := n.get_instance_id()
			var cb := func() -> void: _draws[id] = int(_draws.get(id, 0)) + 1
			(n as CanvasItem).draw.connect(cb)
			conns.append([n, cb])
	await _frames(frames)
	for c in conns:
		if not is_instance_valid(c[0]):
			continue
		var ci := c[0] as CanvasItem
		if ci.draw.is_connected(c[1]):
			ci.draw.disconnect(c[1])


## Čvorovi koji rade a ne vide se: najviši u svakoj grani (podstablo ispod njega se ne ponavlja).
func _hidden_active(ctx: Dictionary) -> Array:
	var nodes: Array[Node] = []
	_all(_root_node, nodes)
	var res: Array = []
	for n in nodes:
		var f := _flags(n)
		if f.is_empty():
			continue
		var why := _reason(n, ctx)
		if why.is_empty():
			continue
		var overlay: Node = ctx.overlay
		if overlay != null and n.is_ancestor_of(overlay):
			continue
		res.append({"node": n, "why": why, "flags": f})
	return res


## Tweenovi koji stvarno napreduju (vrijeme raste), od njih beskonačne petlje; ukupno prije / poslije
## ~1 s (rast = curenje, npr. tween napravljen svaki frejm).
func _tween_stats(frames: int) -> Dictionary:
	var before := {}
	for t in get_processed_tweens():
		if t.is_valid():
			before[t] = t.get_total_elapsed_time()
	var total0 := before.size()
	await _frames(frames)
	var adv := 0
	var inf := 0
	for t in before.keys():
		var tw := t as Tween
		if tw != null and tw.is_valid() and tw.get_total_elapsed_time() > float(before[t]) + 0.0001:
			adv += 1
			if tw.get_loops_left() < 0:
				inf += 1
	return {"total0": total0, "total1": get_processed_tweens().size(), "adv": adv, "inf": inf}


## Za pripisivanje samo beskonačne petlje: kratki tweenovi koji usput završe bi davali lažne padove.
func _adv_tweens(frames: int) -> int:
	var st: Dictionary = await _tween_stats(frames)
	return int(st.inf)


## Kome pripadaju tweenovi koji napreduju: gasi podstablo (process_mode DISABLED pauzira tweenove
## vezane za čvor) i silazi tamo gdje broj padne. Ostatak = tweenovi SceneTree-a (nevezani).
func _tween_attr(s: String, n: Node, base: int, depth: int, ctx: Dictionary) -> void:
	if depth > 14:
		return
	for c in n.get_children(true):
		if c.process_mode == Node.PROCESS_MODE_DISABLED or not c.can_process():
			continue
		var old := c.process_mode
		c.process_mode = Node.PROCESS_MODE_DISABLED
		await _frames(2)
		var now := await _adv_tweens(6)
		c.process_mode = old
		await _frames(2)
		var drop := base - now
		if drop <= 0:
			continue
		var kids := 0
		for k in c.get_children(true):
			kids += 1
		if kids == 0 or depth == 14:
			print("TW|%s|%s|%s|tweens=%d|why=%s" % [s, str(_root_node.get_path_to(c)), _script_name(c), drop, _reason(c, ctx)])
			continue
		var leaf_mark := "TWN|%s|%s|%s|tweens=%d|why=%s" % [s, str(_root_node.get_path_to(c)), _script_name(c), drop, _reason(c, ctx)]
		print(leaf_mark)
		await _tween_attr(s, c, base, depth + 1, ctx)


func _report(s: String, ctx: Dictionary) -> void:
	var tws: Dictionary = await _tween_stats(10)
	print("TWS|%s|processed %d→%d|advancing=%d|infinite=%d" % [s, int(tws.total0), int(tws.total1), int(tws.adv), int(tws.inf)])
	if OS.get_environment("MM_TWEEN_ATTR") == "1" and int(tws.inf) > 0:
		await _tween_attr(s, _root_node, int(tws.inf), 0, ctx)
	await _count_draws(60)
	var hid := _hidden_active(ctx)
	var vis_active := 0
	var nodes: Array[Node] = []
	_all(_root_node, nodes)
	for n in nodes:
		if not _flags(n).is_empty() and _reason(n, ctx).is_empty():
			vis_active += 1
	var by_script := {}
	for h in hid:
		var n: Node = h.node
		var key := "%s|%s" % [h.why, _script_name(n)]
		by_script[key] = int(by_script.get(key, 0)) + 1
		print("HID|%s|%s|%s|%s|%s" % [s, h.why, str(_root_node.get_path_to(n)), _script_name(n), ",".join(h.flags)])
	var keys := by_script.keys()
	keys.sort()
	var parts := PackedStringArray()
	for k in keys:
		parts.append("%s×%d" % [k, int(by_script[k])])
	print("SUM|%s|hidden_active=%d|visible_active=%d|tweens=%d|%s" % [s, hid.size(), vis_active, _running_tweens(), "; ".join(parts)])


func _block_avg(frames: int) -> Array:
	var main_sum := 0.0
	var gpu_sum := 0.0
	var rid := _svp.get_viewport_rid()
	for _i in frames:
		await process_frame
		main_sum += _main_last
		gpu_sum += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	return [main_sum / frames, gpu_sum / frames]


func _median(a: Array) -> float:
	var b := a.duplicate()
	b.sort()
	return float(b[b.size() / 2]) if not b.is_empty() else 0.0


func _main_only(s: String) -> void:
	var mains: Array = []
	var gpus: Array = []
	for _b in _pairs:
		var a: Array = await _block_avg(_block)
		mains.append(a[0])
		gpus.append(a[1])
	var txt := PackedStringArray()
	for m in mains:
		txt.append("%.3f" % float(m))
	print("MAIN|%s|main %.3f|gpu %.3f|blocks %s" % [s, _median(mains), _median(gpus), ", ".join(txt)])


## Trošak: isti čvorovi ugašeni (process_mode DISABLED; covered i hidden još i visible=false).
## MM_ONLY=a|b|c: grupe jedna za drugom u istom procesu.
func _measure(s: String, ctx: Dictionary) -> void:
	var groups := OS.get_environment("MM_ONLY").split("|")
	for g in groups:
		await _measure_group(s, ctx, g)


func _measure_group(s: String, ctx: Dictionary, only: String) -> void:
	var hid := _hidden_active(ctx)
	if hid.is_empty():
		print("COST|%s|nothing hidden is active" % s)
		return
	var on_main: Array = []
	var off_main: Array = []
	var on_gpu: Array = []
	var off_gpu: Array = []
	var saved: Array = []
	var hide_covered := OS.get_environment("MM_COVER_HIDE") != "0"
	for h in hid:
		if not is_instance_valid(h.node):
			continue
		var n: Node = h.node
		if not only.is_empty() and not _script_name(n).contains(only):
			continue
		saved.append([n, n.process_mode, (n as CanvasItem).visible if n is CanvasItem else true, str(h.why)])
	if saved.is_empty():
		print("COST|%s|no node matches MM_ONLY=%s" % [s, only])
		return
	for _p in _pairs:
		var a: Array = await _block_avg(_block)
		on_main.append(a[0])
		on_gpu.append(a[1])
		for e in saved:
			if not is_instance_valid(e[0]):
				continue
			var n: Node = e[0]
			n.process_mode = Node.PROCESS_MODE_DISABLED
			if hide_covered and e[3] == "covered" and n is CanvasItem:
				(n as CanvasItem).visible = false
		await _frames(5)
		var b: Array = await _block_avg(_block)
		off_main.append(b[0])
		off_gpu.append(b[1])
		for e in saved:
			if not is_instance_valid(e[0]):
				continue
			var n: Node = e[0]
			n.process_mode = e[1]
			if n is CanvasItem:
				(n as CanvasItem).visible = e[2]
		await _frames(5)
	print("COST|%s|only=%s|nodes=%d|main on %.3f off %.3f delta %.3f ms|gpu on %.3f off %.3f delta %.3f ms" % [
		s, only, saved.size(), _median(on_main), _median(off_main), _median(on_main) - _median(off_main),
		_median(on_gpu), _median(off_gpu), _median(on_gpu) - _median(off_gpu)])

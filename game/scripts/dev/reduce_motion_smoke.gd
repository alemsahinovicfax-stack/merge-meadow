extends SceneTree

## FIX-TEL-6b (2026-12-08): s uključenim Reduce motion se u MIROVANJU ništa ne pomjera.
## Ekrani: Home (izbor sezone), polje sezone, Level Path, Camp Seeds, Camp Flowers, Arena (sjemenke
## na polju, niko ne dira), Journal, Shop. Na svakom se 90 frejmova prati svaki CanvasItem: promjena
## position / rotation / scale između frejmova = animacija (fade nije pokret). Dozvoljeno je samo ono iz
## ALLOW (igra ili stvarni napredak, ne ukras). Plus: popup s Reduce motion nikad nema scale ≠ 1,
## let nagrade puta pravi najviše jedan cvijet i jedan coin, UiMotion pravila.
## MM_REPORT=1 samo ispiše nalaze (bez pada) — za audit.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const FRAMES := 90
## Dio putanje čvora (NodePath) koji smije da se mijenja i s Reduce motion.
const ALLOW: Array[String] = [
	"Muncher", "Pest", "Nibbs",  # Muncher je dio igre (kreće se po polju)
	"ActiveIndicator",            # podloga aktivnog taba prati pager
]

var _backup := ""
var _failed := false
var _report := false
var _gs: Node
var _settings_backup := ""
const SETTINGS_CFG := "user://settings.cfg"


## load(): skripta zavisi od autoloada, pa je -s skripta ne smije vezati pri parsiranju.
func _us() -> GDScript:
	return load("res://scripts/visual/ui_settings.gd") as GDScript


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	if _report:
		print("  FOUND: ", msg)
		return
	_failed = true
	push_error("reduce_motion_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _snap(root_node: Node, out: Dictionary) -> void:
	if root_node is CanvasItem and (root_node as CanvasItem).is_visible_in_tree():
		var ci := root_node as CanvasItem
		var v: Array
		if ci is Control:
			var c := ci as Control
			# Samo pokret (položaj, rotacija, skala). Fade (modulate) je ono što Reduce motion i treba
			# da koristi umjesto pokreta — poruka koja se polako ugasi nije pokret.
			v = [c.position.round(), snappedf(c.rotation, 0.001), c.scale.snapped(Vector2(0.001, 0.001))]
		elif ci is Node2D:
			var n := ci as Node2D
			v = [n.position.round(), snappedf(n.rotation, 0.001), n.scale.snapped(Vector2(0.001, 0.001))]
		else:
			v = []
		out[root_node.get_instance_id()] = v
	for ch in root_node.get_children():
		_snap(ch, out)


func _allowed(path: String) -> bool:
	for a in ALLOW:
		if a in path:
			return true
	return false


## Koliko se čvorova pomjera (za kontrolu bez Reduce motiona).
func _count_moving(scope: Node, frames: int) -> int:
	var prev := {}
	_snap(scope, prev)
	var moved := {}
	for _i in frames:
		await process_frame
		var cur := {}
		_snap(scope, cur)
		for id in cur:
			if prev.has(id) and prev[id] != cur[id]:
				moved[id] = true
		prev = cur
	return moved.size()


func _watch(label: String, scope: Node) -> void:
	await _wait(1.2)
	var prev := {}
	_snap(scope, prev)
	var moved := {}
	for _i in FRAMES:
		await process_frame
		var cur := {}
		_snap(scope, cur)
		for id in cur:
			if prev.has(id) and prev[id] != cur[id]:
				moved[id] = int(moved.get(id, 0)) + 1
		prev = cur
	var bad: Array[String] = []
	for id in moved:
		var obj := instance_from_id(id)
		if obj == null or not (obj is Node):
			continue
		var path := str((obj as Node).get_path())
		if _allowed(path) or int(moved[id]) < 3:
			continue
		bad.append("%s (%d frames)" % [path.replace("/root/MetaHub/RootVBox/SwipePager/", ""), int(moved[id])])
	if not bad.is_empty():
		bad.sort()
		_fail("%s: %d node(s) keep moving with Reduce motion on: %s" % [label, bad.size(), ", ".join(bad.slice(0, 8))])
	else:
		print("  %s: still" % label)


func _run() -> void:
	_report = OS.get_environment("MM_REPORT") == "1"
	_gs = get_root().get_node("GameState")
	# Reduce motion kao kod igrača: upisan u settings.cfg (Settings ga pri gradnji ponovo primijeni).
	if FileAccess.file_exists(SETTINGS_CFG):
		_settings_backup = FileAccess.get_file_as_string(SETTINGS_CFG)
	var sv: Dictionary = _us().load_settings()
	sv["reduce_motion"] = true
	_us().save_settings(sv)
	await process_frame
	# --- pravila ---
	_gs.set("reduce_motion", false)
	if UiMotion.on() or UiMotion.dur(0.3) != 0.3 or UiMotion.peak(1.12) != 1.12 or UiMotion.count(5) != 5:
		_fail("UiMotion must not change anything with Reduce motion off")
	_gs.set("reduce_motion", true)
	if not UiMotion.on() or UiMotion.peak(1.12) != 1.0 or UiMotion.from_scale(0.6) != 1.0 \
			or UiMotion.shake(10.0) != 0.0 or UiMotion.fx() or UiMotion.idle_loops() or UiMotion.count(5) != 1 \
			or UiMotion.dur(0.3) >= 0.3 or UiMotion.trans(Tween.TRANS_BACK) == Tween.TRANS_BACK:
		_fail("UiMotion rules wrong with Reduce motion on")

	# --- ekrani ---
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("wallet_coins", 900)
	_gs.set("last_daily_chest_day", "")
	_gs.set("seed_bag", {"clover": 40, "daisy": 30, "buttercup": 30, "tulip": 12})
	var stash: Dictionary = _gs.get("garden_crystal_stash")
	stash["pumpkin"] = 3
	stash["tulip"] = 2
	var d: LevelPathDomain = _gs.get("level_path_domain")
	d.reset()
	d.set_level("country_bloom", 7)
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	# Stanje, ne vrijeme (#115): stranice huba se učitavaju u pozadini (pod punim CPU-om i 20+ s).
	if await SmokeWait.hub_page(MetaHubPages.MAIN) == null:
		_failed = true
		push_error("reduce_motion_smoke: hub never loaded")
		_restore_all()
		print("reduce_motion_smoke FAILED")
		quit(1)
		return
	await _frames(2)
	var hub: Node = current_scene
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	var home: Node = host.get_node("Page_%d" % MetaHubPages.MAIN)
	var stage: Node = home.get_node("%SeasonStage")
	stage.call("show_season", "country_bloom", false)
	await _watch("Home seasons", hub)
	stage.call("open_season_field", "country_bloom", false)
	await _wait(0.8)
	# Kontrola: bez Reduce motiona isti posmatrač mora vidjeti pokret (Pip šeta) — inače test ništa ne mjeri.
	var off: Dictionary = _us().load_settings()
	off["reduce_motion"] = false
	_us().apply(off)
	stage.get_node("%SeasonField").call("_restart_wander")
	await _wait(0.6)
	var control := await _count_moving(hub, 60)
	if control < 3:
		_fail("control: with Reduce motion OFF the field should move (got %d moving nodes)" % control)
	off["reduce_motion"] = true
	_us().apply(off)
	stage.get_node("%SeasonField").call("_restart_wander")
	await _watch("Home field", hub)
	stage.call("open_level_path", false)
	await _wait(0.8)
	await _watch("Level Path", hub)
	stage.call("close_level_path", false)
	stage.call("close_season_field", false)
	hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _watch("Camp Seeds", hub)
	var camp: Node = host.get_node("Page_%d" % MetaHubPages.CAMP)
	camp.call("_on_tab_pressed", "flowers")
	await _watch("Camp Flowers", hub)
	hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	await _wait(1.5)
	await _watch("Journal", hub)
	hub.call("go_to_page", MetaHubPages.SHOP, false)
	await _watch("Shop", hub)
	hub.call("go_to_page", MetaHubPages.ARENA, false)
	await _wait(0.8)
	var arena: Node = host.get_node("Page_%d" % MetaHubPages.ARENA)
	arena.set("_pest", null)
	arena.call("_on_bag_clicked")
	await _wait(2.5)
	if (arena.get("_chips") as Array).size() < 10:
		_fail("arena should have poured seeds for the still check")
	await _watch("Arena (seeds on field)", hub)

	# --- prekidač u Settings djeluje odmah na Pipa koji već diše ---
	var sv2: Dictionary = _us().load_settings()
	sv2["reduce_motion"] = false
	_us().apply(sv2)
	await _wait(0.4)
	var ap_actor = (arena.get("arena_pip") as Node).get("actor")
	if ap_actor != null and not ap_actor.body.is_playing():
		_fail("turning Reduce motion off should resume Pip's idle loop")
	sv2["reduce_motion"] = true
	_us().apply(sv2)
	await _frames(3)
	if ap_actor != null and ap_actor.body.is_playing():
		_fail("turning Reduce motion on should stop Pip's idle loop at once")

	# --- popup bez skale ---
	var modal: Control = (load("res://scripts/ui/popup/popup_modal.gd") as GDScript).new()
	hub.add_child(modal)
	modal.call("setup", "Test", "decision", true)
	modal.size = Vector2(1080, 1920)
	modal.call("open", true)
	var box: Control = modal.get("box")
	var max_dev := 0.0
	for _i in 12:
		await process_frame
		if box != null:
			max_dev = maxf(max_dev, absf(box.scale.x - 1.0))
	if max_dev > 0.001:
		_fail("popup box scales (%.3f off 1) with Reduce motion on" % max_dev)
	modal.queue_free()

	_restore_all()
	if _failed:
		print("reduce_motion_smoke FAILED")
		quit(1)
		return
	print("reduce_motion_smoke OK")
	quit(0)


## Vrati Reduce motion, settings.cfg i save (i kad test stane ranije).
func _restore_all() -> void:
	_gs.set("reduce_motion", false)
	if _settings_backup.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_CFG))
	else:
		var f := FileAccess.open(SETTINGS_CFG, FileAccess.WRITE)
		f.store_string(_settings_backup)
		f.close()
	CampSmokeUtil.restore_save(self, _backup)

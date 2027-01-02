extends SceneTree

## Build 24 #14 / #17 / #18 (docs/06-production/build-24/run.md) — slike za vlasnika, van ekrana
## (SubViewport). MM_OUT = folder, MM_VP = 1080x1920 (default) / 1080x2400 / 1440x1920,
## MM_TAG = prefiks imena, MM_PART = basket / upgrade / brisk (prazno = sve).
##   b14_classic / b14_blossom / b14_sky / b14_knight — Pip u runu i mali Pip na traci s korpom (tulip)
##   b14_none — isti run bez korpe; b14_rm — Reduce motion
##   b17_before / _spread / _fly / _pop / _after / _rm — kupovina Loot Lv3 u sheetu (+ *_card 2×).
##   b17 hvata prozor (Home je prava scena): za oštru sliku --resolution 540x960.
##   b18_choice_calm / _brisk / _rm — izbor Calm · Brisk (+ *_card panel 2×); b18_run_calm / _brisk — HUD 0:03 / 2:03.
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana, bez zvuka:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 360x640 -s res://scripts/dev/b24_items_capture.gd

const SID := "country_bloom"
const SKINS := ["classic", "blossom", "sky", "knight"]

var _out := ""
var _tag := ""
var _svp: SubViewport
var _frame := Vector2i.ZERO
var _gs: Node
var _backup := ""


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := _svp.get_texture().get_image()
	if _frame != Vector2i.ZERO and _frame != img.get_size():
		var framed := Image.create(_frame.x, _frame.y, false, img.get_format())
		framed.fill(Color.BLACK)
		framed.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), (_frame - img.get_size()) / 2)
		img = framed
	img.save_png(_out.path_join("%s_%s.png" % [_tag, name]))
	print("captured %s_%s.png" % [_tag, name])


func _clear() -> void:
	for c in _svp.get_children():
		c.queue_free()
	await _frames(3)


func _base_state() -> void:
	_gs.set("save_async_enabled", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.call("set_active_season", SID)
	_gs.set("seed_unlock_index", 4)
	_gs.set("loadout_type_id", "tulip")
	var d: LevelPathDomain = _gs.get("level_path_domain")
	d.reset()
	d.set_level(SID, 9)


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_temp_dir().path_join("mm_design").path_join("b24_items")
	DirAccess.make_dir_recursive_absolute(_out)
	var vp := OS.get_environment("MM_VP")
	var size := Vector2i(1080, 1920)
	if not vp.is_empty():
		size = Vector2i(int(vp.split("x")[0]), int(vp.split("x")[1]))
	_tag = OS.get_environment("MM_TAG")
	if _tag.is_empty():
		_tag = "%dx%d" % [size.x, size.y]
	_gs = root.get_node("GameState")
	await _frames(2)
	_base_state()
	_svp = SubViewport.new()
	if float(size.x) / float(size.y) > 1080.0 / 1920.0 + 0.01:
		_frame = size
		size = Vector2i(1080, 1920)
	_svp.size = size
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_svp)
	var part := OS.get_environment("MM_PART")
	if part.is_empty() or part == "basket":
		await _basket_shots()
	if part.is_empty() or part == "upgrade":
		if has_method("_upgrade_shots"):
			await call("_upgrade_shots")
	if part.is_empty() or part == "brisk":
		if has_method("_brisk_shots"):
			await call("_brisk_shots")
	await _clear()
	CampSmokeUtil.restore_save(self, _backup)
	print("b24_items_capture done")
	quit(0)


# --- #14 korpa na leđima -------------------------------------------------------------------

func _start_run(basket: String) -> Node:
	await _clear()
	_gs.set("loadout_type_id", basket)
	_gs.set("run_level", 9)
	_gs.call("begin_campaign_run")
	var run := (load("res://scenes/run/run_scene.tscn") as PackedScene).instantiate()
	_svp.add_child(run)
	await _frames(30)
	var player := run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	run.set_process(false)
	for c in run.get_node("World").get_children():
		c.free()
	run.set("_bush", null)
	run.set("elapsed", 24.0)
	run.set("coin_count", 37)
	run.set("seeds_by_type", {"tulip": 3, "clover": 5})
	run.call("_update_hud")
	# Rig na stazi i na traci se pravi asinhrono (atlas skina).
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 8000:
		var a: Variant = run.get_node("Player/PipVisual").get("actor")
		var m: Variant = (run.get("progress_rail") as Node).call("pip_actor")
		if a != null and m != null:
			break
		await process_frame
	(run.get("progress_rail") as Node).call("set_progress", 0.35)
	await _frames(20)
	return run


func _set_skin(run: Node, key: String) -> void:
	var t0 := Time.get_ticks_msec()
	while not UiPip.atlas_ready(key) and Time.get_ticks_msec() - t0 < 15000:
		UiPip.request_atlas(key)
		await process_frame
	for a: Variant in [run.get_node("Player/PipVisual").get("actor"), (run.get("progress_rail") as Node).call("pip_actor")]:
		if a != null:
			(a as UiPip).set_skin(key)
	await _frames(12)


func _basket_shots() -> void:
	var run := await _start_run("tulip")
	for key in SKINS:
		await _set_skin(run, key)
		await _shot("b14_" + key)
	await _set_skin(run, "classic")
	_gs.set("reduce_motion", true)
	for a: Variant in [run.get_node("Player/PipVisual").get("actor"), (run.get("progress_rail") as Node).call("pip_actor")]:
		if a != null:
			(a as UiPip).on_reduce_motion_changed()
	await _frames(10)
	await _shot("b14_rm")
	_gs.set("reduce_motion", false)
	await _start_run("")
	await _shot("b14_none")


# --- #17 let cvijeta pri nadogradnji -----------------------------------------------------------

## Slika prozora (Home je prava scena, ne SubViewport) + isječak kartice uvećan 2×.
func _root_shot(name: String, card: Control) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(_out.path_join("%s_%s.png" % [_tag, name]))
	var k := float(img.get_width()) / float(card.get_viewport_rect().size.x)
	var rr := card.get_global_rect().grow(16.0)
	var r := Rect2i(Vector2i(rr.position * k), Vector2i(rr.size * k)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if r.size.x > 0 and r.size.y > 0:
		var crop := img.get_region(r)
		crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_LANCZOS)
		crop.save_png(_out.path_join("%s_%s_card.png" % [_tag, name]))
	print("captured %s_%s.png" % [_tag, name])


func _set_loot_level(level: int) -> void:
	_gs.set("multiplier_level", level)
	var row: Dictionary = _gs.call("_upgrade_row", SID)
	row["loot"] = level


## b17_before (Loot Lv2, može Lv3) · b17_spread (0,1 s: cvjetići i coin se rasipaju s cijene)
## · b17_fly (0,3 s: u letu, tačka Lv3 još prazna) · b17_pop (stigli, tačka „pop") · b17_after
## · b17_rm (Reduce motion: bez leta, tačka odmah upaljena). Uz svaku i *_card (kartica 2×).
func _upgrade_shots() -> void:
	await _clear()
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", SID)
	_gs.set("reduce_motion", false)
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _wait(1.0)
	var home := current_scene
	var stage: Node = home.get_node("%SeasonStage")
	stage.call("open_season_field")
	await _wait(2.0)
	var f1 := str(_gs.call("season_flower_by_slot", SID, 1))
	var f3 := str(_gs.call("season_flower_by_slot", SID, 2))
	_gs.set("garden_crystal_stash", {f1: 20, f3: 6})
	_gs.set("wallet_coins", 2000)
	_set_loot_level(2)
	home.call("_open_upgrades_sheet")
	await _wait(0.9)
	var card: Control = home.call("get_upgrade_card", "loot")
	await _root_shot("b17_before", card)
	home.call("_on_field_loot_boost_pressed")
	await _wait(0.08)
	await _root_shot("b17_spread", card)
	await _wait(0.18)
	await _root_shot("b17_fly", card)
	while bool(card.call("is_flying")):
		await process_frame
	await _wait(0.06)
	await _root_shot("b17_pop", card)
	await _wait(0.8)
	await _root_shot("b17_after", card)
	_gs.set("reduce_motion", true)
	_set_loot_level(2)
	_gs.set("garden_crystal_stash", {f1: 20, f3: 6})
	_gs.set("wallet_coins", 2000)
	home.call("_refresh_field_upgrades")
	await _wait(0.5)
	home.call("_on_field_loot_boost_pressed")
	await _wait(0.1)
	await _root_shot("b17_rm", card)
	_gs.set("reduce_motion", false)


# --- #18 Endless Calm / Brisk --------------------------------------------------------------

func _start_endless_run(brisk: bool) -> Node:
	await _clear()
	_gs.call("set_active_season", SID)
	_gs.set("loadout_type_id", "")
	_gs.call("begin_endless_run", brisk)
	var run := (load("res://scenes/run/run_scene.tscn") as PackedScene).instantiate()
	_svp.add_child(run)
	var player := run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	# Staza se popuni (prepreke i plijen za taj sat), pa slika.
	await _wait(3.0)
	return run


## b18_choice_calm (rekord 4:12, Calm default) · b18_choice_brisk (zapamćen Brisk) ·
## b18_choice_rm (Reduce motion) · b18_run_calm (0:03) · b18_run_brisk (2:03, Pace 12).
func _brisk_shots() -> void:
	await _clear()
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", SID)
	_gs.set("reduce_motion", false)
	var d: LevelPathDomain = _gs.get("level_path_domain")
	d.reset()
	d.set_level(SID, 16)
	d.record_endless(SID, 252.0)
	_gs.set("endless_brisk_seasons", {})
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _wait(1.0)
	var home := current_scene
	home.get_node("%SeasonStage").call("open_season_field")
	await _wait(2.0)
	home.call("_refresh_endless_button")
	for pair in [["b18_choice_calm", false, false], ["b18_choice_brisk", true, false], ["b18_choice_rm", false, true]]:
		_gs.call("set_endless_brisk_choice", SID, pair[1])
		_gs.set("reduce_motion", pair[2])
		home.call("open_endless_start_choice")
		await _wait(0.5)
		var modal := home.call("get_endless_start_choice") as Control
		await _root_shot(str(pair[0]), modal.get("panel") as Control)
		modal.call("close", false)
		await _wait(0.2)
	_gs.set("reduce_motion", false)
	_gs.call("set_endless_brisk_choice", SID, false)
	await _start_endless_run(false)
	await _shot("b18_run_calm")
	await _start_endless_run(true)
	await _shot("b18_run_brisk")
	await _clear()
	_gs.set("run_is_endless", false)
	_gs.set("endless_start_sec", 0.0)

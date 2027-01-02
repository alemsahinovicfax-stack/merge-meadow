extends SceneTree

## Dev (integracija build 24): Pip na Home polju drži dnevni poklon (G4) dok život na polju (§ 8.5)
## radi. Provjera + slike:
##   1. Pip drži poklon → sezonska interakcija nije na redu ni kad je vrijeme (nema rekvizita iznad
##      glave preko oblačića); svaka idle varijanta: koji rekviziti / fx se vide uz oblačić.
##   2. Pravi dodir (InputEventScreenTouch) na kutiju → poklon predat, kutija nestane.
##   3. Bez poklona sezonska interakcija opet krene, s rekvizitom.
## Ispis „FAIL …" i izlaz 1 kad nešto ne štima. Treba pravo crtanje (ne headless): prozor van
## ekrana, --audio-driver Dummy, APPDATA = kopija. PNG u $MM_OUT/<MM_TAG>_<slika>.png.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const PipFieldLife := preload("res://scripts/ui/pip_field_life.gd")
const SID := "country_bloom"
## SeasonField._PipState.WALK (enum je privatan): kraj hoda = tačka odluke života.
const STATE_WALK := 1

var _out := ""
var _tag := "shot"
var _gs: Node
var _stage: Node
var _field: Control
var _pip: Control
var _fails := 0


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _fail(msg: String) -> void:
	_fails += 1
	print("FAIL build24_pip_gift_capture: ", msg)


func _shot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	var path := _out.path_join("%s_%s.png" % [_tag, shot])
	root.get_texture().get_image().save_png(path)
	print("captured %s" % path)


func _touch(pos: Vector2) -> void:
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.pressed = true
	down.position = pos
	root.push_input(down, true)
	await _frames(2)
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = pos
	root.push_input(up, true)
	await _frames(2)


## Klip do trenutka t malim koracima (kao u igri), pa stani — isto kao pip_field_life_capture.
func _freeze(anim: String, t: float) -> PackedStringArray:
	_field.call("_stop_wander")
	_pip.call("play_life", anim, -80.0)
	var actor: UiPip = _pip.get("actor")
	var done := 0.0
	while done < t:
		var dt := minf(1.0 / 60.0, t - done)
		actor.body.advance(dt)
		done += dt
	actor.body.pause()
	await _frames(3)
	return _pip.call("visible_props")


## Život na polju: sezonska je odmah na redu (sat daleko iza razmaka), bez divljenja.
func _season_due_now() -> void:
	var life: Object = _field.get("_life")
	life.set("clock", 10000.0)
	life.set("season_due", 0.0)
	life.set("ready_at", {})
	_field.set("_admire_spot", -1)


func _season_anims() -> PackedStringArray:
	var out := PackedStringArray()
	for e in PipFieldLife.season_options(SID):
		if e is Dictionary:
			out.append(str(e.get("anim", "")))
	return out


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_environment("TEMP").path_join("mm_build24_pip")
	DirAccess.make_dir_recursive_absolute(_out)
	_tag = OS.get_environment("MM_TAG") if not OS.get_environment("MM_TAG").is_empty() else "shot"
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("mark_tutorial_complete")
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.set("reduce_motion", false)
	_gs.set("last_daily_chest_day", str(_gs.call("_today_key")))
	var grown: Dictionary = _gs.get("crystal_stash_domain").get("grown")
	for t in (_gs.call("get_season_def", SID) as Object).get("seed_type_ids"):
		grown[str(t)] = 2
	var gift: Object = _gs.get("daily_gift")
	gift.call("reset")
	gift.set("last_seen_day", str(_gs.call("_today_key")))
	gift.set("pip_day", "")
	_gs.call("set_active_season", SID)
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(2.5)
	var hub: Node = get_nodes_in_group("meta_hub")[0]
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _wait(0.6)
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_stage = host.get_node("Page_%d" % MetaHubPages.MAIN).get_node("%SeasonStage")
	_stage.call("close_season_field", false)
	await _frames(3)
	_stage.call("open_season_field", SID, false)
	await _wait(1.6)
	_field = _stage.get_node("%SeasonField")
	_pip = _field.get("meadow_pip")
	_field.call("sync_pip_gift")
	await _frames(3)

	# 1 — Pip drži poklon.
	if str(_field.call("pip_gift_shown")).is_empty():
		_fail("Pip should hold today's gift (kind '%s')" % _gs.call("pip_gift_kind"))
	if not str(_field.call("_season_life_id")).is_empty():
		_fail("no seasonal interaction while Pip holds the gift")
	_season_due_now()
	_field.call("_stop_wander")
	var started: bool = _field.call("_life_try", STATE_WALK)
	await _frames(3)
	var clip := str(_pip.call("current_clip"))
	if started or _season_anims().has(clip):
		_fail("seasonal clip started with the gift held (clip '%s')" % clip)
	if not (_pip.call("visible_props") as PackedStringArray).is_empty():
		_fail("props visible with the gift held: %s" % [_pip.call("visible_props")])
	_field.call("_place_pip_home")
	_field.call("_stop_wander")
	await _wait(0.4)
	await _shot("1_gift_held")
	var bubble: Control = _field.call("pip_gift_bubble")
	var idle_props := {}
	for e in PipFieldLife.idle_options():
		var anim := str((e as Dictionary).get("anim", ""))
		var props := await _freeze(anim, UiPip.anim_length(anim) * 0.5)
		print("  gift + %s: props %s, bubble visible %s" % [anim, props, bubble != null and bubble.is_visible_in_tree()])
		if not props.is_empty():
			idle_props[anim] = props
			await _shot("2_gift_%s" % anim)
	print("idle variants with props next to the gift: %s" % [idle_props])
	_field.call("_place_pip_home")
	_field.call("_stop_wander")
	await _wait(0.4)

	# 2 — pravi dodir na kutiju iznad glave = predaja.
	var coins0 := int(_gs.get("wallet_coins"))
	if bubble == null or not bubble.is_visible_in_tree():
		_fail("gift bubble should be visible before the tap")
	else:
		await _touch(bubble.get_global_rect().get_center())
	var t0 := Time.get_ticks_msec()
	while bubble != null and bubble.visible and Time.get_ticks_msec() - t0 < 2000:
		await process_frame
	if not str(_field.call("pip_gift_shown")).is_empty():
		_fail("the gift should be gone after the tap")
	if int(_gs.get("wallet_coins")) - coins0 != DailyGiftDomain.PIP_COINS:
		_fail("Pip's gift should pay %d coins (got %d)" % [DailyGiftDomain.PIP_COINS, int(_gs.get("wallet_coins")) - coins0])
	await _wait(UiPip.anim_length("binky") + 0.6)

	# 3 — bez poklona sezonska interakcija opet ide (s rekvizitom).
	if str(_field.call("_season_life_id")) != SID:
		_fail("seasonal interactions should come back after the gift (got '%s')" % _field.call("_season_life_id"))
	_season_due_now()
	_field.call("_stop_wander")
	started = _field.call("_life_try", STATE_WALK)
	await _frames(3)
	clip = str(_pip.call("current_clip"))
	if not started or not _season_anims().has(clip):
		_fail("a seasonal clip should start after the gift (started %s, clip '%s')" % [started, clip])
	else:
		var seen := PackedStringArray()
		var tw := Time.get_ticks_msec()
		while seen.is_empty() and Time.get_ticks_msec() - tw < int(UiPip.anim_length(clip) * 1000.0) + 500:
			await process_frame
			seen = _pip.call("visible_props")
		print("  after gift: %s props %s" % [clip, seen])
		if seen.is_empty():
			_fail("the seasonal clip %s should show its prop" % clip)
		await _shot("3_after_gift_%s" % clip)

	if _fails > 0:
		print("build24_pip_gift_capture FAILED: %d" % _fails)
		quit(1)
		return
	print("build24_pip_gift_capture OK")
	quit(0)

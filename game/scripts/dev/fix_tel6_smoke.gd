extends SceneTree

## FIX-TEL-6 (2026-12-08):
##  6a · potez u runu svira „lane": desno viši ton, lijevo niži; potez u zid ne svira; zvuk je u
##       kategoriji game, 0,15–0,25 s.
##  6c · scene huba ostaju u SceneRouteru (povratak iz runa ih ne prevodi ponovo); dok je prst
##       dolje (UiActivity) hub ne instancira pozadinske stranice niti gradi Settings; kad prst
##       pusti, sve stranice stignu za ≤ 3 s; run i loot scena se zagriju u pozadini.
##  6d · SafeAreaHelper: na laptopu 0 (raspored kao prije); s izrezom kamere 110 px gornja traka
##       huba, Settings i HUD runa počinju ispod izreza.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _backup := ""
var _failed := false
var _gs: Node
var _safe: GDScript
var _act: GDScript


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("fix_tel6_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _lane_pitch(sfx: Node) -> float:
	for p in sfx.find_children("*", "AudioStreamPlayer", true, false):
		var ap := p as AudioStreamPlayer
		if ap.has_meta("sfx") and str(ap.get_meta("sfx")) == "lane" and ap.playing:
			return ap.pitch_scale
	return -1.0


func _run() -> void:
	_gs = root.get_node("GameState")
	_safe = load("res://scripts/ui/safe_area_helper.gd") as GDScript
	_act = load("res://scripts/ui/ui_activity.gd") as GDScript
	var router: Node = root.get_node("SceneRouter")
	var sfx: Node = root.get_node("AudioManager")
	await process_frame

	# --- 6a · katalog ---
	var cat: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/audio/sounds.json"))
	var lane: Dictionary = (cat as Dictionary)["sfx"]["lane"]
	if str(lane.get("cat", "")) != "game" or float(lane.get("sec", 0.0)) < 0.15 or float(lane.get("sec", 0.0)) > 0.25:
		_fail("lane sound should be a soft game sound of 0.15–0.25 s, got %s" % lane)

	# --- 6d · laptop: bez simulacije safe area je 0 ---
	_safe.set("debug_override", Vector4(-1, -1, -1, -1))
	if (_safe.call("get_insets", root) as Vector4) != Vector4.ZERO:
		_fail("on a laptop the safe area must stay zero (layout unchanged)")

	# --- 6c · hub, pa run, pa povratak ---
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
	# Stranice, Settings, pa run i loot u pozadini (laptop: ~10 s). Čekaj najviše 60 s: test
	# provjerava DA se zagriju, ne koliko brzo. Pod punim CPU-om (2026-12-23, 4 jezgre zauzete)
	# treba 23–26 s i prije i poslije Auto Mergea (A/B), pa je 25 s rušilo kapiju (#95).
	var tw := Time.get_ticks_msec()
	while Time.get_ticks_msec() - tw < 60000:
		await process_frame
		if bool(router.call("is_kept", "res://scenes/run/run_scene.tscn")) and bool(router.call("is_kept", "res://scenes/ui/loot_screen.tscn")):
			break
	print("fix_tel6_smoke: hub pages + run / loot prewarm in %d ms" % (Time.get_ticks_msec() - tw))
	for path in MetaHubPages.PAGE_SCENES:
		if not bool(router.call("is_kept", path)):
			_fail("hub page %s should stay loaded in SceneRouter" % path)
	for path in ["res://scenes/meta/meta_hub.tscn", "res://scenes/run/run_scene.tscn", "res://scenes/ui/loot_screen.tscn"]:
		if not bool(router.call("is_kept", path)):
			_fail("%s should be kept / prewarmed after the hub settles" % path)

	_gs.call("go_to_scene", "res://scenes/run/run_scene.tscn")
	await _wait(2.0)
	var run: Node = current_scene
	var player: Node = run.get("player")
	if run.has_method("_guide_run_tick"):
		pass
	# Potez desno / lijevo / u zid.
	player.set("lane_index", 1)
	run.set("_sfx_lane", 1)
	player.set("_touch_start", Vector2(540, 1400))
	player.call("_handle_swipe", Vector2(760, 1400))
	await process_frame
	var pr := _lane_pitch(sfx)
	if pr <= 1.02:
		_fail("a swipe right should play lane with a higher pitch, got %.3f" % pr)
	await _wait(0.3)
	player.set("_touch_start", Vector2(540, 1400))
	player.call("_handle_swipe", Vector2(320, 1400))
	await process_frame
	var pl := _lane_pitch(sfx)
	if pl < 0.0 or pl >= 0.98:
		_fail("a swipe left should play lane with a lower pitch, got %.3f" % pl)
	await _wait(0.4)
	player.set("lane_index", 0)
	run.set("_sfx_lane", 0)
	var before: int = (sfx.get("recent") as Array).count("lane")
	player.set("_touch_start", Vector2(540, 1400))
	player.call("_handle_swipe", Vector2(320, 1400))
	await process_frame
	if (sfx.get("recent") as Array).count("lane") != before:
		_fail("a swipe into the wall must not play the lane sound")

	# Povratak na Camp s „prstom dolje": ništa se ne gradi u pozadini dok prst radi.
	_act.call("poke", true)
	_gs.call("go_to_camp_hub")
	var t0 := Time.get_ticks_msec()
	while (current_scene == null or not current_scene.is_in_group("meta_hub")) and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	if current_scene == null or not current_scene.is_in_group("meta_hub"):
		_fail("hub never came back after the run")
		CampSmokeUtil.restore_save(self, _backup)
		quit(1)
		return
	var hub_ms := Time.get_ticks_msec() - t0
	if hub_ms > 3000:
		_fail("returning from a run should not rebuild everything (%d ms)" % hub_ms)
	var hub: Node = current_scene
	await _frames(2)
	var loaded0: int = (hub.get("_pages_loaded") as Array).count(true)
	for _i in 40:
		_act.call("poke", true)
		await process_frame
	var loaded1: int = (hub.get("_pages_loaded") as Array).count(true)
	if loaded1 != loaded0:
		_fail("background pages were built while the finger was down (%d → %d)" % [loaded0, loaded1])
	if hub.get("_settings") != null:
		_fail("Settings should not prebuild while the finger is down")
	_act.call("poke", false)
	var t1 := Time.get_ticks_msec()
	while (hub.get("_pages_loaded") as Array).count(true) < MetaHubPages.PAGE_COUNT and Time.get_ticks_msec() - t1 < 4000:
		await process_frame
	var all_ms := Time.get_ticks_msec() - t1
	if (hub.get("_pages_loaded") as Array).count(true) < MetaHubPages.PAGE_COUNT or all_ms > 3000:
		_fail("all pages should arrive within 3 s after the finger lifts (%d ms)" % all_ms)
	_act.call("reset")

	# --- 6d · izrez kamere 110 px ---
	_safe.set("debug_override", Vector4(110, 0, 0, 0))
	hub.call("_refresh_safe_insets")
	await _frames(3)
	var seed_chip: Control = hub.get("seed_chip")
	var sr := seed_chip.get_global_rect()
	if sr.position.y < 110.0:
		_fail("seed counter should sit below a 110 px camera cutout, top is %.0f" % sr.position.y)
	var settings: Node = load("res://scripts/ui/settings_screen.gd").call("prebuild_over", hub, (hub.get("settings_button") as Control).get_global_rect())
	await _wait(1.0)
	var bar: Control = settings.get_node_or_null("TopBar")
	var title: Control = bar.get_node_or_null("Title") if bar else null
	if title == null or title.get_global_rect().position.y < 110.0:
		_fail("Settings title should be below the camera cutout")
	_gs.call("go_to_scene", "res://scenes/run/run_scene.tscn")
	await _wait(1.5)
	var hud: Control = current_scene.get("top_hud")
	if hud == null or hud.get_global_rect().position.y + float(UiRun.SAFE_TOP) < 110.0:
		_fail("run HUD should start below the camera cutout")
	_safe.set("debug_override", Vector4(-1, -1, -1, -1))

	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("fix_tel6_smoke FAILED")
		quit(1)
		return
	print("fix_tel6_smoke OK")
	quit(0)

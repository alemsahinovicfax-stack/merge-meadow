extends SceneTree

## FIX-TEL-6e (2026-12-08): vodič kroz igru (GuideOverlay).
##  · testovi (-s) ga ne vide bez MM_GUIDE=1 — ostali smoke testovi rade kao prije;
##  · uvod na Homeu (home_seasons) na prvom pokretanju; run_swipe u prvom runu: svijet stoji dok
##    igrač ne swipe-a lijevo I desno; run_obstacle čeka da se Pip skloni;
##  · Camp Seeds (5 koraka) i Flowers (3), Arena: pour čeka sipanje, merge čeka spoj (reflektor na
##    dvije iste sjemenke), tiers; Journal i Shop po jedna kartica; polje sezone poslije tutorijala;
##  · svaka lekcija tačno jednom (save „guide_seen"), Reset tutorial je vraća;
##  · s izrezom kamere (110 px) kartica je ispod njega, unutar ekrana, i ne prekriva reflektor.
## MM_OUT (s prozorom) snimi svaku karticu.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _backup := ""
var _failed := false
var _gs: Node
var _guide: GDScript
var _safe: GDScript
var _out := ""
var _shot_n := 0


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("guide_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _active() -> Control:
	var a: Variant = _guide.get("active")
	return a as Control if a != null and is_instance_valid(a) else null


func _wait_lesson(id: String, sec: float = 4.0) -> Control:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame
		var a := _active()
		if a != null and str(a.get("id")) == id:
			await _frames(3)
			return a
	_fail("lesson %s did not start (active: %s)" % [id, str(_active().get("id")) if _active() != null else "none"])
	return null


func _shot(name: String) -> void:
	if _out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	_shot_n += 1
	root.get_texture().get_image().save_png(_out.path_join("guide_%02d_%s.png" % [_shot_n, name]))


## Provjera rasporeda koraka + Next do kraja (ili samo provjera ako je korak „action").
func _check_step(o: Control, label: String) -> void:
	var v := root.get_visible_rect().size
	var card: Rect2 = o.call("card_rect")
	var hole: Rect2 = o.call("hole")
	var inset: Vector4 = _safe.call("get_insets", root)
	if card.position.y < inset.x - 0.5 or card.end.y > v.y + 0.5 or card.position.x < 0.0 or card.end.x > v.x + 0.5:
		_fail("%s: card %s leaves the screen / safe area (view %s, top inset %.0f)" % [label, card, v, inset.x])
	if hole.size != Vector2.ZERO:
		if not Rect2(Vector2.ZERO, v).grow(4.0).encloses(hole):
			_fail("%s: spotlight %s is off screen" % [label, hole])
		# Veliki cilj (kartica sezone, cijela lista) ne ostavlja mjesta — kartica smije preko.
		if hole.size.y < v.y * 0.45 and card.intersects(hole.grow(8.0)):
			_fail("%s: card %s covers the spotlight %s" % [label, card, hole])


func _walk(o: Control, label: String) -> void:
	var n := (o.get("steps") as Array).size()
	for i in n:
		if o == null or not is_instance_valid(o) or not bool(o.call("is_running")):
			return
		await _wait(0.25)
		_check_step(o, "%s step %d (%s)" % [label, i + 1, str(o.call("step_title"))])
		await _shot("%s_%d" % [label, i + 1])
		var cur: Dictionary = o.call("current")
		if str(cur.get("wait", "button")) == "action":
			return
		o.call("press_next")
	await _frames(2)


func _seen(id: String) -> bool:
	return not bool(_gs.call("guide_should_show", id))


func _run() -> void:
	_gs = root.get_node("GameState")
	_guide = load("res://scripts/ui/guide/guide.gd") as GDScript
	_safe = load("res://scripts/ui/safe_area_helper.gd") as GDScript
	_out = OS.get_environment("MM_OUT")
	await process_frame
	# 1 · testovi ga ne vide bez prekidača.
	OS.set_environment("MM_GUIDE", "")
	if bool(_guide.call("enabled")):
		_fail("the guide must be off for -s test scripts unless MM_GUIDE=1")
	OS.set_environment("MM_GUIDE", "1")
	if not bool(_guide.call("enabled")):
		_fail("MM_GUIDE=1 should turn the guide on")
	# Izrez kamere (tall phone): kartice moraju ostati ispod njega.
	_safe.set("debug_override", Vector4(110, 0, 0, 0))
	_gs.set("reduce_motion", false)

	# 2 · prvo pokretanje: uvod na Homeu.
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", false)
	_gs.set("tutorial_step", _gs.get("TutorialStep").RUN1)
	(_gs.get("tutorial") as Object).call("guide_reset")
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(2.0)
	var hub: Node = current_scene
	var o := await _wait_lesson("home_seasons")
	if o != null:
		if (o.get("steps") as Array).size() != 3:
			_fail("home_seasons should have 3 steps")
		await _walk(o, "home_seasons")
	if not _seen("home_seasons"):
		_fail("home_seasons should be marked seen")
	await _wait(1.5)
	if _active() != null:
		_fail("no second lesson on Home before the tutorial runs (got %s)" % str(_active().get("id")))

	# 3 · prvi run: swipe uživo.
	_gs.call("go_to_scene", "res://scenes/run/run_scene.tscn")
	await _wait(1.0)
	var run: Node = current_scene
	o = await _wait_lesson("run_swipe", 5.0)
	if o != null:
		await _wait(0.3)
		_check_step(o, "run_swipe")
		await _shot("run_swipe")
		var e0 := float(run.get("elapsed"))
		await _wait(0.6)
		if absf(float(run.get("elapsed")) - e0) > 0.001:
			_fail("the world should stand still while run_swipe waits")
		var player: Node = run.get("player")
		player.set("_touch_start", Vector2(540, 1400))
		player.call("_handle_swipe", Vector2(760, 1400))
		await _frames(4)
		if not bool(o.call("is_running")):
			_fail("one direction is not enough — run_swipe wants left AND right")
		player.set("_touch_start", Vector2(540, 1400))
		player.call("_handle_swipe", Vector2(320, 1400))
		await _frames(6)
		if is_instance_valid(o) and bool(o.call("is_running")):
			_fail("run_swipe should finish after a left and a right swipe")
		await _wait(0.4)
		if float(run.get("elapsed")) <= e0 + 0.05:
			_fail("the run should continue after run_swipe")
	# Prepreka: postavi jednu pred Pipa.
	_gs.set("tutorial_step", _gs.get("TutorialStep").RUN2)
	var pl: Node2D = run.get("player")
	var ob: Node2D = run.call("_spawn_obstacle_at_lane", int(pl.get("lane_index")))
	ob.global_position.y = pl.global_position.y - 500.0
	o = await _wait_lesson("run_obstacle", 3.0)
	if o != null:
		await _wait(0.3)
		_check_step(o, "run_obstacle")
		await _shot("run_obstacle")
		pl.set("_touch_start", Vector2(540, 1400))
		pl.call("_handle_swipe", Vector2(320 if int(pl.get("lane_index")) > 0 else 760, 1400))
		await _frames(6)
		if is_instance_valid(o) and bool(o.call("is_running")):
			_fail("run_obstacle should end once Pip leaves the lane")

	# 4 · poslije tutorijala: polje, Camp, Arena, Journal, Shop.
	_gs.call("mark_tutorial_complete")
	_gs.set("wallet_coins", 900)
	_gs.set("last_daily_chest_day", "")
	_gs.set("seed_bag", {"clover": 40, "daisy": 30, "buttercup": 20})
	var stash: Dictionary = _gs.get("garden_crystal_stash")
	stash["pumpkin"] = 3
	_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
	await _wait(2.0)
	hub = current_scene
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var stage: Node = host.get_node("Page_%d" % MetaHubPages.MAIN).get_node("%SeasonStage")
	stage.call("open_season_field", "country_bloom", false)
	# Build 21 (10h T8): kratka lekcija polja — Pages, pa Play (tap na Play pokrene level).
	o = await _wait_lesson("home_play")
	if o != null:
		var hs: Array = o.get("steps")
		if hs.size() != 2 or str((hs[1] as Dictionary).get("gesture", "")) != "tap":
			_fail("home_play: 2 steps, the last one taps Play")
		await _walk(o, "home_play")
	# Nema lanca lekcija: berba čeka HOME_EXTRA_GAP_SEC poslije prethodne.
	await _wait(1.2)
	if _active() != null:
		_fail("Home lessons must not chain right after home_play (%s)" % str(_active().get("id")))
	(load("res://scripts/ui/guide/guide_hub.gd") as GDScript).set("_last_home_ms", -1000000)
	# Berba (7c / 9c): poslije lekcije polja, jednom, savjet na prvom spremnom cvijetu.
	o = await _wait_lesson("home_pick")
	if o != null:
		var steps: Array = o.get("steps")
		if steps.size() != 1 or str((steps[0] as Dictionary).get("text", "")).contains("full"):
			_fail("home_pick: one step, no daily-cap wording")
		await _walk(o, "home_pick")
	if not _seen("home_pick"):
		_fail("home_pick should be marked seen")
	stage.call("open_level_path", false)
	o = await _wait_lesson("home_path")
	if o != null:
		await _walk(o, "home_path")
	stage.call("close_level_path", false)
	# Build 21 (10h T8): kartice od jednog koraka kad postanu bitne — poklon je spreman.
	(load("res://scripts/ui/guide/guide_hub.gd") as GDScript).set("_last_home_ms", -1000000)
	o = await _wait_lesson("home_gift")
	if o != null:
		if (o.get("steps") as Array).size() != 1:
			_fail("home_gift should be a single card")
		await _walk(o, "home_gift")
	await _wait(1.2)
	if _active() != null:
		_fail("single Home cards must not chain (%s)" % str(_active().get("id")))
	stage.call("close_season_field", false)

	hub.call("go_to_page", MetaHubPages.CAMP, false)
	# Build 21 (10h T14): korak „Arena" samo kad su vrata otvorena.
	var gate_open := bool(_gs.call("arena_gate_open"))
	o = await _wait_lesson("camp_seeds")
	if o != null:
		var want_steps := 5 if gate_open else 4
		if (o.get("steps") as Array).size() != want_steps:
			_fail("camp_seeds should have %d steps (Arena gate open: %s), has %d" % [want_steps, gate_open, (o.get("steps") as Array).size()])
		await _walk(o, "camp_seeds")
	var camp: Node = host.get_node("Page_%d" % MetaHubPages.CAMP)
	camp.call("_on_tab_pressed", "flowers")
	# Build 21 (10h T13): Flowers ima novu lekciju (Recommended / Not recommended to sell).
	o = await _wait_lesson("camp_sell")
	if o != null:
		var n := (o.get("steps") as Array).size()
		if n < 1 or n > 3:
			_fail("camp_sell should have 1–3 cards, has %d" % n)
		await _walk(o, "camp_sell")

	hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	o = await _wait_lesson("journal")
	if o != null:
		await _walk(o, "journal")
	hub.call("go_to_page", MetaHubPages.SHOP, false)
	o = await _wait_lesson("shop")
	if o != null:
		await _walk(o, "shop")
	hub.call("go_to_page", MetaHubPages.ARENA, false)
	var arena: Node = host.get_node("Page_%d" % MetaHubPages.ARENA)
	arena.set("_pest", null)
	o = await _wait_lesson("arena_pour")
	if o != null:
		await _walk(o, "arena_pour")
		if not bool(o.call("is_running")):
			_fail("arena_pour should wait for the pour")
		arena.call("_on_bag_clicked")
		await _frames(6)
		if is_instance_valid(o) and bool(o.call("is_running")):
			_fail("arena_pour should end after pouring")
	await _wait(1.6)
	o = await _wait_lesson("arena_merge")
	if o != null:
		var hole: Rect2 = o.call("hole")
		var inside := 0
		for c in arena.get("_chips"):
			var r := Rect2((c as Control).get_global_transform_with_canvas().origin, (c as Control).size)
			if hole.grow(2.0).encloses(r):
				inside += 1
		if inside < 2:
			_fail("arena_merge spotlight should hold two seeds, holds %d" % inside)
		await _walk(o, "arena_merge")
		(_gs.get("tutorial") as Object).call("notify_merge_completed")
		await _frames(6)
		if is_instance_valid(o) and bool(o.call("is_running")):
			_fail("arena_merge should end after the first merge")
	o = await _wait_lesson("arena_tiers")
	if o != null:
		if not paused:
			_fail("arena_tiers card should pause the game while it is read")
		await _walk(o, "arena_tiers")
		if paused:
			_fail("the game should run again after Got it")


	# 5 · jednom: povratak na iste stranice ne pokreće ništa; save pamti; reset vraća.
	# Runda u Areni zaključava navigaciju — provjera „jednom" na stranicama prije Arene.
	for p in [MetaHubPages.ARENA]:
		hub.call("go_to_page", p, false)
		await _wait(1.2)
		if _active() != null:
			_fail("lesson %s came back on page %d" % [str(_active().get("id")), p])
	var saved: Dictionary = (_gs.get("tutorial") as Object).call("to_save_dict")
	for id in ["home_seasons", "run_swipe", "run_obstacle", "home_play", "home_gift", "home_path", "camp_seeds", "camp_sell",
			"arena_pour", "arena_merge", "arena_tiers", "journal", "shop"]:
		if not (saved.get("guide_seen", []) as Array).has(id):
			_fail("%s missing from guide_seen in the save" % id)
	(_gs.get("tutorial") as Object).call("guide_reset")
	if not bool(_gs.call("guide_should_show", "camp_seeds")):
		_fail("Reset tutorial should bring the lessons back")

	_safe.set("debug_override", Vector4(-1, -1, -1, -1))
	OS.set_environment("MM_GUIDE", "")
	paused = false
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("guide_smoke FAILED")
		quit(1)
		return
	print("guide_smoke OK")
	quit(0)

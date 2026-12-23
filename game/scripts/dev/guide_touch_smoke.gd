extends SceneTree

## Build 22 (P11-B, želja vlasnika 2026-12-23): u lekciji vodiča tap na ono na šta reflektor
## pokazuje završi korak — bez „OK" prije toga. Pravi dodir (InputEventScreenTouch) na pravom hubu:
##  1 · home_pick: bez dugmeta; tap na cvijet ga ubere i završi lekciju;
##  2 · home_play „Pages" (područje, Next ostaje): tap na tab Camp otvori Camp, lekcija se skloni
##      (ranije je ostajala preko druge stranice) i nije „viđena";
##  3 · camp_seeds: tap na tab Flowers prebaci tab i ide na sljedeći korak; tap na tab Arena otvori
##      Arenu i završi lekciju;
##  4 · nazad na Home: home_play nastavi od koraka Play; tap na Play otvori stazu nivoa (kao bez
##      lekcije), lekcija viđena odmah na puštanju prsta.
## Pokretanje: godot --headless --path game -s res://scripts/dev/guide_touch_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _backup := ""
var _failed := false
var _gs: Node
var _guide: GDScript
var _guide_hub: GDScript


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("guide_touch_smoke: %s" % msg)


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


func _wait_lesson(id: String, sec: float = 5.0) -> Control:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame
		var a := _active()
		if a != null and str(a.get("id")) == id:
			await _wait(0.3)
			return a
	_fail("lesson %s did not start (active: %s)" % [id, str(_active().get("id")) if _active() != null else "none"])
	return null


## Pravi prst: pritisak i puštanje na istom mjestu (kao na telefonu).
func _tap(pos: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.position = pos
		ev.pressed = pressed
		root.push_input(ev, true)
		await _frames(2)
	await _frames(4)


func _next_shown(o: Control) -> bool:
	return (o.find_child("GuideNext", true, false) as CanvasItem).visible


func _seen(id: String) -> bool:
	return not bool(_gs.call("guide_should_show", id))


func _unsee(id: String) -> void:
	var seen: Variant = (_gs.get("tutorial") as Object).get("guide_seen")
	if seen is Array:
		(seen as Array).erase(id)
	elif seen is Dictionary:
		(seen as Dictionary).erase(id)


func _tab_rect(hub: Node, page: int) -> Rect2:
	var tabs: Array = hub.get("_tabs")
	return _guide.call("rect_of", tabs[page]) as Rect2


func _run() -> void:
	_gs = root.get_node("GameState")
	_guide = load("res://scripts/ui/guide/guide.gd") as GDScript
	_guide_hub = load("res://scripts/ui/guide/guide_hub.gd") as GDScript
	await process_frame
	ProjectSettings.set_setting("input_devices/pointing/emulate_mouse_from_touch", true)
	_guide.set("force_enabled", 1)
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("mark_tutorial_complete")
	(_gs.get("tutorial") as Object).call("guide_reset")
	for id in ["home_seasons", "home_play", "home_gift", "home_basket", "home_boosts", "home_looks",
			"home_endless", "camp_sell", "arena_pour", "arena_merge", "arena_tiers", "journal", "shop"]:
		_gs.call("guide_mark_seen", id)
	_gs.set("wallet_coins", 900)
	_gs.set("seed_bag", {"clover": 40, "daisy": 30, "buttercup": 20})
	var grown: Dictionary = _gs.get("crystal_stash_domain").grown
	grown.clear()
	for tp in ["clover", "daisy", "buttercup", "tulip", "pumpkin"]:
		grown[tp] = 1
	(_gs.get("field_harvest") as Object).call("reset")
	_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
	await _wait(2.5)
	var hub: Node = current_scene
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var stage: Node = host.get_node("Page_%d" % MetaHubPages.MAIN).get_node("%SeasonStage")
	stage.call("open_season_field", "country_bloom", false)
	await _wait(1.0)

	# 1 · berba: tap na cvijet ga ubere i završi lekciju (nema „Got it" prije toga).
	_guide_hub.set("_last_home_ms", -1000000)
	var o := await _wait_lesson("home_pick", 8.0)
	if o != null:
		if _next_shown(o) or not bool(o.call("waits_for_target_tap")):
			_fail("home_pick: no Got it — the player taps the bloom")
		var hole: Rect2 = o.call("hole")
		var field: Node = stage.get_node("%SeasonField")
		var flower: Control = null
		for c in field.get_children():
			if c.has_method("is_ready_to_pick") and hole.encloses(_guide.call("rect_of", c) as Rect2):
				flower = c as Control
		if flower == null or not bool(flower.call("is_ready_to_pick")):
			_fail("home_pick: the spotlight should hold a ready bloom")
		await _tap(hole.get_center())
		await _wait(0.5)
		if flower != null and is_instance_valid(flower) and bool(flower.call("is_ready_to_pick")):
			_fail("home_pick: the tap should pick the bloom")
		if _active() != null:
			_fail("home_pick: the tap on the bloom should end the lesson")
		if not _seen("home_pick"):
			_fail("home_pick should be marked seen")

	# 2 · Pages (područje): Next ostaje; tap na tab Camp — stranica Camp, lekcija se skloni.
	_unsee("home_play")
	_guide_hub.set("_last_home_ms", -1000000)
	o = await _wait_lesson("home_play")
	if o != null:
		if str(o.call("step_title")) != "Pages" or not _next_shown(o):
			_fail("home_play: Pages first, with Next (an area, not a single button)")
		await _tap(_tab_rect(hub, MetaHubPages.CAMP).get_center())
		await _wait(1.2)
		if int(hub.get("_current_page")) != MetaHubPages.CAMP:
			_fail("home_play: tapping the Camp tab during Pages should open Camp (page %d)" % int(hub.get("_current_page")))
		var a := _active()
		if a != null and str(a.get("id")) == "home_play":
			_fail("home_play: the lesson must not stay over another page")
		if _seen("home_play"):
			_fail("home_play: leaving the page is not 'seen' — it resumes on Home")

	# 3 · Camp: tap na tab Flowers (bez dugmeta) i na tab Arena.
	var camp: Node = host.get_node("Page_%d" % MetaHubPages.CAMP)
	o = await _wait_lesson("camp_seeds", 6.0)
	if o != null:
		var guard := 0
		while is_instance_valid(o) and bool(o.call("is_running")) and guard < 8:
			guard += 1
			var t := str(o.call("step_title"))
			if t == "Flowers tab":
				if _next_shown(o):
					_fail("camp_seeds Flowers tab: no Next — tap the tab")
				await _tap((o.call("hole") as Rect2).get_center())
				await _wait(0.4)
				if str(camp.get("_active_tab")) != "flowers":
					_fail("camp_seeds: tapping the Flowers tab should switch the tab")
				if str(o.call("step_title")) == "Flowers tab":
					_fail("camp_seeds: tapping the Flowers tab should finish that step")
			elif t == "Arena":
				if _next_shown(o):
					_fail("camp_seeds Arena: no Next — tap the tab")
				await _tap((o.call("hole") as Rect2).get_center())
				await _wait(1.2)
				if int(hub.get("_current_page")) != MetaHubPages.ARENA:
					_fail("camp_seeds: tapping the Arena tab should open the Arena")
			else:
				if not _next_shown(o):
					_fail("camp_seeds %s: an area step keeps Next" % t)
				o.call("press_next")
				await _wait(0.3)
		if not _seen("camp_seeds"):
			_fail("camp_seeds should be marked seen")
		if _active() != null and str(_active().get("id")) == "camp_seeds":
			_fail("camp_seeds should be gone")

	# 4 · Home: home_play nastavi od Play; tap na Play pokrene level — lekcija viđena odmah.
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	_guide_hub.set("_last_home_ms", -1000000)
	o = await _wait_lesson("home_play", 6.0)
	if o != null:
		if str(o.call("step_title")) != "Play" or (o.get("steps") as Array).size() != 1:
			_fail("home_play should resume at Play (got %s, %d steps)" % [str(o.call("step_title")), (o.get("steps") as Array).size()])
		if _next_shown(o):
			_fail("home_play Play: no Got it — tap Play")
		await _tap((o.call("hole") as Rect2).get_center())
		await _frames(2)
		if not _seen("home_play"):
			_fail("home_play: tapping Play must mark the lesson seen before the run loads")
		# Play u polju: staza nivoa (ili run, ako sezona nema stazu) — isto kao bez lekcije.
		await _wait(2.5)
		var ran := current_scene != hub and str(current_scene.scene_file_path).contains("run")
		if not ran and not bool(stage.call("is_level_path_open")):
			_fail("home_play: tapping Play should open the level path or start the level (scene %s)" % (
				current_scene.scene_file_path if current_scene != null else "none"))

	_guide.set("force_enabled", -1)
	paused = false
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("guide_touch_smoke FAILED")
		quit(1)
		return
	print("guide_touch_smoke OK")
	quit(0)

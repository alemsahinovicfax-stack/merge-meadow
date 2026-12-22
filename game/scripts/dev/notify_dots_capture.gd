extends SceneTree

## Build 22 P7 — slike za vlasnika (van ekrana, SubViewport): sve tačke iste, tačka na Basketu,
## poruka zaključanog Endlessa iznad Pipa. MM_OUT = folder; MM_VP = 1080x1920 (default) ili 1080x2400.
## Slike: dots_home (pojas usred prolaza), dots_home_rm (Reduce motion), dots_toast (tap na Endless),
## dots_card (kartica sezone: nagrada puta), dots_camp (tab Flowers + footer), dots_wardrobe.
## MM_PART=bench — FPS na polju (sve tačke koje Home ima: Gift, Upgrades, Looks, Basket, Play + footer):
##   A tačke ugašene · B upaljene (disanje + pojas) · C upaljene uz Reduce motion; naizmjenično,
##   MM_ROUNDS krugova, bez vsynca. Ispis: notify_dots_bench ...
## Pokretanje: scratchpad b22/cap.sh notify_dots_capture.gd MM_OUT=...

const SID := "country_bloom"

var _out := ""
var _svp: SubViewport
var _gs: Node


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_svp.get_texture().get_image().save_png(_out.path_join(name + ".png"))
	print("captured %s.png" % name)


func _freeze(t: float) -> void:
	for n in get_nodes_in_group(NotifyDot.GROUP):
		(n as NotifyDot).freeze_at(t)


func _wait_field(stage: Node) -> void:
	for _w in 240:
		if bool(stage.call("is_field_transitioning")):
			await create_timer(0.02).timeout
		else:
			break
	await _frames(4)


func _sample(sec: float) -> Array:
	var out: Array = []
	var last := Time.get_ticks_usec()
	var end := last + int(sec * 1000000.0)
	while true:
		await process_frame
		var now := Time.get_ticks_usec()
		out.append(now - last)
		last = now
		if now >= end:
			break
	return out


func _bench() -> void:
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var dots: Array[NotifyDot] = []
	for n in get_nodes_in_group(NotifyDot.GROUP):
		var nd := n as NotifyDot
		if nd.is_on() and nd.is_visible_in_tree():
			dots.append(nd)
	print("notify_dots_bench: %d dots on screen" % dots.size())
	var rounds := int(OS.get_environment("MM_ROUNDS")) if OS.has_environment("MM_ROUNDS") else 6
	var modes := ["A", "B", "C"]
	var acc := {"A": [], "B": [], "C": []}
	for k in rounds:
		for mode in modes:
			for nd in dots:
				nd.set_state(mode != "A", mode == "B")
			await _frames(10)
			(acc[mode] as Array).append_array(await _sample(2.0))
	for nd in dots:
		nd.set_state(true, true)
	var names := {"A": "A dots off", "B": "B dots on (breathe+band)", "C": "C dots on, Reduce motion"}
	for mode in modes:
		var times: Array = acc[mode]
		times.sort()
		var n := times.size()
		var sum := 0.0
		for x in times:
			sum += float(x)
		print("notify_dots_bench %-28s median %.3f ms · avg %.3f ms · p95 %.3f ms · frames %d" % [
			names[mode], float(times[n / 2]) / 1000.0, sum / 1000.0 / n, float(times[int(n * 0.95)]) / 1000.0, n])


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_temp_dir().path_join("mm_design")
	DirAccess.make_dir_recursive_absolute(_out)
	var vp := OS.get_environment("MM_VP")
	var page_h := 1920
	if not vp.is_empty():
		page_h = int(vp.split("x")[1])
	_gs = root.get_node("GameState")
	_gs.set("save_async_enabled", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("last_daily_chest_day", "")
	_gs.call("set_active_season", SID)
	_gs.set("seed_unlock_index", 5)
	_gs.set("lifetime_seeds_collected", {"clover": 3, "tulip": 1})
	_gs.set("basket_seen", {})
	_gs.set("loadout_type_id", "clover")
	_gs.set("wallet_coins", 480)
	var d: LevelPathDomain = _gs.get("level_path_domain")
	d.reset()
	d.set_level(SID, 7)
	(_gs.get("flower_extra_domain") as Object).set("seen", {})
	_gs.set("garden_crystal_stash", {"daisy": 4, "clover": 9})

	_svp = SubViewport.new()
	_svp.size = Vector2i(1080, page_h)
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_svp)
	var hub: Node = (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	_svp.add_child(hub)
	await _frames(30)
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(10)
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var home: Node = host.get_node("Page_%d" % MetaHubPages.MAIN)
	var stage: Node = home.get_node("%SeasonStage")
	hub.call("refresh_top_bar")

	# Kartica sezone: tačka nagrade puta (bez pojasa — velika kartica).
	stage.call("show_season", SID, false)
	await _frames(6)
	_freeze(0.8)
	await _shot("dots_card")

	# Polje: Gift, Upgrades, Looks, Basket, Play (nagrada puta) + footer Camp.
	stage.call("open_season_field", SID, false)
	await _wait_field(stage)
	home.call("_refresh_chest_card")
	home.call("_refresh_basket_card")
	var upg := home.get("upgrades_button") as Control
	if upg != null:
		upg.call("set_levels", 1, 0, 0, true)
	var looks := home.get("wardrobe_button") as Control
	if looks != null:
		looks.call("set_dot", true)
	hub.call("refresh_top_bar")
	await _frames(4)
	if OS.get_environment("MM_PART") == "bench":
		await _bench()
		quit(0)
		return
	_freeze(0.3)   # pojas usred prolaza, tačka na pola udaha
	await _shot("dots_home")
	_freeze(0.8)   # tačka na vrhu udaha, bez pojasa
	await _shot("dots_home_breath")
	_gs.set("reduce_motion", true)
	get_root().propagate_call("on_reduce_motion_changed")
	await _frames(2)
	await _shot("dots_home_rm")
	_gs.set("reduce_motion", false)
	get_root().propagate_call("on_reduce_motion_changed")

	# Tap na zaključan Endless: poruka iznad Pipa.
	home.call("_on_endless_play_pressed")
	await create_timer(0.5).timeout
	_freeze(0.8)
	await _shot("dots_toast")
	await create_timer(2.2).timeout

	# Camp: tab Flowers (Seeds aktivan) + footer.
	hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _frames(10)
	var camp: Node = host.get_node("Page_%d" % MetaHubPages.CAMP)
	camp.call("_on_tab_pressed", UiCamp.TAB_SEEDS)
	camp.call("refresh_for_meta_hub")
	hub.call("refresh_top_bar")
	await _frames(6)
	_freeze(0.3)
	await _shot("dots_camp")

	# Ormar: tab slota + Mochi s tačkom.
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(10)
	home.call("_open_wardrobe")
	await create_timer(0.8).timeout
	var ws := home.get("wardrobe_sheet") as Node
	if ws != null:
		var tabs: Array = ws.call("get_tabs")
		for i in tabs.size():
			if i == 1 or i == 3:
				(tabs[i] as Object).set("dot", true)
		var pills: Dictionary = ws.get("_runner_pills")
		for id in pills:
			if str(id) == CompanionConfig.ID_MOCHI:
				(pills[id] as Object).set("dot", true)
	await _frames(4)
	_freeze(0.3)
	await _shot("dots_wardrobe")
	quit(0)

extends SceneTree

## Dev (FIX-TEL-7a + 7b, 2026-12-09): slike Homea poslije ispravki — Journey aktivna (traka
## stanja s levelom / livadom / Endlessom), tuđa otključana (obični Play), zaključana
## („Back to Country Bloom"), Themes (nekupljena tema), polje, i najduže ime aktivne sezone
## na back dugmetu. BEZ --headless (prozor = omjer telefona). PNG u $MM_OUT (ili %TEMP%/mm_home_v4b).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _out := ""
var _gs: Node


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("%s.png" % shot_name))
	print("captured ", shot_name)


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_environment("TEMP").path_join("mm_home_v4b")
	DirAccess.make_dir_recursive_absolute(_out)
	_gs = root.get_node("GameState")
	_gs.set("save_async_enabled", false)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	(_gs.get("unlocked_seasons") as Array).append("frost_orchard")
	_gs.set("wallet_coins", 2400)
	_gs.set("last_daily_chest_day", Time.get_date_string_from_system())
	var d: Object = _gs.get("level_path_domain")
	d.call("reset")
	d.call("set_level", "country_bloom", 17)
	(d.get("endless_best") as Dictionary)["country_bloom"] = 192.0
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(3.0)
	var hub: Node = current_scene
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var menu: Node = host.get_node("Page_%d" % MetaHubPages.MAIN)
	var stage: Node = menu.get_node("%SeasonStage")
	_gs.call("set_active_season", "country_bloom")
	stage.call("show_season", "country_bloom", false)
	await _wait(1.0)
	await _shot("01_journey_active")
	stage.call("show_season", "frost_orchard", false)
	await _wait(1.0)
	await _shot("02_journey_other_unlocked")
	stage.call("show_season", "lantern_meadow", false)
	await _wait(1.0)
	await _shot("03_journey_locked_back")
	stage.call("_on_tab_pressed", stage.get("TAB_PREMIUM"))
	await _wait(1.0)
	await _shot("04_themes_back")
	stage.call("_on_tab_pressed", stage.get("TAB_FREE"))
	stage.call("show_season", "country_bloom", false)
	await _wait(0.6)
	stage.call("open_season_field", "country_bloom", false)
	await _wait(2.0)
	await _shot("05_field")
	stage.call("close_season_field", false)
	await _wait(0.5)
	# Najduže ime aktivne sezone na back dugmetu (kupljena tema).
	if bool(_gs.call("grant_paid_season", "coral_tide")):
		_gs.call("set_active_season", "coral_tide")
		menu.call("refresh_for_meta_hub")
		await _wait(0.5)
		stage.call("show_season", "lantern_meadow", false)
		await _wait(1.0)
		await _shot("06_back_long_name")
	print("home_v4b_capture OK")
	quit(0)

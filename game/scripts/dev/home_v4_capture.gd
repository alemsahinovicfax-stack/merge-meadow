extends SceneTree

## Dev (FIX-TEL-7, 2026-12-09): slike Homea za redizajn — Journey (aktivna sezona i tuđa
## sezona s „back" dugmetom), Themes, polje sezone, kartica poklona i otvaranje poklona.
## BEZ --headless (prozor = omjer telefona). PNG u $MM_OUT (ili %TEMP%/mm_home_v4).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _out := ""
var _gs: Node


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("%s.png" % name))
	print("captured ", name)


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_environment("TEMP").path_join("mm_home_v4")
	DirAccess.make_dir_recursive_absolute(_out)
	_gs = root.get_node("GameState")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	var unlocked: Array = _gs.get("unlocked_seasons")
	unlocked.append("frost_orchard")
	_gs.set("wallet_coins", 2400)
	_gs.set("last_daily_chest_day", "")
	var stash: Dictionary = _gs.get("garden_crystal_stash")
	stash["pumpkin"] = 9
	stash["tulip"] = 4
	stash["sunflower"] = 3
	stash["daisy"] = 2
	var mode := OS.get_environment("MM_MODE")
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
	await _shot("02_journey_other_back")
	stage.call("show_season", "lantern_meadow", false)
	await _wait(1.0)
	await _shot("03_journey_locked")
	stage.call("_on_tab_pressed", stage.get("TAB_PREMIUM"))
	await _wait(1.0)
	await _shot("04_themes")
	stage.call("_on_tab_pressed", stage.get("TAB_FREE"))
	stage.call("show_season", "country_bloom", false)
	await _wait(0.6)
	stage.call("open_season_field", "country_bloom", false)
	await _wait(2.0)
	await _shot("05_field")
	if mode != "nochest" and menu.has_method("_on_daily_chest_pressed"):
		menu.call("_on_daily_chest_pressed")
		await _wait(0.5)
		await _shot("06_gift_open_mid")
		await _wait(1.5)
		await _shot("07_gift_open_end")
	print("home_v4_capture OK")
	quit(0)

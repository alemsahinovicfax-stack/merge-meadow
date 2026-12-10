extends SceneTree

## Dev: slike za FIX-TEL-8e (2026-12-09) — sheet boostova (Magnet / Loot Boost / Twin Seeds) i
## sheet „Basket seed" u SubViewportu omjera telefona. BEZ --headless, s APPDATA kopijom:
##   MM_VP=1080x2400 MM_PREFIX=8e_poslije godot --path game --rendering-driver opengl3 -s res://scripts/dev/fix_tel8e_capture.gd
## MM_VP: 1080x2400 (20:9, zadano) ili 1080x1920 (16:9). PNG ide u $MM_OUT (zadano
## docs/06-production/fix-tel-8-slike) kao <MM_PREFIX>_<omjer>_<slika>.png.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SID := "country_bloom"

var _svp: SubViewport
var _out := ""
var _prefix := ""
var _aspect := ""
var _gs: Node
var _hub: Node
var _home: Node
var _stage: Node


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _capture(shot: String) -> void:
	await RenderingServer.frame_post_draw
	var path := _out.path_join("%s_%s_%s.png" % [_prefix, _aspect, shot])
	_svp.get_texture().get_image().save_png(path)
	print("captured ", path)


func _set_upgrades(magnet: int, loot: int, twin: int) -> void:
	_gs.set("magnet_level", magnet)
	_gs.set("multiplier_level", loot)
	var row: Dictionary = _gs.call("_upgrade_row", SID)
	row["magnet"] = magnet
	row["loot"] = loot
	row["twin"] = twin


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("res://").path_join("../docs/06-production/fix-tel-8-slike").simplify_path()
	DirAccess.make_dir_recursive_absolute(_out)
	_prefix = OS.get_environment("MM_PREFIX")
	if _prefix.is_empty():
		_prefix = "8e"
	var vp := OS.get_environment("MM_VP")
	var vp_size := Vector2i(1080, 1920) if vp == "1080x1920" else Vector2i(1080, 2400)
	_aspect = "16x9" if vp_size.y == 1920 else "20x9"
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", true)
	_gs.set("last_daily_chest_day", "")
	_gs.set("seed_unlock_index", 5)
	var lifetime := {}
	for id in ["clover", "daisy", "buttercup", "tulip", "sunflower", "pumpkin"]:
		lifetime[id] = 30
	_gs.set("lifetime_seeds_collected", lifetime)
	_gs.set("seed_bag", {"clover": 18, "daisy": 7, "buttercup": 0, "tulip": 3, "sunflower": 2, "pumpkin": 1})
	_gs.set("loadout_type_id", "tulip")
	_gs.call("set_active_season", SID)
	_svp = SubViewport.new()
	_svp.size = vp_size
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	_hub = (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	_svp.add_child(_hub)
	await _frames(30)
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(10)
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_home = host.get_node("Page_%d" % MetaHubPages.MAIN)
	_stage = _home.get_node("%SeasonStage")
	var menu: Node = _home
	if not menu.has_method("_open_upgrades_sheet"):
		menu = _home.find_child("MainMenu", true, false)

	# A: Magnet Lv1 može (★2 drugi ×10 + 250), Loot Lv2 fali coin (★3 ×2 + 500), Twin Lv0 fali cvijet.
	var stash: Dictionary = _gs.get("garden_crystal_stash")
	stash.clear()
	stash[str(_gs.call("season_flower_by_slot", SID, 1))] = 12
	stash[str(_gs.call("season_flower_by_slot", SID, 2))] = 4
	stash[str(_gs.call("season_flower_by_slot", SID, 0))] = 2
	_gs.set("wallet_coins", 300)
	_set_upgrades(1, 2, 0)
	_home.call("refresh_for_meta_hub")
	_hub.call("refresh_top_bar")
	_stage.call("show_season", SID, false)
	await _frames(3)
	_stage.call("open_season_field", SID, false)
	await _wait(1.0)
	await _capture("polje")
	menu.call("_open_upgrades_sheet")
	await _wait(0.9)
	await _capture("boostovi_a")
	menu.call("_close_upgrades_sheet")
	await _frames(4)

	# B: Magnet max, Loot Lv3 može (★3 ×5 + 800), Twin Lv4 max.
	stash.clear()
	stash[str(_gs.call("season_flower_by_slot", SID, 2))] = 9
	_gs.set("wallet_coins", 2400)
	_set_upgrades(4, 3, 4)
	menu.call("_open_upgrades_sheet")
	await _wait(0.9)
	await _capture("boostovi_b")
	menu.call("_close_upgrades_sheet")
	await _frames(4)

	# Korpa: šest vrsta, izabran Tulip.
	menu.call("_open_basket_picker")
	await _wait(0.9)
	await _capture("korpa")
	menu.call("_close_basket_picker")
	await _frames(4)

	# Korpa prazna: ništa uhvaćeno ove sezone.
	_gs.set("lifetime_seeds_collected", {})
	_gs.set("loadout_type_id", "")
	menu.call("_open_basket_picker")
	await _wait(0.9)
	await _capture("korpa_prazna")
	print("fix_tel8e_capture OK")
	quit(0)

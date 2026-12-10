extends SceneTree

## Dev: slike za FIX-TEL-9d / 9e (2026-12-10) — boost bez resursa vodi u Camp i pokaže šta fali;
## Camp zaključava cvijeće potrebno za boostove. SubViewport omjera telefona, BEZ --headless:
##   MM_VP=1080x2400 MM_PREFIX=poslije godot --path game --rendering-driver opengl3 -s res://scripts/dev/fix_tel9d_capture.gd
## MM_VP: 1080x2400 (20:9, zadano) ili 1080x1920 (16:9). MM_ONLY=9e = samo slike 9e.
## PNG ide u $MM_OUT (zadano docs/06-production/fix-tel-9-slike) kao 9d_<prefiks>_<omjer>_<slika>.png
## (9e_… za zaključano cvijeće).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SID := "country_bloom"

var _svp: SubViewport
var _out := ""
var _prefix := ""
var _aspect := ""
var _only := ""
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


func _capture(group: String, shot: String) -> void:
	await RenderingServer.frame_post_draw
	var path := _out.path_join("%s_%s_%s_%s.png" % [group, _prefix, _aspect, shot])
	_svp.get_texture().get_image().save_png(path)
	print("captured ", path)


func _set_upgrades(magnet: int, loot: int, twin: int) -> void:
	_gs.set("magnet_level", magnet)
	_gs.set("multiplier_level", loot)
	var row: Dictionary = _gs.call("_upgrade_row", SID)
	row["magnet"] = magnet
	row["loot"] = loot
	row["twin"] = twin


func _page(index: int) -> Node:
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node_or_null("Page_%d" % index)


func _flower(slot: int) -> String:
	return str(_gs.call("season_flower_by_slot", SID, slot))


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("res://").path_join("../docs/06-production/fix-tel-9-slike").simplify_path()
	DirAccess.make_dir_recursive_absolute(_out)
	_prefix = OS.get_environment("MM_PREFIX")
	if _prefix.is_empty():
		_prefix = "poslije"
	_only = OS.get_environment("MM_ONLY")
	var vp := OS.get_environment("MM_VP")
	var vp_size := Vector2i(1080, 1920) if vp == "1080x1920" else Vector2i(1080, 2400)
	_aspect = "16x9" if vp_size.y == 1920 else "20x9"
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", OS.get_environment("MM_RM") == "1")
	_gs.set("last_daily_chest_day", "")
	_gs.set("seed_unlock_index", 5)
	var lifetime := {}
	for id in ["clover", "daisy", "buttercup", "tulip", "sunflower", "pumpkin"]:
		lifetime[id] = 30
	_gs.set("lifetime_seeds_collected", lifetime)
	_gs.set("seed_bag", {"clover": 18, "daisy": 7, "tulip": 3, "sunflower": 2})
	_gs.call("set_active_season", SID)
	# Vodič ne smije prekriti slike (pokretati s MM_GUIDE=0).
	_svp = SubViewport.new()
	_svp.size = vp_size
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	_hub = (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	_svp.add_child(_hub)
	await _frames(30)

	# --- 9e: Camp · Flowers — tulip (prvi ★2) treba Magnetu / Loot Boostu / Twin Seedsu,
	# pumpkin (★3) čuva Frost Orchard. Clover i daisy se slobodno prodaju.
	var stash: Dictionary = _gs.get("garden_crystal_stash")
	stash.clear()
	stash["clover"] = 3
	stash["daisy"] = 2
	stash[_flower(0)] = 4
	stash[_flower(1)] = 12
	stash[_flower(2)] = 6
	_gs.set("wallet_coins", 140)
	_set_upgrades(0, 1, 0)
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _wait(0.8)
	var camp := _page(MetaHubPages.CAMP)
	camp.call("refresh_for_meta_hub")
	camp.call("_on_tab_pressed", UiCamp.TAB_FLOWERS)
	await _wait(0.4)
	camp.call("_on_crystal_chip_pressed", _flower(0))
	await _wait(0.5)
	await _capture("9e", "kamp_tulip")
	camp.call("_on_crystal_chip_pressed", _flower(1))
	await _wait(0.5)
	await _capture("9e", "kamp_sunflower")
	camp.call("_on_crystal_chip_pressed", _flower(2))
	await _wait(0.5)
	await _capture("9e", "kamp_pumpkin")
	# Sezona + boost: Magnet L2 traži 2 Harvest Pumpkin povrh Frost Orcharda.
	_set_upgrades(2, 1, 0)
	camp.call("_refresh_crystal_card")
	camp.call("_on_crystal_chip_pressed", _flower(2))
	await _wait(0.5)
	await _capture("9e", "kamp_pumpkin_sezona_boost")
	if _only == "9e":
		print("fix_tel9d_capture OK")
		quit(0)
		return

	# --- 9d: boost bez resursa → Camp ---
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _wait(0.6)
	_home = _page(MetaHubPages.MAIN)
	_stage = _home.get_node("%SeasonStage")
	if not bool(_stage.call("open_season_field")):
		push_error("fix_tel9d_capture: open field failed")
	for _w in 240:
		if bool(_stage.call("is_field_transitioning")):
			await _wait(0.02)
		else:
			break
	await _wait(0.4)

	# 1. Fali cvijet koji postoji (Twin L0: 5 Barn Tulip, ima 2).
	await _deny_shot({_flower(0): 2, _flower(1): 12, _flower(2): 6, "clover": 3}, 300, [1, 2, 0], "twin", "kamp_cvijet", true)
	# 2. Fale samo coini (Loot L2: 2 Harvest Pumpkin ima, 500 coina — ima 300): blink + mirno.
	await _deny_shot({_flower(0): 2, _flower(1): 12, _flower(2): 6, "clover": 3}, 300, [1, 2, 0], "loot", "kamp_coini", false, 0.06)
	# 3. Cvijeta nema (ima sjemena u vreći): duh čip + „Merge its seeds in the Arena".
	await _deny_shot({_flower(1): 12, _flower(2): 6, "clover": 3}, 300, [1, 2, 0], "twin", "kamp_duh", false)
	# 4. Prazan Flowers tab, fali i cvijet i coini.
	await _deny_shot({}, 40, [0, 0, 0], "twin", "kamp_duh_oboje", false)
	print("fix_tel9d_capture OK")
	quit(0)


## Home sa sheetom boostova → tap na sivo dugme `kind` → Camp. `sheet_shot` = slika sheeta prije
## tapa; `early` > 0 = još jedna slika toliko sekundi poslije starta oznake (blink).
func _deny_shot(stash: Dictionary, coins: int, levels: Array, kind: String, shot: String, sheet_shot: bool, early: float = 0.0) -> void:
	if int(_hub.call("current_page_index")) != MetaHubPages.MAIN:
		_hub.call("clear_missing_highlight", false)
		_hub.call("go_to_page", MetaHubPages.MAIN, false)
		await _wait(0.5)
	var bag: Dictionary = _gs.get("garden_crystal_stash")
	bag.clear()
	for k in stash:
		bag[k] = stash[k]
	_gs.set("wallet_coins", coins)
	_set_upgrades(int(levels[0]), int(levels[1]), int(levels[2]))
	_home.call("_open_upgrades_sheet")
	await _wait(0.7)
	if sheet_shot:
		await _capture("9d", "sheet_%s" % kind)
	_home.call("_on_upgrade_buy", kind)
	if sheet_shot:
		await _wait(0.12)
		await _capture("9d", "sheet_%s_shake" % kind)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 6000:
		var info: Dictionary = _hub.call("missing_highlight_info")
		var camp: Dictionary = info.get("camp", {})
		if bool(camp.get("ring", false)) or bool(info.get("coin_ring", false)):
			break
		await process_frame
	if early > 0.0:
		await _wait(early)
		await _capture("9d", "%s_blink" % shot)
		await _wait(1.0 - early)
	else:
		await _wait(1.0)
	await _capture("9d", shot)

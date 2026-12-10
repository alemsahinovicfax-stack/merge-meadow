extends SceneTree

## Dev: slike za FIX-TEL-8d-2 (2026-12-09) — raritet samo bojom: Album (r1/r2/r3 redovi, T3
## kristal), Home kartica sezone (6 diskova + traka zaključane sezone), Shop (Season pack,
## Loot Burst; Starter pack je u Support tabu, skrivenom u v1 ads-only), loot ekran poslije runa, Level Path popup nagrade.
## SubViewport 1080 x 2400 (omjer telefona). BEZ --headless, s APPDATA kopijom:
##   MM_PREFIX=8d2_poslije godot --path game --rendering-driver opengl3 -s res://scripts/dev/fix_tel8d2_capture.gd
## PNG ide u $MM_OUT (zadano docs/06-production/fix-tel-8-slike) kao <MM_PREFIX>_<slika>.png.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SID := "country_bloom"

var _svp: SubViewport
var _out := ""
var _prefix := ""
var _gs: Node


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
	var path := _out.path_join("%s_%s.png" % [_prefix, shot])
	_svp.get_texture().get_image().save_png(path)
	print("captured ", path)


func _clear() -> void:
	for c in _svp.get_children():
		c.queue_free()
	await _frames(3)


func _new_hub(page: int) -> Node:
	await _clear()
	var hub := (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	_svp.add_child(hub)
	await _frames(30)
	hub.call("go_to_page", page, false)
	await _frames(12)
	return hub


func _page(hub: Node, index: int) -> Node:
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node("Page_%d" % index)


func _base_state() -> void:
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("clear_owned_paid_seasons")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", true)
	_gs.set("wallet_coins", 820)
	_gs.set("last_daily_chest_day", "")
	_gs.set("seed_unlock_index", 5)
	_gs.call("set_active_season", SID)
	# Album: svih šest vrsta Country Blooma otkriveno; T3 kristal za r1, r2 i r3.
	var found := {}
	for id in ["clover", "daisy", "buttercup", "tulip", "sunflower", "pumpkin"]:
		found[id] = true
	_gs.set("discovered_blooms", found)
	_gs.set("collection_kept_tiers", {"clover": 3, "daisy": 2, "tulip": 3, "sunflower": 2, "pumpkin": 3})
	_gs.set("garden_crystal_stash", {"clover": 4, "tulip": 3, "pumpkin": 6})


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("res://").path_join("../docs/06-production/fix-tel-8-slike").simplify_path()
	DirAccess.make_dir_recursive_absolute(_out)
	_prefix = OS.get_environment("MM_PREFIX")
	if _prefix.is_empty():
		_prefix = "8d2"
	_gs = get_root().get_node("GameState")
	_base_state()
	_svp = SubViewport.new()
	_svp.size = Vector2i(1080, 2400)
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)

	# Album
	var hub := await _new_hub(MetaHubPages.COLLECTION)
	await _wait(1.5)
	await _capture("album")

	# Home: aktivna sezona (6 diskova) + zaključana Journey (traka „20 T3 from …").
	hub = await _new_hub(MetaHubPages.MAIN)
	var home := _page(hub, MetaHubPages.MAIN)
	var stage: Node = home.get_node("%SeasonStage")
	stage.set("_known_ready", false)
	home.call("refresh_for_meta_hub")
	hub.call("refresh_top_bar")
	stage.call("show_season", SID, false)
	await _wait(0.8)
	await _capture("home_kartica")
	stage.call("show_season", "frost_orchard", false)
	await _wait(0.8)
	await _capture("home_zakljucana")

	# Level Path popup (level 22, nagrada 20 = r3 cvijet, 15 = r2).
	var d: LevelPathDomain = _gs.get("level_path_domain")
	d.reset()
	d.set_level(SID, 22)
	stage.call("show_season", SID, false)
	await _frames(3)
	stage.call("open_season_field", SID, false)
	await _wait(0.6)
	stage.call("open_level_path", false)
	await _wait(0.5)
	var path = stage.get("level_path")
	path.set_scroll(1000.0)
	await _frames(4)
	await _capture("level_path")
	path.tap_reward(20)
	await _wait(0.7)
	await _capture("level_path_popup_20")
	path.get_popup().claim()
	await _wait(1.8)
	path.set_scroll(2300.0)
	await _frames(4)
	path.tap_reward(15)
	await _wait(0.7)
	await _capture("level_path_popup_15")
	path.get_popup().claim()
	await _wait(1.8)

	# Shop: Season pack, Loot Burst, Starter pack.
	hub = await _new_hub(MetaHubPages.SHOP)
	var shop := _page(hub, MetaHubPages.SHOP)
	shop.call("refresh_shop")
	await _frames(10)
	for tab in ["seasons", "boosters"]:  # Support tab je skriven dok je v1 ads-only
		shop.call("select_tab", tab, false)
		var scroll := shop.call("page_node", tab) as ScrollContainer
		scroll.scroll_vertical = 0
		await _wait(0.6)
		await _capture("shop_%s" % tab)

	# Loot ekran poslije runa (r1, r2, r3 sjeme) i poslije pada.
	await _clear()
	_gs.set("revive_used_this_run", false)
	_gs.call("finish_run", {"clover": 5, "daisy": 3, "tulip": 2, "sunflower": 1, "pumpkin": 1}, 24, false, 41.0)
	var loot := (load("res://scenes/ui/loot_screen.tscn") as PackedScene).instantiate()
	_svp.add_child(loot)
	await _wait(1.2)
	await _capture("loot")
	await _clear()
	_gs.set("revive_used_this_run", false)
	_gs.call("finish_run", {"clover": 4, "tulip": 2, "pumpkin": 1}, 12, true, 30.0)
	loot = (load("res://scenes/ui/loot_screen.tscn") as PackedScene).instantiate()
	_svp.add_child(loot)
	await _wait(1.2)
	await _capture("loot_pad")
	print("fix_tel8d2_capture OK")
	quit(0)

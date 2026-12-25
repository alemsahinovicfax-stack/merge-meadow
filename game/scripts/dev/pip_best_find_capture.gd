extends SceneTree

## Build 24 · § 12.5 (D7): slike za pod-plan docs/06-production/build-24/pip-polje.md — Pip poslije
## runa drži najbolje sjeme na Home polju (svijetla i tamna sezona), oblačić „Best find: …" na tap i
## Reduce motion. Uz svaku sliku 3× uvećanje oko Pipa (`_zoom`).
## Treba pravo crtanje (ne headless): prozor van ekrana, --audio-driver Dummy, APPDATA = kopija.
## PNG ide u $MM_OUT/<MM_TAG>_find_<slika>.png.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const ZOOM := 3.0

var _out := ""
var _tag := "shot"
var _gs: Node
var _hub: Node
var _stage: Node
var _field: Control
var _pip: Control


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	var path := _out.path_join("%s_find_%s.png" % [_tag, shot])
	root.get_texture().get_image().save_png(path)
	var keep := root.canvas_transform
	var r := _pip.get_global_rect()
	var c := r.get_center() + Vector2(0.0, -r.size.y * 0.25)
	var v := root.get_visible_rect().size * 0.5
	root.canvas_transform = Transform2D(0.0, Vector2(ZOOM, ZOOM), 0.0, v - c * ZOOM)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("%s_find_%s_zoom.png" % [_tag, shot]))
	root.canvas_transform = keep
	await process_frame
	print("captured %s" % path)


func _rarest(sid: String) -> String:
	var best := ""
	for t in SeedCatalog.types_for_season(sid):
		if best.is_empty() or SeedCatalog.rarity(t) > SeedCatalog.rarity(best):
			best = t
	return best


func _open(sid: String) -> void:
	_stage.call("close_season_field", false)
	await _frames(3)
	_gs.call("set_active_season", sid)
	_stage.call("open_season_field", sid, false)
	await _wait(1.6)
	_field = _stage.get_node("%SeasonField")
	_pip = _field.get("meadow_pip")


## Plijen kao poslije runa → Pip drži; pa stane (bez tajmera) i FSM ne ide dalje.
func _hold(sid: String, count: int) -> void:
	_gs.set("last_seed_bag", {_rarest(sid): count})
	_gs.call("deposit_loot_to_camp")
	_field.call("_restart_wander")
	var t0 := Time.get_ticks_msec()
	while _pip.call("held_seed_type") == "" and Time.get_ticks_msec() - t0 < 3000:
		await process_frame
	_field.set("_find_left", 9999.0)
	await _wait(0.4)


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_user_data_dir()
	_tag = OS.get_environment("MM_TAG") if not OS.get_environment("MM_TAG").is_empty() else "shot"
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("mark_tutorial_complete")
	_gs.set("reduce_motion", false)
	_gs.set("last_daily_chest_day", str(_gs.call("_today_key")))
	(_gs.get("seasons_domain").get("unlocked") as Array).append("lantern_meadow")
	var grown: Dictionary = _gs.get("crystal_stash_domain").get("grown")
	for sid in ["country_bloom", "lantern_meadow"]:
		var def = _gs.call("get_season_def", sid)
		for t in def.seed_type_ids:
			grown[str(t)] = 2
	_gs.call("set_active_season", "country_bloom")
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(2.5)
	_hub = current_scene
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _wait(0.6)
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_stage = host.get_node("Page_%d" % MetaHubPages.MAIN).get_node("%SeasonStage")
	await _open("country_bloom")
	await _hold("country_bloom", 3)
	await _shot("1_hold")
	# Tap na Pipa: oblačić „Best find: …", sjeme spremljeno, tap reakcija.
	_field.call("tap_at", _pip.get_global_rect().get_center() + Vector2(0.0, _pip.size.y * 0.15))
	await _wait(0.35)
	await _shot("2_tap_bubble")
	await _open("lantern_meadow")
	await _hold("lantern_meadow", 5)
	await _shot("3_hold_lantern")
	_gs.set("reduce_motion", true)
	await _open("country_bloom")
	await _hold("country_bloom", 2)
	await _shot("4_rm_hold")
	_gs.set("reduce_motion", false)
	quit(0)

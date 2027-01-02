extends SceneTree

## Dev (build 23 · G1 Daily Goals): slike pločice „Goals" i modala „Daily goals" na jednom omjeru.
## BEZ --headless (treba pravo crtanje), prozor van ekrana, bez zvuka, save na kopiji (APPDATA):
##   godot --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 --resolution 540x960
##         --path game -s res://scripts/dev/daily_goals_capture.gd
## PNG u $MM_OUT/<MM_TAG>_<stanje>.png (ili %TEMP%/mm_daily_goals).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SID := "country_bloom"

var _out := ""
var _tag := ""
var _gs: Node
var _home: Node


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _shot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("%s_%s.png" % [_tag, shot]))
	print("captured ", shot, " viewport ", root.get_visible_rect().size)


func _fixed(spec: Array) -> void:
	_gs.call("ensure_daily_goals")
	var dg: Object = _gs.get("daily_goals")
	var goals: Array = dg.get("goals")
	goals.clear()
	for e in spec:
		goals.append({"k": str(e[0]), "t": int(e[1]), "p": int(e[2]), "c": bool(e[3])})
	dg.set("bonus_claimed", false)


func _panel() -> Node:
	return _home.call("get_goals_panel")


func _reopen() -> void:
	_home.call("close_daily_goals", false)
	await _wait(0.2)
	_home.call("_open_daily_goals")
	await _wait(0.9)


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_environment("TEMP").path_join("mm_daily_goals")
	DirAccess.make_dir_recursive_absolute(_out)
	_tag = OS.get_environment("MM_TAG")
	if _tag.is_empty():
		_tag = "%dx%d" % [root.size.x, root.size.y]
	_gs = root.get_node("GameState")
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", SID)
	_gs.call("mark_tutorial_complete")
	_gs.set("wallet_coins", 1240)
	_gs.set("last_daily_chest_day", str(_gs.call("_today_key")))
	(_gs.get("daily_goals") as Object).call("reset")
	_fixed([["runs", 2, 2, false], ["run_coins", 80, 35, false], ["merge", 8, 0, false]])
	_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
	await _wait(2.5)
	var hub: Node = current_scene
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_home = host.get_node("Page_%d" % MetaHubPages.MAIN)
	var stage: Node = _home.get_node("%SeasonStage")
	stage.call("open_season_field", SID, false)
	await _wait(2.0)
	await _shot("1_home_tile")

	_home.call("_open_daily_goals")
	await _wait(1.0)
	await _shot("2_modal_ready")

	_panel().call("_on_claim", 0)
	await _wait(0.25)
	await _shot("3_claim_flight")
	await _wait(1.4)
	await _shot("4_modal_one_claimed")

	_fixed([["runs", 2, 2, true], ["run_coins", 80, 80, true], ["merge", 8, 8, true]])
	(_panel() as Object).call("sync")
	await _wait(0.4)
	await _shot("5_modal_bonus_ready")

	_panel().call("_on_claim", 3)
	await _wait(1.6)
	await _shot("6_modal_all_claimed")

	# Ponoć: jučer dva gotova, nepokupljena → novi dan, poruka „Added from yesterday".
	_fixed([["levels", 1, 1, false], ["harvest", 2, 2, false], ["combo", 1, 0, false]])
	(_gs.get("daily_goals") as Object).set("day", "2000-01-01")
	await _reopen()
	await _shot("7_modal_new_day_carry")

	# Sve vrste u jednom pogledu (najduži tekstovi).
	_fixed([["endless", 1, 0, false], ["run_seeds", 15, 9, false], ["sell", 3, 1, false]])
	await _reopen()
	await _shot("8_modal_kinds_a")
	_fixed([["levels", 2, 1, false], ["harvest", 3, 0, false], ["bloom", 2, 2, false]])
	await _reopen()
	await _shot("9_modal_kinds_b")
	_home.call("close_daily_goals", false)
	print("daily_goals_capture OK")
	quit(0)

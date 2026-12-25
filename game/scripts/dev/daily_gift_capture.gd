extends SceneTree

## Build 23 · G2 / G3 / G4 — slike dnevnih poklona za izvještaj (G2-G4-dnevni-pokloni.md):
##   1 Home polje: Pip drži mali dnevni poklon (lavanda kutija), tačka na tabu Home;
##   2 odmah poslije dodira na Pipa: binky, „A gift from Pip!", coin i sjeme lete do brojača;
##   3 Daily gift prozor: traka od 7 dana na danu 3;  4 isto na danu 7 (rijetko sjeme);
##   5 „Tomorrow: Day 4" (već otvoren, bez odbrojavanja);
##   6 Home polje: Pip čeka s poklonom za povratak (zlatna kutija);  7 prozor „Welcome back!";
##   + izrez Pipa s kutijom na 1:1 (daily i comeback) i Pip uz desni rub (oblačić prelazi lijevo).
## MM_VP = 1080x1920 (16x9, zadano) | 1080x2400 (20x9) | 1440x1920 (tab4x3).
## BEZ --headless (treba renderer), prozor van ekrana, APPDATA kopija, --audio-driver Dummy:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 64x64 -s res://scripts/dev/daily_gift_capture.gd
## PNG ide u $MM_OUT (zadano docs/06-production/build-23/G2-G4-dnevni-pokloni-slike, ne commita se).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SID := "country_bloom"

var _svp: SubViewport
var _out := ""
var _aspect := ""
var _gs: Node
var _backup := ""
var _hub: Node
var _menu: Node
var _stage: Node
var _field: Control


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(64, 64))
	DisplayServer.window_set_position(Vector2i(-12000, -12000))
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _capture(shot: String, crop: Rect2i = Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var img := _svp.get_texture().get_image()
	if crop.size.x > 0:
		img = img.get_region(crop.intersection(Rect2i(Vector2i.ZERO, img.get_size())))
	var path := _out.path_join("%s_%s.png" % [_aspect, shot])
	img.save_png(path)
	print("captured ", path)


## Izrez oko Pipa (kutija iznad glave) — koordinate SubViewporta.
func _pip_crop() -> Rect2i:
	var pip := _field.get("meadow_pip") as Control
	var r := pip.get_global_rect().grow_individual(120.0, 160.0, 200.0, 40.0)
	return Rect2i(r.position.floor(), r.size.ceil())


func _close_popup() -> void:
	var modal: Variant = _menu.get("reward_overlay")
	if modal != null and bool(modal.call("is_open")):
		modal.call("close", false)
	await _wait(0.4)


func _hold_pip() -> void:
	_field.call("_restart_wander")
	_field.call("_stop_wander")
	await _frames(3)


## Tačka na tijelu Pipa (sredina, malo ispod glave).
func _pip_point() -> Vector2:
	var r := (_field.get("meadow_pip") as Control).get_global_rect()
	return r.position + r.size * Vector2(0.5, 0.6)


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("res://").path_join("../docs/06-production/build-23/G2-G4-dnevni-pokloni-slike").simplify_path()
	DirAccess.make_dir_recursive_absolute(_out)
	_backup = CampSmokeUtil.backup_save()
	var vp := OS.get_environment("MM_VP")
	var vp_size := Vector2i(1080, 1920)
	_aspect = "16x9"
	if vp == "1080x2400":
		vp_size = Vector2i(1080, 2400)
		_aspect = "20x9"
	elif vp == "1440x1920":
		vp_size = Vector2i(1440, 1920)
		_aspect = "tab4x3"
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.set("reduce_motion", false)
	_gs.set("last_daily_chest_day", "")
	_gs.set("wallet_coins", 640)
	_gs.call("set_active_season", SID)
	var gift: Object = _gs.get("daily_gift")
	gift.call("reset")
	gift.set("step", 2)
	gift.set("last_seen_day", str(_gs.call("today_key")))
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
	_menu = host.get_node("Page_%d" % MetaHubPages.MAIN)
	_stage = _menu.get_node("%SeasonStage")
	_field = _stage.get_node("%SeasonField") as Control
	_menu.call("refresh_for_meta_hub")
	_hub.call("refresh_top_bar")
	_stage.call("show_season", SID, false)
	await _frames(3)
	_stage.call("open_season_field", SID, false)
	await _wait(1.5)

	# 1 — Pip drži mali poklon.
	_field.call("sync_pip_gift")
	await _hold_pip()
	await _wait(1.4)
	await _capture("1_field_pip_gift")
	await _capture("1b_pip_gift_crop", _pip_crop())
	# Pip uz desni rub polja: oblačić lijevo od glave (ne izlazi s ekrana, ne pokriva Looks).
	var pip := _field.get("meadow_pip") as Control
	var home_pos := pip.position
	pip.position.x = _field.size.x - pip.size.x * pip.scale.x - 12.0
	await _wait(0.4)
	await _capture("1c_pip_gift_right_edge", _pip_crop())
	pip.position = home_pos
	await _wait(0.4)

	# 2 — dodir na Pipa: binky, oblačić, rasipanje.
	_field.call("tap_at", _pip_point())
	await _wait(0.35)
	await _capture("2_pip_gift_given")
	await _wait(2.0)

	# 3 — sanduk, dan 3.
	_menu.call("_on_daily_chest_pressed")
	await _wait(1.6)
	await _capture("3_gift_day3")
	await _close_popup()

	# 5 — već otvoren: „Tomorrow: Day 4".
	_menu.call("_on_daily_chest_pressed")
	await _wait(0.9)
	await _capture("5_gift_tomorrow")
	await _close_popup()

	# 4 — dan 7.
	gift.set("step", 6)
	_gs.set("last_daily_chest_day", "")
	_menu.call("_refresh_chest_card")
	await _frames(4)
	_menu.call("_on_daily_chest_pressed")
	await _wait(1.6)
	await _capture("4_gift_day7")
	await _close_popup()

	# 6 — povratak poslije pauze: zlatna kutija.
	gift.set("last_seen_day", DailyGiftDomain.days_ago(str(_gs.call("today_key")), 5))
	gift.set("comeback_days", 0)
	_gs.call("pip_gift_kind")
	_field.call("sync_pip_gift")
	await _hold_pip()
	await _wait(1.4)
	await _capture("6_field_pip_comeback")
	await _capture("6b_pip_comeback_crop", _pip_crop())

	# 7 — dodir: greet, pa „Welcome back!".
	_field.call("tap_at", _pip_point())
	await _wait(0.5)
	await _capture("7a_pip_greet")
	await _wait(1.6)
	await _capture("7_welcome_back")
	await _close_popup()

	CampSmokeUtil.restore_save(self, _backup)
	print("daily_gift_capture OK")
	quit(0)

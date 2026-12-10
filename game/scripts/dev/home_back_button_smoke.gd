extends SceneTree

## FIX-TEL-7b (2026-12-09): Play dugme umjesto „disk ★3 + ‹ Back".
##  · aktivna sezona → „Play" otvara njeno polje;
##  · tuđa OTKLJUČANA → „Play" otvara polje TE sezone i ona postaje aktivna;
##  · zaključana Journey / nekupljena tema → „Back to <aktivna>", tap vraća karusel, polje
##    ostaje zatvoreno, aktivna se ne mijenja;
##  · ime svake sezone (i najduže) stane u dugme (font ≥ 44, bez „…").

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _backup := ""
var _failed := false


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("home_back_button_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _settle(stage: Node) -> void:
	for _i in 400:
		if bool(stage.call("is_busy")):
			await process_frame
		else:
			break
	await _frames(2)


## Pravi pritisak + puštanje na sredini dugmeta (kroz _gui_input, kao prst / miš).
func _tap(play: Control) -> void:
	var c := play.size * 0.5
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = c
		play.call("_gui_input", ev)
		await process_frame


func _run() -> void:
	var gs: Node = root.get_node("GameState")
	await process_frame
	gs.set("save_async_enabled", false)
	gs.set("skip_debug_season_unlock", true)
	gs.call("reset_seasons_to_s1")
	(gs.get("unlocked_seasons") as Array).append("frost_orchard")
	gs.set("tutorial_complete", true)
	gs.set("reduce_motion", true)
	gs.set("wallet_coins", 2400)
	gs.set("last_daily_chest_day", Time.get_date_string_from_system())
	gs.call("set_active_season", "country_bloom")

	var svp := SubViewport.new()
	svp.size = Vector2i(1080, 2400)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(svp)
	var hub: Node = (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	svp.add_child(hub)
	await _frames(30)
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(10)
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var home: Node = host.get_node("Page_%d" % MetaHubPages.MAIN)
	var stage: Control = home.get_node("%SeasonStage")
	var play: Control = stage.get_node("%PlayButton")
	stage.call("show_season", "country_bloom", false)
	await _frames(3)

	# --- 1 · aktivna: Play → polje ---
	if str(stage.call("play_action")) != "field" or str(play.get("mode")) != "play" or str(play.call("label_text")) != "Play":
		_fail("active season: button should say Play (got %s / %s)" % [stage.call("play_action"), play.call("label_text")])
	await _tap(play)
	await _settle(stage)
	if not bool(gs.get("home_season_field_open")) or str(gs.get("home_season_field_id")) != "country_bloom":
		_fail("active season: Play should open its field")
	stage.call("close_season_field", false)
	await _settle(stage)

	# --- 2 · tuđa otključana: Play → polje TE sezone, postaje aktivna ---
	stage.call("show_season", "frost_orchard", false)
	await _frames(3)
	if str(stage.call("play_action")) != "field" or str(play.get("mode")) != "play":
		_fail("unlocked other season: button should be a plain Play, got %s / %s" % [stage.call("play_action"), play.get("mode")])
	if str(home.call("home_play_action")) != "field":
		_fail("unlocked other season: MainMenu should read 'field', got %s" % home.call("home_play_action"))
	if not bool(stage.call("shows_play_hint")):
		_fail("unlocked other season: the Play hint may show (the button says Play)")
	await _tap(play)
	await _settle(stage)
	if not bool(gs.get("home_season_field_open")) or str(gs.get("home_season_field_id")) != "frost_orchard":
		_fail("unlocked other season: Play should open Frost Orchard's field (open %s, id %s)" % [gs.get("home_season_field_open"), gs.get("home_season_field_id")])
	if str(gs.get("active_season_id")) != "frost_orchard":
		_fail("unlocked other season: it should become the active season, got %s" % gs.get("active_season_id"))
	stage.call("close_season_field", false)
	await _settle(stage)
	gs.call("set_active_season", "country_bloom")
	stage.call("show_season", "country_bloom", false)
	await _frames(3)

	# --- 3 · zaključana Journey: „Back to Country Bloom" ---
	stage.call("show_season", "lantern_meadow", false)
	await _frames(3)
	if str(stage.call("play_action")) != "back" or str(play.get("mode")) != "back":
		_fail("locked season: button should be Back, got %s / %s" % [stage.call("play_action"), play.get("mode")])
	if str(play.call("label_text")) != "Back to Country Bloom":
		_fail("locked season: label should be 'Back to Country Bloom', got '%s'" % play.call("label_text"))
	if bool(stage.call("shows_play_hint")):
		_fail("locked season: no 'Tap Play' hint over a Back button")
	await _tap(play)
	await _settle(stage)
	if str(stage.call("viewed_id")) != "country_bloom" or bool(gs.get("home_season_field_open")):
		_fail("locked season: Back should show Country Bloom without opening (viewed %s)" % stage.call("viewed_id"))
	if str(gs.get("active_season_id")) != "country_bloom":
		_fail("locked season: Back must not change the active season")
	if str(play.get("mode")) != "play":
		_fail("back on the active season: button should say Play again")

	# --- 4 · nekupljena tema: „Back to Country Bloom" ---
	stage.call("show_season", "moonlit_warren", false)
	await _frames(3)
	if str(stage.call("viewed_id")) != "moonlit_warren":
		_fail("could not show the Moonlit Warren theme")
	elif str(stage.call("card_status")) != "buy":
		_fail("Moonlit Warren should be an unbought theme, got %s" % stage.call("card_status"))
	else:
		if str(play.get("mode")) != "back" or str(play.call("label_text")) != "Back to Country Bloom":
			_fail("unbought theme: label should be 'Back to Country Bloom', got '%s'" % play.call("label_text"))
		await _tap(play)
		await _settle(stage)
		if str(stage.call("viewed_id")) != "country_bloom" or str(stage.call("current_tab")) != "free":
			_fail("unbought theme: Back should return to Country Bloom on the Journey tab")
		if bool(gs.get("home_season_field_open")):
			_fail("unbought theme: Back must not open a field")

	# --- 5 · ime svake sezone stane u dugme ---
	var catalog: GDScript = load("res://scripts/seasons/season_catalog.gd")
	var longest := ""
	for def in catalog.call("all_defs"):
		var nm := str(def.get("display_name"))
		if nm.length() > longest.length():
			longest = nm
		play.call("set_mode", "back", Color.WHITE, nm)
		var lab: Array = play.call("back_label", nm, play.call("back_name_max_w"))
		if not bool(play.call("back_name_fits")):
			_fail("'%s' does not fit the Back button" % nm)
		if str(lab[1]).ends_with("…") or float(lab[0]) < 44.0:
			_fail("'%s' should fit at ≥ 44 px without '…' (got %.0f px '%s')" % [nm, float(lab[0]), lab[1]])
	print("  longest season name: '%s'" % longest)
	# Predugo ime (budući sadržaj): skrati se s „…" i i dalje stane.
	var silly := "The Very Long Enchanted Moonlight Garden"
	play.call("set_mode", "back", Color.WHITE, silly)
	if not bool(play.call("back_name_fits")) or not str(play.call("label_text")).ends_with("…"):
		_fail("an over-long name should be cut with '…' and still fit (got '%s')" % play.call("label_text"))
	stage.call("refresh")
	await _frames(2)

	svp.queue_free()
	await _frames(3)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("home_back_button_smoke FAILED")
		quit(1)
		return
	print("home_back_button_smoke OK")
	quit(0)

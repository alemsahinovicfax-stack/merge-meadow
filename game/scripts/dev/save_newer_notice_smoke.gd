extends SceneTree

## Build 23 (b): save iz NOVIJE verzije igre (Auto Backup s drugog telefona, vraćena starija
## verzija) ova igra ne smije prepisati — ne zna njena nova polja i obrisala bi ih.
##  1. Živi save s "build" većim od našeg version codea → učita se (coini, tutorijal), ali
##     save_player_save / odgođeni save / flush NE pišu: fajl ostaje isti bajt za bajt, bez .bak / .tmp.
##  2. Hub pokaže poruku „Update the game" (tekst, Update, OK); vodič čeka dok je otvorena.
##  3. Update → Play stranica (na desktopu web link) i poruka se zatvori; drugi hub je ne pokaže opet.
##  4. Igranje (coini, sezona, prelazak scena) i dalje ne mijenja fajl.
##  5. Isto za veći SAVE_VERSION; naš ili stariji build (i stari save bez "build") snima normalno.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const LIVE := "user://player_save.json"
const BAK := "user://player_save.json.bak"
const TMP := "user://player_save.json.tmp"
const TEXT := "Your progress is from a newer version of Merge Meadow. Update to keep playing. Until then, nothing new is saved."
const PLAY_WEB := "https://play.google.com/store/apps/details?id=com.mergemeadow.game"

var _backup := ""
var _failed := false
var _gs: Node
var _opened: Array[String] = []


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("save_newer_notice_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _open_hub() -> Node:
	_gs.set("meta_hub_pending_page", MetaHubPages.MAIN)
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 30000:
		await process_frame
		var hub := current_scene
		if hub != null and hub.is_node_ready() and hub.is_in_group("meta_hub"):
			await _frames(4)
			return hub
	return current_scene


## Save kao pravi (preko _build_save_text) s datim izmjenama ključeva.
func _save_text(coins: int, extra: Dictionary) -> String:
	var before := int(_gs.get("wallet_coins"))
	# Dok je učitan noviji save, _build_save_text namjerno vraća "" — za pravljenje fajla ga isključi.
	var was_newer := bool(_gs.get("save_from_newer"))
	_gs.set("save_from_newer", false)
	_gs.set("wallet_coins", coins)
	var parsed: Dictionary = JSON.parse_string(str(_gs.call("_build_save_text")))
	_gs.set("wallet_coins", before)
	_gs.set("save_from_newer", was_newer)
	parsed.merge(extra, true)
	return JSON.stringify(parsed)


func _fresh(text: String) -> void:
	for p in [LIVE, BAK, TMP]:
		_remove(p)
	_write(LIVE, text)
	_gs.set("save_newer_notice_seen", false)
	_gs.set("_save_soon_pending", false)
	_gs.call("load_player_save")


func _assert_untouched(text: String, step: String) -> void:
	if FileAccess.get_file_as_string(LIVE) != text:
		_fail("%s: newer save must stay byte for byte" % step)
	if FileAccess.file_exists(BAK) or FileAccess.file_exists(TMP):
		_fail("%s: nothing may be written next to a newer save (.bak / .tmp)" % step)


func _run() -> void:
	await _frames(2)
	_gs = root.get_node("GameState")
	_gs.set("save_async_enabled", false)
	var own := int(ProjectSettings.get_setting("application/config/version_code", 0))
	if own <= 0:
		_fail("project.godot needs application/config/version_code")
	var save_version := int(_gs.get("SAVE_VERSION"))

	# 1) Noviji build: učita, ne piše.
	var newer := _save_text(4321, {"build": own + 1, "tutorial_complete": true, "future_field": {"daily_goals": [1, 2, 3]}})
	_fresh(newer)
	if not bool(_gs.get("save_from_newer")):
		_fail("1: save with build %d > %d must be marked newer" % [own + 1, own])
	if int(_gs.get("save_newer_build")) != own + 1:
		_fail("1: save_newer_build must be %d" % (own + 1))
	if int(_gs.get("wallet_coins")) != 4321:
		_fail("1: newer save must still load (coins %d)" % int(_gs.get("wallet_coins")))
	_gs.set("wallet_coins", 9999)
	_gs.call("save_player_save")
	_gs.call("save_player_save_soon")
	await create_timer(0.8).timeout
	_gs.call("flush_save_soon")
	_assert_untouched(newer, "1 save")

	# 2) Hub pokaže poruku.
	var hub := await _open_hub()
	var modal := hub.get_node_or_null("SaveNewerNotice") as Control
	if modal == null or not modal.visible:
		_fail("2: hub must show the SaveNewerNotice modal")
	else:
		var lab := modal.find_child("SaveNewerText", true, false) as Label
		if lab == null or lab.text != TEXT:
			_fail("2: notice text must be '%s'" % TEXT)
		elif lab.get_line_count() > 4:
			_fail("2: notice text must fit in 4 lines, got %d" % lab.get_line_count())
		if str(modal.get("title")) != "Update the game":
			_fail("2: title must be 'Update the game', got '%s'" % str(modal.get("title")))
		if not bool(hub.call("is_notice_open")):
			_fail("2: is_notice_open must be true (guide waits)")
		if modal.find_child("SaveNewerOk", true, false) == null:
			_fail("2: notice needs an OK button")
		var update := modal.find_child("SaveNewerUpdate", true, false)
		if update == null:
			_fail("2: notice needs an Update button")
		else:
			# 3) Update → Play stranica, poruka se zatvori.
			hub.set("link_opener", func(uri: String) -> int:
				_opened.append(uri)
				return OK)
			update.emit_signal("clicked")
			await _frames(30)
			if _opened != [PLAY_WEB]:
				_fail("3: Update must open the Play page (web off Android), opened %s" % str(_opened))
			if hub.get_node_or_null("SaveNewerNotice") != null:
				_fail("3: notice must close after Update")
	_assert_untouched(newer, "2 hub")
	var hub2 := await _open_hub()
	if hub2.get_node_or_null("SaveNewerNotice") != null:
		_fail("3: notice must show once per launch")

	# 4) Igranje i dalje ne piše.
	_gs.set("wallet_coins", 12)
	_gs.call("set_active_season", str(_gs.get("active_season_id")))
	_gs.call("save_player_save_soon")
	await create_timer(0.8).timeout
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _frames(10)
	_assert_untouched(newer, "4 play")

	# 5) Veći SAVE_VERSION je isto noviji.
	var newer_v := _save_text(77, {"version": save_version + 1, "build": own})
	_fresh(newer_v)
	if not bool(_gs.get("save_from_newer")):
		_fail("5: save v%d > v%d must be marked newer" % [save_version + 1, save_version])
	_gs.call("save_player_save")
	_assert_untouched(newer_v, "5 save version")

	# 5b) Isti build, stariji build i stari save bez "build" snimaju normalno (i upišu naš build).
	for case in [{"build": own}, {"build": own - 1}, {}]:
		var text := _save_text(55, case)
		if case.is_empty():
			var d: Dictionary = JSON.parse_string(text)
			d.erase("build")
			text = JSON.stringify(d)
		_fresh(text)
		if bool(_gs.get("save_from_newer")):
			_fail("5b: %s must not be newer" % str(case))
		_gs.set("wallet_coins", 56)
		_gs.call("save_player_save")
		var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIVE))
		if not saved is Dictionary or int((saved as Dictionary).get("wallet_coins", 0)) != 56:
			_fail("5b: %s must save normally" % str(case))
		elif int((saved as Dictionary).get("build", 0)) != own:
			_fail("5b: save must carry build %d" % own)
	var hub3 := await _open_hub()
	if hub3.get_node_or_null("SaveNewerNotice") != null:
		_fail("5b: normal save must not show the notice")

	for p in [BAK, TMP]:
		_remove(p)
	_gs.set("save_newer_notice_seen", false)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("save_newer_notice_smoke FAILED")
		quit(1)
		return
	print("save_newer_notice_smoke OK")
	quit(0)

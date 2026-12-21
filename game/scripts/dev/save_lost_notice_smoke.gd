extends SceneTree

## Build 21 (P2, 10f3, pitanje 11): nečitljiv save više ne šuti.
##  1. Živi fajl i .bak nečitljivi → oba sklonjena u player_save.corrupt-<unix>*.json (bajtovi
##     sačuvani), igra kreće ispočetka i SNIMA, save_lost_notice = true (i u saveu).
##  2. Hub pokaže modal „Sorry!" s tekstom iz pitanja 11 i dugmetom OK; vodič čeka dok je otvoren.
##  3. OK → modal nestane, ključ false (i na disku); novi hub ga ne pokaže opet.
##  4. Živi fajl fali, .tmp ispravan → napredak iz .tmp, bez poruke.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const LIVE := "user://player_save.json"
const BAK := "user://player_save.json.bak"
const TMP := "user://player_save.json.tmp"
const TEXT := "Your saved progress couldn't be read, so a new game was started. Sorry about that!"

var _backup := ""
var _failed := false
var _gs: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("save_lost_notice_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _corrupt_files() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("player_save.corrupt-"):
			out.append(f)
	return out


func _cleanup_corrupt() -> void:
	for f in _corrupt_files():
		DirAccess.remove_absolute("user://" + f)


func _open_hub() -> Node:
	_gs.set("meta_hub_pending_page", MetaHubPages.MAIN)
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _frames(20)
	return current_scene


func _run() -> void:
	await _frames(2)
	_gs = root.get_node("GameState")
	_gs.set("save_async_enabled", false)
	_cleanup_corrupt()

	# 1) Sve nečitljivo.
	_write(LIVE, "{\"version\": 3, \"wallet_co")
	_write(BAK, "garbage")
	if FileAccess.file_exists(TMP):
		DirAccess.remove_absolute(TMP)
	_gs.call("load_player_save")
	if bool(_gs.get("_save_unreadable")):
		_fail("unreadable save must be moved aside, not block saving")
	if not bool(_gs.call("has_save_lost_notice")):
		_fail("save_lost_notice must be set after quarantine")
	var moved := _corrupt_files()
	if moved.size() != 2:
		_fail("expected 2 corrupt-* files (live + bak), got %s" % str(moved))
	for f in moved:
		var body := FileAccess.get_file_as_string("user://" + f)
		var want := "garbage" if f.ends_with(".bak.json") else "{\"version\": 3, \"wallet_co"
		if body != want:
			_fail("%s must keep the original bytes" % f)
	if FileAccess.file_exists(LIVE) or FileAccess.file_exists(BAK):
		_fail("unreadable files must be renamed, not left in place")
	_gs.set("tutorial_complete", true)
	_gs.call("save_player_save")
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIVE))
	if not saved is Dictionary or not bool((saved as Dictionary).get("save_lost_notice", false)):
		_fail("new game must save again and keep save_lost_notice until shown")

	# 2) Hub pokaže poruku.
	var hub := await _open_hub()
	var modal := hub.get_node_or_null("SaveLostNotice") as Control
	if modal == null or not modal.visible:
		_fail("hub must show the SaveLostNotice modal")
	else:
		var lab := modal.find_child("SaveLostText", true, false) as Label
		if lab == null or lab.text != TEXT:
			_fail("notice text must be '%s'" % TEXT)
		if not bool(hub.call("is_notice_open")):
			_fail("is_notice_open must be true (guide waits)")
		var title := str(modal.get("title"))
		if title != "Sorry!":
			_fail("notice title must be 'Sorry!', got '%s'" % title)
		var ok := modal.find_child("SaveLostOk", true, false)
		if ok == null:
			_fail("notice needs an OK button")
		# 3) OK.
		hub.call("close_save_lost_notice")
		await _frames(30)
		if hub.get_node_or_null("SaveLostNotice") != null:
			_fail("notice must be gone after OK")
		if bool(_gs.call("has_save_lost_notice")):
			_fail("save_lost_notice must clear after OK")
		_gs.call("save_player_save")
		var after: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIVE))
		if after is Dictionary and bool((after as Dictionary).get("save_lost_notice", true)):
			_fail("cleared notice must be saved as false")
	var hub2 := await _open_hub()
	if hub2.get_node_or_null("SaveLostNotice") != null:
		_fail("notice must show only once")

	# 4) .tmp spašava napredak kad živi fajl fali.
	_gs.set("wallet_coins", 3131)
	var good := str(_gs.call("_build_save_text"))
	DirAccess.remove_absolute(LIVE)
	if FileAccess.file_exists(BAK):
		DirAccess.remove_absolute(BAK)
	_write(TMP, good)
	_gs.set("wallet_coins", 0)
	_gs.call("load_player_save")
	if int(_gs.get("wallet_coins")) != 3131:
		_fail("missing live save must load .tmp (coins %d)" % int(_gs.get("wallet_coins")))
	if bool(_gs.call("has_save_lost_notice")):
		_fail("loading .tmp is not a lost save")
	if not FileAccess.file_exists(LIVE):
		_fail(".tmp must become the live file")

	_cleanup_corrupt()
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _frames(2)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("save_lost_notice_smoke FAILED")
		quit(1)
		return
	print("save_lost_notice_smoke OK")
	quit(0)

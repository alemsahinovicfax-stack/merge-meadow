extends SceneTree

## Build 21 (P3, 10a): Home polje raste samo od PRAVIH runova.
##  Run vrijedi za polje ako je pređen level ili je Endless trajao 2+ min; najviše jednom po runu
##  (i kroz Revive, kad run prvi put ispuni uslov). Pad, „Quit to Camp" i kratki Endless se ne broje
##  (exploit: pad → Retry → pad = cvijet za par sekundi). Mjehurić i plijen poslije pada to kažu.

const SID := "country_bloom"

var _backup := ""
var _failed := false
var _gs: Node
var _fh: RefCounted


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("field_run_gate_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _runs() -> int:
	return int(_fh.get("runs_total"))


## Jedan run od početka: begin → finish. Vraća koliko je koraka polje dobilo.
func _run_once(failed: bool, elapsed: float, endless: bool) -> int:
	var r0 := _runs()
	if endless:
		_gs.call("begin_endless_run")
	else:
		_gs.call("begin_campaign_run")
	_gs.call("finish_run", {"clover": 1}, 2, failed, elapsed, 0)
	return _runs() - r0


## Pad pa Revive pa drugi kraj (isti run). Vraća ukupan broj koraka.
func _run_with_revive(endless: bool, first: float, second: float, second_failed: bool) -> int:
	var r0 := _runs()
	if endless:
		_gs.call("begin_endless_run")
	else:
		_gs.call("begin_campaign_run")
	_gs.call("finish_run", {"clover": 1}, 2, true, first, 0)
	if not bool(_gs.call("_apply_revive_clawback")):
		_fail("revive clawback refused")
	_gs.call("finish_run", {"clover": 2}, 4, second_failed, second, 0)
	return _runs() - r0


func _expect(got: int, want: int, what: String) -> void:
	if got != want:
		_fail("%s: field grew %d step(s), want %d" % [what, got, want])


func _note_shown(failed: bool, endless: bool) -> bool:
	_gs.set("run_is_endless", endless)
	_gs.call("begin_fresh_run")
	_gs.call("finish_run", {"clover": 2}, 20, failed, 30.0, 0)
	change_scene_to_file("res://scenes/ui/loot_screen.tscn")
	await _frames(10)
	var note := current_scene.find_child("FieldGrowNote", true, false) as Label
	if note != null and note.text != "Fields grow only from cleared levels":
		_fail("loot note text '%s'" % note.text)
	return note != null and note.visible


func _run() -> void:
	await _frames(2)
	_gs = root.get_node("GameState")
	_gs.set("save_async_enabled", false)
	_gs.set("tutorial_complete", true)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("reduce_motion", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", SID)
	_fh = _gs.get("field_harvest") as RefCounted
	(_gs.get("level_path_domain") as RefCounted).call("set_level", SID, 3)

	# Exploit: 5 padova na prvoj prepreci (Retry → pad …).
	var total := 0
	for _i in 5:
		total += _run_once(true, 3.0, false)
	_expect(total, 0, "5 falls on the first obstacle")
	_expect(_run_once(false, 72.0, false), 1, "cleared level")
	_expect(_run_once(true, 40.0, false), 0, "Quit to Camp in a level")
	_expect(_run_once(true, 119.0, true), 0, "Endless 119 s")
	_expect(_run_once(true, 121.0, true), 1, "Endless 121 s")
	_expect(_run_once(true, 130.0, true), 1, "Endless quit from pause at 130 s")
	_expect(_run_with_revive(false, 30.0, 70.0, false), 1, "fall 30 s + Revive + clear")
	_expect(_run_with_revive(false, 30.0, 50.0, true), 0, "fall + Revive + fall")
	_expect(_run_with_revive(true, 90.0, 140.0, true), 1, "Endless fall 90 s + Revive + end 140 s")
	_expect(_run_with_revive(true, 130.0, 200.0, true), 1, "Endless fall 130 s + Revive + end 200 s")
	# Retry poslije pada = novi run; sam pad i dalje ništa.
	_expect(_run_once(true, 10.0, false), 0, "Retry after a fall")

	# Sat i dalje radi: 2 h = 1 korak.
	var now := int(_gs.call("field_now"))
	_fh.set("picked", {})
	_fh.call("pick", SID, 0, 1, now)
	if int(_fh.call("steps", SID, 0, now + 7200)) != 1:
		_fail("2 h must still grow one step")

	# Mjehurić izdanka.
	var txt := str(_gs.call("field_regrow_text", SID, 0))
	if not txt.begins_with("Blooms after 2 cleared levels · or "):
		_fail("sprout bubble '%s'" % txt)
	_run_once(false, 72.0, false)
	txt = str(_gs.call("field_regrow_text", SID, 0))
	if not txt.begins_with("Blooms after 1 cleared level · or "):
		_fail("sprout bubble (1 left) '%s'" % txt)

	# Plijen poslije pada u levelu: linija samo kad izdanak čeka.
	if not await _note_shown(true, false):
		_fail("a fall with a growing sprout must show 'Fields grow only from cleared levels'")
	if await _note_shown(false, false):
		_fail("a cleared level must not show the field note")
	if await _note_shown(true, true):
		_fail("an Endless end must not show the field note")
	_fh.set("picked", {})
	if await _note_shown(true, false):
		_fail("no sprout → no field note")

	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _frames(2)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("field_run_gate_smoke FAILED")
		quit(1)
		return
	print("field_run_gate_smoke OK")
	quit(0)

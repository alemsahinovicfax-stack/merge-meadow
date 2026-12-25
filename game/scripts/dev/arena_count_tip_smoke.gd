extends SceneTree

## Build 24 · C8 — tap na pilulu zaliha iznad korpe objasni limit, PRAVI InputEventScreenTouch.
##   1  iznad kapije, više od 200 spremnih: „Up to 200 seeds per round. 1,240 more wait in your bag.“
##      Oblačić stoji 3 s, iznad pilule, na ekranu; tap ništa ne sipa i ne otvara modal.
##   2  iznad kapije, sve staje u rundu: „Up to 200 seeds per round.“
##   3  ispod kapije: „The Arena opens at 50 seeds. You have 36.“ (modal kapije se ne otvara)
##   4  tap na korpu i dalje sipa; runda krene → pilula i oblačić nestanu.
## Pokretanje: godot --headless --path game -s res://scripts/dev/arena_count_tip_smoke.gd

const ARENA := "res://scenes/camp/merge_arena.tscn"

var _backup := ""
var _failed := false
var _gs: Node
var _arena: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("arena_count_tip_smoke: %s" % msg)


func _check(ok: bool, msg: String) -> bool:
	if not ok:
		_fail(msg)
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _tap(pos: Vector2) -> void:
	_touch(pos, true)
	await _frames(1)
	_touch(pos, false)
	await _frames(2)


func _pill() -> Control:
	return _arena.get("_gate_count") as Control


func _bubble() -> Control:
	return _arena.call("get_count_tip") as Control


func _tip_text() -> String:
	var b := _bubble()
	return str(b.call("get_text")) if b != null else ""


func _set_bag(bag: Dictionary) -> void:
	_gs.set("seed_bag", bag)
	_arena.call("_refresh_bag")
	await _frames(2)


func _finish() -> void:
	_arena.call("_clear_field_chips")
	_arena.set("_chip_data", {})
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("arena_count_tip_smoke FAILED")
		quit(1)
		return
	print("arena_count_tip_smoke OK")
	quit(0)


func _run() -> void:
	_gs = get_root().get_node_or_null("GameState")
	_gs.set("_debug_leftover_bag_applied", true)
	_gs.set("tutorial_complete", true)
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.set("seed_bag", {"clover": 800, "daisy": 640})
	if change_scene_to_file(ARENA) != OK:
		_fail("arena did not load")
		quit(1)
		return
	await _frames(16)
	_arena = current_scene
	if _arena == null or not _arena.has_method("get_count_tip"):
		_fail("Arena without the count tip")
		_finish()
		return
	await _case_above_cap()
	await _case_above_gate_fits()
	await _case_below_gate()
	await _case_bag_still_pours()
	_finish()


func _case_above_cap() -> void:
	await _set_bag({"clover": 800, "daisy": 640})
	_check(str(_arena.call("get_gate_text")) == "200 / 200", "1: pill reads 200 / 200 (got '%s')" % str(_arena.call("get_gate_text")))
	var pill := _pill()
	_check(pill.mouse_filter == Control.MOUSE_FILTER_STOP, "1: the pill takes touches")
	var bag_before := int(_gs.call("sum_seed_bag_only"))
	await _tap(pill.get_global_rect().get_center())
	var want := "Up to 200 seeds per round. 1,240 more wait in your bag."
	_check(_tip_text() == want, "1: tip text '%s' (want '%s')" % [_tip_text(), want])
	var b := _bubble()
	if b == null or not b.visible:
		_fail("1: tip bubble not shown")
		return
	var timer := b.get("_timer") as Timer
	_check(timer != null and timer.time_left > 2.5 and timer.wait_time >= 2.99, "1: tip stays about 3 s (left %s)" % str(timer.time_left if timer else -1.0))
	var r := b.get_global_rect()
	var pr := pill.get_global_rect()
	var vp := root.get_visible_rect()
	_check(r.end.y <= pr.position.y + 1.0, "1: tip sits above the pill (%s vs %s)" % [str(r), str(pr)])
	_check(r.position.x >= vp.position.x - 0.5 and r.end.x <= vp.end.x + 0.5, "1: tip fits on the screen (%s in %s)" % [str(r), str(vp)])
	_check(b.z_index > pill.z_index, "1: tip drawn over the pill")
	_check(not bool(_arena.call("is_session_open")) and (_arena.get("_chips") as Array).is_empty(), "1: tap on the pill pours nothing")
	_check(int(_gs.call("sum_seed_bag_only")) == bag_before, "1: the bag is untouched")
	var modal: Node = _arena.get("need_more_overlay")
	_check(modal == null or not bool(modal.call("is_open")), "1: no modal opens")


func _case_above_gate_fits() -> void:
	await _set_bag({"clover": 80, "daisy": 40})
	await _tap(_pill().get_global_rect().get_center())
	_check(_tip_text() == "Up to 200 seeds per round.", "2: tip text '%s'" % _tip_text())


func _case_below_gate() -> void:
	await _set_bag({"clover": 24, "daisy": 12})
	_check(str(_arena.call("get_gate_text")) == "36 / 50", "3: pill reads 36 / 50")
	await _tap(_pill().get_global_rect().get_center())
	_check(_tip_text() == "The Arena opens at 50 seeds. You have 36.", "3: tip text '%s'" % _tip_text())
	var modal: Node = _arena.get("need_more_overlay")
	_check(modal == null or not bool(modal.call("is_open")), "3: the gate modal does not open from the pill")
	_check(not bool(_arena.call("is_session_open")), "3: no round starts")


func _case_bag_still_pours() -> void:
	await _set_bag({"clover": 800, "daisy": 640})
	await _tap(_pill().get_global_rect().get_center())
	_check(_bubble() != null and _bubble().visible, "4: tip shown before the round")
	var bag := _arena.get("_seed_bag") as Control
	await _tap(bag.get_global_rect().get_center() + Vector2(0, 40))
	await _frames(4)
	_check(bool(_arena.call("is_session_open")), "4: a tap on the basket still pours")
	_check(not _pill().visible, "4: the pill hides when the round starts")
	_check(_bubble() == null or not _bubble().visible, "4: the tip hides with the pill")

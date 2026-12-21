extends SceneTree

## Dugme za novi run na kraju runa (vlasnik 2026-12-17):
##  pređen level (ne zadnji) → „Next level"; pređen level 25 → „Play again" (put završen; Play
##  ponovo igra 25), i svaki sljedeći pređeni run na završenom putu → „Play again"; pad → „Retry";
##  Endless → „Retry"; tutorijal run → „Continue". Natpis staje u dugme pored „To Camp".

const LEVEL_PATH := preload("res://scripts/economy/level_path.gd")

var _backup := ""
var _failed := false
var _gs: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("loot_next_level_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Kraj runa + Loot ekran; vraća [natpis, dugme].
func _finish(failed: bool, endless: bool = false) -> Array:
	_gs.set("run_is_endless", endless)
	_gs.call("finish_run", {"clover": 2}, 20, failed, 90.0, 0)
	change_scene_to_file("res://scenes/ui/loot_screen.tscn")
	await _frames(10)
	var loot := current_scene
	var btn = loot.get("retry_button")
	return [str(loot.call("get_run_again_label")), btn]


func _fits(btn: Variant, label: String) -> void:
	if btn == null:
		_fail("loot screen has no retry button")
		return
	if str(btn.label) != label:
		_fail("button shows '%s', label is '%s'" % [str(btn.label), label])
	var need := float(btn.call("content_width")) + 2.0 * 24.0
	if need > float(btn.size.x):
		_fail("'%s' does not fit its button (%.0f px needed, %.0f px wide)" % [label, need, float(btn.size.x)])


func _run() -> void:
	await _frames(2)
	_gs = root.get_node("GameState")
	_gs.set("tutorial_complete", true)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("reduce_motion", false)
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", "country_bloom")
	var lp = _gs.get("level_path_domain")
	var sid := "country_bloom"

	# Level 7 pređen → na 8: „Next level".
	lp.set_level(sid, 7)
	var r := await _finish(false)
	if int(lp.level_of(sid)) != 8:
		_fail("a won level 7 moves the path to 8 (is %d)" % int(lp.level_of(sid)))
	if r[0] != UiPopups.S_NEXT_LEVEL:
		_fail("won level 7 → '%s', want '%s'" % [r[0], UiPopups.S_NEXT_LEVEL])
	_fits(r[1], r[0])

	# Level 24 pređen → 25 još nije pređen: „Next level".
	lp.set_level(sid, 24)
	r = await _finish(false)
	if r[0] != UiPopups.S_NEXT_LEVEL:
		_fail("won level 24 → '%s'" % r[0])

	# Level 25 (zadnji) pređen → put završen: „Play again".
	lp.set_level(sid, LEVEL_PATH.LEVELS)
	r = await _finish(false)
	if not bool(lp.is_complete(sid)):
		_fail("winning level 25 completes the path")
	if r[0] != UiPopups.S_PLAY_AGAIN:
		_fail("won the last level → '%s', want '%s'" % [r[0], UiPopups.S_PLAY_AGAIN])
	_fits(r[1], r[0])

	# Na završenom putu Play ponovo igra 25 → i dalje „Play again".
	r = await _finish(false)
	if r[0] != UiPopups.S_PLAY_AGAIN:
		_fail("a replay on a completed path → '%s'" % r[0])

	# Pad → „Retry"; Endless → „Retry".
	lp.set_level(sid, 10)
	r = await _finish(true)
	if r[0] != UiPopups.S_RETRY:
		_fail("a failed run → '%s'" % r[0])
	r = await _finish(false, true)
	if r[0] != UiPopups.S_RETRY:
		_fail("an Endless run → '%s'" % r[0])

	# Build 21 (10i): prvi run je Level 1 — pređen → „Next level" (nema više „Continue").
	_gs.set("run_is_endless", false)
	_gs.set("last_run_endless", false)
	_gs.set("last_failed", false)
	_gs.set("tutorial_complete", false)
	var loot := current_scene
	if str(loot.call("get_run_again_label")) != UiPopups.S_NEXT_LEVEL:
		_fail("first run cleared → '%s' (want Next level)" % str(loot.call("get_run_again_label")))
	_gs.set("tutorial_complete", true)

	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("loot_next_level_smoke FAILED")
		quit(1)
		return
	print("loot_next_level_smoke OK")
	quit(0)

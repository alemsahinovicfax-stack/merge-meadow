## F3 (FPS b24, grana claude/fps-f3-wardrobe-save): zatvaranje Ormara snima odgođeno (0,5 s, kao
## otvaranje polja u F2), a izlaz i pauza snimaju odmah — odjeća se ne gubi ni kad igrač izađe
## odmah poslije zatvaranja. Promjena ekrana ide kroz GameState.go_to_scene (isti flush).
extends "res://test/unit/game_state_test_base.gd"

const SKIN := "pip_blossom"

var _owned_before: Dictionary = {}
var _equipped_before: Dictionary = {}
var _seen_before: int = 0


func before_each() -> void:
	super.before_each()
	var cos: Object = _gs.cosmetics
	_owned_before = (cos.get("owned") as Dictionary).duplicate()
	_equipped_before = (cos.get("equipped") as Dictionary).duplicate()
	_seen_before = int(cos.get("wardrobe_seen"))
	_gs.flush_save_soon()
	var owned: Dictionary = cos.get("owned")
	owned[SKIN] = true
	(cos.get("equipped") as Dictionary).erase("pip_skin")
	# Na disku: odjeća bez skina, a GameState zna da je to njegov fajl (hash).
	_gs.save_player_save()


func after_each() -> void:
	_gs._save_soon_pending = false
	var cos: Object = _gs.cosmetics
	cos.set("owned", _owned_before)
	cos.set("equipped", _equipped_before)
	cos.set("wardrobe_seen", _seen_before)
	super.after_each()


func _disk_skin() -> String:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLAYER_SAVE_PATH))
	if not (parsed is Dictionary):
		return "?"
	var eq: Variant = (parsed as Dictionary).get("equipped_cosmetics", {})
	return str((eq as Dictionary).get("pip_skin", "")) if eq is Dictionary else "?"


## Isto što tap u Ormaru radi (redizajn 2027-01: obuci odmah; „viđeno" na zatvaranju).
func _close_wardrobe_with_skin() -> Array:
	var changed: Array = _gs.apply_wardrobe({"pip_skin": SKIN})
	_gs.cosmetics.mark_wardrobe_seen()
	return changed


func test_close_does_not_write_in_its_frame() -> void:
	assert_eq(_close_wardrobe_with_skin(), ["pip_skin"])
	assert_true(_gs._save_soon_pending, "save is scheduled")
	assert_eq(_disk_skin(), "", "nothing written in the closing frame")


func test_exit_0_1_s_after_close_keeps_the_outfit() -> void:
	_close_wardrobe_with_skin()
	await wait_seconds(0.1)
	assert_eq(_disk_skin(), "", "still waiting at 0.1 s")
	_gs.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	assert_eq(_disk_skin(), SKIN, "quit writes the outfit at once")
	assert_false(_gs._save_soon_pending)


func test_pause_0_1_s_after_close_keeps_the_outfit() -> void:
	_close_wardrobe_with_skin()
	await wait_seconds(0.1)
	_gs.notification(NOTIFICATION_APPLICATION_PAUSED)
	assert_eq(_disk_skin(), SKIN, "Android pause writes the outfit at once")


func test_outfit_lands_on_its_own_after_half_a_second() -> void:
	_close_wardrobe_with_skin()
	await wait_seconds(0.8)
	assert_eq(_disk_skin(), SKIN, "the delayed save wrote it")
	assert_false(_gs._save_soon_pending)


func test_close_without_change_schedules_nothing() -> void:
	_close_wardrobe_with_skin()
	_gs.flush_save_soon()
	var changed: Array = _gs.apply_wardrobe({"pip_skin": SKIN})
	_gs.cosmetics.mark_wardrobe_seen()
	assert_eq(changed, [], "same outfit")
	assert_false(_gs._save_soon_pending, "no change → no save")

## Build 22 P13 — Auto Merge ne uzima sjeme iz ruke igrača (vlasnik: „da auto merge ne može iz ruke
## igrača uzeti sjeme da bi ga spojilo u areni nego da uzme neko drugo"). Pravilo 4b u
## arena_auto_merge.gd: sjemenka koju igrač drži, upravo pusti ili čiju grupu drži nikad nije u
## paru; izabran par prvo nišani AIM_SEC i dok nišani igrač ga može uhvatiti — tada se par odbaci
## i bira se drugi; nema drugog → čeka. Let koji je krenuo se i dalje uvijek završi (P12).
## Pravo pravilo (ArenaAutoMerge.chip_free) je isto koje zove kontroler Arene; lažni domaćin
## samo drži listu sjemenki. Arena s pravim dodirom: arena_auto_merge_touch_smoke (slučaj 6).
extends GutTest


class FakeHost:
	extends RefCounted
	var auto: ArenaAutoMerge
	var chips: Array = []
	var lands: Array = []
	var cancels := 0
	var page_visible := true

	func auto_merge_level() -> int:
		return 4

	func auto_merge_round_live() -> bool:
		return true

	func auto_merge_page_visible() -> bool:
		return page_visible

	func auto_merge_tutorial_blocks() -> bool:
		return false

	func auto_merge_popup_open() -> bool:
		return false

	func _held() -> Dictionary:
		var keys := {}
		for chip in chips:
			if (chip as ArenaSeedChip).is_dragging():
				keys[ArenaAutoMerge.group_key(chip)] = true
		return keys

	func auto_merge_candidates() -> Array:
		var out: Array = []
		var held := _held()
		for chip in chips:
			if ArenaAutoMerge.chip_free(chip, held, auto.clock):
				out.append(chip)
		return out

	func auto_merge_eligible(chip: ArenaSeedChip, _extra: ArenaSeedChip = null) -> bool:
		return chips.has(chip) and ArenaAutoMerge.chip_free(chip, _held(), auto.clock)

	func auto_merge_player_holds() -> bool:
		return not _held().is_empty()

	func auto_merge_pest_center() -> Variant:
		return null

	func auto_merge_settle_point(mid: Vector2) -> Vector2:
		return mid

	func auto_merge_sync_pos(_chip: ArenaSeedChip) -> void:
		pass

	func auto_merge_has_chip(chip: ArenaSeedChip) -> bool:
		return chips.has(chip)

	func auto_merge_land(a: ArenaSeedChip, b: ArenaSeedChip, _meet: Vector2) -> void:
		lands.append([a, b])

	func auto_merge_cancelled(_chips: Array, _reason: String) -> void:
		cancels += 1


const DT := 0.016

var _host: FakeHost
var _auto: ArenaAutoMerge
## Dvije grupe: djetelina (_c1, _c2, _c3) i tratinčica (_d1, _d2).
var _c1: ArenaSeedChip
var _c2: ArenaSeedChip
var _c3: ArenaSeedChip
var _d1: ArenaSeedChip
var _d2: ArenaSeedChip


func before_each() -> void:
	_host = FakeHost.new()
	_auto = ArenaAutoMerge.new()
	add_child_autofree(_auto)
	_auto.setup(_host)
	_host.auto = _auto
	_auto.set_seed(7)
	_c1 = _chip(1, "clover", Vector2(100, 300))
	_c2 = _chip(2, "clover", Vector2(300, 300))
	_c3 = _chip(3, "clover", Vector2(500, 300))
	_d1 = _chip(4, "daisy", Vector2(100, 700))
	_d2 = _chip(5, "daisy", Vector2(300, 700))


func _chip(id: int, type_id: String, at: Vector2) -> ArenaSeedChip:
	var chip := ArenaSeedChip.new()
	add_child_autofree(chip)
	chip.setup(id, type_id, at, 1)
	chip.set_center(at)
	return chip


## Pravi dodir na sjemenku; trenutak dodira upisuje se kao u kontroleru Arene (_stamp_touch).
func _grab(chip: ArenaSeedChip) -> void:
	var press := InputEventScreenTouch.new()
	press.pressed = true
	press.position = Vector2(10, 10)
	chip._gui_input(press)
	if chip.is_dragging():
		chip.last_touch_t = _auto.clock


func _release(chip: ArenaSeedChip) -> void:
	var up := InputEventScreenTouch.new()
	up.pressed = false
	up.position = Vector2(10, 10)
	chip._gui_input(up)
	chip.last_touch_t = _auto.clock


## Dodir „davno" — izvan TOUCH_GRACE_SEC.
func _forget_touch(chip: ArenaSeedChip) -> void:
	chip.last_touch_t = _auto.clock - 5.0


func _fill_timer() -> void:
	_auto._t = _auto.interval()
	_auto._recheck = 0.0


func _run(sec: float) -> void:
	for _i in int(ceil(sec / DT)):
		_auto.tick(DT)


func _types(chips: Array) -> Array:
	var out: Array = []
	for c in chips:
		out.append((c as ArenaSeedChip).type_id)
	return out


func test_held_seed_and_its_group_are_never_picked() -> void:
	_host.chips = [_c1, _c2, _d1, _d2]
	_grab(_c1)
	for _round in 6:
		_auto.drop_aim("test")
		var pair := _auto.pick_pair()
		assert_false(pair.is_empty(), "the other group is still a pair")
		assert_eq(_types([pair["a"], pair["b"]]), ["daisy", "daisy"], "held clover group is skipped")
		assert_ne(pair["a"], _c1, "held seed is never A")
		assert_ne(pair["b"], _c1, "held seed is never B")


func test_no_other_pair_waits_until_the_hand_is_free() -> void:
	_host.chips = [_c1, _c2]
	_grab(_c1)
	_fill_timer()
	_run(1.0)
	assert_false(_auto.is_aiming() or _auto.is_flying(), "only pair is in the hand: wait")
	assert_eq(_auto.progress(), 1.0, "timer stays full while waiting")
	_release(_c1)
	_run(0.2)
	assert_false(_auto.is_aiming() or _auto.is_flying(), "just released = still in the hand")
	_forget_touch(_c1)
	_run(0.25)
	assert_true(_auto.is_aiming(), "free again: the pair is picked")


func test_grab_while_aiming_drops_the_pair_and_picks_another() -> void:
	_host.chips = [_c1, _c2, _d1, _d2]
	# Tratinčice su upravo dirane (grace) — prvi izbor je sigurno djetelina.
	_d1.last_touch_t = _auto.clock
	_fill_timer()
	_auto.tick(DT)
	assert_true(_auto.is_aiming(), "clover pair aims first")
	assert_eq(_types(_auto.aim_chips()), ["clover", "clover"])
	assert_true(_c1.is_auto_aimed() and _c2.is_auto_aimed(), "aimed pair shows the pair ring")
	_forget_touch(_d1)
	_run(ArenaAutoMerge.AIM_SEC * 0.5)
	assert_false(_auto.is_flying(), "still aiming, nothing moves yet")
	var c1_at := _c1.get_center()
	_grab(_c1)
	assert_true(_c1.is_dragging(), "aimed seed can be grabbed (it is not flying yet)")
	_auto.tick(DT)
	assert_eq(_auto.aims_dropped_this_round, 1, "clover pair dropped")
	assert_eq(_auto.last_drop_reason, "grab")
	assert_false(_c1.is_auto_aimed() or _c2.is_auto_aimed(), "dropped pair loses the ring")
	assert_true(_auto.is_aiming(), "another pair is picked at once")
	assert_eq(_types(_auto.aim_chips()), ["daisy", "daisy"], "the other pair, not the hand")
	_run(ArenaAutoMerge.AIM_SEC + 0.7)
	assert_eq(_host.lands.size(), 1, "daisy pair flew and merged")
	assert_eq(_types(_host.lands[0]), ["daisy", "daisy"])
	assert_true(_c1.is_dragging(), "the player still holds the seed")
	assert_true(_c1.get_center().distance_to(c1_at) < 0.5, "held seed never moved")
	assert_eq(_host.cancels, 0, "dropping an aim is not a cancelled flight")


func test_grab_of_same_group_drops_the_aim_too() -> void:
	_host.chips = [_c1, _c2, _c3, _d1, _d2]
	_d1.last_touch_t = _auto.clock
	_fill_timer()
	_auto.tick(DT)
	assert_eq(_types(_auto.aim_chips()), ["clover", "clover"])
	_forget_touch(_d1)
	var aimed := _auto.aim_chips()
	var other: ArenaSeedChip = _c3
	for c in [_c1, _c2, _c3]:
		if not aimed.has(c):
			other = c
	_grab(other)
	_auto.tick(DT)
	assert_eq(_auto.last_drop_reason, "grab", "holding the same group drops the aim")
	assert_eq(_types(_auto.aim_chips()), ["daisy", "daisy"], "Auto Merge takes the other group")
	for c in aimed:
		assert_false((c as ArenaSeedChip).is_auto_aimed(), "the player's partner stays free")


func test_flight_that_started_still_always_lands() -> void:
	_host.chips = [_c1, _c2]
	_fill_timer()
	_auto.tick(DT)
	_run(ArenaAutoMerge.AIM_SEC)
	assert_true(_auto.is_flying(), "aim over: the pair flies")
	_grab(_c1)
	assert_false(_c1.is_dragging(), "a flying seed cannot be grabbed (P12)")
	_run(0.7)
	assert_eq(_host.lands.size(), 1, "the flight lands")
	assert_eq(_host.cancels, 0)


func test_pause_while_aiming_lets_go_and_picks_again_after() -> void:
	_host.chips = [_c1, _c2]
	_fill_timer()
	_auto.tick(DT)
	assert_true(_auto.is_aiming())
	_host.page_visible = false
	_auto.tick(DT)
	assert_false(_auto.is_aiming() or _auto.is_flying(), "hidden page: the aim lets go")
	assert_eq(_auto.last_drop_reason, "hidden")
	_run(1.0)
	assert_false(_auto.is_aiming() or _auto.is_flying(), "nothing starts while hidden")
	_host.page_visible = true
	_auto.tick(DT)
	assert_true(_auto.is_aiming(), "back on the page: timer was full, the pair aims at once")
	_auto.finish_now("camp")
	assert_false(_auto.is_aiming() or _auto.is_flying(), "finish_now during the aim lets go")
	assert_eq(_host.lands.size(), 0, "an aim is not a flight: nothing merged")

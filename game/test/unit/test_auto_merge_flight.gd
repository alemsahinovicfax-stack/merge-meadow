## Build 22 P12 — Auto Merge: let koji je krenuo se UVIJEK završi (vlasnik: „kada animacija krene
## da je ništa ne može zaustaviti, ni igrač, ni čudovište"). Lažni domaćin umjesto Arene: provjerava
## samo pravila ArenaAutoMerge + ArenaSeedChip (pauze, skrivanje, finish_now, dodir na sjemenku u letu).
## Arena sa pravim dodirom: scripts/dev/arena_auto_merge_touch_smoke.gd (slučaj 5, brza igra).
extends GutTest


class FakeHost:
	extends RefCounted
	var auto: ArenaAutoMerge
	var chips: Array = []
	var level := 4
	var round_live := true
	var page_visible := true
	var tutorial := false
	var popup := false
	var lands := 0
	var cancels := 0

	func auto_merge_level() -> int:
		return level

	func auto_merge_round_live() -> bool:
		return round_live

	func auto_merge_page_visible() -> bool:
		return page_visible

	func auto_merge_tutorial_blocks() -> bool:
		return tutorial

	func auto_merge_popup_open() -> bool:
		return popup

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

	func auto_merge_land(_a: ArenaSeedChip, _b: ArenaSeedChip, _meet: Vector2) -> void:
		lands += 1

	func auto_merge_cancelled(_chips: Array, _reason: String) -> void:
		cancels += 1


var _host: FakeHost
var _auto: ArenaAutoMerge
var _a: ArenaSeedChip
var _b: ArenaSeedChip


func before_each() -> void:
	_host = FakeHost.new()
	_auto = ArenaAutoMerge.new()
	add_child_autofree(_auto)
	_auto.setup(_host)
	_host.auto = _auto
	_a = _chip(1, Vector2(100, 300))
	_b = _chip(2, Vector2(700, 300))
	_host.chips = [_a, _b]


func _chip(id: int, at: Vector2) -> ArenaSeedChip:
	var chip := ArenaSeedChip.new()
	add_child_autofree(chip)
	chip.setup(id, "clover", at, 1)
	chip.set_center(at)
	return chip


## Tajmer pun → par nišani AIM_SEC (P13) → let.
func _fly() -> void:
	_auto._t = _auto.interval()
	_auto._recheck = 0.0
	_auto.tick(0.016)
	assert_true(_auto.is_aiming(), "pair picked, aiming first")
	_run(ArenaAutoMerge.AIM_SEC)
	assert_true(_auto.is_flying(), "flight started")


func _run(sec: float) -> void:
	var n := int(ceil(sec / 0.016))
	for _i in n:
		_auto.tick(0.016)


func test_flight_lands_under_every_pause_reason() -> void:
	for reason in ["hidden", "background", "tutorial", "popup", "off", "no_round"]:
		_host.lands = 0
		_host.cancels = 0
		_host.page_visible = true
		_host.tutorial = false
		_host.popup = false
		_host.level = 4
		_host.round_live = true
		_auto._app_paused = false
		_fly()
		match reason:
			"hidden":
				_host.page_visible = false
			"background":
				_auto.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
			"tutorial":
				_host.tutorial = true
			"popup":
				_host.popup = true
			"off":
				_host.level = 0
			"no_round":
				_host.round_live = false
		assert_true(_auto.is_flying(), "%s: the flight is still in the air" % reason)
		_run(0.7)
		assert_false(_auto.is_flying(), "%s: the flight finished" % reason)
		assert_eq(_host.lands, 1, "%s: landed exactly once" % reason)
		assert_eq(_host.cancels, 0, "%s: never cancelled" % reason)
		_auto.notification(Node.NOTIFICATION_APPLICATION_RESUMED)


func test_no_new_flight_while_paused() -> void:
	_host.page_visible = false
	_auto._t = _auto.interval()
	_run(3.0)
	assert_false(_auto.is_flying(), "hidden page: nothing new starts")
	assert_eq(_host.lands, 0)


func test_finish_now_lands_at_once() -> void:
	_fly()
	_auto.finish_now("camp")
	assert_false(_auto.is_flying(), "finish_now ends the flight in the same call")
	assert_eq(_host.lands, 1, "and it is a merge, not a cancel")
	assert_eq(_host.cancels, 0)
	assert_eq(_auto.last_finish_reason, "camp")
	assert_eq(_auto.finished_now_this_round, 1)
	assert_true(_a.get_center().distance_to(_b.get_center()) < 0.5, "both seeds at the meeting point")
	_auto.finish_now("camp")
	assert_eq(_host.lands, 1, "finish_now without a flight does nothing")


func test_flying_seed_cannot_be_grabbed() -> void:
	_fly()
	var press := InputEventScreenTouch.new()
	press.pressed = true
	press.position = Vector2(10, 10)
	_a._gui_input(press)
	assert_false(_a.is_dragging(), "touch on a flying seed does not grab it")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	_b._gui_input(mouse)
	assert_false(_b.is_dragging(), "emulated mouse press is swallowed too")
	_run(0.7)
	assert_eq(_host.lands, 1, "the pair still lands")
	_a._gui_input(press)
	assert_true(_a.is_dragging(), "after the landing the seed is a normal seed again")


func test_lost_seed_is_the_only_cancel() -> void:
	_fly()
	_host.chips.erase(_b)
	_run(0.1)
	assert_false(_auto.is_flying())
	assert_eq(_host.cancels, 1, "a seed that left the field cancels (defence)")
	assert_eq(_auto.last_cancel_reason, "lost")
	assert_eq(_host.lands, 0)

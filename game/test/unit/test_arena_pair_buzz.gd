## Build 24 · C4 — vibracija kad vučena sjemenka uđe u magnetni krug para (ArenaPairBuzz).
## Lažna vibracija broji pozive; pravo pravilo je isto koje zove kontroler Arene
## (_apply_magnet_pull). Arena s pravim prstom: arena_pair_buzz_smoke.
extends GutTest


var _calls: Array = []
var _buzz: ArenaPairBuzz
var _vibration_was := true


func before_each() -> void:
	_calls = []
	_vibration_was = bool(GameState.vibration_enabled)
	GameState.vibration_enabled = true
	_buzz = ArenaPairBuzz.new(func(ms: int) -> void: _calls.append(ms))
	_buzz.begin_drag()


func after_each() -> void:
	GameState.vibration_enabled = _vibration_was


func test_once_per_partner_in_one_drag() -> void:
	assert_true(_buzz.on_partner(1, 0.0), "first partner in reach buzzes")
	assert_false(_buzz.on_partner(1, 0.016), "same partner on the next frame does not")
	assert_false(_buzz.on_partner(1, 2.0), "same partner again later in the same drag does not")
	assert_true(_buzz.on_partner(2, 2.1), "another partner buzzes")
	assert_eq(_calls, [12, 12], "two short 12 ms buzzes")
	assert_eq(_buzz.buzz_count, 2)


func test_new_drag_resets_partners() -> void:
	_buzz.on_partner(1, 0.0)
	_buzz.begin_drag()
	assert_true(_buzz.on_partner(1, 3.0), "a new drag may buzz for the same partner again")
	assert_eq(_calls.size(), 2)


func test_at_most_four_per_second() -> void:
	for i in 6:
		_buzz.on_partner(10 + i, 0.1 * float(i))
	assert_eq(_calls.size(), ArenaPairBuzz.MAX_PER_SEC, "six partners in half a second: four buzzes")
	assert_false(_buzz.on_partner(20, 0.95), "still inside the second: skipped")
	assert_true(_buzz.on_partner(21, 1.05), "the window moved on: buzzes again")
	assert_eq(_calls.size(), ArenaPairBuzz.MAX_PER_SEC + 1)


func test_vibration_off_is_silent() -> void:
	GameState.vibration_enabled = false
	assert_false(_buzz.on_partner(1, 0.0), "Vibration off: no buzz")
	assert_true(_calls.is_empty(), "the vibrate call is never made")
	assert_eq(_buzz.buzz_count, 0)

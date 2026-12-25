## Build 23 (F4) — brojanje coina u headeru (scripts/ui/coin_count_up.gd): trajanje raste s
## razlikom (0,25–0,6 s), broj ide samo naviše i nikad ne preskoči cilj.
## Plan: docs/06-production/build-23/male-stavke.md § F4.
extends GutTest

const CountUp := preload("res://scripts/ui/coin_count_up.gd")


func test_duration_bounds() -> void:
	assert_eq(CountUp.duration(0), 0.0, "nothing to count")
	assert_eq(CountUp.duration(-50), 0.0, "spending never counts")
	assert_almost_eq(CountUp.duration(1), CountUp.BASE_SEC, 0.0001, "+1 is the CD base 0.25 s")
	assert_almost_eq(CountUp.duration(100), 0.45, 0.0001)
	assert_eq(CountUp.duration(10000000), CountUp.MAX_SEC, "huge jumps stay short")


func test_duration_grows_with_the_gain() -> void:
	var last := 0.0
	for d in [1, 5, 20, 100, 600, 2000]:
		var t: float = CountUp.duration(d)
		assert_gt(t, last - 0.0001, "+%d should not count faster than a smaller gain" % d)
		assert_true(t <= CountUp.MAX_SEC + 0.0001)
		last = t


func test_value_ends() -> void:
	assert_eq(CountUp.value_at(480, 980, 0.0), 480, "starts at the shown number")
	assert_eq(CountUp.value_at(480, 980, 1.0), 980, "ends exactly on the wallet")
	assert_eq(CountUp.value_at(480, 980, 2.0), 980, "k past the end stays on the wallet")


func test_value_eases_out_and_never_overshoots() -> void:
	var prev := 100
	for i in 21:
		var k := float(i) / 20.0
		var v: int = CountUp.value_at(100, 1100, k)
		assert_true(v >= prev, "never counts down (k %.2f: %d < %d)" % [k, v, prev])
		assert_true(v <= 1100, "never above the target")
		prev = v
	assert_gt(CountUp.value_at(100, 1100, 0.5), 600, "ease-out: past the middle at half time")


func test_value_when_target_is_lower() -> void:
	assert_eq(CountUp.value_at(900, 400, 0.3), 400, "a lower target is shown at once")

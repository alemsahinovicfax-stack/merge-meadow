## Build 24 (B10): „Close!" — prepreka u napuštenoj stazi stigne do visine Pipa najviše 0,30 s od
## početka poteza; jednom u 2 s; ne poslije udarca; Revive briše praćenje. Bez nagrade.
## Run (pravi swipe, naljepnica, briga na traci): run_near_miss_smoke.
extends GutTest

const BONUS := preload("res://scripts/run/run_bonus.gd")


func test_window_is_0_30_s() -> void:
	assert_eq(RunBalance.NEAR_MISS_WINDOW, 0.30)
	var n: Variant = BONUS.NearMiss.new()
	n.lane_changed(10.0)
	assert_true(n.obstacle_reached(10.29), "0.29 s after the move is close")
	var m: Variant = BONUS.NearMiss.new()
	m.lane_changed(10.0)
	assert_false(m.obstacle_reached(10.31), "0.31 s is not")
	var e: Variant = BONUS.NearMiss.new()
	e.lane_changed(10.0)
	assert_true(e.obstacle_reached(10.30), "exactly 0.30 s counts")


func test_before_the_move_is_not_close() -> void:
	var n: Variant = BONUS.NearMiss.new()
	n.lane_changed(10.0)
	assert_false(n.obstacle_reached(9.9))
	var never: Variant = BONUS.NearMiss.new()
	assert_false(never.obstacle_reached(0.1), "no move yet")


func test_cooldown_two_seconds() -> void:
	var n: Variant = BONUS.NearMiss.new()
	n.lane_changed(10.0)
	assert_true(n.obstacle_reached(10.1))
	n.lane_changed(11.0)
	assert_false(n.obstacle_reached(11.2), "1.1 s after the last Close! — cooldown")
	n.lane_changed(12.0)
	assert_true(n.obstacle_reached(12.1), "2.0 s later it can fire again")
	assert_eq(RunBalance.NEAR_MISS_COOLDOWN, 2.0)


func test_never_after_a_hit() -> void:
	var n: Variant = BONUS.NearMiss.new()
	n.lane_changed(5.0)
	n.hit()
	assert_false(n.obstacle_reached(5.1), "run is over")


func test_revive_reset_forgets_the_move() -> void:
	var n: Variant = BONUS.NearMiss.new()
	n.lane_changed(5.0)
	n.hit()
	n.reset()
	assert_false(n.obstacle_reached(5.1), "the move before the fall does not count after Revive")
	n.lane_changed(6.0)
	assert_true(n.obstacle_reached(6.2), "a new move after Revive does")


func test_strings_fit_the_sticker() -> void:
	assert_eq(BONUS.S_CLOSE, "Close!")
	assert_eq(BONUS.S_GOLDEN, "Golden bush!")
	assert_eq(BONUS.S_COMBO % 3, "Bush ×3")
	assert_eq(BONUS.S_BASKET % 3, "Basket ×3!")

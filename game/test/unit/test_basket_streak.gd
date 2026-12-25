## Build 24 (B11): „Basket ×3!" — sjeme iz korpe sa staze 3 puta zaredom; drugo sjeme prekida,
## coini i grmovi se ne javljaju trackeru (ne prekidaju); bez korpe nikad. Bez nagrade.
## Run (puls čipa, naljepnica): run_near_miss_smoke.
extends GutTest

const BONUS := preload("res://scripts/run/run_bonus.gd")


func test_three_in_a_row() -> void:
	var b: Variant = BONUS.BasketStreak.new()
	assert_false(b.on_seed("tulip", "tulip"))
	assert_false(b.on_seed("tulip", "tulip"))
	assert_true(b.on_seed("tulip", "tulip"), "third basket seed in a row")
	assert_eq(b.count, 0, "streak starts again")
	assert_false(b.on_seed("tulip", "tulip"))
	assert_false(b.on_seed("tulip", "tulip"))
	assert_true(b.on_seed("tulip", "tulip"), "and fires again after three more")
	assert_eq(RunBalance.BASKET_STREAK, 3)


func test_other_seed_breaks() -> void:
	var b: Variant = BONUS.BasketStreak.new()
	b.on_seed("tulip", "tulip")
	b.on_seed("tulip", "tulip")
	assert_false(b.on_seed("clover", "tulip"))
	assert_eq(b.count, 0)
	assert_false(b.on_seed("tulip", "tulip"))
	assert_false(b.on_seed("tulip", "tulip"))
	assert_true(b.on_seed("tulip", "tulip"))


func test_coins_and_bushes_do_not_break() -> void:
	# Coini i grmovi ne idu kroz on_seed (run_controller zove ga samo za sjeme sa staze).
	var b: Variant = BONUS.BasketStreak.new()
	b.on_seed("tulip", "tulip")
	b.on_seed("tulip", "tulip")
	assert_eq(b.count, 2)
	assert_true(b.on_seed("tulip", "tulip"))


func test_never_without_a_basket() -> void:
	var b: Variant = BONUS.BasketStreak.new()
	for i in 10:
		assert_false(b.on_seed("clover", ""), "no basket")
	assert_eq(b.count, 0)


func test_revive_keeps_count() -> void:
	var b: Variant = BONUS.BasketStreak.new()
	b.on_seed("tulip", "tulip")
	b.on_seed("tulip", "tulip")
	var c: Variant = BONUS.BasketStreak.new()
	c.from_dict(b.to_dict())
	assert_true(c.on_seed("tulip", "tulip"))

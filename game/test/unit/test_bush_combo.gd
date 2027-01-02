## Build 24 (B2): niz grmova — ×1,5 coina (nagore) od drugog grma zaredom, bez ×2; naljepnica
## „Bush ×2" / „Bush ×3" (i dalje ×3); promašen grm prekida, Revive ne. Množi se pri spawnu (crtež =
## nagrada) — raspored coina u grmu ide do 8. Run: run_golden_bush_smoke.
extends GutTest

const BONUS := preload("res://scripts/run/run_bonus.gd")


func test_coins_from_the_second_bush() -> void:
	assert_eq(RunBalance.combo_coins(3, 1), 3, "first bush is not multiplied")
	assert_eq(RunBalance.combo_coins(3, 2), 5)
	assert_eq(RunBalance.combo_coins(4, 2), 6)
	assert_eq(RunBalance.combo_coins(5, 2), 8)
	assert_eq(RunBalance.combo_coins(5, 9), 8, "no ×2 later on (§ 11.4)")
	assert_eq(RunBalance.combo_coins(4, 0), 4)
	assert_eq(RunBalance.BUSH_COMBO_MULT, 1.5)


func test_streak_counts_and_labels() -> void:
	var c: Variant = BONUS.BushCombo.new()
	assert_eq(c.label(), "")
	assert_eq(c.coins_for_next(4), 4, "next bush would be the first in a row")
	assert_eq(c.collected(), 1)
	assert_eq(c.label(), "", "no sticker for a single bush")
	assert_eq(c.coins_for_next(4), 6, "the bush that spawns now is second in a row")
	assert_eq(c.collected(), 2)
	assert_eq(c.label(), "Bush ×2")
	assert_eq(c.collected(), 3)
	assert_eq(c.label(), "Bush ×3")
	assert_eq(c.collected(), 4)
	assert_eq(c.label(), "Bush ×3", "label stays ×3 from the third bush on")
	assert_eq(c.best, 4)


func test_missed_bush_breaks_the_streak() -> void:
	var c: Variant = BONUS.BushCombo.new()
	c.collected()
	c.collected()
	c.missed()
	assert_eq(c.streak, 0)
	assert_eq(c.label(), "")
	assert_eq(c.coins_for_next(5), 5)
	assert_eq(c.best, 2, "best of the run stays")


func test_revive_keeps_the_streak() -> void:
	var c: Variant = BONUS.BushCombo.new()
	c.collected()
	c.collected()
	var d: Variant = BONUS.BushCombo.new()
	d.from_dict(c.to_dict())
	assert_eq(d.streak, 2)
	assert_eq(d.coins_for_next(3), 5)
	assert_eq(d.collected(), 3)
	assert_eq(d.label(), "Bush ×3")


func test_seeds_are_not_multiplied() -> void:
	# Kombo dira samo coine: sjeme grma ostaje 1–2, zlatni grm 1 sjeme.
	var c: Variant = BONUS.BushCombo.new()
	c.collected()
	assert_eq(RunBalance.GOLDEN_BUSH_SEEDS, 1)
	assert_true(c.coins_for_next(RunBalance.GOLDEN_BUSH_COINS) == 8)


func test_coin_layout_draws_6_to_8_inside_the_bush() -> void:
	for n in range(1, 9):
		var lay: Array = UiRun.bush_coin_layout(n)
		assert_eq(lay.size(), n, "layout %d" % n)
		for v in lay:
			var s: Vector4 = v
			assert_true(s.x - s.z * 0.5 >= -2.0 and s.x + s.z * 0.5 <= UiRun.BUSH_SIZE.x + 2.0, "slot %s (n %d) inside" % [str(s), n])
			assert_true(s.y - s.z * 0.5 >= -12.0, "slot %s (n %d) not above the bush" % [str(s), n])
	assert_eq(UiRun.bush_coin_layout(12).size(), 8, "more than 8 draws 8")


func test_combo_bush_draws_exact_coins() -> void:
	for n in [5, 6, 8]:
		var b := RewardBush.new().setup(0, "country_bloom", {"kind": "coin", "amount": n, "variant": 3})
		add_child_autofree(b)
		var drawn: Array = b.drawn_pieces(true)
		assert_eq(drawn.size(), n, "coin bush with %d coins draws %d" % [n, n])

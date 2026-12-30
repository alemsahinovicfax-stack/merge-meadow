## Review N-16 (2026-12-29): sat vraćen unazad nije novi dan. Igrač koji vrati datum na telefonu ne
## smije ponovo dobiti dnevni limit — Free coins, dnevne ciljeve, Pipov poklon (G4), sanduk niza (G2),
## Arena combo coine i dnevni badge, sjeme s mjesta na polju. Isto pravilo kao DailyGiftDomain.touch
## (G3): dan se broji samo naprijed; kad kalendar opet stigne do zadnjeg dana, ide dalje kao inače.
extends "res://test/unit/game_state_test_base.gd"

const DailyGoals := preload("res://scripts/economy/daily_goals.gd")

const FULL_CTX := {"arena": true, "endless": true, "harvest_spots": 6, "extra_flowers": 9}
const D30 := "2026-12-30"
const D29 := "2026-12-29"
const D31 := "2026-12-31"

var _state_before: Variant


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())


func after_each() -> void:
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	super.after_each()


func _tomorrow() -> String:
	return DailyGiftDomain.days_ago(_gs._today_key(), -1)


func test_a_broken_saved_day_never_blocks() -> void:
	var spots := RewardedSpots.new()
	spots.set_switches(true, false)
	var daily := spots.free_coins_left(D30)
	spots.free_day = "garbage"
	spots.free_count = daily
	assert_eq(spots.free_coins_left(D30), daily, "a broken saved day is not a later day")
	assert_gt(spots.take_free_coins(D30), 0)
	assert_eq(spots.free_day, D30)


func test_free_coins_limit_is_not_refilled_by_moving_the_date_back() -> void:
	var spots := RewardedSpots.new()
	spots.set_switches(true, false)
	var daily := spots.free_coins_left(D30)
	assert_gt(daily, 0)
	for i in daily:
		assert_gt(spots.take_free_coins(D30), 0, "watch %d" % (i + 1))
	assert_eq(spots.free_coins_left(D29), 0, "date moved back: still used up")
	assert_eq(spots.take_free_coins(D29), 0, "date moved back: nothing more")
	assert_eq(spots.free_coins_left(D30), 0, "back to the real day: still used up")
	assert_eq(spots.take_free_coins(D30), 0)
	assert_eq(spots.free_coins_left(D31), daily, "a real new day gives the full limit")


func test_daily_goals_are_not_rerolled_by_moving_the_date_back() -> void:
	var dg: Variant = DailyGoals.new()
	dg.ensure(D30, FULL_CTX)
	var goals: Array = (dg.goals as Array).duplicate(true)
	dg.note("runs", 99)
	assert_false(dg.needs_roll(D29), "date moved back: same goals")
	var res: Dictionary = dg.ensure(D29, FULL_CTX)
	assert_false(bool(res.rolled), "no new goals")
	assert_eq(int(res.coins), 0, "nothing paid out for a fake new day")
	assert_eq(dg.day, D30, "goals stay on the last day")
	assert_eq((dg.goals as Array).size(), goals.size())
	assert_true(dg.needs_roll(D31), "a real new day rolls new goals")


func test_pip_gift_is_not_given_again_by_moving_the_date_back() -> void:
	var d := DailyGiftDomain.new()
	assert_false(d.claim_pip(D30).is_empty())
	assert_eq(d.pip_kind(D29), DailyGiftDomain.KIND_NONE, "date moved back: Pip has nothing")
	assert_true(d.claim_pip(D29).is_empty())
	assert_eq(d.pip_kind(D30), DailyGiftDomain.KIND_NONE)
	assert_eq(d.pip_kind(D31), DailyGiftDomain.KIND_DAILY, "a real new day: Pip has a gift")


func test_daily_chest_waits_after_the_date_moved_back() -> void:
	_gs.tutorial_complete = true
	_gs.daily_gift.reset()
	_gs.daily_gift.step = 3
	_gs.daily_gift.last_claim_day = _tomorrow()
	_gs.last_daily_chest_day = _tomorrow()
	assert_false(_gs.can_claim_daily_chest(), "opened 'tomorrow', clock now says today: wait")
	var coins := int(_gs.wallet_coins)
	assert_true(_gs.claim_daily_gift().is_empty(), "no second chest")
	assert_eq(int(_gs.wallet_coins), coins)
	assert_eq(_gs.daily_gift.step, 3, "the streak does not move")
	assert_eq(_gs.daily_gift_day(), 3, "the strip shows the day already taken")


func test_arena_combo_cap_and_daily_badge_after_the_date_moved_back() -> void:
	var arena: ArenaDomain = _gs.arena_domain
	arena.combo_coin_day = _tomorrow()
	arena.combo_coins_granted_today = ArenaDomain.COMBO_COIN_DAILY_CAP
	var coins := int(_gs.wallet_coins)
	assert_eq(arena.grant_combo_coins(), 0, "daily combo cap still used up")
	assert_eq(int(_gs.wallet_coins), coins)
	arena.daily_day = _tomorrow()
	arena.daily_kind = "combo_5"
	arena.daily_goal = 1
	arena.daily_progress = 1
	arena.daily_claimed_day = _tomorrow()
	var streak := arena.daily_streak
	assert_false(arena.can_claim_daily(), "badge already taken")
	arena.claim_daily()
	assert_eq(arena.daily_streak, streak, "the Arena streak does not grow twice")
	assert_eq(arena.daily_day, _tomorrow(), "the task is not rolled again")
	assert_eq(arena.daily_progress, 1, "progress is kept")


func test_field_spot_seed_waits_after_the_date_moved_back() -> void:
	var fh := FieldHarvestDomain.new(_gs)
	fh.seed_roll = func() -> float: return 0.0
	fh.note_seed("country_bloom", 2, D30)
	assert_false(fh.can_drop_seed("country_bloom", 2, D29), "date moved back: spot already gave a seed")
	assert_false(fh.roll_seed("country_bloom", 2, D29))
	fh.prune(0, D29)
	assert_false(fh.can_drop_seed("country_bloom", 2, D29), "pruning on the old day keeps the record")
	assert_true(fh.can_drop_seed("country_bloom", 2, D31), "a real new day: the spot can give a seed")

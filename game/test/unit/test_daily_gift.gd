## Build 23 · G2 / G3 / G4 — dnevni pokloni (scripts/economy/daily_gift.gd + GameState fasade).
## G2: dnevni sanduk raste kroz 7 dana, propušten dan ne kažnjava (niz stane), poslije 7. dana dan 1.
## Plan: docs/06-production/build-23/G2-G4-dnevni-pokloni.md.
extends "res://test/unit/game_state_test_base.gd"

const CB := "country_bloom"
const FO := "frost_orchard"

var _state_before: Variant


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.skip_debug_season_unlock = true
	_gs.reset_seasons_to_s1()
	(_gs.seasons_domain.unlocked as Array).append(FO)
	_gs.set_active_season(CB)
	_gs.tutorial_complete = true
	_gs.last_daily_chest_day = ""
	_gs.daily_gift.reset()
	_gs.wallet_coins = 0
	_gs.seed_bag = {}


func after_each() -> void:
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	super.after_each()


## "YYYY-MM-DD" n dana poslije 2027-01-01 (fiksni dani — test ne zavisi od sata).
func _day(n: int) -> String:
	var unix := int(Time.get_unix_time_from_datetime_string("2027-01-01T12:00:00")) + n * 86400
	return Time.get_date_string_from_unix_time(unix)


func _bag_total() -> int:
	var n := 0
	for k in _gs.seed_bag:
		n += int(_gs.seed_bag[k])
	return n


# --- G2: domen ---

func test_ladder_grows_seven_days_then_starts_over() -> void:
	var d := DailyGiftDomain.new()
	var days: Array = []
	var coins: Array = []
	for i in 8:
		var r := d.claim_daily(_day(i))
		days.append(int(r.day))
		coins.append(int(r.coins))
	assert_eq(days, [1, 2, 3, 4, 5, 6, 7, 1], "Day 1 … 7, then a new week")
	assert_eq(coins, [75, 80, 85, 90, 100, 110, 150, 75])
	assert_true(bool(DailyGiftDomain.ladder_reward(6).rare), "day 7 gives rare seeds")
	assert_false(bool(DailyGiftDomain.ladder_reward(0).rare))


func test_day_one_is_the_old_gift() -> void:
	var r := DailyGiftDomain.ladder_reward(0)
	assert_eq(int(r.coins), _gs.DAILY_CHEST_COINS, "nobody gets less than before the streak")
	assert_eq(int(r.seeds), _gs.DAILY_CHEST_SEEDS)


func test_every_step_pays_at_least_the_day_before() -> void:
	for i in range(1, DailyGiftDomain.LADDER.size()):
		var a := DailyGiftDomain.ladder_reward(i - 1)
		var b := DailyGiftDomain.ladder_reward(i)
		assert_gt(int(b.coins), int(a.coins), "day %d > day %d coins" % [i + 1, i])
		assert_true(int(b.seeds) >= int(a.seeds), "day %d seeds" % [i + 1])


func test_missed_days_do_not_reset_the_streak() -> void:
	var d := DailyGiftDomain.new()
	d.claim_daily(_day(0))
	d.claim_daily(_day(1))
	var r := d.claim_daily(_day(9))
	assert_eq(int(r.day), 3, "a week away: the streak just waits (default rule)")
	assert_eq(DailyGiftDomain.MISSED_STEP_BACK, 0, "recommended rule: hold")


func test_step_back_rule_is_one_constant_away() -> void:
	var d := DailyGiftDomain.new()
	for i in 4:
		d.claim_daily(_day(i))
	assert_eq(d.step_for(_day(4), 1), 4, "next day in a row: no step back")
	assert_eq(d.step_for(_day(6), 1), 3, "missed day with MISSED_STEP_BACK 1: one step back")
	var fresh := DailyGiftDomain.new()
	fresh.claim_daily(_day(0))
	fresh.step = 0
	assert_eq(fresh.step_for(_day(5), 1), 0, "never below day 1")


func test_save_round_trip_and_bad_values() -> void:
	var d := DailyGiftDomain.new()
	d.claim_daily(_day(0))
	d.claim_daily(_day(1))
	var back := DailyGiftDomain.new()
	back.apply_from_save(d.to_save_dict())
	assert_eq(back.step, 2)
	assert_eq(back.last_claim_day, _day(1))
	back.apply_from_save({"daily_gift": {"step": 99, "claim": "not-a-day"}})
	assert_eq(back.step, 99 % DailyGiftDomain.LADDER.size(), "step wraps into the week")
	assert_eq(back.last_claim_day, "", "broken day is dropped")
	back.apply_from_save({"daily_gift": {"step": "x"}})
	assert_eq(back.step, 0)
	back.apply_from_save({"daily_gift": "junk"}, _day(3))
	assert_eq(back.step, 1, "old save without the key: the old chest was day 1 (#130)")
	assert_eq(back.last_claim_day, _day(3), "old save: last opened chest day is kept")


# --- G2: GameState ---

func test_chest_pays_the_streak_step_in_the_active_season() -> void:
	_gs.set_active_season(FO)
	_gs.daily_gift.step = 2
	assert_eq(_gs.daily_gift_day(), 3, "next gift is day 3")
	var got: Dictionary = _gs.claim_daily_gift()
	assert_eq(int(got.get("day", 0)), 3)
	assert_eq(int(_gs.wallet_coins), 85, "day 3 coins")
	assert_eq(_bag_total(), 6, "day 3 seeds")
	assert_eq(_gs.season_of_type(str(got.get("seed_type", ""))), FO, "seeds of the active season")
	assert_eq(_gs.last_daily_chest_day, _gs.today_key(), "opened today")
	assert_eq(_gs.daily_gift_day(), 3, "after opening: today's day stays shown")
	assert_true(_gs.claim_daily_gift().is_empty(), "only once a day")
	assert_eq(int(_gs.wallet_coins), 85)


func test_day_seven_gives_a_rare_seed_type() -> void:
	_gs.set_active_season(FO)
	for i in 6:
		_gs.daily_gift.step = 6
		_gs.last_daily_chest_day = ""
		var got: Dictionary = _gs.claim_daily_gift()
		assert_eq(int(got.get("day", 0)), 7)
		assert_true(_gs.get_seed_rarity(str(got.get("seed_type", ""))) >= 2, "day 7: ★2 or ★3 seed type")
	assert_eq(_gs.daily_gift.step, 0, "after day 7 the next gift is day 1")


## Rijetko sjeme 7. dana je samo iz OTKLJUČANIH vrsta aktivne sezone — zaključana vrsta se nikad
## ne poklanja (otključava se igrom); bez otključane ★2 / ★3 vrste dan 7 daje obično sjeme.
func test_day_seven_never_gives_a_locked_seed() -> void:
	_gs.set_active_season("country_bloom")
	_gs.seed_unlock_index = 0
	_gs.daily_gift.step = 6
	var got: Dictionary = _gs.claim_daily_gift()
	var t := str(got.get("seed_type", ""))
	assert_true(_gs.is_seed_type_unlocked(t), "day 7 seed is unlocked (%s)" % t)
	assert_eq(int(got.get("coins", 0)), int(DailyGiftDomain.ladder_reward(6).coins), "coins still day 7")
	_gs.seed_unlock_index = 4
	_gs.daily_gift.step = 6
	_gs.last_daily_chest_day = ""
	got = _gs.claim_daily_gift()
	t = str(got.get("seed_type", ""))
	assert_true(_gs.is_seed_type_unlocked(t) and _gs.get_seed_rarity(t) >= 2, "rare once unlocked (%s)" % t)


func test_chest_still_waits_for_the_tutorial() -> void:
	_gs.tutorial_complete = false
	assert_true(_gs.claim_daily_gift().is_empty())
	assert_eq(int(_gs.wallet_coins), 0)
	assert_eq(_gs.daily_gift.step, 0, "the streak does not move")


func test_streak_survives_save_and_load() -> void:
	_gs.daily_gift.step = 4
	_gs.daily_gift.last_claim_day = _day(2)
	var data: Dictionary = JSON.parse_string(_gs._build_save_text())
	assert_true(data.has("daily_gift"), "save has the streak")
	_gs.daily_gift.reset()
	_gs._apply_save_dict(data)
	assert_eq(_gs.daily_gift.step, 4)
	assert_eq(_gs.daily_gift.last_claim_day, _day(2))


func test_old_chest_api_still_works() -> void:
	var text: String = _gs.claim_daily_chest()
	assert_string_contains(text, "+75 coins")
	assert_eq(int(_gs.wallet_coins), 75)
	assert_eq(_gs.claim_daily_chest(), "Daily chest already opened today.")


# --- G4: Pipov dnevni poklon ---

func test_pip_gift_once_a_day() -> void:
	var d := DailyGiftDomain.new()
	assert_eq(d.pip_kind(_day(0)), DailyGiftDomain.KIND_DAILY, "Pip holds a gift today")
	var got := d.claim_pip(_day(0))
	assert_eq(str(got.kind), DailyGiftDomain.KIND_DAILY)
	assert_eq(int(got.coins), DailyGiftDomain.PIP_COINS)
	assert_eq(int(got.seeds), DailyGiftDomain.PIP_SEEDS)
	assert_eq(d.pip_kind(_day(0)), DailyGiftDomain.KIND_NONE, "taken: nothing until tomorrow")
	assert_true(d.claim_pip(_day(0)).is_empty(), "second tap the same day gives nothing")
	assert_eq(d.pip_kind(_day(1)), DailyGiftDomain.KIND_DAILY, "next day Pip has a new one")
	assert_eq(d.pip_kind("garbage"), DailyGiftDomain.KIND_NONE, "a broken day never pays")


func test_pip_gift_survives_save() -> void:
	var d := DailyGiftDomain.new()
	d.claim_pip(_day(4))
	var back := DailyGiftDomain.new()
	back.apply_from_save(d.to_save_dict())
	assert_eq(back.pip_day, _day(4))
	assert_eq(back.pip_kind(_day(4)), DailyGiftDomain.KIND_NONE)


func test_claim_pip_gift_pays_into_the_active_season() -> void:
	_gs.set_active_season(FO)
	assert_eq(_gs.pip_gift_kind(), "daily")
	var got: Dictionary = _gs.claim_pip_gift()
	assert_eq(int(_gs.wallet_coins), DailyGiftDomain.PIP_COINS, "Pip's coins in the wallet")
	assert_eq(_bag_total(), DailyGiftDomain.PIP_SEEDS, "Pip's seed in the bag")
	assert_eq(_gs.season_of_type(str(got.get("seed_type", ""))), FO, "seed of the active season")
	assert_eq(_gs.pip_gift_kind(), "", "taken today")
	assert_true(_gs.claim_pip_gift().is_empty(), "only once a day")
	assert_eq(int(_gs.wallet_coins), DailyGiftDomain.PIP_COINS)


func test_pip_gift_waits_for_the_tutorial() -> void:
	_gs.tutorial_complete = false
	assert_eq(_gs.pip_gift_kind(), "", "no Pip gift during the tutorial")
	assert_true(_gs.claim_pip_gift().is_empty())
	assert_eq(int(_gs.wallet_coins), 0)


func test_pip_gift_is_separate_from_the_chest() -> void:
	_gs.claim_pip_gift()
	assert_true(_gs.can_claim_daily_chest(), "Pip's gift does not open the chest")
	_gs.claim_daily_gift()
	_gs.daily_gift.pip_day = ""
	assert_eq(_gs.pip_gift_kind(), "daily", "the chest does not take Pip's gift")


func test_days_ago_counts_calendar_days() -> void:
	assert_eq(DailyGiftDomain.days_ago("2027-01-01", 1), "2026-12-31")
	assert_eq(DailyGiftDomain.days_ago("2027-03-01", 1), "2027-02-28")
	assert_eq(DailyGiftDomain.days_between(DailyGiftDomain.days_ago(_day(10), 4), _day(10)), 4)


# --- G3: „Pip te čeka" ---

func test_comeback_after_three_days_away() -> void:
	var d := DailyGiftDomain.new()
	assert_false(d.touch("garbage"), "broken day: nothing")
	assert_true(d.touch(_day(0)), "first visit is remembered")
	assert_false(d.has_comeback(), "a new player is not 'back'")
	assert_false(d.touch(_day(0)), "same day: no change")
	d.touch(_day(2))
	assert_false(d.has_comeback(), "2 days later is not a pause")
	d.touch(_day(5))
	assert_true(d.has_comeback(), "3 days away: Pip waits with a gift")
	assert_eq(d.comeback_days, 3)
	assert_eq(d.pip_kind(_day(5)), DailyGiftDomain.KIND_COMEBACK)


func test_clock_moved_back_is_not_a_comeback() -> void:
	var d := DailyGiftDomain.new()
	d.touch(_day(10))
	assert_false(d.touch(_day(2)), "the clock went back: nothing changes")
	assert_false(d.has_comeback())
	assert_eq(d.last_seen_day, _day(10), "last seen day stays")
	d.touch(_day(12))
	assert_false(d.has_comeback(), "2 days after the real last visit: no pause")


func test_comeback_replaces_todays_small_gift() -> void:
	var d := DailyGiftDomain.new()
	d.touch(_day(0))
	d.touch(_day(7))
	var got := d.claim_pip(_day(7))
	assert_eq(str(got.kind), DailyGiftDomain.KIND_COMEBACK)
	assert_eq(int(got.coins), DailyGiftDomain.COMEBACK_COINS)
	assert_eq(int(got.seeds), DailyGiftDomain.COMEBACK_SEEDS)
	assert_true(bool(got.rare), "comeback seeds are rare")
	assert_eq(int(got.days), 7)
	assert_false(d.has_comeback(), "one gift per pause")
	assert_eq(d.pip_kind(_day(7)), DailyGiftDomain.KIND_NONE, "no extra small gift the same day")
	assert_eq(d.pip_kind(_day(8)), DailyGiftDomain.KIND_DAILY, "back to the small gift tomorrow")


func test_comeback_waits_until_taken() -> void:
	var d := DailyGiftDomain.new()
	d.touch(_day(0))
	d.touch(_day(4))
	d.touch(_day(5))
	d.touch(_day(9))
	assert_eq(d.pip_kind(_day(9)), DailyGiftDomain.KIND_COMEBACK, "no expiry: it waits")


func test_comeback_survives_save_and_old_saves_use_the_last_chest_day() -> void:
	var d := DailyGiftDomain.new()
	d.touch(_day(0))
	d.touch(_day(6))
	var back := DailyGiftDomain.new()
	back.apply_from_save(d.to_save_dict())
	assert_eq(back.comeback_days, 6)
	assert_eq(back.last_seen_day, _day(6))
	var old := DailyGiftDomain.new()
	old.apply_from_save({}, _day(1))
	assert_eq(old.last_seen_day, _day(1), "old save: last opened chest = last seen")
	old.touch(_day(5))
	assert_true(old.has_comeback(), "an old player back after a pause gets the gift")
	var fresh := DailyGiftDomain.new()
	fresh.apply_from_save({}, "")
	fresh.touch(_day(5))
	assert_false(fresh.has_comeback(), "no history: not a comeback")


## greske-katalog #130: stari save (build 20–22) nema ključ niza. Sanduk otvoren u staroj verziji
## (75 C + 5 = dan 1) je dan 1 niza — inače igrač koji ga je otvorio pa ažurirao isti dan vidi
## „Tomorrow: Day 1" i traku sa svih 7 dana uzetih (daily_gift_day = 7).
func test_old_save_chest_counts_as_day_one() -> void:
	var old := DailyGiftDomain.new()
	old.apply_from_save({}, _day(1))
	assert_eq(old.step, 1, "the old chest was day 1 of the streak")
	assert_eq(DailyGiftDomain.ladder_reward(old.step_for(_day(2))).day, 2, "next chest is day 2")
	var fresh := DailyGiftDomain.new()
	fresh.apply_from_save({}, "")
	assert_eq(fresh.step, 0, "never opened a chest: the streak starts at day 1")


func test_old_save_opened_today_shows_day_one_taken() -> void:
	var today: String = _gs.today_key()
	var data: Dictionary = JSON.parse_string(_gs._build_save_text())
	data.erase(DailyGiftDomain.SAVE_KEY)
	data["last_daily_chest_day"] = today
	_gs._apply_save_dict(data)
	assert_false(_gs.can_claim_daily_chest(), "opened today in the old version")
	assert_eq(_gs.daily_gift_day(), 1, "the strip shows day 1 taken, not the whole week")


func test_game_state_comeback_gift() -> void:
	_gs.set_active_season(FO)
	_gs.daily_gift.last_seen_day = DailyGiftDomain.days_ago(_gs.today_key(), 4)
	assert_eq(_gs.pip_gift_kind(), "comeback", "4 days away: Pip waits")
	var got: Dictionary = _gs.claim_pip_gift()
	assert_eq(str(got.get("kind", "")), "comeback")
	assert_eq(int(_gs.wallet_coins), DailyGiftDomain.COMEBACK_COINS)
	assert_eq(_bag_total(), DailyGiftDomain.COMEBACK_SEEDS)
	assert_true(_gs.get_seed_rarity(str(got.get("seed_type", ""))) >= 2, "rare seed type")
	assert_eq(_gs.season_of_type(str(got.get("seed_type", ""))), FO)
	assert_eq(_gs.pip_gift_kind(), "", "nothing more today")


func test_daily_player_earns_more_than_a_returning_one() -> void:
	# Svaki dan: niz + Pip; svaka 3 dana: niz (stane) + povratak. Odsustvo se ne isplati.
	var daily := 0.0
	for i in 7:
		daily += float(DailyGiftDomain.ladder_reward(i).coins) + DailyGiftDomain.PIP_COINS
	daily /= 7.0
	var every3 := 0.0
	for i in 7:
		every3 += float(DailyGiftDomain.ladder_reward(i).coins) + DailyGiftDomain.COMEBACK_COINS
	every3 /= 7.0 * float(DailyGiftDomain.COMEBACK_GAP_DAYS)
	assert_gt(daily, every3, "coins per day: daily %.0f > every 3 days %.0f" % [daily, every3])

# --- Izgled: traka niza i strana oblačića ---

func test_streak_strip_tomorrow_marks_today_taken() -> void:
	var strip := DailyStreakStrip.new().setup(3)
	assert_eq(strip.cell_state(2), "taken")
	assert_eq(strip.cell_state(3), "current", "just claimed: today is gold")
	assert_eq(strip.cell_state(4), "next")
	strip.setup(3, true)
	assert_eq(strip.cell_state(3), "taken", "'Tomorrow' window: today is already taken")
	assert_eq(strip.cell_state(4), "up_next", "tomorrow's day stands out")
	assert_eq(strip.cell_state(5), "next")
	strip.setup(7, true)
	for d in range(1, 8):
		assert_eq(strip.cell_state(d), "taken", "after day 7 the whole week is taken")
	strip.free()


func test_gift_bubble_moves_left_near_the_right_edge() -> void:
	assert_false(PipGiftBubble.side_left(0.5, false), "middle: bubble right of the head")
	assert_false(PipGiftBubble.side_left(0.70, false), "Pip's home spot: still on the right")
	assert_true(PipGiftBubble.side_left(0.85, false), "near the right edge: bubble on the left")
	assert_true(PipGiftBubble.side_left(0.70, true), "stays left until Pip is well back (no flicker)")
	assert_false(PipGiftBubble.side_left(0.5, true))

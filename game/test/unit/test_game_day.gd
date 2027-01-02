## Review N-23 (2026-12-29): jedno pravilo za sve dnevne nagrade — dan igre (`GameState.game_day`) je
## najveći lokalni dan koji je igra vidjela. Datum vraćen unazad (ručno, ili let preko vremenske
## zone) ne daje ništa ponovo: nagrada najvećeg dana koja još nije uzeta i dalje stoji, a sljedeće
## čekaju da kalendar pređe taj dan. Sat se lažira kroz `debug_today` (kao WeeklySeedDomain.debug_date);
## `set()` umjesto dodjele, da fajl radi i na kodu bez popravke (A/B).
extends "res://test/unit/game_state_test_base.gd"

const D29 := "2031-03-11"
const D30 := "2031-03-12"
const D31 := "2031-03-13"
const D32 := "2031-03-14"
## Srijeda sedmicu prije D30 (druga ISO sedmica) i srijeda sedmicu poslije.
const PREV_WEEK := "2031-03-05"
const NEXT_WEEK := "2031-03-19"
const SID := "country_bloom"

var _state_before: Variant


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.set("max_seen_day", "")
	_gs.tutorial_complete = true
	_gs.wallet_coins = 0
	_gs.last_daily_chest_day = ""
	_gs.daily_gift.reset()
	_gs.daily_goals.reset()
	_gs.arena_domain.combo_coin_day = ""
	_gs.arena_domain.combo_coins_granted_today = 0
	var ws: WeeklySeedDomain = _gs.weekly_seed
	ws.active = true
	ws.debug_date = ""
	ws.week = ""
	ws.bloomed = false
	ws.set("bloomed_weeks", [] as Array[String])
	ws.picks_week = ""
	ws.picks = {}


func after_each() -> void:
	_gs.set("debug_today", "")
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	super.after_each()


func _at(day: String) -> void:
	_gs.set("debug_today", day)


func test_moving_the_date_back_and_forth_opens_one_chest() -> void:
	_at(D30)
	assert_false(_gs.claim_daily_gift().is_empty(), "the chest of the day")
	var extra := 0
	for i in 10:
		_at(D29 if i % 2 == 0 else D30)
		if not _gs.claim_daily_gift().is_empty():
			extra += 1
	assert_eq(extra, 0, "10 date changes: no extra chest")
	_at(D31)
	assert_true(_gs.can_claim_daily_chest(), "a real new day opens the next chest")


func test_moving_the_date_back_and_forth_gives_one_pip_gift() -> void:
	_at(D30)
	assert_false(_gs.claim_pip_gift().is_empty(), "Pip's gift of the day")
	var extra := 0
	for i in 10:
		_at(D29 if i % 2 == 0 else D30)
		if not _gs.claim_pip_gift().is_empty():
			extra += 1
	assert_eq(extra, 0, "10 date changes: no extra Pip gift")
	_at(D31)
	assert_false(_gs.claim_pip_gift().is_empty(), "a real new day: Pip has a gift")


func test_moving_the_date_back_does_not_roll_new_goals() -> void:
	_at(D30)
	_gs.ensure_daily_goals()
	var goals: Array = (_gs.daily_goals.goals as Array).duplicate(true)
	assert_eq(_gs.daily_goals.day, D30)
	for day in [D29, D30, D29]:
		_at(day)
		_gs.ensure_daily_goals()
		assert_eq(_gs.daily_goals.day, D30, "%s: still the goals of %s" % [day, D30])
		assert_eq(_gs.daily_goals.goals, goals, "%s: the same goals" % day)
	_at(D31)
	_gs.ensure_daily_goals()
	assert_eq(_gs.daily_goals.day, D31, "a real new day rolls new goals")


func test_moving_the_date_back_keeps_the_arena_coin_cap() -> void:
	_at(D30)
	var got := 0
	for i in 20:
		got += _gs.try_grant_arena_combo_coins()
	assert_eq(got, ArenaDomain.COMBO_COIN_DAILY_CAP, "the daily cap")
	for day in [D29, D30, D29]:
		_at(day)
		assert_eq(_gs.try_grant_arena_combo_coins(), 0, "%s: the cap of %s still holds" % [day, D30])
	_at(D31)
	assert_gt(_gs.try_grant_arena_combo_coins(), 0, "a real new day")


## Weekly bloom je poredio samo „ista sedmica" — sedmica unazad i nazad davala je 150 C svaki put.
func test_moving_the_week_back_and_forth_blooms_once() -> void:
	_gs.reset_seasons_to_s1()
	_gs.set_active_season(SID)
	_gs.seed_unlock_index = SeedUnlockConfig.chain_size() - 1
	var ws: WeeklySeedDomain = _gs.weekly_seed
	_at(D30)
	var a := ws.seed_for_season(SID)
	assert_false(a.is_empty(), "setup: the season has a seed of the week")
	assert_eq(_gs.try_weekly_bloom(a), WeeklySeedDomain.WEEKLY_BLOOM_COINS)
	var extra := 0
	for day in [PREV_WEEK, D30, PREV_WEEK, D30]:
		_at(day)
		extra += _gs.try_weekly_bloom(ws.seed_for_season(SID))
	assert_eq(extra, 0, "moving the week back and forth: no extra bloom")
	assert_eq(_gs.wallet_coins, WeeklySeedDomain.WEEKLY_BLOOM_COINS)
	_at(NEXT_WEEK)
	assert_eq(_gs.try_weekly_bloom(ws.seed_for_season(SID)), WeeklySeedDomain.WEEKLY_BLOOM_COINS,
			"a real new week blooms again")


## Jedan dan za sve sisteme: let na zapad poslije sanduka (dan se vrati za 1). Pipov poklon tog dana
## nije izgubljen, ali je to poklon NAJVEĆEG dana — kad kalendar opet stigne do njega, nema drugog.
func test_flying_west_keeps_the_gift_and_counts_it_for_the_highest_day() -> void:
	_at(D31)
	assert_false(_gs.claim_daily_gift().is_empty(), "chest on the highest day")
	_at(D30)
	assert_false(_gs.can_claim_daily_chest(), "the day went back: the chest waits")
	assert_false(_gs.claim_pip_gift().is_empty(), "Pip's gift is not lost")
	_at(D31)
	assert_true(_gs.claim_pip_gift().is_empty(), "the gift of the highest day was already given")
	assert_false(_gs.can_claim_daily_chest())
	_at(D32)
	assert_true(_gs.can_claim_daily_chest(), "the next real day")
	assert_false(_gs.claim_pip_gift().is_empty())


## Najveći dan preživi gašenje igre; save bez ključa (stara verzija) ga izvede iz dana nagrada.
func test_the_highest_day_survives_a_restart_and_an_old_save() -> void:
	_at(D31)
	assert_false(_gs.claim_daily_gift().is_empty())
	var data: Dictionary = JSON.parse_string(_gs._build_save_text())
	_at(D30)
	_gs.set("max_seen_day", "")
	_gs._apply_save_dict(data)
	assert_false(_gs.claim_pip_gift().is_empty(), "Pip's gift is not lost")
	_at(D31)
	assert_true(_gs.claim_pip_gift().is_empty(), "after a restart: still one gift for the highest day")
	_at(D31)
	var old: Dictionary = JSON.parse_string(_gs._build_save_text())
	old.erase("max_seen_day")
	var gift: Dictionary = old.get(DailyGiftDomain.SAVE_KEY, {})
	gift["pip"] = ""
	old[DailyGiftDomain.SAVE_KEY] = gift
	_at(D30)
	_gs.set("max_seen_day", "")
	_gs._apply_save_dict(old)
	assert_false(_gs.claim_pip_gift().is_empty(), "old save: Pip's gift is not lost")
	_at(D31)
	assert_true(_gs.claim_pip_gift().is_empty(), "old save: the chest day is the highest day")

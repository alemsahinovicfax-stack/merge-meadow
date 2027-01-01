## Review N-46 (2026-12-31): sat koji je bio više od 2 dana ispred (prazna baterija, ručno namješten
## sat) se više ne čeka — dan igre postane današnji i dnevne nagrade idu dalje već sutra (prije: stoje
## dok kalendar ne stigne do tog dana). Pravilo: svaki dan igre daje nagrade najviše jednom — dani
## koje je skok preskočio su svježi, a dani koji su već bili dan igre ostaju iskorišteni. Varanje satom
## zato ne daje ništa što skok unaprijed ne daje već danas. Sat se lažira kroz `debug_today`; `set()` /
## `get()` da fajl radi i na kodu bez popravke (A/B: tamo padaju testovi, ne parsiranje).
extends "res://test/unit/game_state_test_base.gd"

## Ponedjeljak (ISO sedmica počinje ponedjeljkom) — d(7) je ponedjeljak sljedeće sedmice.
const BASE := "2031-05-12"
const SID := "country_bloom"

var _state_before: Variant
var _notes: Array = []


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.set("max_seen_day", "")
	_gs.set("day_high", "")
	_gs.set("day_gap_from", "")
	_gs.set("day_gap_to", "")
	_gs.set("day_reused", "")
	_gs.set("_day_legacy", false)
	_gs.tutorial_complete = true
	_gs.wallet_coins = 0
	_gs.last_daily_chest_day = ""
	_gs.daily_gift.reset()
	_gs.daily_goals.reset()
	_gs.arena_domain.combo_coin_day = ""
	_gs.arena_domain.combo_coins_granted_today = 0
	_gs.rewarded_spots.free_day = ""
	_gs.rewarded_spots.free_count = 0
	_gs.field_harvest.seed_days = {}
	var ws: WeeklySeedDomain = _gs.weekly_seed
	ws.active = true
	ws.debug_date = ""
	ws.week = ""
	ws.bloomed = false
	ws.set("bloomed_weeks", [] as Array[String])
	ws.picks_week = ""
	ws.picks = {}
	_notes = []
	_gs.analytics_note.connect(_grab)


func after_each() -> void:
	if _gs.analytics_note.is_connected(_grab):
		_gs.analytics_note.disconnect(_grab)
	_gs.set("debug_today", "")
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	super.after_each()


func _grab(kind: String, data: Dictionary) -> void:
	if kind == "clock_fix":
		_notes.append(data)


func _d(n: int) -> String:
	return DailyGiftDomain.days_ago(BASE, -n)


func _at(day: String) -> void:
	_gs.set("debug_today", day)


func _chest() -> bool:
	return not _gs.claim_daily_gift().is_empty()


func _pip() -> bool:
	return not _gs.claim_pip_gift().is_empty()


## Vlasnikov scenarij: sat skoči +10 dana pa se vrati; sutra je normalan dan.
func test_ten_days_ahead_and_back_then_a_normal_day() -> void:
	_at(_d(0))
	assert_true(_chest(), "the chest of the real day")
	assert_true(_pip())
	_at(_d(10))
	assert_true(_chest(), "the clock is 10 days ahead: its chest (a jump forward looks like real time)")
	assert_true(_pip())
	_at(_d(0))
	assert_eq(_gs.game_day(), _d(0), "the clock is back: the game day is today again")
	assert_false(_gs.can_claim_daily_chest(), "today was already taken")
	assert_false(_pip(), "Pip's gift of today was already taken")
	assert_eq(_gs.free_coins_left(), 0, "today's Free coins count as used")
	assert_eq(_gs.try_grant_arena_combo_coins(), 0, "today's Arena cap counts as used")
	_at(_d(1))
	assert_true(_gs.can_claim_daily_chest(), "a normal day: the chest (before the fix it waited 9 days)")
	assert_true(_chest())
	assert_true(_pip(), "a normal day: Pip's gift")
	_gs.ensure_daily_goals()
	assert_eq(_gs.daily_goals.day, _d(1), "a normal day: new daily goals")
	assert_eq(_gs.free_coins_left(), _gs.free_coins_daily(), "a normal day: Free coins")
	assert_gt(_gs.try_grant_arena_combo_coins(), 0, "a normal day: Arena combo coins")
	for i in range(2, 10):
		_at(_d(i))
		assert_true(_chest(), "day %d: the chest" % i)
	_at(_d(10))
	assert_false(_gs.can_claim_daily_chest(), "the day taken while the clock was ahead stays taken")
	assert_false(_pip())
	assert_eq(_gs.free_coins_left(), 0)
	assert_eq(_gs.try_grant_arena_combo_coins(), 0)
	_at(_d(11))
	assert_true(_chest(), "after it: normal again")


## Sat ispravljen tek sutradan: danas nikad nije bio dan igre, pa daje nagrade odmah.
func test_fixed_on_a_later_day_gives_today_at_once() -> void:
	_at(_d(0))
	assert_true(_chest())
	_at(_d(10))
	assert_true(_chest())
	_at(_d(2))
	assert_true(_gs.can_claim_daily_chest(), "today was skipped by the jump: its chest now")
	assert_true(_chest())
	assert_false(_chest(), "once")
	_at(_d(1))
	assert_eq(_gs.game_day(), _d(2), "one day back is not a clock fix (flight west)")
	assert_false(_chest())


## Do 2 dana unazad dan igre čeka kao prije (let preko vremenske zone, N-23); 3 i više = greška sata.
func test_two_days_back_waits_three_days_back_is_fixed() -> void:
	_at(_d(5))
	assert_true(_chest())
	_at(_d(3))
	assert_eq(_gs.game_day(), _d(5), "2 days back: the game day waits")
	assert_eq(_notes.size(), 0)
	_at(_d(2))
	assert_eq(_gs.game_day(), _d(2), "3 days back: the game day is today")
	assert_eq(_notes.size(), 1, "one analytics note per fix")


## Svaki dan igre daje sanduk najviše jednom, kako god se sat vrtio (ciklusi i hod unutar razmaka).
func test_clock_cheating_never_gives_a_day_twice() -> void:
	var claimed: Dictionary = {}
	var path: Array[int] = [0, 10, 0, 10, 0, 10, 0, 5, 0, 6, 0, 7, 9, 0, 9, 3, 0, 20, 0, 15, 0]
	for n in path:
		_at(_d(n))
		var day: String = _gs.game_day()
		if _chest():
			assert_false(claimed.has(day), "game day %s gave a second chest (clock at %s)" % [day, _d(n)])
			claimed[day] = true
	var after_cheat := claimed.size()
	for n in range(1, 25):
		_at(_d(n))
		var day: String = _gs.game_day()
		if _chest():
			assert_false(claimed.has(day), "real day %s: game day %s gave a second chest" % [_d(n), day])
			claimed[day] = true
	assert_lte(claimed.size(), 25, "no more chests than calendar days d0…d24")
	gut.p("cheat path: %d chests while cheating, %d in total over 25 days" % [after_cheat, claimed.size()])


## Sat koji poslije svakog restarta skoči na isti krivi datum (pa ga mreža ispravi) ne zamrzne nagrade.
func test_a_clock_that_keeps_jumping_to_the_same_wrong_day() -> void:
	_at(_d(0))
	assert_true(_chest())
	var days := 0
	for i in range(1, 8):
		_at(_d(30))
		_gs.game_day()
		_at(_d(i))
		if _chest():
			days += 1
	assert_eq(days, 7, "a chest on every real day d1…d7")
	_at(_d(30))
	assert_false(_gs.can_claim_daily_chest(), "the wrong day itself was taken")


## Varalica koja vrti sat napred-nazad ne dobije više nego skokom unaprijed (koji radi i danas).
func test_back_and_forth_gives_nothing_more() -> void:
	_at(_d(0))
	assert_true(_chest())
	assert_true(_pip())
	_at(_d(10))
	assert_true(_chest(), "the jump forward (as before)")
	assert_true(_pip(), "the jump forward: Pip's comeback gift (as before)")
	var coins := int(_gs.wallet_coins)
	var extra := 0
	for i in 10:
		_at(_d(0) if i % 2 == 0 else _d(10))
		if _chest():
			extra += 1
		if _pip():
			extra += 1
	assert_eq(extra, 0, "10 clock changes: no extra chest or gift")
	assert_eq(int(_gs.wallet_coins), coins)


## Weekly bloom: sedmica s bloomom ne daje drugi ni kad se sat vrati u nju.
func test_weekly_bloom_once_per_week_after_a_fix() -> void:
	_gs.reset_seasons_to_s1()
	_gs.set_active_season(SID)
	_gs.seed_unlock_index = SeedUnlockConfig.chain_size() - 1
	var ws: WeeklySeedDomain = _gs.weekly_seed
	_at(_d(0))
	assert_eq(_gs.try_weekly_bloom(ws.seed_for_season(SID)), WeeklySeedDomain.WEEKLY_BLOOM_COINS, "week W")
	_at(_d(10))
	assert_eq(_gs.try_weekly_bloom(ws.seed_for_season(SID)), WeeklySeedDomain.WEEKLY_BLOOM_COINS,
			"the clock in week W+1 (a jump forward, as before)")
	var extra := 0
	for n in [0, 1, 7, 10, 3, 9]:
		_at(_d(n))
		extra += _gs.try_weekly_bloom(ws.seed_for_season(SID))
	assert_eq(extra, 0, "weeks W and W+1 already bloomed")
	_at(_d(14))
	assert_eq(_gs.try_weekly_bloom(ws.seed_for_season(SID)), WeeklySeedDomain.WEEKLY_BLOOM_COINS, "week W+2")


func test_a_week_never_bloomed_is_open_after_a_fix() -> void:
	_gs.reset_seasons_to_s1()
	_gs.set_active_season(SID)
	_gs.seed_unlock_index = SeedUnlockConfig.chain_size() - 1
	var ws: WeeklySeedDomain = _gs.weekly_seed
	_at(_d(0))
	_gs.game_day()
	_at(_d(10))
	assert_eq(_gs.try_weekly_bloom(ws.seed_for_season(SID)), WeeklySeedDomain.WEEKLY_BLOOM_COINS)
	_at(_d(2))
	assert_eq(_gs.try_weekly_bloom(ws.seed_for_season(SID)), WeeklySeedDomain.WEEKLY_BLOOM_COINS,
			"week W never bloomed: the real week gives its bloom")
	_at(_d(8))
	assert_eq(_gs.try_weekly_bloom(ws.seed_for_season(SID)), 0, "week W+1 bloomed while the clock was ahead")


## Sjeme s mjesta na polju: iskorišten dan ga ne pušta, svjež dan da.
func test_field_seed_after_a_fix() -> void:
	_at(_d(0))
	_gs.game_day()
	_at(_d(10))
	_gs.field_harvest.note_seed(SID, 2, _gs.game_day())
	_at(_d(1))
	assert_true(_gs.field_can_drop_seed(SID, 2), "a fresh day: the spot can give a seed")
	_at(_d(10))
	_gs.game_day()
	assert_true(_gs.is_game_day_reused())
	assert_false(_gs.field_can_drop_seed(SID, 2), "the day taken while the clock was ahead")


## Stari save (bez day_high): dan igre 30 dana ispred se odmrzne odmah, stari dan ostaje iskorišten.
func test_old_save_frozen_ahead_is_fixed() -> void:
	_at(_d(30))
	assert_true(_chest())
	var old: Dictionary = JSON.parse_string(_gs._build_save_text())
	old.erase("day_high")
	old.erase("day_gap")
	old.erase("day_reused")
	_at(_d(0))
	_gs._apply_save_dict(old)
	assert_true(_gs.can_claim_daily_chest(), "old save: rewards today, not in 30 days")
	assert_true(_chest())
	_at(_d(30))
	assert_false(_gs.can_claim_daily_chest(), "old save: the day already taken stays taken")


## Dan igre, razmak i iskorišten dan prežive gašenje igre.
func test_the_clock_state_survives_a_restart() -> void:
	_at(_d(0))
	assert_true(_chest())
	_at(_d(10))
	assert_true(_chest())
	_at(_d(0))
	_gs.game_day()
	var data: Dictionary = JSON.parse_string(_gs._build_save_text())
	assert_eq(data.get("day_high", ""), _d(10))
	assert_eq(data.get("day_gap", []), [_d(1), _d(10)])
	assert_eq(data.get("day_reused", ""), _d(0))
	_gs.set("max_seen_day", "")
	_gs.set("day_gap_from", "")
	_gs._apply_save_dict(data)
	assert_false(_gs.can_claim_daily_chest(), "restart: today still taken")
	_at(_d(1))
	assert_true(_chest(), "restart: the next day is normal")
	_at(_d(10))
	assert_false(_gs.can_claim_daily_chest(), "restart: the day taken while ahead stays taken")


## Analitika: jedna bilješka po popravci, samo koliko je sat bio ispred i da li je danas svjež (bez datuma).
func test_analytics_note_has_no_date() -> void:
	_at(_d(0))
	_gs.game_day()
	_at(_d(40))
	_gs.game_day()
	_at(_d(3))
	_gs.game_day()
	_gs.game_day()
	assert_eq(_notes, [{"ahead": 37, "fresh": true}], "one note: 37 days ahead, today fresh")
	assert_true(AnalyticsEvents.ERROR_EVENTS.has("err_clock"), "sent as an error event (same privacy switch)")

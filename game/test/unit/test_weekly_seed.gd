## Build 24 · E3 — sjemenka sedmice (dizajn-sljedeci-talas § 8.4, § 11.6): ISO sedmica, izbor
## vrste po sezoni (samo otključane ★2 / ★3), težina ×1,5 (×1,8 s korpom) samo u runu, „Weekly
## bloom“ 150 C jednom sedmično UKUPNO, save `weekly_seed`.
extends "res://test/unit/game_state_test_base.gd"

const SID := "country_bloom"
const FROST := "frost_orchard"
## Utorak, ISO 2027-W06.
const DAY := "2027-02-09"

var _state_before: Dictionary
var _ws: WeeklySeedDomain


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.reset_seasons_to_s1()
	_gs.set_active_season(SID)
	_gs.seed_unlock_index = SeedUnlockConfig.chain_size() - 1
	_gs.loadout_type_id = ""
	_gs.wallet_coins = 0
	_ws = _gs.weekly_seed
	_ws.active = true
	_ws.debug_date = DAY
	_ws.week = ""
	_ws.bloomed = false
	_ws.bloomed_weeks.clear()
	_ws.picks_week = ""
	_ws.picks = {}


func after_each() -> void:
	_ws.debug_date = ""
	_ws.active = true
	if _state_before != null:
		_gs._apply_save_dict(_state_before)
	super.after_each()


func test_iso_week_keys_across_new_year() -> void:
	assert_eq(WeeklySeedDomain.week_key("2027-02-09"), "2027-W06")
	assert_eq(WeeklySeedDomain.week_key("2026-12-31"), "2026-W53", "Thursday 31.12.2026 is week 53")
	assert_eq(WeeklySeedDomain.week_key("2027-01-01"), "2026-W53", "1.1.2027 still belongs to 2026-W53")
	assert_eq(WeeklySeedDomain.week_key("2027-01-03"), "2026-W53", "Sunday ends the week")
	assert_eq(WeeklySeedDomain.week_key("2027-01-04"), "2027-W01", "Monday starts week 1")
	assert_eq(WeeklySeedDomain.week_key("2024-12-30"), "2025-W01", "30.12.2024 is already 2025-W01")
	assert_eq(WeeklySeedDomain.week_key("2021-01-03"), "2020-W53")
	assert_eq(WeeklySeedDomain.week_key("2026-12-25"), "2026-W52")


func test_index_formula_and_year_rollover() -> void:
	assert_eq(WeeklySeedDomain.pick_index(2027, 6, 1, 3), posmod(2027 * 53 + 6 + 1, 3))
	assert_eq(WeeklySeedDomain.pick_index(2027, 6, 1, 0), -1, "no candidates, no seed")
	# Godina u formuli: zadnja sedmica i prva sljedeće godine ne daju isti indeks (3 kandidata).
	var last := WeeklySeedDomain.pick_index(2026, 53, 1, 3)
	var first := WeeklySeedDomain.pick_index(2027, 1, 1, 3)
	assert_ne(last, first, "week 53 → week 1 must not repeat the same seed")


func test_same_week_same_seed_next_week_other() -> void:
	var a: String = _ws.seed_for_season(SID)
	assert_false(a.is_empty(), "country bloom has a seed of the week")
	_ws.debug_date = "2027-02-14"  # nedjelja iste sedmice
	assert_eq(_ws.seed_for_season(SID), a, "the whole week keeps the same seed")
	_ws.debug_date = "2027-02-15"  # ponedjeljak, nova sedmica
	assert_ne(_ws.seed_for_season(SID), a, "a new week picks another seed")


func test_only_unlocked_rare_and_epic() -> void:
	var list: Array[String] = _ws.candidates(SID)
	assert_eq(list, ["tulip", "sunflower", "pumpkin"] as Array[String], "★2 / ★3 in roster order")
	for t in list:
		assert_gt(int(_gs.get_seed_rarity(t)), 1)
	# Zaključane vrste nisu kandidati; bez otključanih ★2 / ★3 nema sjemenke sedmice.
	_gs.seed_unlock_index = 0
	assert_eq(_ws.candidates(SID).size(), 0, "only unlocked types count")
	assert_eq(_ws.seed_for_season(SID), "", "no candidates → no seed of the week")
	for d in ["2027-02-09", "2027-03-01", "2027-07-20", "2028-01-03"]:
		_gs.seed_unlock_index = SeedUnlockConfig.chain_size() - 1
		_ws.debug_date = d
		var t: String = _ws.seed_for_season(SID)
		assert_true(["tulip", "sunflower", "pumpkin"].has(t), "%s → %s" % [d, t])


func test_run_weight_one_and_a_half_and_with_basket() -> void:
	var week_type: String = _ws.seed_for_season(SID)
	var mults: Dictionary = _gs.weekly_run_mults()
	assert_almost_eq(float(mults.get(week_type, 0.0)), 1.5, 0.0001, "×1.5 in the run")
	var pool: Array[String] = _gs.get_active_season_spawn_types()
	var rar: Array[int] = []
	for t in pool:
		rar.append(int(_gs.get_seed_rarity(t)))
	var plain := RunBalance._w(pool, rar, pool.find(week_type), 0.4, 0.24, "", 1.0)
	var week := RunBalance._w(pool, rar, pool.find(week_type), 0.4, 0.24, "", 1.0, mults)
	var both := RunBalance._w(pool, rar, pool.find(week_type), 0.4, 0.24, week_type, 1.0 + GameState.LOADOUT_SEED_BONUS, mults)
	assert_almost_eq(week / plain, 1.5, 0.0001)
	assert_almost_eq(both / plain, 1.8, 0.0001, "basket ×1.2 times week ×1.5")
	# Statistika kroz pravi izbor: run (sedmica) vs Loot Burst (bez sedmice).
	var want := RunBalance.type_share(pool, rar, week_type, 0.4, 0.24, "", 1.0, mults)
	var want_burst := RunBalance.type_share(pool, rar, week_type, RunBalance.BASE_RARE2, RunBalance.BASE_RARE3)
	seed(7)
	var run_hits := 0
	for i in 6000:
		if _gs.pick_run_seed_type(0.4, 0.24) == week_type:
			run_hits += 1
	seed(7)
	var burst_hits := 0
	for i in 6000:
		if _gs.pick_random_run_seed_type() == week_type:
			burst_hits += 1
	assert_almost_eq(float(run_hits) / 6000.0, want, 0.02, "run share follows ×1.5")
	assert_almost_eq(float(burst_hits) / 6000.0, want_burst, 0.02, "Loot Burst outside a run has no week weight")


func test_seed_chance_unchanged() -> void:
	# Sjemenka sedmice mijenja samo KOJA vrsta padne, ne šansu da nagrada bude sjeme.
	assert_almost_eq(_gs.loadout_seed_chance(0.3, 0.49, 0.48), 0.3, 0.000001)


func test_bloom_once_per_week_in_total() -> void:
	_gs.debug_unlock_all_seasons()
	var a: String = _ws.seed_for_season(SID)
	var b: String = _ws.seed_for_season(FROST)
	assert_false(b.is_empty(), "frost has a seed of the week once unlocked")
	assert_eq(_gs.try_weekly_bloom("clover"), 0, "a common seed never blooms the week")
	assert_eq(_gs.try_weekly_bloom(a), 150, "first T3 of the seed of the week: +150")
	assert_eq(int(_gs.wallet_coins), 150)
	assert_true(_gs.weekly_bloom_done())
	assert_eq(_gs.try_weekly_bloom(a), 0, "second T3 of the same seed: nothing")
	assert_eq(_gs.try_weekly_bloom(b), 0, "seed of the week of another season, same week: nothing")
	assert_eq(int(_gs.wallet_coins), 150, "150 once per week in total")
	_ws.debug_date = "2027-02-16"
	assert_false(_gs.weekly_bloom_done(), "a new week starts fresh")
	assert_eq(_gs.try_weekly_bloom(_ws.seed_for_season(FROST)), 150, "next week: +150 again")


## Integracija build 24: Weekly bloom = izvor coina `week` + rijetki događaj `weekly_bloom` {s}.
func test_bloom_reports_source_and_event() -> void:
	var notes: Array = []
	var grab := func(kind: String, data: Dictionary) -> void: notes.append([kind, data.duplicate()])
	_gs.analytics_note.connect(grab)
	var a: String = _ws.seed_for_season(SID)
	assert_eq(_gs.try_weekly_bloom(a), 150)
	assert_eq(_gs.try_weekly_bloom(a), 0)
	_gs.analytics_note.disconnect(grab)
	assert_eq(notes, [["coins", {"n": 150, "src": "week"}], ["weekly_bloom", {"s": SID}]], "one bloom, one note each")
	assert_true(AnalyticsEvents.summary_key_ok("e_week"))


func test_save_round_trip_and_old_save() -> void:
	_gs.try_weekly_bloom(_ws.seed_for_season(SID))
	var data: Dictionary = JSON.parse_string(_gs._build_save_text())
	var picked: String = _ws.seed_for_season(SID)
	assert_eq(data.get("weekly_seed", {}), {
		"week": "2027-W06", "bloomed": true, "weeks": ["2027-W06"], "picks_week": "2027-W06", "picks": {SID: picked},
	})
	_ws.bloomed = false
	_ws.week = ""
	_ws.bloomed_weeks.clear()
	_ws.picks = {}
	_gs._apply_save_dict(data)
	assert_true(_gs.weekly_bloom_done(), "bloom survives a save")
	assert_eq(_ws.picks, {SID: picked}, "the pick of the week survives a save")
	data.erase("weekly_seed")
	_gs._apply_save_dict(data)
	assert_false(_gs.weekly_bloom_done(), "old save without the key: nothing collected yet")
	assert_eq(_ws.week, "")
	assert_eq(_ws.picks, {}, "old save: nothing picked yet")


## Build 24 pregled #3: nov igrač otključa novu ★2 / ★3 usred sedmice → sjemenka sedmice ostaje ista
## (i poslije restarta), a sljedeća sedmica bira iz pune liste.
func test_unlock_mid_week_keeps_the_seed() -> void:
	var tulip_at := SeedUnlockConfig.get_index("tulip")
	assert_gt(tulip_at, 0, "setup: Barn Tulip is in the unlock chain")
	_gs.seed_unlock_index = tulip_at
	assert_eq(_ws.candidates(SID), ["tulip"] as Array[String], "setup: a new player has only Tulip among ★2 / ★3")
	assert_eq(_ws.seed_for_season(SID), "tulip")
	var def: SeasonDef = _gs.get_season_def(SID)
	var w := WeeklySeedDomain.iso_week(DAY)
	var full: Array[String] = ["tulip", "sunflower", "pumpkin"]
	var formula := full[WeeklySeedDomain.pick_index(w.x, w.y, def.order, full.size())]
	assert_ne(formula, "tulip", "setup: with all three the formula picks another seed this week")
	# Wednesday: Sunfence and Harvest Pumpkin unlock (lifetime chain).
	_ws.debug_date = "2027-02-10"
	_gs.seed_unlock_index = SeedUnlockConfig.chain_size() - 1
	assert_eq(_ws.candidates(SID), full)
	assert_eq(_ws.seed_for_season(SID), "tulip", "an unlock mid-week keeps the seed of the week")
	assert_true(_gs.is_weekly_seed("tulip"))
	assert_false(_gs.is_weekly_seed(formula), "the new type is not the seed of the week yet")
	assert_almost_eq(float(_gs.weekly_run_mults().get("tulip", 0.0)), 1.5, 0.0001, "the run weight stays on Tulip")
	# Restart usred sedmice: izbor je u saveu.
	var data: Dictionary = JSON.parse_string(_gs._build_save_text())
	_ws.picks_week = ""
	_ws.picks = {}
	_gs._apply_save_dict(data)
	assert_eq(_ws.seed_for_season(SID), "tulip", "after a restart the week keeps Tulip")
	# Sljedeća sedmica: formula na punoj listi.
	_ws.debug_date = "2027-02-15"
	var w2 := WeeklySeedDomain.iso_week("2027-02-15")
	assert_eq(_ws.seed_for_season(SID), full[WeeklySeedDomain.pick_index(w2.x, w2.y, def.order, full.size())], "a new week picks from the full list")


func test_journal_entry_flag_and_off_switch() -> void:
	var week_type: String = _ws.seed_for_season(SID)
	var flagged: Array[String] = []
	for e in _gs.get_collection_journal_entries():
		if bool(e.get("week_seed", false)) and SeedCatalog.season_id_for(str(e.type_id)) == SID:
			flagged.append(str(e.type_id))
	assert_eq(flagged, [week_type] as Array[String], "one Journal row per season has the badge")
	_ws.active = false
	assert_eq(_ws.seed_for_season(SID), "")
	assert_true(_gs.weekly_run_mults().is_empty())
	assert_eq(_gs.try_weekly_bloom(week_type), 0)

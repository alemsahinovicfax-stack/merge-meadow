## Build 24 · težina levela 15–25 (BAL-01, docs/06-production/build-24/tezina-levela.md): blaža kriva i
## Second wind iza prekidača u levels.json "assist". Review N-28: Second wind je UKLJUČEN, blaža kriva
## isključena; isključeno = igra ista kao prije (testovi „off" ga gase sami).
## Brojač padova zaredom (po sezoni, u saveu), zaključan run (Revive ga ne mijenja), Endless i ponavljanje
## pređenog levela bez pomoći, analitika (`sw` / `swr` / `swp`, `second_wind`). Run scena: level_assist_smoke.
extends "res://test/unit/game_state_test_base.gd"

const SID := "country_bloom"
const NOW := 1_800_000_000
## Polja koja blaža kriva ne dira (brzina, rampa, trajanje, plijen).
const SAME_FIELDS: Array[String] = [
	"duration_sec", "scroll_speed_mult", "speed_ramp", "spawn_interval", "spawn_chance",
	"obstacle_chance", "pickup_seed_chance", "rare2_mult", "rare3_mult", "obstacle_rate_mult",
]

var _notes: Array = []
var _state_before: Variant


func before_each() -> void:
	super.before_each()
	RunLevelLibrary.reload_assist()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.reset_seasons_to_s1()
	_gs.set_active_season(SID)
	_gs.tutorial_complete = true
	_gs.run_is_endless = false
	_gs.revive_used_this_run = false
	_gs.loot_doubled = false
	_gs.run_second_wind_cut = 0.0
	_gs.level_path_domain.reset()
	_notes.clear()
	_gs.analytics_note.connect(_on_note)


func after_each() -> void:
	_gs.analytics_note.disconnect(_on_note)
	RunLevelLibrary.reload_assist()
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	_gs.run_is_endless = false
	_gs.revive_used_this_run = false
	_gs.run_second_wind_cut = 0.0
	super.after_each()
	_gs.load_player_save()


func _on_note(kind: String, data: Dictionary) -> void:
	_notes.append([kind, data.duplicate()])


func _of(kind: String) -> Array:
	return _notes.filter(func(n: Array) -> bool: return n[0] == kind).map(func(n: Array) -> Dictionary: return n[1])


## Pokušaj na kamenu na kojem Pip stoji koji padne (Play / Retry → pad).
func _fail_frontier() -> void:
	_gs.begin_fresh_run()
	_gs.finish_run({}, 0, true, 12.0, 0)


func _pass_frontier() -> void:
	_gs.begin_fresh_run()
	_gs.finish_run({}, 0, false, 60.0, 0)


# --- prekidači ------------------------------------------------------------------------

func test_switches_in_the_data() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(RunLevelLibrary.LEVELS_PATH))
	assert_true(raw is Dictionary and (raw as Dictionary).has("assist"), "levels.json has the assist block")
	var assist: Dictionary = (raw as Dictionary).get("assist", {})
	assert_false(bool(assist.get("gentle_curve", true)), "gentle curve OFF until the data says so")
	# Review N-28: Second wind ON — pomaže samo poslije 3 pada zaredom; bez njega lagan igrač ne pređe L20.
	assert_true(bool(assist.get("second_wind", false)), "Second wind ON (review N-28)")
	assert_false(RunLevelLibrary.gentle_curve_enabled)
	assert_true(RunLevelLibrary.second_wind_enabled)
	assert_eq(RunLevelLibrary.second_wind_after_fails, 3)
	assert_almost_eq(RunLevelLibrary.second_wind_cut_per_step, 0.1, 0.0001)
	assert_almost_eq(RunLevelLibrary.second_wind_max_cut, 0.3, 0.0001)


func test_off_means_the_game_is_as_before() -> void:
	RunLevelLibrary.set_assist(false, false)
	for n in range(1, 26):
		var cfg = RunLevelLibrary.get_level(n)
		assert_same(cfg, RunLevelLibrary.base_level(n), "level %d is the table row" % n)
		assert_eq(cfg.obstacle_scale, 1.0, "level %d: full obstacle stream" % n)
	# Pet padova zaredom na levelu 18: s isključenim Second windom run je isti kao tabela.
	_gs.level_path_domain.set_level(SID, 18)
	for _i in 5:
		_fail_frontier()
	assert_eq(_gs.level_path_domain.fail_streak_of(SID, 18), 5, "the streak is still counted")
	_gs.begin_fresh_run()
	assert_eq(_gs.run_second_wind_cut, 0.0)
	assert_false(_gs.is_second_wind_run())
	assert_same(_gs.get_active_run_level_config(), RunLevelLibrary.base_level(18))


# --- blaža kriva ----------------------------------------------------------------------

func test_gentle_curve_eases_only_levels_15_to_25() -> void:
	RunLevelLibrary.set_assist(true, false)
	var prev_scale := 1.0
	var prev_pairs := 0.0
	for n in range(1, 26):
		var g = RunLevelLibrary.get_level(n)
		var b = RunLevelLibrary.base_level(n)
		if n < 15:
			assert_same(g, b, "level %d unchanged" % n)
			continue
		assert_lt(g.obstacle_scale, 1.0, "level %d has fewer obstacle rows" % n)
		assert_lte(g.obstacle_scale, prev_scale, "level %d not emptier than %d" % [n - 1, n])
		assert_lte(g.pair_chance, b.pair_chance, "level %d: pairs never above the table" % n)
		assert_gte(g.pair_chance, prev_pairs, "level %d: pairs still grow" % n)
		for f in SAME_FIELDS:
			assert_eq(g.get(f), b.get(f), "level %d: %s as in the table" % [n, f])
		assert_eq(b.obstacle_scale, 1.0, "level %d: the table row is untouched" % n)
		prev_scale = g.obstacle_scale
		prev_pairs = g.pair_chance
	# Kalibracija (tezina-levela.md § 3): level 20 = 0,53 toka prepreka, parovi 0,35.
	assert_almost_eq(RunLevelLibrary.get_level(20).obstacle_scale, 0.53, 0.0001)
	assert_almost_eq(RunLevelLibrary.get_level(20).pair_chance, 0.35, 0.0001)
	assert_almost_eq(RunLevelLibrary.get_level(25).obstacle_scale, 0.40, 0.0001)
	# Run na levelu 20 dobije blažu krivu; isključeno → opet tabela.
	_gs.level_path_domain.set_level(SID, 20)
	_gs.begin_fresh_run()
	assert_almost_eq(_gs.get_active_run_level_config().obstacle_scale, 0.53, 0.0001)
	RunLevelLibrary.set_assist(false, false)
	assert_same(RunLevelLibrary.get_level(20), RunLevelLibrary.base_level(20))


# --- Second wind ----------------------------------------------------------------------

func test_second_wind_steps_with_fails_in_a_row() -> void:
	RunLevelLibrary.set_assist(false, true)
	_gs.level_path_domain.set_level(SID, 17)
	var want := {1: 0.0, 2: 0.0, 3: 0.1, 4: 0.1, 5: 0.1, 6: 0.2, 8: 0.2, 9: 0.3, 12: 0.3}
	var fails := 0
	for n in [1, 2, 3, 4, 5, 6, 8, 9, 12]:
		while fails < n:
			_fail_frontier()
			fails += 1
		_gs.begin_fresh_run()
		assert_almost_eq(_gs.run_second_wind_cut, float(want[n]), 0.0001, "%d fails in a row" % n)
	assert_true(_gs.is_second_wind_run())
	assert_almost_eq(_gs.get_active_run_level_config().obstacle_scale, 0.7, 0.0001, "max 30 % fewer")
	assert_eq(RunLevelLibrary.base_level(17).obstacle_scale, 1.0, "the table row is not changed")
	# Prolaz briše niz: Pip ide na 18 i kreće od nule.
	_pass_frontier()
	assert_eq(_gs.level_path_domain.level_of(SID), 18)
	assert_eq(_gs.level_path_domain.fail_streak_of(SID, 17), 0)
	assert_eq(_gs.level_path_domain.fail_streak_of(SID, 18), 0)
	_gs.begin_fresh_run()
	assert_eq(_gs.run_second_wind_cut, 0.0, "a new level starts without help")


## Review N-28: Second wind kako ide u igru (levels.json) — besplatan i bez reklame. Tri obična pada
## zaredom (bez Revivea, bez ijedne reklame) i sljedeći pokušaj ima manje prepreka; ništa se ne plaća,
## isto i kad su reklame uklonjene; nijedno mjesto reklame ni ponuda u Shopu ga ne prodaje.
func test_shipped_second_wind_is_free_and_needs_no_ad() -> void:
	assert_true(RunLevelLibrary.second_wind_enabled, "levels.json: Second wind ON")
	assert_false(RunLevelLibrary.gentle_curve_enabled, "levels.json: only Second wind (gentle curve OFF)")
	_gs.level_path_domain.set_level(SID, 18)
	_gs.wallet_coins = 1234
	for _i in 2:
		_fail_frontier()
	_gs.begin_fresh_run()
	assert_eq(_gs.run_second_wind_cut, 0.0, "two fails: no help yet")
	_gs.finish_run({}, 0, true, 12.0, 0)
	var wallet: int = _gs.wallet_coins
	for removed in [false, true]:
		_gs.ads_removed = removed
		_gs.begin_fresh_run()
		assert_almost_eq(_gs.run_second_wind_cut, 0.1, 0.0001, "3 fails in a row (ads removed: %s)" % removed)
		assert_true(_gs.is_second_wind_run())
		assert_almost_eq(_gs.get_active_run_level_config().obstacle_scale, 0.9, 0.0001)
	assert_eq(_gs.wallet_coins, wallet, "Second wind costs nothing")
	for placement in MonetizationConfig.REWARDED_PLACEMENTS:
		assert_eq(str(placement).find("wind"), -1, "no ad placement sells Second wind")
	for sku in MonetizationConfig.IAP_PRODUCTS:
		assert_eq(str(sku).find("wind"), -1, "no paid offer sells Second wind")


## Build 24 pregled #5: izlaz iz runa (Pauza → Quit) nije pad — niz padova ostaje isti (ni ne
## raste ni ne briše se), nema stepenice `second_wind`, Pip ostaje na kamenu.
func test_quit_does_not_count_as_a_fail() -> void:
	RunLevelLibrary.set_assist(false, true)
	_gs.level_path_domain.set_level(SID, 18)
	_fail_frontier()
	_fail_frontier()
	for _i in 3:
		_gs.begin_fresh_run()
		_gs.finish_run({}, 0, true, 12.0, 0, true)
	assert_eq(_gs.level_path_domain.fail_streak_of(SID, 18), 2, "three quits leave the streak at two fails")
	assert_true(_of("second_wind").is_empty(), "quits never reach a Second wind step")
	var runs := _of("run")
	assert_eq(runs.size(), 5)
	assert_true(bool(runs[4].get("quit", false)), "the run note says it was a quit")
	assert_false(bool(runs[1].get("quit", true)), "a real fail is not a quit")
	assert_eq(_gs.level_path_domain.level_of(SID), 18, "a quit does not move Pip")
	_gs.begin_fresh_run()
	assert_eq(_gs.run_second_wind_cut, 0.0, "two real fails: no help yet")
	_fail_frontier()
	assert_eq(_gs.level_path_domain.fail_streak_of(SID, 18), 3, "the next real fail continues the streak")
	assert_eq(_of("second_wind").size(), 1)


func test_second_wind_stacks_on_the_gentle_curve() -> void:
	RunLevelLibrary.set_assist(true, true)
	_gs.level_path_domain.set_level(SID, 20)
	for _i in 3:
		_fail_frontier()
	_gs.begin_fresh_run()
	assert_almost_eq(_gs.get_active_run_level_config().obstacle_scale, 0.53 * 0.9, 0.0001)
	assert_almost_eq(RunLevelLibrary.get_level(20).obstacle_scale, 0.53, 0.0001, "curve row not changed")


func test_revive_keeps_the_run_and_counts_one_fail() -> void:
	RunLevelLibrary.set_assist(false, true)
	_gs.level_path_domain.set_level(SID, 19)
	_fail_frontier()
	_fail_frontier()
	_gs.begin_fresh_run()
	assert_eq(_gs.run_second_wind_cut, 0.0)
	_gs.finish_run({}, 0, true, 12.0, 0)
	assert_eq(_gs.level_path_domain.fail_streak_of(SID, 19), 3)
	assert_true(_gs._apply_revive_clawback())
	assert_eq(_gs.run_second_wind_cut, 0.0, "Revive continues the same run: no help mid-run")
	_gs.finish_run({}, 0, true, 30.0, 0)
	assert_eq(_gs.level_path_domain.fail_streak_of(SID, 19), 3, "the end after Revive is the same fail")
	_gs.begin_fresh_run()
	assert_almost_eq(_gs.run_second_wind_cut, 0.1, 0.0001)
	# Prolaz poslije Revivea briše niz.
	_gs.finish_run({}, 0, true, 12.0, 0)
	assert_true(_gs._apply_revive_clawback())
	_gs.finish_run({}, 0, false, 60.0, 0)
	assert_eq(_gs.level_path_domain.level_of(SID), 20)
	assert_true(_gs.level_path_domain.fail_streak.is_empty())


func test_no_second_wind_in_endless_or_replay() -> void:
	RunLevelLibrary.set_assist(false, true)
	var lp: LevelPathDomain = _gs.level_path_domain
	lp.set_level(SID, 17)
	for _i in 3:
		lp.note_fail(SID, 17)
	_gs.begin_endless_run()
	assert_eq(_gs.run_second_wind_cut, 0.0, "Endless never gets help")
	_gs.finish_run({}, 0, true, 40.0, 0)
	assert_eq(lp.fail_streak_of(SID, 17), 3, "an Endless fall is not a level fail")
	_gs.run_is_endless = false
	# Put pređen: Play ponavlja 25, to nije kamen na kojem Pip stoji.
	lp.set_level(SID, LevelPathDomain.COMPLETE)
	for _i in 3:
		lp.note_fail(SID, 25)
	_gs.begin_fresh_run()
	assert_eq(_gs.run_second_wind_cut, 0.0, "replaying a passed level gets no help")
	var before := lp.fail_streak_of(SID, 25)
	_gs.finish_run({}, 0, true, 12.0, 0)
	assert_eq(lp.fail_streak_of(SID, 25), before, "a replay fail is not counted")


func test_streak_is_per_season_level_and_saved() -> void:
	var lp: LevelPathDomain = _gs.level_path_domain
	assert_eq(lp.note_fail(SID, 12), 1)
	assert_eq(lp.note_fail(SID, 12), 2)
	assert_eq(lp.note_fail("frost_orchard", 4), 1)
	assert_eq(lp.fail_streak_of(SID, 13), 0, "another level starts from 0")
	assert_eq(lp.note_fail(SID, 13), 1, "a fail on a new level restarts the streak")
	var copy := LevelPathDomain.new(_gs)
	copy.apply_from_save(lp.to_save_dict())
	assert_eq(copy.fail_streak_of(SID, 13), 1)
	assert_eq(copy.fail_streak_of("frost_orchard", 4), 1)
	var old := LevelPathDomain.new(_gs)
	old.apply_from_save({"season_levels": {SID: 5}})
	assert_true(old.fail_streak.is_empty(), "a save from before build 24 has no streak")
	var bad := LevelPathDomain.new(_gs)
	bad.apply_from_save({"season_fail_streak": {SID: "x", "frost_orchard": {"level": 99, "fails": -3}}})
	assert_true(bad.fail_streak.is_empty(), "broken rows are dropped")
	lp.clear_fail_streak(SID)
	assert_eq(lp.fail_streak_of(SID, 13), 0)


# --- analitika ------------------------------------------------------------------------

func test_game_notes_a_new_step_only() -> void:
	RunLevelLibrary.set_assist(false, false)
	_gs.level_path_domain.set_level(SID, 16)
	for _i in 10:
		_fail_frontier()
	var off: Array = _of("second_wind")
	assert_eq(off.map(func(d: Dictionary) -> int: return int(d.step)), [1, 2, 3], "fails 3 / 6 / 9, not 10")
	assert_eq(off.map(func(d: Dictionary) -> int: return int(d.fails)), [3, 6, 9])
	for d in off:
		assert_false(bool(d.on), "counted while OFF (how often it would help)")
		assert_eq(int(d.level), 16)
	_notes.clear()
	RunLevelLibrary.set_assist(true, true)
	_gs.level_path_domain.clear_fail_streak(SID)
	for _i in 3:
		_fail_frontier()
	var on: Array = _of("second_wind")
	assert_eq(on.size(), 1)
	assert_true(bool(on[0].on))
	assert_true(bool(on[0].gentle))
	_pass_frontier()
	var runs: Array = _of("run")
	assert_false(bool(runs[2].second_wind), "third fail had no help yet")
	assert_true(bool(runs[3].second_wind), "the pass after 3 fails had Second wind")


func test_events_tally_and_send_second_wind() -> void:
	var ev := AnalyticsEvents.new()
	var stamp := {"ts": NOW, "session": "s1", "sys": {"appVersion": "1.0.5", "isDebug": false}}
	assert_false(ev.note_second_wind(16, 3, 1, false, false, 4, stamp), "OFF: only the tally")
	assert_eq(int(ev.tally.get("sw", 0)), 1)
	assert_true(ev.queue.is_empty())
	assert_true(ev.note_second_wind(16, 6, 2, true, true, 4, stamp))
	assert_eq(ev.queue.size(), 1)
	var e: Dictionary = ev.queue[0]
	assert_eq(str(e.eventName), "second_wind")
	assert_eq(e.props, {"l": 16, "st": 2, "f": 6, "g": 1, "d": 4})
	for k in e.props:
		assert_true(e.props[k] is int, "%s is a number (no free text)" % k)
	assert_false(ev.note_second_wind(16, 3, 0, true, false, 4, stamp), "step 0 is not a step")
	assert_false(ev.note_second_wind(16, 3, 1, true, false, -1, stamp), "unknown day: nothing")
	# Pokušaj s pomoći: prvi kraj → swr; prolaz (i poslije Revivea) → swp; bez pomoći ništa.
	ev.note_run(16, true, false, true, true, 4, 10, 30, stamp, true)
	ev.note_run(16, true, false, false, true, 4, 10, 30, stamp, true)
	ev.note_run(16, false, false, false, true, 4, 10, 30, stamp, true)
	ev.note_run(16, false, false, true, true, 4, 10, 30, stamp, false)
	ev.note_run(16, true, false, true, false, 4, 10, 30, stamp, true)
	assert_eq(int(ev.tally.get("swr", 0)), 1)
	assert_eq(int(ev.tally.get("swp", 0)), 1)
	assert_eq(int(ev.tally.get("sw", 0)), 2)
	for k in ["sw", "swr", "swp"]:
		assert_true(AnalyticsEvents.summary_key_ok(k), k)
	assert_false(AnalyticsEvents.summary_key_ok("swx"))
	var copy := AnalyticsEvents.new()
	copy.from_dict(ev.to_dict())
	assert_eq(int(copy.tally.get("swr", 0)), 1, "the tally survives a restart")
	assert_true(ev.flush_summary(4, 500, stamp))
	var props: Dictionary = (ev.queue.back() as Dictionary).props
	assert_eq(int(props.get("sw", 0)), 2)
	assert_eq(int(props.get("swr", 0)), 1)
	assert_eq(int(props.get("swp", 0)), 1)

## Build 23 · G1 Daily Goals (DG-01): domena (izbor zadataka po danu i kontekstu, napredak, claim,
## bonus, prenos nepokupljenog u novi dan, save, Revive) i GameState kuke (run, berba, Arena, Camp,
## novčanik, korpa, signal za analitiku). Plan: docs/06-production/build-23/daily-goals.md.
extends "res://test/unit/game_state_test_base.gd"

const DailyGoals := preload("res://scripts/economy/daily_goals.gd")

const FULL_CTX := {"arena": true, "endless": true, "harvest_spots": 6, "extra_flowers": 9}
const BARE_CTX := {"arena": false, "endless": false, "harvest_spots": 0, "extra_flowers": 0}

var _state_before: Variant
var _events: Array = []


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.tutorial_complete = true
	_gs.daily_goals.reset()
	_events.clear()
	if not _gs.daily_goals_event.is_connected(_on_goal_event):
		_gs.daily_goals_event.connect(_on_goal_event)


func after_each() -> void:
	if _gs.daily_goals_event.is_connected(_on_goal_event):
		_gs.daily_goals_event.disconnect(_on_goal_event)
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	super.after_each()


func _on_goal_event(event_name: String, props: Dictionary) -> void:
	_events.append([event_name, props])


func _event_names() -> Array:
	return _events.map(func(e: Array) -> String: return str(e[0]))


func _days(n: int) -> Array[String]:
	var out: Array[String] = []
	for i in n:
		out.append(Time.get_date_string_from_unix_time(1_800_000_000 + i * 86400))
	return out


## Domena sa zadanim zadacima (bez RNG-a): [[kind, target], …].
func _fixed(spec: Array) -> Variant:
	var dg: Variant = DailyGoals.new()
	dg.day = "2027-01-05"
	for e in spec:
		dg.goals.append({"k": str(e[0]), "t": int(e[1]), "p": 0, "c": false})
	return dg


# --- izbor zadataka ----------------------------------------------------------------

func test_roll_is_three_distinct_and_deterministic() -> void:
	for day in _days(40):
		var a: Array[Dictionary] = DailyGoals.roll(day, FULL_CTX)
		var b: Array[Dictionary] = DailyGoals.roll(day, FULL_CTX)
		assert_eq(a, b, "same day, same goals (%s)" % day)
		assert_eq(a.size(), 3)
		var kinds := {}
		for g in a:
			kinds[str(g.k)] = true
			assert_true(DailyGoals.KINDS.has(str(g.k)))
			assert_gt(int(g.t), 0)
			assert_eq(int(g.p), 0)
			assert_false(bool(g.c))
		assert_eq(kinds.size(), 3, "three different kinds on %s" % day)


func test_roll_offers_only_what_the_player_can_do() -> void:
	var blocked := ["merge", "bloom", "combo", "sell", "harvest", "endless"]
	for day in _days(60):
		for g in DailyGoals.roll(day, BARE_CTX):
			assert_false(blocked.has(str(g.k)), "%s offered without Arena / field / Endless (%s)" % [g.k, day])


func test_roll_uses_every_kind_when_everything_is_open() -> void:
	var seen := {}
	for day in _days(120):
		for g in DailyGoals.roll(day, FULL_CTX):
			seen[str(g.k)] = true
	for k in DailyGoals.KINDS:
		assert_true(seen.has(k), "kind %s shows up within 120 days" % k)


func test_slot_zero_is_always_a_run_goal() -> void:
	for day in _days(40):
		var k := str(DailyGoals.roll(day, FULL_CTX)[0].k)
		assert_true(k in ["runs", "levels", "endless"], "slot 0 = run goal, got %s" % k)


func test_harvest_target_never_above_grown_spots() -> void:
	var ctx := FULL_CTX.duplicate()
	ctx["harvest_spots"] = 1
	var found := false
	for day in _days(120):
		for g in DailyGoals.roll(day, ctx):
			if str(g.k) == "harvest":
				found = true
				assert_eq(int(g.t), 1, "one grown spot = pick one bloom")
	assert_true(found, "harvest offered with one grown spot")


func test_sell_needs_enough_extra_flowers() -> void:
	var ctx := FULL_CTX.duplicate()
	ctx["extra_flowers"] = DailyGoals.SELL_TARGET - 1
	for day in _days(80):
		for g in DailyGoals.roll(day, ctx):
			assert_ne(str(g.k), "sell", "not enough extra flowers: no sell goal")


# --- napredak, claim, bonus ----------------------------------------------------------

func test_progress_caps_and_reports_done_once() -> void:
	var dg: Variant = _fixed([["runs", 3], ["run_coins", 80], ["merge", 6]])
	assert_eq(dg.note("runs", 1), [] as Array[int])
	assert_eq(dg.note("runs", 5), [0] as Array[int], "reaching the target reports the slot")
	assert_eq(int(dg.goals[0].p), 3, "progress caps at the target")
	assert_eq(dg.note("runs", 1), [] as Array[int], "done goal does not report again")
	assert_eq(dg.note("sell", 3), [] as Array[int], "kind not in today's goals: nothing")


func test_claim_only_when_done_and_once() -> void:
	var dg: Variant = _fixed([["runs", 2], ["run_coins", 80], ["merge", 6]])
	assert_eq(dg.claim(0), 0, "not done: nothing")
	dg.note("runs", 2)
	assert_true(dg.can_claim(0))
	assert_eq(dg.claimable_count(), 1)
	assert_eq(dg.claim(0), DailyGoals.GOAL_COINS)
	assert_eq(dg.claim(0), 0, "second claim: nothing")
	assert_eq(dg.claimable_count(), 0)
	assert_eq(dg.claim(7), 0, "bad slot: nothing")


func test_bonus_needs_all_three_done() -> void:
	var dg: Variant = _fixed([["runs", 1], ["run_coins", 10], ["merge", 1]])
	dg.note("runs", 1)
	dg.note("run_coins", 10)
	assert_false(dg.can_claim_bonus(), "two of three: no bonus")
	assert_false(dg.claim_bonus())
	dg.note("merge", 1)
	assert_true(dg.all_done())
	assert_eq(dg.claimable_count(), 4, "three goals + bonus wait")
	assert_true(dg.claim_bonus(), "bonus does not need the goals claimed first")
	assert_false(dg.claim_bonus(), "bonus once")
	assert_false(dg.all_claimed())
	for i in 3:
		dg.claim(i)
	assert_true(dg.all_claimed(), "everything claimed → New goals tomorrow")


func test_new_day_pays_out_what_was_left() -> void:
	var dg: Variant = _fixed([["runs", 1], ["run_coins", 10], ["merge", 1]])
	dg.note("runs", 1)
	dg.note("run_coins", 10)
	dg.note("merge", 1)
	dg.claim(0)
	var res: Dictionary = dg.ensure("2027-01-06", FULL_CTX)
	assert_true(bool(res.rolled))
	assert_eq(int(res.coins), DailyGoals.GOAL_COINS * 2 + DailyGoals.BONUS_COINS, "two goals + bonus paid")
	assert_eq(int(res.seeds), DailyGoals.BONUS_SEEDS)
	assert_eq(dg.day, "2027-01-06")
	assert_eq(dg.done_count(), 0, "fresh goals")
	assert_false(dg.bonus_claimed)
	var again: Dictionary = dg.ensure("2027-01-06", FULL_CTX)
	assert_false(bool(again.rolled), "same day: no new roll")


func test_missed_day_without_progress_pays_nothing() -> void:
	var dg: Variant = _fixed([["runs", 3], ["run_coins", 80], ["merge", 6]])
	dg.note("runs", 2)
	var res: Dictionary = dg.ensure("2027-01-09", FULL_CTX)
	assert_eq(int(res.coins), 0)
	assert_eq(int(res.seeds), 0)
	assert_eq(dg.goals.size(), 3, "a missed day just rolls new goals (no streak, no penalty)")


# --- run i Revive -------------------------------------------------------------------

func test_revive_counts_the_run_once_and_only_new_loot() -> void:
	var dg: Variant = _fixed([["runs", 3], ["run_coins", 100], ["levels", 1]])
	dg.start_run()
	dg.note_run(true, 30.0, false, 40, 5)
	assert_eq(int(dg.goals[0].p), 1, "fall counts the run")
	assert_eq(int(dg.goals[1].p), 40)
	assert_eq(int(dg.goals[2].p), 0, "fall is not a cleared level")
	# Revive → isti run, pobjeda: zbir coina raste na 70.
	dg.note_run(false, 60.0, false, 70, 9)
	assert_eq(int(dg.goals[0].p), 1, "revive is the same run")
	assert_eq(int(dg.goals[1].p), 70, "only the new 30 coins count")
	assert_eq(int(dg.goals[2].p), 1, "revive then win clears the level")
	dg.start_run()
	dg.note_run(false, 60.0, false, 50, 4)
	assert_eq(int(dg.goals[0].p), 2, "next run counts")
	assert_eq(int(dg.goals[1].p), 100, "capped")


func test_endless_goal_needs_two_minutes() -> void:
	var dg: Variant = _fixed([["endless", 1], ["run_seeds", 10], ["levels", 1]])
	dg.start_run()
	dg.note_run(true, 90.0, true, 0, 3)
	assert_false(dg.is_done(0), "90 s is not enough")
	assert_eq(int(dg.goals[2].p), 0, "Endless is not a cleared level")
	dg.start_run()
	dg.note_run(true, DailyGoals.ENDLESS_GOAL_SEC, true, 0, 3)
	assert_true(dg.is_done(0))


# --- save ---------------------------------------------------------------------------

func test_save_round_trip() -> void:
	var dg: Variant = _fixed([["runs", 2], ["harvest", 3], ["combo", 1]])
	dg.note("runs", 2)
	dg.claim(0)
	dg.note("harvest", 1)
	dg.carry = {"coins": 40, "seeds": 3, "type": "clover"}
	dg.opened_day = "2027-01-05"
	var copy: Variant = DailyGoals.new()
	copy.apply_from_save(dg.to_save_dict())
	assert_eq(copy.day, "2027-01-05")
	assert_eq(copy.goals, dg.goals)
	assert_eq(copy.carry, dg.carry)
	assert_eq(copy.opened_day, "2027-01-05")
	assert_true(copy.is_claimed(0))
	assert_eq(copy.take_carry(), {"coins": 40, "seeds": 3, "type": "clover"})
	assert_eq(copy.take_carry(), {}, "carry note shows once")


func test_broken_save_starts_clean() -> void:
	var dg: Variant = DailyGoals.new()
	dg.apply_from_save({"daily_goals": {"day": "2027-01-05", "goals": [{"k": "nope", "t": 2}, 7]}})
	assert_eq(dg.day, "", "unknown kinds: roll again")
	assert_eq(dg.goals.size(), 0)
	dg.apply_from_save({"daily_goals": "junk"})
	assert_eq(dg.goals.size(), 0)
	dg.apply_from_save({})
	assert_eq(dg.goals.size(), 0, "old save without the key")


# --- GameState kuke -----------------------------------------------------------------

func _gs_fixed(spec: Array) -> void:
	_gs.ensure_daily_goals()
	_gs.daily_goals.goals.clear()
	for e in spec:
		_gs.daily_goals.goals.append({"k": str(e[0]), "t": int(e[1]), "p": 0, "c": false})


func test_no_goals_before_the_tutorial() -> void:
	_gs.tutorial_complete = false
	_gs.ensure_daily_goals()
	assert_eq(_gs.daily_goals.goals.size(), 0)
	assert_false(_gs.has_daily_goal_reward())
	_gs.tutorial_complete = true
	_gs.ensure_daily_goals()
	assert_eq(_gs.daily_goals.goals.size(), 3, "rolled after the tutorial")
	assert_eq(_gs.daily_goals.day, _gs._today_key())


func test_claim_goal_adds_coins_and_bonus_adds_active_season_seeds() -> void:
	_gs_fixed([["runs", 1], ["run_coins", 10], ["merge", 1]])
	_gs.wallet_coins = 0
	_gs.daily_goals.note("runs", 1)
	assert_true(_gs.has_daily_goal_reward())
	assert_eq(_gs.claim_daily_goal(0), DailyGoals.GOAL_COINS)
	assert_eq(int(_gs.wallet_coins), DailyGoals.GOAL_COINS)
	assert_eq(_gs.claim_daily_goal(0), 0)
	assert_eq(_gs.claim_daily_goals_bonus(), {}, "bonus not ready")
	_gs.daily_goals.note("run_coins", 10)
	_gs.daily_goals.note("merge", 1)
	var bag_before: int = int(_gs.sum_seed_bag_only())
	var res: Dictionary = _gs.claim_daily_goals_bonus()
	assert_eq(int(res.coins), DailyGoals.BONUS_COINS)
	assert_eq(int(res.seeds), DailyGoals.BONUS_SEEDS)
	assert_true(_gs.get_active_season_spawn_types().has(str(res.type)), "seed of the active season")
	assert_eq(int(_gs.sum_seed_bag_only()), bag_before + DailyGoals.BONUS_SEEDS)
	assert_eq(int(_gs.wallet_coins), DailyGoals.GOAL_COINS + DailyGoals.BONUS_COINS)
	assert_true(_event_names().has("goals_bonus"))


func test_new_day_credits_wallet_and_leaves_a_note() -> void:
	_gs_fixed([["runs", 1], ["run_coins", 10], ["merge", 1]])
	_gs.daily_goals.note("runs", 1)
	_gs.daily_goals.day = "2000-01-01"
	_gs.wallet_coins = 0
	_gs.ensure_daily_goals()
	assert_eq(int(_gs.wallet_coins), DailyGoals.GOAL_COINS, "unclaimed goal is not lost")
	assert_eq(int(_gs.daily_goals.carry.get("coins", 0)), DailyGoals.GOAL_COINS)
	assert_eq(_gs.daily_goals.day, _gs._today_key())


func test_finish_run_counts_and_emits_goal_done() -> void:
	_gs_fixed([["runs", 1], ["run_coins", 5], ["levels", 1]])
	_gs.run_is_endless = false
	_gs.begin_fresh_run()
	_gs.finish_run({"clover": 2}, 12, false, 60.0)
	assert_true(_gs.daily_goals.is_done(0), "run counted")
	assert_true(_gs.daily_goals.is_done(1), "coins counted")
	assert_true(_gs.daily_goals.is_done(2), "level cleared")
	assert_eq(_event_names().count("goal_done"), 3)
	assert_eq(str(_events[0][1].k), "runs")


func test_arena_and_camp_hooks_count() -> void:
	_gs_fixed([["merge", 3], ["bloom", 1], ["combo", 1]])
	_gs.note_arena_daily_event("merge_t2")
	_gs.note_arena_daily_event("make_t3")
	assert_eq(int(_gs.daily_goals.goals[0].p), 2, "T2 and T3 both count as merges")
	assert_true(_gs.daily_goals.is_done(1), "T3 = a flower made")
	_gs.note_arena_daily_event("combo_5")
	assert_true(_gs.daily_goals.is_done(2))
	_gs_fixed([["sell", 3], ["runs", 2], ["harvest", 1]])
	var tp: String = _gs.get_active_season_spawn_types()[0]
	_gs.garden_crystal_stash = {tp: 2}
	assert_true(_gs.exchange_garden_crystal(tp, false))
	assert_eq(int(_gs.daily_goals.goals[0].p), 1, "Camp trade counts as a sold flower")


func test_open_event_once_per_day() -> void:
	_gs.ensure_daily_goals()
	_gs.mark_daily_goals_opened()
	_gs.mark_daily_goals_opened()
	assert_eq(_event_names().count("goals_open"), 1)


# --- analitika ----------------------------------------------------------------------

func test_analytics_goal_events() -> void:
	var ev := AnalyticsEvents.new()
	var stamp := {"ts": 1_800_000_000, "session": "s1", "sys": {}}
	assert_true(ev.note_goal("goal_done", {"k": "runs", "s": 1}, 4, stamp))
	assert_true(ev.note_goal("goals_open", {"n": 2}, 4, stamp))
	assert_true(ev.note_goal("goals_bonus", {}, 4, stamp))
	assert_false(ev.note_goal("goal_spam", {}, 4, stamp), "unknown name")
	assert_false(ev.note_goal("goal_done", {}, -1, stamp), "no install day")
	assert_eq(ev.queue.size(), 3)
	assert_eq(ev.queue[0].props, {"d": 4, "k": "runs", "s": 1})
	assert_eq(ev.queue[1].props, {"d": 4, "n": 2})
	assert_eq(ev.queue[2].props, {"d": 4})


# --- ikone u modalu -----------------------------------------------------------------

## Red crta ikonu kroz draw_texture_rect, koji ne drži referencu: ikona koju vrati kind_icon mora
## ostati živa i kad pozivalac pusti svoju (inače GL crta bijeli pravougaonik — zastavica za runove).
func test_kind_icons_stay_alive_after_draw() -> void:
	var panel_script: GDScript = load("res://scripts/ui/daily_goals_panel.gd")
	for kind in DailyGoals.KINDS:
		var id := _icon_id(panel_script, str(kind))
		assert_ne(id, 0, "%s: kind_icon should return a texture" % kind)
		assert_true(is_instance_id_valid(id), "%s: icon should stay loaded after the draw call" % kind)


func _icon_id(panel_script: GDScript, kind: String) -> int:
	var tex: Texture2D = panel_script.call("kind_icon", kind)
	return tex.get_instance_id() if tex != null else 0

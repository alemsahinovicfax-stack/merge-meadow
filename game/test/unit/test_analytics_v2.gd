## Build 23 — analitika v2 (docs/06-production/build-23/analitika-v2.md): model AnalyticsEvents bez
## mreže i sata. Zbir `summary` (coini po izvoru, Camp, leveli 10–25, prihod reklama), `boost_up`,
## `season_unlock`, T16 (`first_fail`, `guide_skip`, `consent`), greške iza ERROR_EVENTS_ENABLED,
## stari događaji (`late`), stari / pokvaren fajl stanja i provjera da nema ličnih podataka.
extends GutTest

const NOW := 1_800_000_000

var _ev: AnalyticsEvents


func before_each() -> void:
	_ev = AnalyticsEvents.new()


func _stamp(ts: int = NOW) -> Dictionary:
	return {"ts": ts, "session": "s1", "sys": {"appVersion": "1.0.4", "isDebug": false}}


func _names() -> Array:
	return _ev.queue.map(func(e: Dictionary) -> String: return str(e.eventName))


func _last_props() -> Dictionary:
	return (_ev.queue.back() as Dictionary).props


# --- summary: coini ---------------------------------------------------------------

func test_coins_by_source_and_sink() -> void:
	_ev.note_coins(30, "run", 2)
	_ev.note_coins(30, "ad", 2)
	_ev.note_coins(5, "field", 2)
	_ev.note_coins(5, "field", 2)
	_ev.note_coins(-15, "run", 2)
	_ev.note_coins(-200, "season", 2)
	_ev.note_coins(-50, "upgrade", 2)
	_ev.note_coins(-3, "something new", 2)
	_ev.note_coins(7, "Player Name <x>", 2)
	_ev.note_coins(0, "run", 2)
	_ev.note_coins(9, "camp", -1)
	assert_true(_ev.flush_summary(2, 1234, _stamp()))
	assert_eq(_names(), ["summary"])
	assert_eq(_last_props(), {
		"d": 2, "bal": 1234,
		"e_run": 15, "e_ad": 30, "e_field": 10, "e_other": 7,
		"s_season": 200, "s_upgrade": 50, "s_other": 3,
	}, "revive clawback lowers e_run; unknown source / sink = other; unknown day ignored")
	assert_false(_ev.has_tally(), "summary empties the tally")
	assert_false(_ev.flush_summary(2, 1234, _stamp()), "nothing new = nothing sent")


func test_camp_sales_counts() -> void:
	_ev.note_camp_sale(1, 0, 4)
	_ev.note_camp_sale(6, 0, 4)
	_ev.note_camp_sale(0, 10, 4)
	_ev.note_coins(110, "camp", 4)
	_ev.flush_summary(4, 0, _stamp())
	assert_eq(_last_props(), {"d": 4, "bal": 0, "cf": 7, "cx": 10, "e_camp": 110})


func test_summary_limit_per_day_then_rollover() -> void:
	for i in AnalyticsEvents.SUMMARY_MAX_PER_DAY:
		_ev.note_coins(10, "run", 5)
		assert_true(_ev.flush_summary(5, 100, _stamp()), "pause %d" % i)
	_ev.note_coins(4, "run", 5)
	assert_false(_ev.flush_summary(5, 104, _stamp()), "cap reached today")
	assert_true(_ev.has_tally(), "the rest waits")
	_ev.note_coins(6, "field", 5)
	assert_false(_ev.flush_summary_rollover(5, 110, _stamp()), "same day is not a rollover")
	assert_true(_ev.flush_summary_rollover(6, 110, _stamp()))
	var p := _last_props()
	assert_eq(p.d, 5, "the remainder belongs to the day it happened")
	assert_eq(p.e_run, 4)
	assert_eq(p.e_field, 6)
	_ev.note_coins(1, "run", 6)
	assert_true(_ev.flush_summary(6, 111, _stamp()), "new day, new cap")
	var sum := 0
	for e in _ev.queue:
		sum += int((e as Dictionary).props.get("e_run", 0))
	assert_eq(sum, 10 * AnalyticsEvents.SUMMARY_MAX_PER_DAY + 4 + 1, "deltas add up to the total")


# --- summary: leveli ---------------------------------------------------------------

func test_levels_10_to_25_only_at_the_frontier() -> void:
	_ev.marks["first_fail"] = true
	_ev.note_run(9, true, false, true, true, 1, 30, 20, _stamp())
	_ev.note_run(10, true, false, true, true, 1, 30, 21, _stamp())
	_ev.note_run(10, true, false, true, true, 1, 31, 22, _stamp())
	_ev.note_run(10, false, false, true, true, 1, 32, 23, _stamp())
	_ev.note_run(10, true, false, true, false, 1, 33, 24, _stamp())
	_ev.note_run(12, true, false, true, true, 1, 34, 25, _stamp())
	_ev.note_run(12, false, false, false, true, 1, 35, 25, _stamp())
	_ev.note_run(12, true, false, false, true, 1, 36, 26, _stamp())
	_ev.note_run(25, false, false, true, true, 1, 37, 27, _stamp())
	_ev.note_run(26, false, false, true, true, 1, 38, 28, _stamp())
	_ev.note_run(20, true, true, true, true, 1, 39, 29, _stamp())
	assert_true(_ev.queue.is_empty(), "levels only go into the tally")
	_ev.flush_summary(1, 0, _stamp())
	assert_eq(_last_props(), {"d": 1, "bal": 0, "f10": 2, "p10": 1, "f12": 1, "p12": 1, "p25": 1},
		"L9 / L26 / replays / Endless are not counted; revive = one fail, then the pass")


## Build 24 pregled #5: izlaz iz runa (Pauza → Quit) nije pad ni pokušaj — bez `f<L>`, `swr` i
## `first_fail`; zlatni grm iz tog runa (`gb`) se broji.
func test_quit_is_not_a_fail() -> void:
	assert_false(_ev.note_run(12, true, false, true, true, 1, 30, 20, _stamp(), true, 1, true), "a quit is not the first fail")
	assert_true(_ev.queue.is_empty())
	assert_false(_ev.marks.has("first_fail"))
	_ev.marks["first_fail"] = true
	_ev.note_run(12, true, false, true, true, 1, 31, 21, _stamp(), true)
	_ev.flush_summary(1, 0, _stamp())
	assert_eq(_last_props(), {"d": 1, "bal": 0, "gb": 1, "f12": 1, "swr": 1}, "only the real fail counts")


func test_first_fail_once_per_install() -> void:
	assert_false(_ev.note_run(1, false, false, true, true, 0, 2, 1, _stamp()), "a pass is not a fail")
	assert_false(_ev.note_run(2, true, false, false, true, 0, 3, 1, _stamp()), "end after revive is not first")
	assert_false(_ev.note_run(3, true, true, true, false, 0, 4, 2, _stamp()), "Endless is not counted")
	assert_true(_ev.note_run(2, true, false, true, true, 0, 5, 3, _stamp()))
	assert_eq(_names(), ["first_fail"])
	assert_eq(_last_props(), {"l": 2, "r": 3, "d": 0, "m": 5})
	assert_false(_ev.note_run(2, true, false, true, true, 0, 6, 4, _stamp()), "only once")
	var back := AnalyticsEvents.new()
	back.from_dict(JSON.parse_string(JSON.stringify(_ev.to_dict())))
	assert_false(back.note_run(3, true, false, true, true, 1, 9, 5, _stamp()), "survives a restart")


# --- summary: prihod reklama -------------------------------------------------------------

func test_ad_revenue_by_placement() -> void:
	_ev.note_ad_paid("double_loot", 1500, "USD", 3, 3)
	_ev.note_ad_paid("double_loot", 500, "usd", 1, 3)
	_ev.note_ad_paid("revive", 2500, "USD", 2, 3)
	_ev.note_ad_paid("loot_retry", 800, "USD", 3, 3)
	_ev.note_ad_paid("rewarded", 999, "USD", 3, 3)
	_ev.note_ad_paid("double_loot", -5, "USD", 3, 3)
	_ev.flush_summary(3, 0, _stamp())
	assert_eq(_last_props(), {
		"d": 3, "bal": 0,
		"r_double_loot": 2000, "n_double_loot": 2,
		"r_revive": 2500, "n_revive": 1,
		"r_loot_retry": 800, "n_loot_retry": 1,
		"rc": "USD", "rp": 1,
	}, "unknown placement and negative value are ignored; precision = weakest")


func test_ad_revenue_currency_mix_and_junk() -> void:
	_ev.note_ad_paid("revive", 100, "EUR", 3, 0)
	_ev.note_ad_paid("revive", 100, "USD", 3, 0)
	assert_eq(str(_ev.tally.rc), "MIX")
	var other := AnalyticsEvents.new()
	other.note_ad_paid("revive", 100, "<script>", 9, 0)
	assert_eq(str(other.tally.rc), "UNK", "not a 3-letter code")
	assert_eq(int(other.tally.rp), 3, "precision is clamped to 0–3")


# --- rijetki događaji -------------------------------------------------------------------

func test_boost_up() -> void:
	assert_true(_ev.note_boost_up("magnet", 2, "country_bloom", 4, _stamp()))
	assert_eq(_last_props(), {"b": "magnet", "lv": 2, "se": "country_bloom", "d": 4})
	assert_true(_ev.note_boost_up("automerge", 1, "Frost Glade!", 4, _stamp()))
	assert_eq(str(_last_props().se), "frostglade", "season id becomes a safe category")
	assert_false(_ev.note_boost_up("laser", 1, "country_bloom", 4, _stamp()), "unknown track")
	assert_false(_ev.note_boost_up("loot", 0, "country_bloom", 4, _stamp()))
	assert_false(_ev.note_boost_up("loot", 1, "country_bloom", -1, _stamp()))
	assert_eq(_names(), ["boost_up", "boost_up"])


func test_season_unlock_backfills_first_then_sends_new() -> void:
	assert_eq(_ev.check_seasons({"country_bloom": false, "sunny_meadow": false}, "country_bloom", 9, 300, _stamp()), 0,
		"first check ever (old install) only records")
	assert_eq(_ev.check_seasons({"country_bloom": false, "sunny_meadow": false, "frost": true}, "country_bloom", 10, 320, _stamp()), 1)
	assert_eq(_last_props(), {"se": "frost", "paid": 1, "n": 3, "d": 10, "m": 320})
	assert_eq(_ev.check_seasons({"country_bloom": false, "sunny_meadow": false, "frost": true}, "country_bloom", 11, 330, _stamp()), 0)
	var fresh := AnalyticsEvents.new()
	fresh.check_seasons({"country_bloom": false}, "country_bloom", 0, 0, _stamp())
	assert_eq(fresh.check_seasons({"country_bloom": false, "sunny_meadow": false}, "country_bloom", 2, 60, _stamp()), 1)
	assert_eq((fresh.queue.back() as Dictionary).props.se, "sunny_meadow")
	var back := AnalyticsEvents.new()
	back.from_dict(JSON.parse_string(JSON.stringify(fresh.to_dict())))
	assert_eq(back.check_seasons({"country_bloom": false, "sunny_meadow": false}, "country_bloom", 3, 70, _stamp()), 0,
		"known seasons survive a restart")


func test_guide_skip_once_per_lesson() -> void:
	assert_true(_ev.note_guide_skip("home_pick", 2, 3, 0, _stamp()))
	assert_eq(_last_props(), {"g": "home_pick", "st": 2, "n": 3, "d": 0})
	assert_false(_ev.note_guide_skip("home_pick", 1, 3, 0, _stamp()), "same lesson once")
	assert_true(_ev.note_guide_skip("Arena Pour <b>", 0, 0, 1, _stamp()))
	assert_eq(_last_props(), {"g": "arenapourb", "st": 1, "n": 1, "d": 1})
	assert_false(_ev.note_guide_skip("!!!", 1, 1, 1, _stamp()), "nothing left after cleaning")
	assert_false(_ev.note_guide_skip("camp_seeds", 1, 2, -1, _stamp()))


func test_consent_only_when_it_changes() -> void:
	assert_true(_ev.note_consent("required", true, false, 0, _stamp()))
	assert_eq(_last_props(), {"o": "required", "f": 1, "ok": 0, "d": 0})
	assert_false(_ev.note_consent("required", false, false, 0, _stamp()))
	assert_true(_ev.note_consent("obtained", true, true, 0, _stamp()))
	assert_false(_ev.note_consent("obtained", false, true, 1, _stamp()), "form flag alone is not news")
	assert_true(_ev.note_consent("weird", false, true, 2, _stamp()))
	assert_eq(str(_last_props().o), "unknown")
	assert_false(_ev.note_consent("not_required", false, true, -1, _stamp()))
	assert_eq(_names(), ["consent", "consent", "consent"])


# --- greške ---------------------------------------------------------------------

func test_error_events_are_off_until_the_policy_is_published() -> void:
	assert_false(AnalyticsEvents.ERROR_EVENTS_ENABLED, "flip only after the new privacy policy is live")
	assert_false(_ev.errors_enabled)
	assert_false(_ev.note_error("err_unclean", 20000, 3, {"sb": true}, _stamp()))
	assert_true(_ev.queue.is_empty())
	assert_true(_ev.errors.is_empty())


func test_error_events_once_per_day_with_count() -> void:
	_ev.errors_enabled = true
	assert_true(_ev.note_error("err_unclean", 20000, 3, {"sb": true}, _stamp()))
	assert_eq(_last_props(), {"d": 3, "n": 1, "sb": 1})
	assert_false(_ev.note_error("err_unclean", 20000, 3, {"sb": true}, _stamp()), "once a day")
	assert_false(_ev.note_error("err_unclean", 20000, 3, {"sb": false}, _stamp()))
	assert_true(_ev.note_error("err_save_restored", 20000, 3, {"src": "bak"}, _stamp()), "another kind is news")
	assert_eq(_last_props(), {"d": 3, "n": 1, "src": "bak"})
	var back := AnalyticsEvents.new()
	back.errors_enabled = true
	back.from_dict(JSON.parse_string(JSON.stringify(_ev.to_dict())))
	assert_false(back.note_error("err_unclean", 20000, 3, {}, _stamp()), "restart keeps today")
	assert_true(back.note_error("err_unclean", 20001, 4, {"sb": false}, _stamp()))
	assert_eq((back.queue.back() as Dictionary).props, {"d": 4, "n": 4, "sb": 0},
		"n counts the ones that waited")
	assert_true(back.note_error("err_save_unreadable", 20001, -1, {"q": true}, _stamp()),
		"save lost = install day unknown, still reported")
	assert_eq((back.queue.back() as Dictionary).props, {"d": -1, "n": 1, "q": 1})
	assert_false(back.note_error("err_other", 20002, 5, {}, _stamp()), "unknown kind")
	assert_false(back.note_error("err_unclean", -1, 5, {}, _stamp()))


# --- slanje: stari događaji ------------------------------------------------------------

## Aptabase odbacuje događaj stariji od 24 h (i vrati 200) — katalog #109.
func test_stale_events_get_send_time_and_late() -> void:
	_ev._enqueue("day", {"d": 3}, _stamp(NOW - 30 * 3600))
	_ev._enqueue("level_5", {"d": 3}, _stamp(NOW - 3600))
	var raw := _ev.batch()
	assert_eq(str(raw[0].timestamp), AnalyticsEvents.utc_timestamp(NOW - 30 * 3600), "no clock = unchanged")
	var b := _ev.batch(NOW, "s9")
	assert_eq(str(b[0].timestamp), AnalyticsEvents.utc_timestamp(NOW))
	assert_eq(str(b[0].sessionId), "s9")
	assert_eq(int(b[0].props.late), 30)
	assert_eq(int(b[0].props.d), 3, "own props stay")
	assert_eq(str(b[1].timestamp), AnalyticsEvents.utc_timestamp(NOW - 3600), "fresh event untouched")
	assert_eq(str(b[1].sessionId), "s1")
	assert_false((b[1].props as Dictionary).has("late"))
	assert_eq(str(_ev.queue[0].sessionId), "s9", "the queue itself is updated (retry sends the same)")


# --- stanje --------------------------------------------------------------------------

func test_v2_state_round_trip_and_junk_tally_keys() -> void:
	_ev.errors_enabled = true
	_ev.note_coins(10, "run", 1)
	_ev.note_ad_paid("revive", 70, "USD", 3, 1)
	_ev.note_run(12, true, false, true, true, 1, 5, 9, _stamp())
	_ev.check_seasons({"country_bloom": false}, "country_bloom", 1, 5, _stamp())
	_ev.note_guide_skip("home_pick", 1, 2, 1, _stamp())
	_ev.note_consent("obtained", true, true, 1, _stamp())
	_ev.note_error("err_unclean", 20000, 1, {}, _stamp())
	_ev.flush_summary(1, 10, _stamp())
	_ev.note_coins(3, "field", 1)
	var d: Dictionary = JSON.parse_string(JSON.stringify(_ev.to_dict()))
	assert_eq(int(d.v), 2)
	var back := AnalyticsEvents.new()
	back.from_dict(d)
	assert_eq(back.tally, {"e_field": 3})
	assert_eq(back.tally_day, 1)
	assert_eq(back.summary_day, 1)
	assert_eq(back.summary_sent, 1)
	assert_true(back.seasons_ready)
	assert_true(back.seasons_known.has("country_bloom"))
	assert_true(back.guide_skips.has("home_pick"))
	assert_eq(back.consent_last, "obtained|1")
	assert_eq(int(back.errors.err_unclean.day), 20000)
	assert_true(back.is_marked("first_fail"))
	assert_eq(back.queue.size(), _ev.queue.size())
	var junk := AnalyticsEvents.new()
	junk.from_dict({"v": 2, "tally": {"evil": 5, "e_hack": 3, "f9": 1, "f12": 2, "p26": 1, "rc": "usd", "e_run": "x"}, "td": 4})
	assert_eq(junk.tally, {"f12": 2, "rc": "USD"})
	assert_eq(junk.tally_day, 4)


## Stari fajl (build 20–22): `level_1` / `first_fail` se označe ako je tutorijal već bio poslan.
## Novi fajl (v 2) to ne radi — igrač koji padne prvi run i ponovo otvori igru i dalje pošalje
## `level_1` kad ga pređe (katalog #110).
func test_legacy_migration_only_for_old_files() -> void:
	var old := AnalyticsEvents.new()
	old.from_dict({"v": 1, "sent_day": 2, "marks": ["tutorial_done"]})
	assert_true(old.is_marked("level_1"))
	assert_true(old.is_marked("first_fail"))
	assert_false(old.seasons_ready, "no v2 keys = first season check only records")
	assert_true(old.tally.is_empty())
	var cur := AnalyticsEvents.new()
	cur.from_dict({"v": 2, "sent_day": 0, "marks": ["tutorial_done"]})
	assert_false(cur.is_marked("level_1"))
	assert_false(cur.is_marked("first_fail"))
	var flags := {"tutorial_done": true, "first_merge": false, "level": 1, "season_2": false}
	assert_eq(cur.check_milestones(flags, 0, 9, _stamp()), 1)
	assert_eq((cur.queue.back() as Dictionary).eventName, "level_1")


func test_broken_v2_parts_are_ignored() -> void:
	var back := AnalyticsEvents.new()
	back.from_dict({"v": 2, "tally": "x", "seasons": 5, "sr": "yes", "gs": {"a": 1}, "cl": 7,
		"err": {"err_unclean": "x", "evil": {"day": 1, "n": 1}}, "sd": "q", "sn": -3})
	assert_true(back.tally.is_empty())
	assert_false(back.seasons_ready)
	assert_true(back.seasons_known.is_empty())
	assert_true(back.guide_skips.is_empty())
	assert_eq(back.consent_last, "")
	assert_true(back.errors.is_empty())
	assert_eq(back.summary_day, -1)
	assert_eq(back.summary_sent, 0)


# --- privatnost --------------------------------------------------------------------------

## Svaki novi događaj: ime ≤ 60, ključevi ≤ 40, vrijednosti samo brojevi ili kratke kategorije
## (a–z / 0–9 / _ ili kod valute) — nikad slobodan tekst, ID, ime ili email.
# --- build 24: zlatni grm u zbiru, rijetki događaji ----------------------------------

func test_golden_bushes_go_to_the_summary_also_in_endless() -> void:
	_ev.note_run(12, false, false, true, true, 3, 0, 0, _stamp(), false, 2)
	_ev.note_run(1, true, true, true, false, 3, 0, 0, _stamp(), false, 1)
	_ev.note_run(12, false, false, true, true, 3, 0, 0, _stamp(), false, 0)
	_ev.note_run(12, false, false, true, true, -1, 0, 0, _stamp(), false, 5)
	assert_eq(int(_ev.tally.get("gb", 0)), 3, "level + Endless, no day = nothing")
	assert_true(AnalyticsEvents.summary_key_ok("gb"))
	assert_true(_ev.flush_summary(3, 10, _stamp()))
	assert_eq(int(_last_props().get("gb", 0)), 3)


func test_weekly_bloom_and_look_buy_are_categories() -> void:
	assert_true(_ev.note_rare("weekly_bloom", {"s": "frost_orchard"}, 4, _stamp()))
	assert_eq(_last_props(), {"d": 4, "s": "frost_orchard"})
	assert_true(_ev.note_rare("look_buy", {"it": "Pip Lantern!", "c": 1500}, 4, _stamp()))
	assert_eq(_last_props(), {"d": 4, "it": "piplantern", "c": 1500})
	assert_false(_ev.note_rare("look_buy", {"it": "x", "c": 1}, -1, _stamp()), "no day yet")
	assert_false(_ev.note_rare("something_else", {}, 4, _stamp()), "only listed events")
	assert_eq(_names(), ["weekly_bloom", "look_buy"])


func test_v2_events_carry_no_personal_data() -> void:
	_ev.errors_enabled = true
	_ev.note_coins(12, "Alem's phone", 0)
	_ev.note_coins(-5, "mail@example.com", 0)
	_ev.note_camp_sale(2, 3, 0)
	_ev.note_ad_paid("revive", 1234, "USD", 3, 0)
	_ev.note_run(15, true, false, true, true, 0, 3, 2, _stamp(), false, 1)
	_ev.flush_summary(0, 999, _stamp())
	_ev.note_rare("weekly_bloom", {"s": "Alem's meadow"}, 0, _stamp())
	_ev.note_rare("look_buy", {"it": "mail@example.com", "c": 99}, 0, _stamp())
	_ev.note_boost_up("twin", 3, "Ember Fen 2027", 0, _stamp())
	_ev.check_seasons({"country_bloom": false}, "country_bloom", 0, 0, _stamp())
	_ev.check_seasons({"country_bloom": false, "ember_fen": true}, "country_bloom", 0, 4, _stamp())
	_ev.note_guide_skip("John Doe +387 61 000", 1, 2, 0, _stamp())
	_ev.note_consent("obtained", true, true, 0, _stamp())
	_ev.note_error("err_save_restored", 1, 0, {"src": "/storage/emulated/0/Alem"}, _stamp())
	var names := _names()
	for want in ["summary", "first_fail", "boost_up", "season_unlock", "guide_skip", "consent", "err_save_restored", "weekly_bloom", "look_buy"]:
		assert_true(names.has(want), "%s was produced" % want)
	var category := RegEx.create_from_string("^[a-z0-9_]{0,32}$")
	var currency := RegEx.create_from_string("^([A-Z]{3}|MIX|UNK)$")
	for e in _ev.queue:
		var ev: Dictionary = e
		assert_lte(str(ev.eventName).length(), 60)
		assert_eq((ev.systemProps as Dictionary).keys().size(), 2, "no extra system props")
		for k in (ev.props as Dictionary):
			var key := str(k)
			assert_lte(key.length(), 40, key)
			var v: Variant = ev.props[k]
			if v is String:
				var ok := category.search(v) != null or (key == "rc" and currency.search(v) != null)
				assert_true(ok, "%s.%s = %s is a safe category" % [ev.eventName, key, v])
			else:
				assert_true(v is int or v is float, "%s.%s is a number" % [ev.eventName, key])
	var summary: Dictionary = _ev.queue.filter(func(x: Dictionary) -> bool: return x.eventName == "summary")[0].props
	for k in summary:
		assert_true(str(k) == "d" or str(k) == "bal" or AnalyticsEvents.summary_key_ok(str(k)), "summary key %s" % k)

## RET-01 analitika — AnalyticsEvents: `day` jednom po danu, return_dN, lijevak jednom po
## instalaciji, stari save bez poplave događaja, reklame po danu, red čekanja i odgovori servera.
extends GutTest

const COHORT := "2026-12-10"

var _ev: AnalyticsEvents


func before_each() -> void:
	_ev = AnalyticsEvents.new()


func _stamp(ts: int = 1_800_000_000) -> Dictionary:
	return {"ts": ts, "session": "s1", "sys": {"appVersion": "1.0.1", "isDebug": false}}


func _names() -> Array:
	return _ev.queue.map(func(e: Dictionary) -> String: return str(e.eventName))


func test_key_decides_region_and_enable() -> void:
	assert_eq(AnalyticsEvents.host_for_key("A-EU-1234567890"), "https://eu.aptabase.com")
	assert_eq(AnalyticsEvents.host_for_key("A-US-1234567890"), "https://us.aptabase.com")
	assert_eq(AnalyticsEvents.host_for_key(""), "")
	assert_eq(AnalyticsEvents.host_for_key("A-SH-123"), "", "self-hosted needs a URL — not used")
	assert_eq(AnalyticsEvents.host_for_key("B-EU-123"), "")
	assert_true(AnalyticsEvents.should_enable("A-EU-1", true, false))
	assert_false(AnalyticsEvents.should_enable("A-EU-1", false, false), "PC / editor never sends")
	assert_false(AnalyticsEvents.should_enable("A-EU-1", true, true), "headless never sends")
	assert_false(AnalyticsEvents.should_enable("", true, false), "no key = off")
	assert_true(AnalyticsEvents.should_enable("A-EU-1", true, false, false), "game build sends")
	assert_false(AnalyticsEvents.should_enable("A-EU-1", true, false, true),
			"phone perf APK (feature phone_perf) never sends — review N-08")


func test_test_apk_sends_as_debug_play_build_as_release() -> void:
	assert_false(AnalyticsEvents.debug_send(false, false),
			"Play AAB (release, no test_apk): real player, isDebug false — no event moves to Debug")
	assert_true(AnalyticsEvents.debug_send(false, true),
			"release APK (feature test_apk) on emulator / probe: isDebug true — review N-33")
	assert_true(AnalyticsEvents.debug_send(true, false), "debug build stays debug")
	assert_true(AnalyticsEvents.debug_send(true, true))


func test_first_day_sends_day_zero_once() -> void:
	assert_true(_ev.check_day(0, COHORT, 0, "", {}, _stamp()))
	assert_false(_ev.check_day(0, COHORT, 0, "", {}, _stamp()), "same day twice = nothing")
	assert_eq(_names(), ["day"])
	var e: Dictionary = _ev.queue[0]
	assert_eq(e.props, {"d": 0, "c": COHORT, "lv": 0, "se": ""})
	assert_eq(e.timestamp, "2027-01-15T08:00:00Z")
	assert_eq(e.sessionId, "s1")
	assert_eq(e.systemProps.appVersion, "1.0.1")


func test_return_days_and_previous_day_summary() -> void:
	_ev.check_day(0, COHORT, 0, "", {}, _stamp())
	_ev.note_ad("a", 0)
	_ev.note_ad("a", 0)
	_ev.note_ad("i", 0)
	_ev.check_day(1, COHORT, 4, "country_bloom", {"s": 2, "sec": 750, "r": 6}, _stamp())
	assert_eq(_names(), ["day", "day", "return_d1"])
	var p: Dictionary = _ev.queue[1].props
	assert_eq(p.d, 1)
	assert_eq(p.lv, 4)
	assert_eq(p.se, "country_bloom")
	assert_eq(p.pd, 0)
	assert_eq(p.gap, 1)
	assert_eq(p.pr, 6)
	assert_eq(p.pm, 13, "750 s ≈ 13 min")
	assert_eq(p.ps, 2)
	assert_eq(p.pa, 2)
	assert_eq(p.pi, 1)
	assert_eq(_ev.queue[2].props, {"c": COHORT})
	# Dani 4 i 5 bez povratka; dan 7 = return_d7, sažetak je za dan 1.
	_ev.check_day(7, COHORT, 9, "country_bloom", {}, _stamp())
	assert_eq(_names().slice(3), ["day", "return_d7"])
	assert_eq(_ev.queue[3].props.pd, 1)
	assert_eq(_ev.queue[3].props.gap, 6)
	assert_eq(_ev.queue[3].props.pr, -1, "unknown day stats = -1")
	assert_false(_ev.ads.has("0"), "old ad counters are pruned")


func test_clock_back_or_unknown_day_sends_nothing() -> void:
	_ev.check_day(3, COHORT, 0, "", {}, _stamp())
	assert_false(_ev.check_day(2, COHORT, 0, "", {}, _stamp()))
	assert_false(_ev.check_day(-1, COHORT, 0, "", {}, _stamp()))
	assert_eq(_ev.queue.size(), 2, "day + return_d3")


func test_milestones_once_in_order() -> void:
	var flags := {"tutorial_done": true, "first_merge": false, "level": 0, "season_2": false}
	assert_eq(_ev.check_milestones(flags, 0, 3, _stamp()), 1)
	assert_eq(_ev.check_milestones(flags, 0, 4, _stamp()), 0)
	flags["level"] = 1
	assert_eq(_ev.check_milestones(flags, 0, 5, _stamp()), 1, "level_1 = first cleared Level 1 (build 21)")
	flags["first_merge"] = true
	flags["level"] = 11
	assert_eq(_ev.check_milestones(flags, 1, 20, _stamp()), 3)
	assert_eq(_names(), ["tutorial_done", "level_1", "first_merge", "level_5", "level_10"])
	assert_eq(_ev.queue[4].props, {"d": 1, "m": 20})
	flags["level"] = 25
	flags["season_2"] = true
	_ev.check_milestones(flags, 9, 300, _stamp())
	assert_eq(_names().slice(5), ["level_15", "level_25", "season_2"])


## Build 21: instalacija s analitikom iz builda 20 (tutorial_done već poslan) ne šalje level_1 kasno.
func test_level_1_not_sent_late_for_old_installs() -> void:
	_ev.from_dict({"sent_day": 3, "marks": ["tutorial_done", "first_merge"]})
	assert_true(_ev.is_marked("level_1"))
	var flags := {"tutorial_done": true, "first_merge": true, "level": 3, "season_2": false}
	assert_eq(_ev.check_milestones(flags, 4, 60, _stamp()), 0)
	assert_true(_ev.queue.is_empty())


func test_old_save_backfills_without_sending() -> void:
	var flags := {"tutorial_done": true, "first_merge": true, "level": 12, "season_2": false}
	assert_eq(_ev.check_milestones(flags, 20, 400, _stamp(), true), 0)
	assert_true(_ev.queue.is_empty())
	assert_true(_ev.is_marked("level_10"))
	flags["level"] = 15
	assert_eq(_ev.check_milestones(flags, 21, 420, _stamp()), 1)
	assert_eq(_names(), ["level_15"])


## Build 21 (10d): zašto nema reklame — `ad_fail` jednom dnevno po razlogu, preživi restart.
func test_ad_fail_once_per_day_per_reason() -> void:
	assert_true(_ev.note_ad_fail("http_403", "rewarded", 3, _stamp()))
	assert_false(_ev.note_ad_fail("http_403", "double_loot", 3, _stamp()), "same reason same day = once")
	assert_true(_ev.note_ad_fail("no_fill", "interstitial", 3, _stamp()), "another reason is news")
	assert_eq(_names(), ["ad_fail", "ad_fail"])
	assert_eq((_ev.queue[0] as Dictionary).props, {"r": "http_403", "p": "rewarded", "d": 3})
	var copy := AnalyticsEvents.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(_ev.to_dict())))
	assert_false(copy.note_ad_fail("http_403", "rewarded", 3, _stamp()), "restart keeps today's list")
	assert_true(copy.note_ad_fail("http_403", "rewarded", 4, _stamp()), "next day again")
	assert_false(copy.ad_fails.has("3"), "old days are dropped")
	assert_false(_ev.note_ad_fail("", "rewarded", 4, _stamp()))
	assert_false(_ev.note_ad_fail("no_fill", "rewarded", -1, _stamp()), "unknown day sends nothing")
	var old := AnalyticsEvents.new()
	old.from_dict({"v": 1, "sent_day": 2, "marks": [], "ads": {}, "queue": []})
	assert_true(old.note_ad_fail("timeout", "revive", 2, _stamp()), "state file from build 20 has no af")


func test_queue_batches_ack_and_cap() -> void:
	for i in 30:
		_ev._enqueue("x%d" % i, {}, _stamp())
	assert_eq(_ev.batch().size(), AnalyticsEvents.BATCH)
	_ev.ack(25)
	assert_eq(_ev.queue.size(), 5)
	assert_eq(_ev.queue[0].eventName, "x25")
	_ev.ack(99)
	assert_true(_ev.queue.is_empty())
	for i in AnalyticsEvents.MAX_QUEUE + 7:
		_ev._enqueue("y%d" % i, {}, _stamp())
	assert_eq(_ev.queue.size(), AnalyticsEvents.MAX_QUEUE)
	assert_eq(_ev.dropped, 7)
	assert_eq(_ev.queue[0].eventName, "y7", "oldest are dropped first")


func test_server_outcomes() -> void:
	assert_eq(AnalyticsEvents.classify(HTTPRequest.RESULT_SUCCESS, 200), "ok")
	assert_eq(AnalyticsEvents.classify(HTTPRequest.RESULT_SUCCESS, 204), "ok")
	assert_eq(AnalyticsEvents.classify(HTTPRequest.RESULT_SUCCESS, 400), "drop")
	assert_eq(AnalyticsEvents.classify(HTTPRequest.RESULT_SUCCESS, 401), "drop")
	assert_eq(AnalyticsEvents.classify(HTTPRequest.RESULT_SUCCESS, 429), "retry")
	assert_eq(AnalyticsEvents.classify(HTTPRequest.RESULT_SUCCESS, 503), "retry")
	assert_eq(AnalyticsEvents.classify(HTTPRequest.RESULT_CANT_CONNECT, 0), "retry")
	assert_eq(AnalyticsEvents.classify(HTTPRequest.RESULT_TIMEOUT, 0), "retry")


func test_state_survives_restart_as_json() -> void:
	_ev.check_day(0, COHORT, 0, "", {}, _stamp())
	_ev.check_milestones({"tutorial_done": true}, 0, 2, _stamp())
	_ev.note_ad("i", 0)
	var text := JSON.stringify(_ev.to_dict())
	var back := AnalyticsEvents.new()
	back.from_dict(JSON.parse_string(text))
	assert_eq(back.sent_day, 0)
	assert_true(back.is_marked("tutorial_done"))
	assert_eq(back.queue.size(), 2)
	assert_eq(back.queue[1].eventName, "tutorial_done")
	assert_eq(int(back.ads["0"].i), 1)
	assert_false(back.check_day(0, COHORT, 0, "", {}, _stamp()), "restart the same day = no second day")


func test_broken_state_file_is_a_fresh_start() -> void:
	for junk in [null, "x", 5, [], {"sent_day": "zz", "marks": "no", "queue": [1, {"a": 1}]}]:
		var back := AnalyticsEvents.new()
		back.from_dict(junk)
		assert_eq(back.sent_day, -1)
		assert_true(back.marks.is_empty())
		assert_true(back.queue.is_empty())

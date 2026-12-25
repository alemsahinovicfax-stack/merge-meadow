## Build 23 K1 — Googleov prozor za ocjenu (InAppReview + plugin PlayInAppReview). Lažni backend
## glumi plugin: isti signal, bilježi pozive. Pravila: build-23/K1-ocjena-i-tehnika.md § (a).
extends "res://test/unit/game_state_test_base.gd"

const ReviewScript := preload("res://scripts/autoload/in_app_review.gd")
const STATE := "user://in_app_review_gut.cfg"
const DAY := 86400


class FakeReview:
	extends Node
	signal review_flow_finished(result: int, error_code: int, message: String)

	var requests: int = 0

	func request_review() -> void:
		requests += 1

	func finish(result: int = 0) -> void:
		review_flow_finished.emit(result, 0, "")


var mgr: Node
var play: FakeReview
var now: float = 1000.0
var unix: int = 0
var safe: bool = true
var events: Array = []
var _old_first := 0
var _old_tutorial := false
var _old_failed := false


func before_each() -> void:
	super.before_each()
	_old_first = int(_gs.first_launch_unix)
	_old_tutorial = bool(_gs.tutorial_complete)
	_old_failed = bool(_gs.last_failed)
	if FileAccess.file_exists(STATE):
		DirAccess.remove_absolute(STATE)
	now = 1000.0
	# Podne lokalno, 10 dana poslije prvog pokretanja — daleko od ponoći u svakoj zoni.
	unix = 1_800_000_000
	safe = true
	events = []
	_gs.first_launch_unix = unix - 10 * DAY
	_gs.tutorial_complete = true
	_gs.last_failed = false
	play = FakeReview.new()
	add_child_autofree(play)
	mgr = ReviewScript.new()
	mgr.state_path = STATE
	mgr.clock = func() -> float: return now
	mgr.unix_clock = func() -> int: return unix
	mgr.safe_check = func() -> bool: return safe
	mgr.track = func(name: String, props: Dictionary) -> void: events.append([name, props])
	add_child_autofree(mgr)
	mgr.reload_state()
	mgr.set_backend(play)


func after_each() -> void:
	_gs.first_launch_unix = _old_first
	_gs.tutorial_complete = _old_tutorial
	_gs.last_failed = _old_failed
	if FileAccess.file_exists(STATE):
		DirAccess.remove_absolute(STATE)
	super.after_each()


## Pomjeri lažni sat i pusti jedan _process.
func _tick(sec: float) -> void:
	now += sec
	mgr._process(sec)


func _moment_and_wait(kind: String = "reward") -> void:
	mgr.note_moment(kind)
	_tick(ReviewScript.MOMENT_DELAY_SEC + 0.01)


# --- bez plugina -------------------------------------------------------------------

func test_without_plugin_nothing_happens() -> void:
	var bare: Node = ReviewScript.new()
	bare.state_path = STATE
	bare.safe_check = func() -> bool: return true
	add_child_autofree(bare)
	assert_false(bare.has_backend(), "desktop / editor / tests: no PlayInAppReview singleton")
	bare.note_moment("reward")
	assert_eq(bare.pending_kind(), "")
	assert_false(FileAccess.file_exists(STATE), "nothing recorded without Play")


# --- lijep trenutak ------------------------------------------------------------------

func test_reward_asks_after_the_delay_once() -> void:
	mgr.note_moment("reward")
	assert_eq(mgr.pending_kind(), "reward")
	_tick(0.5)
	assert_eq(play.requests, 0, "waits for the coins to land")
	_tick(ReviewScript.MOMENT_DELAY_SEC)
	assert_eq(play.requests, 1)
	assert_eq(mgr.pending_kind(), "")
	assert_eq(int(mgr.last_ask_unix), unix)
	assert_eq(int(mgr.asks), 1)
	assert_eq(events, [["review_prompt_shown", {"m": "reward"}]])
	_tick(5.0)
	assert_eq(play.requests, 1, "only once")


func test_asked_is_saved_even_if_play_fails() -> void:
	_moment_and_wait()
	play.finish(ReviewScript.RESULT_REQUEST_FAILED)
	var cfg := ConfigFile.new()
	assert_eq(cfg.load(STATE), OK)
	assert_eq(int(cfg.get_value("review", "last_ask_unix", 0)), unix)
	unix += DAY
	mgr.note_moment("reward")
	assert_eq(mgr.last_skip, "cooldown", "Play never tells whether the card showed")


func test_season_moment_wins_over_reward() -> void:
	mgr.note_moment("season")
	mgr.note_moment("reward")
	_tick(ReviewScript.MOMENT_DELAY_SEC + 0.01)
	assert_eq(events, [["review_prompt_shown", {"m": "season"}]])


func test_unknown_moment_is_ignored() -> void:
	mgr.note_moment("ad_watched")
	assert_eq(mgr.pending_kind(), "")


# --- pravila -----------------------------------------------------------------------

func test_not_during_tutorial() -> void:
	_gs.tutorial_complete = false
	mgr.note_moment("reward")
	assert_eq(mgr.last_skip, "tutorial")
	assert_eq(mgr.pending_kind(), "")


func test_never_on_the_first_day() -> void:
	_gs.first_launch_unix = unix - 3600
	mgr.note_moment("reward")
	assert_eq(mgr.last_skip, "first_day")
	_gs.first_launch_unix = 0
	mgr.note_moment("reward")
	assert_eq(mgr.last_skip, "first_day", "unknown first launch counts as day one")
	_gs.first_launch_unix = unix - DAY
	mgr.note_moment("reward")
	assert_eq(mgr.last_skip, "", "next calendar day is fine")


func test_never_after_a_defeat() -> void:
	_gs.last_failed = true
	mgr.note_moment("reward")
	assert_eq(mgr.last_skip, "defeat")
	assert_eq(mgr.pending_kind(), "")


## Poraz stigne dok trenutak čeka (igrač ode u run i padne): ne pita.
func test_defeat_while_waiting_cancels() -> void:
	mgr.note_moment("reward")
	safe = false
	_tick(ReviewScript.MOMENT_DELAY_SEC + 0.01)
	_gs.last_failed = true
	safe = true
	_tick(0.3)
	assert_eq(play.requests, 0)
	assert_eq(mgr.last_skip, "defeat")
	assert_eq(mgr.pending_kind(), "")


func test_cooldown_days() -> void:
	_moment_and_wait()
	play.finish()
	for days in [1, 30, ReviewScript.COOLDOWN_DAYS - 1]:
		unix = int(mgr.last_ask_unix) + days * DAY
		mgr.note_moment("reward")
		assert_eq(mgr.last_skip, "cooldown", "%d days later" % days)
	unix = int(mgr.last_ask_unix) + ReviewScript.COOLDOWN_DAYS * DAY
	_moment_and_wait()
	assert_eq(play.requests, 2, "asks again after %d days" % ReviewScript.COOLDOWN_DAYS)


func test_cooldown_survives_restart() -> void:
	_moment_and_wait()
	var again: Node = ReviewScript.new()
	again.state_path = STATE
	again.unix_clock = func() -> int: return unix + 5 * DAY
	add_child_autofree(again)
	again.reload_state()
	again.set_backend(play)
	again.note_moment("reward")
	assert_eq(again.last_skip, "cooldown")


func test_one_flow_at_a_time() -> void:
	_moment_and_wait()
	unix += ReviewScript.COOLDOWN_DAYS * DAY
	mgr.note_moment("reward")
	assert_eq(mgr.last_skip, "in_flow")
	play.finish()
	mgr.note_moment("reward")
	assert_eq(mgr.last_skip, "")


# --- siguran trenutak --------------------------------------------------------------

func test_waits_for_a_safe_moment() -> void:
	safe = false
	mgr.note_moment("reward")
	_tick(ReviewScript.MOMENT_DELAY_SEC + 0.01)
	_tick(1.0)
	_tick(1.0)
	assert_eq(play.requests, 0, "run / Arena round / notice: wait")
	safe = true
	_tick(0.3)
	assert_eq(play.requests, 1)


func test_moment_expires() -> void:
	safe = false
	mgr.note_moment("reward")
	for _i in 30:
		_tick(1.0)
	assert_eq(mgr.last_skip, "expired")
	safe = true
	_tick(1.0)
	assert_eq(play.requests, 0, "a lost moment waits for the next reward")
	assert_eq(int(mgr.last_ask_unix), 0, "nothing recorded")


# --- analitika ---------------------------------------------------------------------

func test_analytics_event_has_no_personal_data() -> void:
	var ev := AnalyticsEvents.new()
	var stamp := {"ts": 1_800_000_000, "session": "s1", "sys": {}}
	assert_true(ev.note_review("review_prompt_shown", {"m": "season", "player": "x"}, stamp))
	assert_false(ev.note_review("review_rated", {"m": "reward"}, stamp), "only review_prompt_shown")
	assert_true(ev.note_review("review_prompt_shown", {"m": "weird"}, stamp))
	assert_eq(ev.queue.size(), 2)
	assert_eq(str(ev.queue[0]["eventName"]), "review_prompt_shown")
	assert_eq(ev.queue[0]["props"], {"m": "season"}, "only the moment, nothing personal")
	assert_eq(ev.queue[1]["props"], {"m": "other"}, "unknown moments are not passed through")

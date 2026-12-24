## Build 22 P15 — ažuriranje s Playa (AppUpdate + plugin PlayAppUpdate). Lažni backend glumi
## plugin: isti signali, bilježi pozive. Pravila: P15-azuriranje.md § Pravilo.
extends GutTest

const AppUpdateScript := preload("res://scripts/autoload/app_update.gd")


class FakePlay:
	extends Node
	signal update_checked(availability: int, immediate_allowed: bool, staleness_days: int,
			version_code: int, install_status: int)
	signal update_check_failed(error_code: int, message: String)
	signal update_flow_result(result: int, activity_result: int)

	var checks: int = 0
	var flows: int = 0

	func check_update() -> void:
		checks += 1

	func start_immediate_update() -> void:
		flows += 1

	func answer(availability: int, immediate: bool = true, days: int = 0, version: int = 23) -> void:
		update_checked.emit(availability, immediate, days, version, 0)

	func fail(code: int = -10) -> void:
		update_check_failed.emit(code, "ERROR_APP_NOT_OWNED")

	func flow(result: int) -> void:
		update_flow_result.emit(result, 0)


var mgr: Node
var play: FakePlay
var now: float = 1000.0
var safe: bool = true
var saves: int = 0
var events: Array = []


func before_each() -> void:
	now = 1000.0
	safe = true
	saves = 0
	events = []
	play = FakePlay.new()
	add_child_autofree(play)
	mgr = AppUpdateScript.new()
	mgr.clock = func() -> float: return now
	mgr.safe_check = func() -> bool: return safe
	mgr.save_game = func() -> void: saves += 1
	mgr.track = func(name: String, _props: Dictionary) -> void: events.append(name)
	add_child_autofree(mgr)
	mgr.set_backend(play)


func _names() -> Array:
	return events.duplicate()


# --- bez plugina -----------------------------------------------------------------

func test_without_plugin_nothing_happens() -> void:
	var bare: Node = AppUpdateScript.new()
	bare.safe_check = func() -> bool: return true
	add_child_autofree(bare)
	assert_false(bare.has_backend(), "desktop / editor / tests: no PlayAppUpdate singleton")
	bare.hub_opened()
	bare.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	bare.press_update()
	assert_false(bare.is_blocking())
	assert_null(bare.screen(), "no screen without Play")


# --- dostupno / nedostupno ----------------------------------------------------

func test_update_available_on_hub_opens_play_screen_after_saving() -> void:
	mgr.hub_opened()
	assert_eq(play.checks, 1, "hub open asks Play")
	play.answer(AppUpdateScript.AVAIL_READY)
	assert_eq(play.flows, 1, "Play's immediate update screen opens")
	assert_eq(saves, 1, "the game is saved first (Play restarts the app)")
	assert_eq(_names(), ["update_prompt_shown"])
	assert_eq(mgr.phase, AppUpdateScript.Phase.FLOW)


func test_no_update_nothing_happens() -> void:
	mgr.hub_opened()
	play.answer(AppUpdateScript.AVAIL_NONE)
	assert_eq(play.flows, 0)
	assert_eq(mgr.phase, AppUpdateScript.Phase.IDLE)
	assert_false(mgr.is_blocking())


func test_immediate_not_allowed_lets_the_player_play() -> void:
	mgr.hub_opened()
	play.answer(AppUpdateScript.AVAIL_READY, false, 10)
	assert_eq(play.flows, 0, "Play does not allow IMMEDIATE → never start, never block")
	assert_false(mgr.is_blocking())


func test_check_failure_offline_or_sideload_does_nothing() -> void:
	mgr.hub_opened()
	play.fail(-10)
	assert_eq(play.flows, 0)
	assert_eq(mgr.phase, AppUpdateScript.Phase.IDLE)
	assert_false(mgr.is_blocking())
	assert_eq(_names(), [])


# --- koliko često --------------------------------------------------------------

func test_checks_at_most_every_30_minutes() -> void:
	mgr.hub_opened()
	play.answer(AppUpdateScript.AVAIL_NONE)
	now += 60.0
	mgr.hub_opened()
	mgr.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert_eq(play.checks, 1, "hub / resume within 30 min: no new check")
	now += AppUpdateScript.CHECK_INTERVAL_SEC
	mgr.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert_eq(play.checks, 2, "back from the background after 30 min: check again")


func test_unanswered_check_does_not_lock_checking_forever() -> void:
	mgr.hub_opened()
	now += AppUpdateScript.CHECK_INTERVAL_SEC + 1.0
	mgr.hub_opened()
	assert_eq(play.checks, 2, "Play never answered: a later check is still allowed")


# --- run / Arena -----------------------------------------------------------------

func test_waits_for_the_hub_during_a_run_or_arena_round() -> void:
	safe = false
	mgr.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	play.answer(AppUpdateScript.AVAIL_READY, true, 5)
	assert_eq(play.flows, 0, "never in the middle of a run or an Arena round")
	assert_eq(mgr.phase, AppUpdateScript.Phase.WAITING)
	simulate(mgr, 4, 0.2)
	assert_eq(play.flows, 0, "still not on the hub")
	safe = true
	simulate(mgr, 4, 0.2)
	assert_eq(play.flows, 1, "back on the hub → Play's screen opens")
	assert_eq(saves, 1)


# --- pravilo 3 dana ---------------------------------------------------------------

func test_cancel_in_first_three_days_lets_the_player_play_and_asks_later() -> void:
	mgr.hub_opened()
	play.answer(AppUpdateScript.AVAIL_READY, true, AppUpdateScript.BLOCK_AFTER_DAYS - 1)
	play.flow(AppUpdateScript.FLOW_CANCELED)
	assert_false(mgr.is_blocking(), "day 2: closing Play's screen is allowed")
	assert_null(mgr.screen())
	assert_eq(_names(), ["update_prompt_shown", "update_declined"])
	now += AppUpdateScript.CHECK_INTERVAL_SEC
	mgr.hub_opened()
	play.answer(AppUpdateScript.AVAIL_READY, true, AppUpdateScript.BLOCK_AFTER_DAYS - 1)
	assert_eq(play.flows, 2, "asked again next time")


func test_return_before_play_answer_does_not_reopen_at_once() -> void:
	mgr.hub_opened()
	play.answer(AppUpdateScript.AVAIL_READY, true, 1)
	# Android: povratak u igru stigne prije rezultata Playevog ekrana.
	mgr.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert_eq(play.checks, 2)
	play.flow(AppUpdateScript.FLOW_CANCELED)
	play.answer(AppUpdateScript.AVAIL_READY, true, 1)
	assert_eq(play.flows, 1, "just closed → not again right away")
	assert_eq(mgr.phase, AppUpdateScript.Phase.IDLE)
	now += AppUpdateScript.CHECK_INTERVAL_SEC
	mgr.hub_opened()
	play.answer(AppUpdateScript.AVAIL_READY, true, 1)
	assert_eq(play.flows, 2, "30 min later: asked again")


func test_unknown_staleness_counts_as_day_zero() -> void:
	mgr.hub_opened()
	play.answer(AppUpdateScript.AVAIL_READY, true, -1)
	play.flow(AppUpdateScript.FLOW_CANCELED)
	assert_false(mgr.is_blocking(), "Play does not know the days (null) → 0 → not blocked")


func test_cancel_from_day_three_blocks_with_update_screen() -> void:
	mgr.hub_opened()
	play.answer(AppUpdateScript.AVAIL_READY, true, AppUpdateScript.BLOCK_AFTER_DAYS)
	play.flow(AppUpdateScript.FLOW_CANCELED)
	assert_true(mgr.is_blocking(), "day 3: our 'Update needed' screen stays over the game")
	var screen: PopupModal = mgr.screen()
	assert_not_null(screen)
	assert_true(screen.is_open())
	assert_false(screen.dismiss_on_scrim, "tapping outside does not close it")
	assert_eq(screen.title, AppUpdateScript.TITLE)
	assert_eq(_names(), ["update_prompt_shown", "update_declined", "update_blocked"])


func test_update_button_reopens_play_screen() -> void:
	_block_player()
	var before := play.flows
	mgr.press_update()
	assert_eq(play.flows, before + 1, "Update → Play's screen again")
	assert_true(mgr.is_blocking(), "our screen stays under Play's screen")
	play.flow(AppUpdateScript.FLOW_CANCELED)
	assert_true(mgr.is_blocking(), "closed again → still blocked")
	assert_eq(_names().count("update_blocked"), 1, "blocked is counted once")


func test_update_button_tap_with_the_real_button() -> void:
	_block_player()
	var button := mgr.screen().find_child("UpdateNeededButton", true, false) as PopupButton
	assert_not_null(button)
	var before := play.flows
	button.clicked.emit()
	assert_eq(play.flows, before + 1)


func test_accepting_releases_and_counts() -> void:
	mgr.hub_opened()
	play.answer(AppUpdateScript.AVAIL_READY, true, 7)
	play.flow(AppUpdateScript.FLOW_OK)
	assert_false(mgr.is_blocking())
	assert_eq(_names(), ["update_prompt_shown", "update_accepted"])


# --- niko ne ostaje zaključan --------------------------------------------------

func test_flow_error_never_blocks() -> void:
	mgr.hub_opened()
	play.answer(AppUpdateScript.AVAIL_READY, true, 30)
	play.flow(AppUpdateScript.FLOW_FAILED)
	assert_false(mgr.is_blocking(), "Play's screen failed (not a cancel) → play on")


func test_blocked_player_released_by_flow_error() -> void:
	_block_player()
	mgr.press_update()
	play.flow(AppUpdateScript.FLOW_FAILED)
	assert_false(mgr.is_blocking())
	assert_null(mgr.screen(), "the screen is removed")


func test_blocked_player_released_when_offline() -> void:
	_block_player()
	mgr.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert_eq(play.checks, 2, "a blocked player is re-checked on every return")
	play.fail(-3)
	assert_false(mgr.is_blocking(), "no internet / no Play → play the old version")


func test_blocked_player_released_when_immediate_no_longer_allowed() -> void:
	_block_player()
	mgr.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	play.answer(AppUpdateScript.AVAIL_READY, false, 9)
	assert_false(mgr.is_blocking())


func test_blocked_player_stays_blocked_while_update_still_needed() -> void:
	_block_player()
	mgr.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	play.answer(AppUpdateScript.AVAIL_READY, true, 4)
	assert_true(mgr.is_blocking())
	assert_eq(play.flows, 1, "Play's screen opens again only on the Update button")


func test_nothing_to_start_releases() -> void:
	_block_player()
	mgr.press_update()
	play.flow(AppUpdateScript.FLOW_NOT_STARTED)
	assert_false(mgr.is_blocking())


# --- nastavak ---------------------------------------------------------------------

func test_update_in_progress_is_resumed_on_return() -> void:
	mgr.hub_opened()
	play.answer(AppUpdateScript.AVAIL_READY, true, 1)
	assert_eq(play.flows, 1)
	# Igrač je prihvatio pa izašao: na povratku (bez rezultata) Play kaže „u toku".
	mgr.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert_eq(play.checks, 2, "an update we started → always re-check on return")
	play.answer(AppUpdateScript.AVAIL_IN_PROGRESS, true, 1)
	assert_eq(play.flows, 2, "DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS → resume Play's screen")


func test_in_progress_resumes_even_off_hub() -> void:
	safe = false
	mgr.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	play.answer(AppUpdateScript.AVAIL_IN_PROGRESS)
	assert_eq(play.flows, 1, "the player already accepted: resume at once")


# --- analitika --------------------------------------------------------------------

func test_analytics_update_events_have_no_personal_data() -> void:
	var ev := AnalyticsEvents.new()
	var stamp := {"ts": 1766000000, "session": "1", "sys": {}}
	assert_true(ev.note_update("update_blocked", {"d": 4, "extra": "x"}, stamp))
	assert_false(ev.note_update("update_something", {}, stamp), "only the 4 P15 events")
	assert_eq(ev.queue.size(), 1)
	assert_eq(ev.queue[0]["eventName"], "update_blocked")
	assert_eq(ev.queue[0]["props"], {"d": 4}, "days only")


func _block_player() -> void:
	mgr.hub_opened()
	play.answer(AppUpdateScript.AVAIL_READY, true, AppUpdateScript.BLOCK_AFTER_DAYS + 1)
	play.flow(AppUpdateScript.FLOW_CANCELED)
	assert_true(mgr.is_blocking(), "precondition: blocked")

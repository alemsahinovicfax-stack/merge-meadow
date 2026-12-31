## Build 24 (G5) — Pipovi podsjetnici: ReminderPolicy (pravila) + autoload Reminders s lažnim
## pluginom MeadowNotify (isti signal, bilježi pozive). Pravila: build-24/notifikacije.md.
extends GutTest

const RemindersScript := preload("res://scripts/autoload/reminders.gd")


class FakeNotify:
	extends Node
	signal permission_result(granted: bool)

	## Android dozvoljava notifikacije igri.
	var enabled: bool = false
	## Android 13+ bez dozvole.
	var needs: bool = true
	var requests: int = 0
	var settings_opened: int = 0
	var cancels: int = 0
	var scheduled: Array = []

	func are_enabled() -> bool:
		return enabled

	func needs_permission() -> bool:
		return needs

	func request_permission() -> void:
		requests += 1

	func open_settings() -> void:
		settings_opened += 1

	func schedule(id: int, delay_sec: int, title: String, body: String) -> void:
		scheduled.append({"id": id, "delay_sec": delay_sec, "title": title, "body": body})

	func cancel_all() -> void:
		cancels += 1
		scheduled.clear()

	## Igrač odgovori na Androidov prozor.
	func reply(granted: bool) -> void:
		if granted:
			enabled = true
			needs = false
		permission_result.emit(granted)


var rem: Node
var fake: FakeNotify
var now: Dictionary = {}
var tutorial: bool = true
var first_day: String = ""
var _saved_settings: Dictionary = {}


func before_all() -> void:
	_saved_settings = UiSettings.load_settings()


func after_all() -> void:
	UiSettings.save_settings(_saved_settings)


func before_each() -> void:
	var s := UiSettings.load_settings()
	s[UiSettings.K_REMINDERS] = false
	s[UiSettings.K_REMINDERS_ASKED] = false
	s[UiSettings.K_REMINDERS_DENIED] = false
	UiSettings.save_settings(s)
	now = _at(2026, 12, 25, 9, 0)
	tutorial = true
	first_day = "2026-12-24"
	fake = FakeNotify.new()
	add_child_autofree(fake)
	rem = RemindersScript.new()
	rem.clock = func() -> Dictionary: return now
	rem.tutorial_check = func() -> bool: return tutorial
	rem.first_day_source = func() -> String: return first_day
	add_child_autofree(rem)
	rem.set_backend(fake)


func _at(y: int, m: int, d: int, h: int, mi: int, sec: int = 0) -> Dictionary:
	return {"year": y, "month": m, "day": d, "hour": h, "minute": mi, "second": sec}


func _pref(key: String) -> bool:
	return bool(UiSettings.load_settings().get(key, false))


func _set_pref(key: String, value: bool) -> void:
	var s := UiSettings.load_settings()
	s[key] = value
	UiSettings.save_settings(s)


## Unix vrijeme lokalnog trenutka (isto kao ReminderPolicy: zona se poništi).
func _unix(dt: Dictionary) -> int:
	return int(Time.get_unix_time_from_datetime_dict(dt))


# --- ReminderPolicy ------------------------------------------------------------------

func test_plan_needs_consent_tutorial_and_android() -> void:
	assert_eq(ReminderPolicy.plan(now, false, true, true).size(), 0, "no consent: nothing")
	assert_eq(ReminderPolicy.plan(now, true, false, true).size(), 0, "tutorial not done: nothing")
	assert_eq(ReminderPolicy.plan(now, true, true, false).size(), 0, "Android blocks notifications: nothing")
	assert_eq(ReminderPolicy.plan(now, true, true, true).size(), 2)


func test_plan_is_tomorrow_and_day_three_at_six_pm() -> void:
	var p := ReminderPolicy.plan(now, true, true, true)
	assert_eq(int(p[0].delay_sec), _unix(_at(2026, 12, 26, 18, 0)) - _unix(now), "tomorrow 18:00")
	assert_eq(int(p[1].delay_sec), _unix(_at(2026, 12, 28, 18, 0)) - _unix(now), "day 3 18:00 (G3 threshold)")
	assert_eq(str(p[1].kind), ReminderPolicy.KIND_COMEBACK)
	assert_eq(ReminderPolicy.DAY_COMEBACK, DailyGiftDomain.COMEBACK_GAP_DAYS, "same threshold as 'Pip waits'")


func test_never_on_the_day_played_and_never_two_a_day() -> void:
	for leave in [_at(2026, 12, 25, 0, 30), _at(2026, 12, 25, 9, 0), _at(2026, 12, 25, 17, 59),
			_at(2026, 12, 25, 18, 30), _at(2026, 12, 25, 23, 59, 59), _at(2026, 12, 31, 22, 0)]:
		var p := ReminderPolicy.plan(leave, true, true, true)
		var days: Array = []
		for e in p:
			var at := _unix(leave) + int(e.delay_sec)
			var day := at / ReminderPolicy.SECONDS_PER_DAY
			assert_gt(day, ReminderPolicy.day_index(leave), "reminder lands after the day played (%s)" % str(leave))
			assert_false(days.has(day), "at most one reminder per day")
			days.append(day)
	# Izlaz u 00:30: igrao je i taj (novi) dan → sutra je 26., ne 25.
	var late := _at(2026, 12, 25, 0, 30)
	var p2 := ReminderPolicy.plan(late, true, true, true)
	assert_eq(int(p2[0].delay_sec), _unix(_at(2026, 12, 26, 18, 0)) - _unix(late))


func test_next_reminder_alternates_gift_and_flowers() -> void:
	var a := ReminderPolicy.plan(_at(2026, 12, 25, 9, 0), true, true, true)
	var b := ReminderPolicy.plan(_at(2026, 12, 26, 9, 0), true, true, true)
	assert_ne(str(a[0].kind), str(b[0].kind), "two days in a row: different reminder")
	assert_true([ReminderPolicy.KIND_GIFT, ReminderPolicy.KIND_FLOWERS].has(str(a[0].kind)))


func test_texts_are_warm_without_pressure() -> void:
	var banned := ["hurry", "miss", "expire", "last chance", "streak", "lose", "before it", "only", "!"]
	for kind in ReminderPolicy.TEXTS:
		var t: Array = ReminderPolicy.TEXTS[kind]
		var both := (str(t[0]) + " " + str(t[1])).to_lower()
		for w in banned:
			assert_false(both.contains(w), "%s: no pressure word '%s'" % [kind, w])
		var digits := RegEx.create_from_string("[0-9]")
		assert_null(digits.search(both), "%s: no numbers or countdowns" % kind)
		assert_lt(str(t[0]).length(), 40, "short title")


func test_should_offer_rules() -> void:
	assert_true(ReminderPolicy.should_offer(true, false, true, "2026-12-24", "2026-12-25"))
	assert_false(ReminderPolicy.should_offer(true, false, true, "2026-12-25", "2026-12-25"), "never on the first-launch day")
	assert_false(ReminderPolicy.should_offer(true, true, true, "2026-12-24", "2026-12-25"), "only once")
	assert_false(ReminderPolicy.should_offer(false, false, true, "2026-12-24", "2026-12-25"), "no plugin: no question")
	assert_false(ReminderPolicy.should_offer(true, false, false, "2026-12-24", "2026-12-25"), "not before the tutorial")
	assert_true(ReminderPolicy.should_offer(true, false, true, "", "2026-12-25"), "unknown first day (old save) is not day one")


func test_local_day_key_uses_the_time_zone() -> void:
	var unix := _unix(_at(2026, 12, 24, 23, 30))
	assert_eq(ReminderPolicy.local_day_key(unix, 0), "2026-12-24")
	assert_eq(ReminderPolicy.local_day_key(unix, 60), "2026-12-25", "UTC 23:30 is already the 25th in UTC+1")
	assert_eq(ReminderPolicy.local_day_key(0, 60), "")


# --- Reminders: izlaz / povratak ------------------------------------------------------------

func test_without_plugin_nothing_happens() -> void:
	var bare: Node = RemindersScript.new()
	bare.tutorial_check = func() -> bool: return true
	bare.first_day_source = func() -> String: return "2026-01-01"
	add_child_autofree(bare)
	_set_pref(UiSettings.K_REMINDERS, true)
	assert_false(bare.has_backend(), "desktop / editor / tests: no MeadowNotify singleton")
	bare.leave()
	bare.back()
	assert_eq(bare.last_plan.size(), 0)
	assert_false(bare.offer_after_gift(), "no plugin: no question")
	assert_false(bare.is_on())


func test_leaving_schedules_two_and_coming_back_cancels() -> void:
	_set_pref(UiSettings.K_REMINDERS, true)
	fake.enabled = true
	rem.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_eq(fake.scheduled.size(), 2, "tomorrow + day 3")
	assert_eq(int(fake.scheduled[0].id), ReminderPolicy.ID_NEXT)
	assert_eq(int(fake.scheduled[1].id), ReminderPolicy.ID_COMEBACK)
	assert_gt(int(fake.scheduled[0].delay_sec), 0)
	var c := fake.cancels
	rem.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert_eq(fake.cancels, c + 1, "back in the game: everything scheduled is dropped")
	assert_eq(fake.scheduled.size(), 0)


## Build 24 pregled #10: izlaz Back dugmetom gasi igru bez APPLICATION_PAUSED — autoload izlazi
## iz stabla, pa se podsjetnici zakažu i tada.
func test_quit_by_back_schedules_on_exit_tree() -> void:
	_set_pref(UiSettings.K_REMINDERS, true)
	fake.enabled = true
	remove_child(rem)
	assert_eq(fake.scheduled.size(), 2, "the game shuts down (autoload leaves the tree): tomorrow + day 3")
	add_child(rem)
	assert_eq(fake.scheduled.size(), 2, "entering the tree again schedules nothing new")


## Review N-20: na Androidu se plugin odjavi PRIJE nego autoload izađe iz stabla. Back koji gasi igru
## (quit_on_go_back) mora zakazati odmah, dok je plugin živ — _exit_tree tada više nema s čim.
func test_quit_by_back_schedules_before_the_plugin_is_gone() -> void:
	_set_pref(UiSettings.K_REMINDERS, true)
	fake.enabled = true
	var was := get_tree().quit_on_go_back
	get_tree().quit_on_go_back = true
	rem.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	get_tree().quit_on_go_back = was
	assert_eq(fake.scheduled.size(), 2, "Back on Home quits: tomorrow + day 3, scheduled at once")
	# Android gasi plugin, pa tek onda autoload izlazi iz stabla.
	fake.free()
	remove_child(rem)
	add_child(rem)
	assert_eq(rem.last_plan.size(), 2, "the plan from Back stays")


## N-20 uz Q-02: projekat ima quit_on_go_back = false, pa drugi Back na Homeu gasi igru kroz
## BackNav.quit_game() (get_tree().quit()). Podsjetnici se moraju zakazati PRIJE quit(), dok je plugin živ.
func test_back_nav_quit_schedules_before_quit() -> void:
	_set_pref(UiSettings.K_REMINDERS, true)
	fake.enabled = true
	var nav: Node = autofree(load("res://scripts/autoload/back_nav.gd").new())
	nav.set("reminders", rem)
	var at_quit: Array = []
	nav.set("quit_override", func() -> void: at_quit.append(fake.scheduled.size()))
	nav.call("quit_game")
	assert_eq(at_quit, [2], "quit sees tomorrow + day 3 already scheduled")
	# Android gasi plugin, pa tek onda autoload izlazi iz stabla.
	fake.free()
	remove_child(rem)
	add_child(rem)
	assert_eq(rem.last_plan.size(), 2, "the plan from Back stays")


## Izlaz kroz BackNav zakaže jednom: APPLICATION_PAUSED, WM_CLOSE_REQUEST i _exit_tree koji stignu
## poslije quit() (plugin još živ) ne brišu i ne zakazuju ponovo.
func test_back_nav_quit_schedules_once() -> void:
	_set_pref(UiSettings.K_REMINDERS, true)
	fake.enabled = true
	var nav: Node = autofree(load("res://scripts/autoload/back_nav.gd").new())
	nav.set("reminders", rem)
	nav.set("quit_override", func() -> void: pass)
	nav.call("quit_game")
	assert_eq(fake.scheduled.size(), 2, "Back quit: tomorrow + day 3")
	var c := fake.cancels
	rem.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	rem.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	remove_child(rem)
	add_child(rem)
	assert_eq(fake.cancels, c, "pause, close and _exit_tree after the Back quit do not schedule again")
	assert_eq(fake.scheduled.size(), 2, "still two reminders, scheduled once")


func test_back_inside_the_game_schedules_nothing() -> void:
	_set_pref(UiSettings.K_REMINDERS, true)
	fake.enabled = true
	var was := get_tree().quit_on_go_back
	get_tree().quit_on_go_back = false
	rem.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	get_tree().quit_on_go_back = was
	assert_eq(fake.scheduled.size(), 0, "Back that only closes a window: nothing scheduled")


## Back, pa pauza, pa gašenje: plan se zakaže jednom; povratak u igru ga briše i sljedeći izlaz zakaže.
func test_one_exit_schedules_once() -> void:
	_set_pref(UiSettings.K_REMINDERS, true)
	fake.enabled = true
	var was := get_tree().quit_on_go_back
	get_tree().quit_on_go_back = true
	rem.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	get_tree().quit_on_go_back = was
	var c := fake.cancels
	rem.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	rem.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	remove_child(rem)
	add_child(rem)
	assert_eq(fake.cancels, c, "pause and shutdown after Back do not schedule again")
	assert_eq(fake.scheduled.size(), 2)
	rem.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert_eq(fake.scheduled.size(), 0, "back in the game: dropped")
	rem.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_eq(fake.scheduled.size(), 2, "the next exit schedules again")


func test_leaving_schedules_nothing_without_consent_tutorial_or_android() -> void:
	fake.enabled = true
	rem.leave()
	assert_eq(fake.scheduled.size(), 0, "not opted in")
	_set_pref(UiSettings.K_REMINDERS, true)
	tutorial = false
	rem.leave()
	assert_eq(fake.scheduled.size(), 0, "tutorial not done")
	tutorial = true
	fake.enabled = false
	rem.leave()
	assert_eq(fake.scheduled.size(), 0, "player switched notifications off in Android")


# --- pitanje poslije poklona -------------------------------------------------------------------

func test_no_question_on_the_first_day() -> void:
	first_day = "2026-12-25"
	assert_false(rem.offer_after_gift())
	assert_false(rem.is_asking())
	assert_false(_pref(UiSettings.K_REMINDERS_ASKED), "not asked yet: next day it may")


func test_question_later_day_yes_and_android_allows() -> void:
	assert_true(rem.offer_after_gift())
	assert_true(rem.is_asking())
	var win: PopupModal = rem.ask_window()
	assert_not_null(win.find_child("RemindersYes", true, false))
	assert_not_null(win.find_child("RemindersNo", true, false))
	rem.answer(true)
	assert_eq(fake.requests, 1, "Android 13+: the system dialog")
	assert_true(_pref(UiSettings.K_REMINDERS_ASKED))
	assert_false(_pref(UiSettings.K_REMINDERS), "on only after Android says yes")
	fake.reply(true)
	assert_true(_pref(UiSettings.K_REMINDERS))
	assert_true(rem.is_on())
	assert_false(rem.offer_after_gift(), "asked once: never again")


func test_question_yes_but_android_denies_is_respected() -> void:
	var seen: Array = []
	rem.changed.connect(func(on: bool) -> void: seen.append(on))
	rem.offer_after_gift()
	rem.answer(true)
	fake.reply(false)
	assert_false(_pref(UiSettings.K_REMINDERS))
	assert_true(_pref(UiSettings.K_REMINDERS_DENIED))
	assert_eq(seen, [false])
	assert_false(rem.offer_after_gift(), "denied: the game never asks by itself again")
	fake.enabled = true
	rem.leave()
	assert_eq(fake.scheduled.size(), 0)


func test_question_yes_on_android_12_needs_no_dialog() -> void:
	fake.needs = false
	fake.enabled = true
	rem.offer_after_gift()
	rem.answer(true)
	assert_eq(fake.requests, 0, "below Android 13 there is no permission")
	assert_true(rem.is_on())


func test_no_thanks_and_tap_outside_are_no() -> void:
	rem.offer_after_gift()
	rem.answer(false)
	assert_false(_pref(UiSettings.K_REMINDERS))
	assert_true(_pref(UiSettings.K_REMINDERS_ASKED))
	assert_eq(fake.requests, 0)
	assert_false(rem.offer_after_gift())
	# Tap van prozora (scrim) zatvori prozor = „No thanks".
	_set_pref(UiSettings.K_REMINDERS_ASKED, false)
	assert_true(rem.offer_after_gift())
	rem.ask_window().close(false)
	assert_true(_pref(UiSettings.K_REMINDERS_ASKED), "closing without an answer still counts as asked")
	assert_false(_pref(UiSettings.K_REMINDERS))
	assert_eq(fake.requests, 0)


# --- Settings ------------------------------------------------------------------------------------

func test_settings_on_when_android_allows_and_off_cancels() -> void:
	fake.enabled = true
	fake.needs = false
	rem.toggle_from_settings(true)
	assert_true(rem.is_on())
	assert_true(_pref(UiSettings.K_REMINDERS_ASKED), "player chose: no question after the gift")
	var c := fake.cancels
	rem.toggle_from_settings(false)
	assert_false(rem.is_on())
	assert_eq(fake.cancels, c + 1, "off: scheduled reminders are dropped")


func test_settings_asks_android_once_then_opens_android_settings() -> void:
	rem.toggle_from_settings(true)
	assert_eq(fake.requests, 1, "not refused before: the system dialog")
	fake.reply(false)
	assert_false(rem.is_on())
	rem.toggle_from_settings(true)
	assert_eq(fake.requests, 1, "refused: no second dialog from the game")
	assert_eq(fake.settings_opened, 1, "Android's notification settings for the game")
	# Vrati se bez dozvole: ostaje isključeno.
	rem.back()
	assert_false(rem.is_on())
	# Ponovo, i ovaj put dozvoli u Androidu.
	rem.toggle_from_settings(true)
	fake.enabled = true
	fake.needs = false
	var seen: Array = []
	rem.changed.connect(func(on: bool) -> void: seen.append(on))
	rem.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert_true(rem.is_on(), "allowed in Android: reminders on")
	assert_eq(seen, [true])

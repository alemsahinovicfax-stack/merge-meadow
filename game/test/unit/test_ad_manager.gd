## LAUNCH-PREP C — AdMob tok s lažnim backendom: nagrada samo kad je odgledano,
## blago ograničenje interstitiala, ID-evi na jednom mjestu.
extends "res://test/unit/game_state_test_base.gd"

const AD_SCRIPT := preload("res://scripts/monetization/ad_manager.gd")
const CONFIG := preload("res://scripts/monetization/monetization_config.gd")


## Isti API kao admob_backend.gd; test sam zove callbackove (kao da je reklama prikazana).
class FakeAdsBackend:
	extends RefCounted

	var rewarded_ready: bool = true
	var rewarded_load_ok: bool = true
	var interstitial_ready: bool = false
	var loads: Array[String] = []
	var on_earned: Callable
	var on_closed: Callable
	var on_failed: Callable
	var interstitial_closed: Callable
	var form_open: bool = false
	var starting: bool = false
	var starts: int = 0
	var start_done: Callable
	var last_error: Dictionary = {}
	## Build 23: ishod UMP-a i paid event kao u admob_backend.gd.
	var outcome: String = "obtained"
	var form_shown: bool = false
	var paid: Callable

	func start(_debug_eea: bool, on_done: Callable) -> void:
		starts += 1
		start_done = on_done

	func consent_label() -> String:
		return "OK"

	func consent_outcome() -> String:
		return outcome

	func set_paid_listener(listener: Callable) -> void:
		paid = listener

	func can_request_ads() -> bool:
		return true

	func has_rewarded() -> bool:
		return rewarded_ready

	func load_rewarded(unit_id: String, on_done: Callable) -> void:
		loads.append("rewarded:" + unit_id)
		rewarded_ready = rewarded_load_ok
		on_done.call(rewarded_load_ok)

	func show_rewarded(earned: Callable, closed: Callable, failed: Callable) -> void:
		rewarded_ready = false
		on_earned = earned
		on_closed = closed
		on_failed = failed

	func has_interstitial() -> bool:
		return interstitial_ready

	func load_interstitial(unit_id: String, _on_done: Callable) -> void:
		loads.append("interstitial:" + unit_id)

	func show_interstitial(closed: Callable) -> void:
		interstitial_ready = false
		interstitial_closed = closed

	func privacy_options_required() -> bool:
		return false

	func show_privacy_options(_closed: Callable) -> void:
		pass

	func reset_consent() -> void:
		pass


var _ads: Node
var _fake: FakeAdsBackend
var _events: Array[String] = []
var _failures: Array[String] = []
var _ready_count: int = 0
var _ads_removed_before: bool
var _tutorial_before: bool
var _first_session_before: bool


func before_each() -> void:
	super.before_each()
	_ads = get_node("/root/AdManager")
	_ads_removed_before = _gs.ads_removed
	_tutorial_before = _gs.tutorial_complete
	_first_session_before = _ads._first_session
	_events.clear()
	_fake = FakeAdsBackend.new()
	_ads.attach_ads_backend(_fake)
	_ads._can_request_ads = true
	_ads._force_android = true
	_ads.rewarded_completed.connect(_on_done)
	_ads.rewarded_failed.connect(_on_fail)
	_failures.clear()
	_ready_count = 0
	_ads.ad_failed.connect(_on_ad_failed)
	_ads.rewarded_ready.connect(_on_ready)


func after_each() -> void:
	_ads.rewarded_completed.disconnect(_on_done)
	_ads.rewarded_failed.disconnect(_on_fail)
	_ads.ad_failed.disconnect(_on_ad_failed)
	_ads.rewarded_ready.disconnect(_on_ready)
	# Zakazani ponovni pokušaji iz testa ne smiju okinuti kasnije (serijski broj ih poništi).
	for kind in ["rewarded", "interstitial"]:
		_ads._retry_attempt[kind] = 0
		_ads._retry_serial[kind] = int(_ads._retry_serial[kind]) + 1
	_ads._last_start_msec = -AD_SCRIPT.START_RETRY_GAP_MSEC
	_ads._ads = null
	_ads.backend = AD_SCRIPT.Backend.STUB
	_ads.backend_name = "stub"
	_ads._can_request_ads = false
	_ads._force_android = false
	_ads._busy = false
	_ads._pending_placement = ""
	_ads._reward_serial += 1
	_ads._ad_on_screen = false
	_ads._shown_placement = {"rewarded": "", "interstitial": ""}
	_ads.last_consent = {}
	_ads._first_session = _first_session_before
	_ads.pacer = AD_SCRIPT.InterstitialPacer.new(Time.get_ticks_msec())
	_gs.ads_removed = _ads_removed_before
	_gs.tutorial_complete = _tutorial_before
	super.after_each()
	_gs.load_player_save()


func _on_done(placement: String) -> void:
	_events.append("done:" + placement)


func _on_fail(placement: String, reason: String) -> void:
	_events.append("fail:%s:%s" % [placement, reason])


func _on_ad_failed(placement: String, reason: String) -> void:
	_failures.append("%s:%s" % [placement, reason])


func _on_ready() -> void:
	_ready_count += 1


func test_reward_route_with_plugin_never_stubs() -> void:
	assert_eq(AD_SCRIPT.reward_route(true, true, true), "admob", "debug APK with plugin uses real ads")
	assert_eq(AD_SCRIPT.reward_route(true, false, true), "admob")
	assert_eq(AD_SCRIPT.reward_route(true, false, false), "fail")
	assert_eq(AD_SCRIPT.reward_route(false, true, false), "stub")


func test_rewarded_grants_only_after_watching() -> void:
	_ads.request_rewarded(CONFIG.PLACEMENT_DOUBLE_LOOT)
	assert_true(_fake.on_closed.is_valid(), "ad was shown")
	assert_false(_ads.can_request_rewarded(), "busy while the ad plays")
	_fake.on_earned.call()
	_fake.on_closed.call()
	assert_eq(_events, ["done:double_loot"])
	assert_true(_ads.can_request_rewarded())


func test_rewarded_closed_early_gives_nothing() -> void:
	_ads.request_rewarded(CONFIG.PLACEMENT_REVIVE)
	_fake.on_closed.call()
	assert_eq(_events.size(), 0, "waits a moment for a late reward callback")
	await wait_seconds(AD_SCRIPT.REWARD_GRACE_SEC + 0.2)
	assert_eq(_events, ["fail:revive:not_earned"])
	assert_eq(_failures, [], "closing an ad early is the player's choice — not an ad_fail")


func test_rewarded_loads_when_missing_and_reports_no_fill() -> void:
	_fake.rewarded_ready = false
	_fake.rewarded_load_ok = false
	_ads.request_rewarded(CONFIG.PLACEMENT_DOUBLE_LOOT)
	assert_true(_fake.loads.has("rewarded:" + CONFIG.ADMOB_TEST_REWARDED_ANDROID), "debug build loads the test unit")
	assert_eq(_events, ["fail:double_loot:no_fill"])
	assert_false(_ads._busy)


func test_no_consent_means_no_ad_and_no_reward() -> void:
	_ads._can_request_ads = false
	assert_false(_ads.can_request_rewarded(), "loot screen hides ad buttons")
	_ads.request_rewarded(CONFIG.PLACEMENT_DOUBLE_LOOT)
	assert_eq(_events, ["fail:double_loot:no_consent"])


## Build 21 (10d): ponovni pokušaj 30 s → 1 → 2 → 5 min, dalje 5 min (ranije 30 s zauvijek).
func test_retry_delay_steps() -> void:
	var got: Array[float] = []
	for i in 6:
		got.append(AD_SCRIPT.retry_delay(i))
	assert_eq(got, [30.0, 60.0, 120.0, 300.0, 300.0, 300.0])


func test_preload_failure_backs_off_and_success_resets() -> void:
	_fake.rewarded_load_ok = false
	_fake.rewarded_ready = false
	_ads._preload_rewarded()
	_ads._preload_rewarded()
	assert_eq(int(_ads._retry_attempt["rewarded"]), 2, "each failure moves one step further")
	assert_eq(_failures, ["rewarded:no_fill", "rewarded:no_fill"], "preload failures reach analytics")
	_fake.rewarded_load_ok = true
	_ads._retry_now("rewarded")
	assert_eq(int(_ads._retry_attempt["rewarded"]), 0, "success starts the steps again")
	assert_eq(_ready_count, 1, "loot screen hears that an ad is ready")


func test_resume_retries_failed_loads_now() -> void:
	_fake.rewarded_load_ok = false
	_fake.rewarded_ready = false
	_ads._preload_rewarded()
	var n := _fake.loads.size()
	_fake.rewarded_load_ok = true
	_ads.on_app_resumed()
	assert_eq(_fake.loads.size(), n + 1, "back in the game → try now, not in 1 min")
	assert_eq(int(_ads._retry_attempt["rewarded"]), 0)
	_ads.on_app_resumed()
	assert_eq(_fake.loads.size(), n + 1, "nothing waiting → no extra request")


func test_consent_retry_on_resume_is_rate_limited() -> void:
	_ads._can_request_ads = false
	_ads.on_app_resumed()
	assert_eq(_fake.starts, 1, "start had no consent → UMP + init again on return")
	_ads.on_app_resumed()
	assert_eq(_fake.starts, 1, "at most once a minute")
	_ads._last_start_msec = -AD_SCRIPT.START_RETRY_GAP_MSEC
	_fake.starting = true
	_ads.on_app_resumed()
	assert_eq(_fake.starts, 1, "never while a start is running")
	_fake.starting = false
	_ads.ensure_ready()
	assert_eq(_fake.starts, 2, "loot screen opening also tries")
	_fake.start_done.call(true)
	assert_true(_ads.can_request_rewarded(), "consent obtained → ads on")
	assert_true(_fake.loads.has("rewarded:" + CONFIG.ADMOB_TEST_REWARDED_ANDROID), "and preloaded")


func test_request_without_consent_retries_start() -> void:
	_ads._can_request_ads = false
	_ads.request_rewarded(CONFIG.PLACEMENT_REVIVE)
	assert_eq(_events, ["fail:revive:no_consent"])
	assert_eq(_fake.starts, 1, "tap on No ad · Retry asks for consent again")
	assert_eq(_failures, ["revive:no_consent"])


func test_fail_reason_from_sdk_errors() -> void:
	assert_eq(AD_SCRIPT.fail_reason(0, "HttpError(responseCode=403, responseMessage=)"), "http_403")
	assert_eq(AD_SCRIPT.fail_reason(3, "No fill."), "no_fill")
	assert_eq(AD_SCRIPT.fail_reason(2, "Network error."), "network")
	assert_eq(AD_SCRIPT.fail_reason(1, "Invalid request."), "invalid_request")
	assert_eq(AD_SCRIPT.fail_reason(0, "Internal error."), "internal")
	assert_eq(AD_SCRIPT.fail_reason(9, ""), "code_9")


func test_load_failure_reason_comes_from_the_sdk() -> void:
	_fake.rewarded_ready = false
	_fake.rewarded_load_ok = false
	_fake.last_error = {"rewarded": {"code": 0, "msg": "HttpError(responseCode=403, responseMessage=)", "at": 0}}
	_ads.request_rewarded(CONFIG.PLACEMENT_DOUBLE_LOOT)
	assert_eq(_events, ["fail:double_loot:http_403"], "the 403 of build 20 would show up by name")
	assert_eq(_failures, ["double_loot:http_403"])


func test_diag_text_for_your_stats() -> void:
	_fake.rewarded_ready = true
	_fake.last_error = {"interstitial": {"code": 3, "msg": "No fill.", "at": int(Time.get_unix_time_from_system()) - 125}}
	var t: String = _ads.diag_text()
	assert_string_contains(t, "consent OK")
	assert_string_contains(t, "Rewarded: ready")
	assert_string_contains(t, "Interstitial: no fill (code 3) · 2 min ago")
	assert_string_contains(t, "Last error interstitial: No fill.")
	_ads._can_request_ads = false
	_fake.rewarded_ready = false
	assert_string_contains(_ads.diag_text(), "ads off")


## Build 21 (10h T12): vodič ne kreće ispod Googleovog prozora za pristanak.
func test_consent_form_open_is_reported() -> void:
	assert_false(_ads.is_consent_form_open())
	_fake.form_open = true
	assert_true(_ads.is_consent_form_open(), "guide waits while the UMP form is on screen")
	_fake.form_open = false
	assert_false(_ads.is_consent_form_open())


## Build 23 (analitika v2): paid event nosi mjesto zadnje prikazane reklame tog formata, a dok je
## reklama preko ekrana Analytics zna da pauza nije izlazak iz igre.
func test_paid_event_carries_the_placement() -> void:
	var paid: Array = []
	var on_paid := func(placement: String, micros: int, currency: String, precision: int) -> void:
		paid.append([placement, micros, currency, precision])
	_ads.ad_paid.connect(on_paid)
	assert_true(_fake.paid.is_valid(), "backend got the paid listener on attach")
	assert_false(_ads.is_ad_on_screen())
	_ads.request_rewarded(CONFIG.PLACEMENT_DOUBLE_LOOT)
	assert_true(_ads.is_ad_on_screen(), "rewarded is up")
	_fake.paid.call("rewarded", 4200, "USD", 1)
	_fake.on_earned.call()
	_fake.on_closed.call()
	assert_false(_ads.is_ad_on_screen(), "closed after the reward")
	_ads.request_rewarded(CONFIG.PLACEMENT_REVIVE)
	_fake.on_failed.call()
	assert_false(_ads.is_ad_on_screen(), "a failed show clears the flag too")
	_gs.tutorial_complete = true
	_gs.ads_removed = false
	_ads._first_session = false
	_fake.interstitial_ready = true
	_ads.show_interstitial(CONFIG.PLACEMENT_LOOT_RETRY)
	assert_true(_ads.is_ad_on_screen(), "interstitial is up")
	_fake.paid.call("interstitial", 900, "EUR", 3)
	_fake.interstitial_closed.call()
	assert_false(_ads.is_ad_on_screen())
	_ads.ad_paid.disconnect(on_paid)
	assert_eq(paid, [["double_loot", 4200, "USD", 1], ["loot_retry", 900, "EUR", 3]])


## Build 23 (T16): ishod pristanka ide u signal i ostaje u last_consent (Analytics se upali kasnije).
func test_consent_outcome_is_reported() -> void:
	var got: Array = []
	var on_consent := func(outcome: String, form: bool, ok: bool) -> void:
		got.append([outcome, form, ok])
	_ads.consent_result.connect(on_consent)
	_fake.outcome = "required"
	_fake.form_shown = true
	_ads._on_ads_started(false)
	_ads._ads = RefCounted.new()
	_ads._report_consent(true)
	_ads.consent_result.disconnect(on_consent)
	assert_eq(got, [["required", true, false], ["unknown", false, true]], "old backend without the API = unknown")
	assert_eq(_ads.last_consent, {"o": "unknown", "f": false, "ok": true})


func test_pacer_rules() -> void:
	var p := AD_SCRIPT.InterstitialPacer.new(0)
	var gap: int = AD_SCRIPT.InterstitialPacer.MIN_GAP_MSEC
	for _i in AD_SCRIPT.InterstitialPacer.EVERY_N_RETRIES:
		p.note_retry()
	assert_true(p.is_due(gap, true, false, false), "3rd retry after 3 min")
	assert_false(p.is_due(gap, false, false, false), "never before the tutorial is done")
	assert_false(p.is_due(gap, true, true, false), "never in the session the tutorial ended")
	assert_false(p.is_due(gap, true, false, true), "Remove Ads turns them off")
	assert_false(p.is_due(gap - 1, true, false, false), "not sooner than 3 min")
	p.mark_shown(gap)
	p.note_retry()
	p.note_retry()
	assert_false(p.is_due(gap * 3, true, false, false), "only every 3rd retry")
	p.note_retry()
	assert_false(p.is_due(gap * 2 - 1, true, false, false), "3 min gap after the last one")
	assert_true(p.is_due(gap * 2, true, false, false))


func test_interstitial_turn_orders_ad_when_not_loaded() -> void:
	_gs.tutorial_complete = true
	_gs.ads_removed = false
	_ads._first_session = false
	_ads.pacer = AD_SCRIPT.InterstitialPacer.new(Time.get_ticks_msec() - AD_SCRIPT.InterstitialPacer.MIN_GAP_MSEC)
	assert_false(_ads.take_interstitial_turn(CONFIG.PLACEMENT_LOOT_RETRY))
	assert_false(_ads.take_interstitial_turn(CONFIG.PLACEMENT_LOOT_RETRY))
	assert_false(_ads.take_interstitial_turn(CONFIG.PLACEMENT_LOOT_RETRY), "due, but nothing loaded yet")
	assert_true(_fake.loads.has("interstitial:" + CONFIG.ADMOB_TEST_INTERSTITIAL_ANDROID))
	_fake.interstitial_ready = true
	assert_true(_ads.take_interstitial_turn(CONFIG.PLACEMENT_LOOT_RETRY), "next retry shows it")
	var finished := [false]
	_ads.show_interstitial(CONFIG.PLACEMENT_LOOT_RETRY, func() -> void: finished[0] = true)
	_fake.interstitial_closed.call()
	assert_true(finished[0], "retry continues after the ad")
	assert_false(_ads.take_interstitial_turn(CONFIG.PLACEMENT_LOOT_RETRY), "counter starts over")


func test_remove_ads_skips_interstitial_but_keeps_rewarded() -> void:
	_gs.ads_removed = true
	_gs.tutorial_complete = true
	_ads._first_session = false
	assert_false(_ads.take_interstitial_turn(CONFIG.PLACEMENT_LOOT_RETRY))
	assert_true(_ads.can_request_rewarded(), "rewarded stays optional after Remove Ads (Pillar 2)")


func test_ad_ids_live_in_one_place() -> void:
	assert_eq(CONFIG.pick_ad_unit("", "test", true), "test", "empty prod id falls back to test")
	assert_eq(CONFIG.pick_ad_unit("prod", "test", false), "test", "debug build never shows real ads")
	assert_eq(CONFIG.pick_ad_unit("prod", "test", true), "prod")
	# Plugin briše postavku kad je jednaka njegovom defaultu (Googleov test App ID) i tada u
	# manifest upiše default — isto čitamo i ovdje.
	var manifest_id := str(ProjectSettings.get_setting("admob/general/android/app_id", CONFIG.ADMOB_TEST_APP_ID_ANDROID))
	var expected: String = CONFIG.ADMOB_APP_ID_ANDROID_PROD if not CONFIG.ADMOB_APP_ID_ANDROID_PROD.is_empty() \
		else CONFIG.ADMOB_TEST_APP_ID_ANDROID
	assert_eq(manifest_id, expected, "project.godot app_id must match MonetizationConfig")


## Review N-13: cancel_rewarded (SceneRouter.change_to, izlazak ekrana) otkazuje samo reklamu koja se
## UČITAVA — reklamu na ekranu igrač gleda (igra je pauzirana), ona ide do kraja i plati.
func test_cancel_never_stops_an_ad_on_screen() -> void:
	var screen := Node.new()
	add_child(screen)
	_ads.request_rewarded(CONFIG.PLACEMENT_DOUBLE_LOOT, screen)
	assert_true(_fake.on_closed.is_valid(), "preloaded ad is on screen")
	assert_false(_ads.cancel_rewarded(), "an ad on screen is not cancelled")
	screen.free()
	assert_eq(_ads.busy_placement(), CONFIG.PLACEMENT_DOUBLE_LOOT, "still playing")
	_fake.on_earned.call()
	_fake.on_closed.call()
	assert_eq(_events, ["done:double_loot"])


## Stub (desktop / debug bez plugina): ista pravila — ekran ode za 1,2 s „reklame" → nema nagrade.
func test_stub_ad_is_cancelled_when_the_screen_leaves() -> void:
	_ads._ads = null
	_ads.backend = AD_SCRIPT.Backend.STUB
	_ads._force_android = false
	var screen := Node.new()
	add_child(screen)
	_ads.request_rewarded(CONFIG.PLACEMENT_REVIVE, screen)
	assert_eq(_ads.busy_placement(), CONFIG.PLACEMENT_REVIVE)
	screen.free()
	assert_eq(_ads.busy_placement(), "")
	await wait_seconds(1.5)
	assert_eq(_events, ["fail:revive:cancelled"], "no late reward")

extends Node
## RET-01 analitika (2026-12-10): Aptabase, bez ID-a igrača i uređaja. Koji događaji i zašto:
## AnalyticsEvents (scripts/analytics/analytics_events.gd); plan: docs/06-production/procjena-igraca.md § 8.
##
## Radi samo na Androidu s pravim ključem (AnalyticsEvents.should_enable) — editor, PC build iz
## release kapije, headless testovi i mjerni APK (feature `phone_perf`) ne šalju ništa. Red
## čekanja je na disku (user://analytics.json): Android smije ubiti igru u pozadini, a `day` mora
## stići i kad je mreža bila ugašena.
## Vlastiti klijent umjesto aptabase-godot addona: addon drži red samo u memoriji i ne šalje na pauzi.
##
## Build 23 (analitika v2, docs/06-production/build-23/analitika-v2.md): zbir `summary` (coini po izvoru
## iz GameState.analytics_note, Camp prodaja, leveli 10–25, prihod reklama iz AdManager.ad_paid) ide na
## pauzi (ne dok je reklama na ekranu) i na prelazu dana; `boost_up`, `season_unlock`, T16 (`first_fail`,
## `guide_skip`, `consent`); greške pri startu iza AnalyticsEvents.ERROR_EVENTS_ENABLED.

## Ključ aplikacije iz Aptabase dashboarda (Instructions). Nije tajna — ide u svaki build.
const APP_KEY := "A-EU-0244822697"
const STATE_PATH := "user://analytics.json"
const RealSaveGuard := preload("res://scripts/autoload/real_save_guard.gd")
const SDK_VERSION := "merge-meadow-gd@1"
const POLL_SEC := 20.0
const FLUSH_DELAY_SEC := 2.0
const RETRY_MIN_SEC := 30.0
const RETRY_MAX_SEC := 600.0
const HTTP_TIMEOUT_SEC := 20.0
## Isto kao ActivityLog: povratak poslije 5 min pauze = nova sesija.
const SESSION_GAP_SEC := 300

signal batch_finished(outcome: String, count: int)

var events := AnalyticsEvents.new()
var _enabled: bool = false
var _key: String = ""
var _endpoint: String = ""
var _state_path: String = STATE_PATH
var _session_id: String = ""
var _paused_at: int = 0
var _system_props: Dictionary = {}
var _http: HTTPRequest
var _flush_timer: Timer
var _poll_timer: Timer
var _in_flight: int = 0
var _retry_sec: float = RETRY_MIN_SEC
var _backfill_pending: bool = false
## Build 23: zbir se promijenio, a nije na disku (snima se uz poll i na pauzi — ne na svaki coin).
var _dirty: bool = false
## Build 23: marker sesije za `err_unclean` (testovi ga preusmjere prije start_for_test).
var marker_path: String = SessionMarker.PATH


func _ready() -> void:
	if not AnalyticsEvents.should_enable(APP_KEY, OS.has_feature("android"),
			DisplayServer.get_name() == "headless", OS.has_feature("phone_perf")):
		return
	_start(APP_KEY, AnalyticsEvents.host_for_key(APP_KEY), STATE_PATH)


func is_enabled() -> bool:
	return _enabled


## Smoke test: lokalni server umjesto Aptabasea, stanje u izolovanom user://.
func start_for_test(key: String, base_url: String, state_path: String) -> void:
	_start(key, base_url, state_path)


## Odmah provjeri dan i lijevak (poslije kraja runa, mergea …); bez čekanja poll timera.
func check_now() -> void:
	if _enabled:
		_check()


func flush_now() -> void:
	if _enabled:
		_flush()


func session_id() -> String:
	return _session_id


func system_props() -> Dictionary:
	return _system_props.duplicate()


# --- pokretanje ---------------------------------------------------------------

func _start(key: String, base_url: String, state_path: String) -> void:
	if _enabled:
		return
	_enabled = true
	_key = key
	_endpoint = base_url.trim_suffix("/") + "/api/v0/events"
	_state_path = state_path
	_system_props = _build_system_props()
	var existed := FileAccess.file_exists(_state_path)
	_load_state()
	_new_session()
	_http = HTTPRequest.new()
	_http.name = "AnalyticsHttp"
	_http.timeout = HTTP_TIMEOUT_SEC
	_http.use_threads = true
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)
	_flush_timer = Timer.new()
	_flush_timer.name = "AnalyticsFlush"
	_flush_timer.one_shot = true
	add_child(_flush_timer)
	_flush_timer.timeout.connect(_flush)
	_poll_timer = Timer.new()
	_poll_timer.name = "AnalyticsPoll"
	_poll_timer.wait_time = POLL_SEC
	add_child(_poll_timer)
	_poll_timer.timeout.connect(_check)
	_poll_timer.start()
	AdManager.rewarded_completed.connect(func(p: String) -> void:
		_note_ad("a")
		_note_rewarded("w", p)
	)
	AdManager.rewarded_requested.connect(func(p: String) -> void: _note_rewarded("q", p))
	AdManager.interstitial_shown.connect(func(_p: String) -> void: _note_ad("i"))
	AdManager.ad_failed.connect(_note_ad_fail)
	AdManager.ad_paid.connect(_on_ad_paid)
	AdManager.consent_result.connect(_on_consent)
	GameState.analytics_note.connect(_on_game_note)
	GameState.daily_goals_event.connect(_note_goal)
	# Igrač s napretkom od prije analitike (closed test): prvi put samo označi dostignuto.
	_backfill_pending = not existed
	_note_start_errors.call_deferred()
	_check.call_deferred()
	# UMP je možda završio prije nas (Analytics se upali poslije AdManagera).
	if not AdManager.last_consent.is_empty():
		var c: Dictionary = AdManager.last_consent
		_on_consent.call_deferred(str(c.get("o", "unknown")), bool(c.get("f", false)), bool(c.get("ok", false)))
	if not events.queue.is_empty():
		_schedule_flush(FLUSH_DELAY_SEC)


func _build_system_props() -> Dictionary:
	return {
		"isDebug": AnalyticsEvents.debug_send(OS.is_debug_build(), OS.has_feature("test_apk")),
		"locale": OS.get_locale(),
		"osName": OS.get_name(),
		"osVersion": OS.get_version(),
		"deviceModel": OS.get_model_name(),
		"appVersion": str(ProjectSettings.get_setting("application/config/version", "")),
		"appBuildNumber": str(ProjectSettings.get_setting("application/config/version_code", "")),
		"sdkVersion": SDK_VERSION,
	}


func _new_session() -> void:
	var now := int(Time.get_unix_time_from_system())
	_session_id = str(now * 100000000 + randi() % 100000000)


func _notification(what: int) -> void:
	if not _enabled:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_paused_at = int(Time.get_unix_time_from_system())
		_check()
		_flush_summary_on_leave()
		_mark_session(SessionMarker.BACKGROUND)
		_save_state()
		_flush()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_mark_session(SessionMarker.FOREGROUND)
		var away := int(Time.get_unix_time_from_system()) - _paused_at
		if _paused_at > 0 and (away >= SESSION_GAP_SEC or away < 0):
			_new_session()
		_paused_at = 0
		# GameState prvo upiše povratak u ActivityLog (novi dan poslije ponoći).
		_check.call_deferred()


# --- događaji -------------------------------------------------------------------

func _stamp() -> Dictionary:
	return {"ts": int(Time.get_unix_time_from_system()), "session": _session_id, "sys": _system_props}


func _check() -> void:
	var act: ActivityLog = GameState.activity
	if act == null or act.first_day.is_empty():
		return
	var today := GameState.today_key()
	var day := act.day_index(today)
	var before := events.queue.size()
	# Build 23: ostatak zbira prethodnog dana ide prije `day` novog dana.
	events.flush_summary_rollover(day, int(GameState.wallet_coins), _stamp())
	var prev: Dictionary = act.days.get(events.sent_day, {})
	events.check_day(day, act.first_day, act.best_level, act.best_season, prev, _stamp())
	var minutes := roundi(float(act.total_sec) / 60.0)
	events.check_milestones(_progress_flags(act), day, minutes, _stamp(), _backfill_pending and day > 0)
	events.check_seasons(_playable_seasons(), SeasonCatalog.DEFAULT_SEASON_ID, day, minutes, _stamp())
	var changed := _backfill_pending or _dirty or events.queue.size() != before
	_backfill_pending = false
	_dirty = false
	if changed:
		_save_state()
		_schedule_flush(FLUSH_DELAY_SEC)


func _progress_flags(act: ActivityLog) -> Dictionary:
	var first := SeasonCatalog.DEFAULT_SEASON_ID
	var top := GameState.highest_unlocked_free_id()
	return {
		"tutorial_done": GameState.tutorial_complete,
		"first_merge": act.first_merge_sec >= 0,
		"level": GameState.level_path_domain.level_of(first) - 1,
		"season_2": not top.is_empty() and top != first,
	}


func _note_ad(kind: String) -> void:
	var act: ActivityLog = GameState.activity
	if act == null:
		return
	events.note_ad(kind, act.day_index(GameState.today_key()))
	_save_state()


## Build 21 (10d): zašto igrač ostaje bez reklame (403, no fill, mreža, pristanak …) — jednom dnevno po razlogu.
func _note_ad_fail(placement: String, reason: String) -> void:
	var act: ActivityLog = GameState.activity
	if act == null or act.first_day.is_empty():
		return
	# Build 24 (J2): svaki neuspjeh zahtjeva igrača ide u zbir (`x_<mjesto>`); učitavanje unaprijed
	# ("rewarded" / "interstitial") nije zahtjev igrača i ne broji se.
	_note_rewarded("x", placement)
	if events.note_ad_fail(reason, placement, act.day_index(GameState.today_key()), _stamp()):
		_save_state()
		_schedule_flush(FLUSH_DELAY_SEC)


## Build 22 P15: događaj ažuriranja iz AppUpdate (vidi AnalyticsEvents.UPDATE_EVENTS).
func note_update(event_name: String, props: Dictionary = {}) -> void:
	if not _enabled:
		return
	if events.note_update(event_name, props, _stamp()):
		_save_state()
		_schedule_flush(FLUSH_DELAY_SEC)


## Build 23 K1: prozor za ocjenu (InAppReview) — samo `review_prompt_shown` {m}.
func note_review(event_name: String, props: Dictionary = {}) -> void:
	if not _enabled:
		return
	if events.note_review(event_name, props, _stamp()):
		_save_state()
		_schedule_flush(FLUSH_DELAY_SEC)


## Build 23 · G1: Daily Goals iz GameState (AnalyticsEvents.GOAL_EVENTS) — dan dodaje ovdje.
func _note_goal(event_name: String, props: Dictionary) -> void:
	if not _enabled:
		return
	if events.note_goal(event_name, props, _day(), _stamp()):
		_queued()


## Build 23 (T16): Skip u lekciji vodiča (GuideOverlay) — jednom po lekciji.
func note_guide_skip(lesson: String, step: int, steps: int) -> void:
	if not _enabled:
		return
	if events.note_guide_skip(lesson, step, steps, _day(), _stamp()):
		_queued()


# --- Build 23: analitika v2 -------------------------------------------------------

## Dan od instalacije (-1 dok ActivityLog nije krenuo).
func _day() -> int:
	var act: ActivityLog = GameState.activity
	if act == null or act.first_day.is_empty():
		return -1
	return act.day_index(GameState.today_key())


func _queued() -> void:
	_save_state()
	_schedule_flush(FLUSH_DELAY_SEC)


## GameState.analytics_note: coini, kraj runa, upgrade, prodaja u Campu, Second wind (build 24), ponuda reklame (J2).
func _on_game_note(kind: String, data: Dictionary) -> void:
	var day := _day()
	match kind:
		"coins":
			events.note_coins(int(data.get("n", 0)), str(data.get("src", "other")), day)
		"camp_sale":
			events.note_camp_sale(int(data.get("flowers", 0)), int(data.get("seeds", 0)), day)
		"run":
			var act: ActivityLog = GameState.activity
			var minutes := roundi(float(act.total_sec) / 60.0) if act != null else 0
			var runs := act.total_runs if act != null else 0
			if events.note_run(int(data.get("level", 0)), bool(data.get("failed", false)),
					bool(data.get("endless", false)), bool(data.get("counted", true)),
					bool(data.get("frontier", false)), day, minutes, runs, _stamp(),
					bool(data.get("second_wind", false)), int(data.get("golden", 0)), bool(data.get("quit", false))):
				_queued()
		"second_wind":
			if events.note_second_wind(int(data.get("level", 0)), int(data.get("fails", 0)),
					int(data.get("step", 0)), bool(data.get("on", false)), bool(data.get("gentle", false)),
					day, _stamp()):
				_queued()
		"clock_fix":
			# Review N-46: koliko je sat bio ispred (grubo: 3–6 / 7–29 / 30+ dana) i da li je danas bio
			# svjež dan. Bez datuma; ide samo kad su događaji o greškama uključeni.
			var ahead := int(data.get("ahead", 0))
			var bucket := 30 if ahead >= 30 else (7 if ahead >= 7 else 3)
			var cal_day := floori(Time.get_unix_time_from_system() / 86400.0)
			if events.note_error("err_clock", cal_day, day, {"a": bucket, "f": bool(data.get("fresh", false))}, _stamp()):
				_queued()
		"weekly_bloom", "look_buy":
			if events.note_rare(kind, data, day, _stamp()):
				_queued()
		"upgrade":
			if events.note_boost_up(str(data.get("track", "")), int(data.get("level", 0)),
					str(data.get("season", "")), day, _stamp()):
				_queued()
		"ad_offer":
			events.note_rewarded("o", str(data.get("p", "")), day)
	_dirty = true


## Build 24 (J2): zahtjev / neuspjeh / nagrada / ponuda po rewarded mjestu (`q_` `x_` `w_` `o_` u zbiru).
func _note_rewarded(kind: String, placement: String) -> void:
	if events.note_rewarded(kind, placement, _day()):
		_dirty = true


func _on_ad_paid(placement: String, value_micros: int, currency: String, precision: int) -> void:
	events.note_ad_paid(placement, value_micros, currency, precision, _day())
	_dirty = true


func _on_consent(outcome: String, form_shown: bool, can_request: bool) -> void:
	if events.note_consent(outcome, form_shown, can_request, _day(), _stamp()):
		_queued()


## Pauza / zatvaranje: zbir od zadnjeg slanja (najviše SUMMARY_MAX_PER_DAY dnevno). Reklama preko
## ekrana takođe pauzira igru — to nije izlazak, zbir čeka.
func _flush_summary_on_leave() -> void:
	if AdManager.is_ad_on_screen():
		return
	events.flush_summary(_day(), int(GameState.wallet_coins), _stamp())


## id igrive sezone → plaćena.
func _playable_seasons() -> Dictionary:
	var out := {}
	for id in GameState.list_playable_season_ids():
		var def := SeasonCatalog.get_def(id)
		out[id] = def != null and def.is_paid()
	return out


## Događaji o greškama pri startu (samo kad je ERROR_EVENTS_ENABLED): nečist kraj prošle sesije i
## kako je save učitan (GameState.save_load_report). Marker se piše tek tada.
func _note_start_errors() -> void:
	if not _enabled or not events.errors_enabled:
		return
	var cal_day := floori(Time.get_unix_time_from_system() / 86400.0)
	var day := _day()
	var build := _build_number()
	var prev := SessionMarker.read(marker_path)
	var queued := false
	if SessionMarker.was_unclean(prev):
		queued = events.note_error("err_unclean", cal_day, day, {"sb": int(prev.get("build", 0)) == build}, _stamp()) or queued
	var report: Dictionary = GameState.save_load_report
	var restored := str(report.get("restored", ""))
	if not restored.is_empty():
		queued = events.note_error("err_save_restored", cal_day, day, {"src": restored}, _stamp()) or queued
	var unreadable := str(report.get("unreadable", ""))
	if not unreadable.is_empty():
		queued = events.note_error("err_save_unreadable", cal_day, day, {"q": unreadable == "quarantined"}, _stamp()) or queued
	SessionMarker.write(SessionMarker.FOREGROUND, build, marker_path)
	_save_state()
	if queued:
		_schedule_flush(FLUSH_DELAY_SEC)


func _mark_session(state: String) -> void:
	if events.errors_enabled:
		SessionMarker.write(state, _build_number(), marker_path)


func _build_number() -> int:
	var v := str(ProjectSettings.get_setting("application/config/version_code", "0"))
	return int(v) if v.is_valid_int() else 0


# --- slanje ---------------------------------------------------------------------

func _schedule_flush(delay: float) -> void:
	if _flush_timer == null or _in_flight > 0:
		return
	if _flush_timer.is_stopped() or _flush_timer.time_left > delay:
		_flush_timer.start(maxf(0.05, delay))


func _flush() -> void:
	if not _enabled or _in_flight > 0 or events.queue.is_empty():
		return
	# Build 23: događaj stariji od 20 h dobije vrijeme slanja i `late` — Aptabase inače tiho odbaci (#109).
	var batch := events.batch(int(Time.get_unix_time_from_system()), _session_id)
	var headers := PackedStringArray(["App-Key: " + _key, "Content-Type: application/json"])
	var err := _http.request(_endpoint, headers, HTTPClient.METHOD_POST, JSON.stringify(batch))
	if err != OK:
		_retry_later()
		return
	_in_flight = batch.size()


func _on_request_completed(result: int, code: int, _headers: PackedStringArray,
		_body: PackedByteArray) -> void:
	var count := _in_flight
	_in_flight = 0
	var outcome := AnalyticsEvents.classify(result, code)
	match outcome:
		"ok", "drop":
			if outcome == "drop":
				push_warning("Analytics: server rejected %d events (HTTP %d)" % [count, code])
			events.ack(count)
			_retry_sec = RETRY_MIN_SEC
			_save_state()
			if not events.queue.is_empty():
				_schedule_flush(0.5)
		_:
			_retry_later()
	batch_finished.emit(outcome, count)


func _retry_later() -> void:
	_schedule_flush(_retry_sec)
	_retry_sec = minf(_retry_sec * 2.0, RETRY_MAX_SEC)


# --- fajl -----------------------------------------------------------------------

func _load_state() -> void:
	if not FileAccess.file_exists(_state_path):
		events.from_dict({})
		return
	events.from_dict(JSON.parse_string(FileAccess.get_file_as_string(_state_path)))


func _save_state() -> void:
	if RealSaveGuard.writes_blocked():
		return
	var tmp := _state_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Analytics: could not write %s" % tmp)
		return
	f.store_string(JSON.stringify(events.to_dict()))
	f.close()
	if FileAccess.file_exists(_state_path):
		DirAccess.remove_absolute(_state_path)
	if DirAccess.rename_absolute(tmp, _state_path) != OK:
		push_warning("Analytics: could not replace %s" % _state_path)

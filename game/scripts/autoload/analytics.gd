extends Node
## RET-01 analitika (2026-12-10): Aptabase, bez ID-a igrača i uređaja. Koji događaji i zašto:
## AnalyticsEvents (scripts/analytics/analytics_events.gd); plan: docs/06-production/procjena-igraca.md § 8.
##
## Radi samo na Androidu s pravim ključem (AnalyticsEvents.should_enable) — editor, PC build iz
## release kapije i headless testovi ne šalju ništa. Red čekanja je na disku (user://analytics.json):
## Android smije ubiti igru u pozadini, a `day` mora stići i kad je mreža bila ugašena.
## Vlastiti klijent umjesto aptabase-godot addona: addon drži red samo u memoriji i ne šalje na pauzi.

## Ključ aplikacije iz Aptabase dashboarda (Instructions). Nije tajna — ide u svaki build.
const APP_KEY := "A-EU-0244822697"
const STATE_PATH := "user://analytics.json"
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


func _ready() -> void:
	if not AnalyticsEvents.should_enable(APP_KEY, OS.has_feature("android"),
			DisplayServer.get_name() == "headless"):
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
	AdManager.rewarded_completed.connect(func(_p: String) -> void: _note_ad("a"))
	AdManager.interstitial_shown.connect(func(_p: String) -> void: _note_ad("i"))
	AdManager.ad_failed.connect(_note_ad_fail)
	GameState.daily_goals_event.connect(_note_goal)
	# Igrač s napretkom od prije analitike (closed test): prvi put samo označi dostignuto.
	_backfill_pending = not existed
	_check.call_deferred()
	if not events.queue.is_empty():
		_schedule_flush(FLUSH_DELAY_SEC)


func _build_system_props() -> Dictionary:
	return {
		"isDebug": OS.is_debug_build(),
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
		_save_state()
		_flush()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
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
	var prev: Dictionary = act.days.get(events.sent_day, {})
	events.check_day(day, act.first_day, act.best_level, act.best_season, prev, _stamp())
	var minutes := roundi(float(act.total_sec) / 60.0)
	events.check_milestones(_progress_flags(act), day, minutes, _stamp(), _backfill_pending and day > 0)
	var changed := _backfill_pending or events.queue.size() != before
	_backfill_pending = false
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


## Build 23 · G1: Daily Goals iz GameState (AnalyticsEvents.GOAL_EVENTS) — dan dodaje ovdje.
func _note_goal(event_name: String, props: Dictionary) -> void:
	var act: ActivityLog = GameState.activity
	if not _enabled or act == null or act.first_day.is_empty():
		return
	if events.note_goal(event_name, props, act.day_index(GameState.today_key()), _stamp()):
		_save_state()
		_schedule_flush(FLUSH_DELAY_SEC)


# --- slanje ---------------------------------------------------------------------

func _schedule_flush(delay: float) -> void:
	if _flush_timer == null or _in_flight > 0:
		return
	if _flush_timer.is_stopped() or _flush_timer.time_left > delay:
		_flush_timer.start(maxf(0.05, delay))


func _flush() -> void:
	if not _enabled or _in_flight > 0 or events.queue.is_empty():
		return
	var batch := events.batch()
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

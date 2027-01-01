extends Node

## Autoload InAppReview — build 23 K1: Googleov prozor za ocjenu unutar igre (In-App Review).
## Detalji i kako se mijenjaju brojevi: docs/06-production/build-23/K1-ocjena-i-tehnika.md.
##
## Android plugin PlayInAppReview (android-plugins/play_in_app_review, Googleova `review`
## biblioteka) samo zamoli Play da pokaže prozor; KADA zamoliti odlučuje ova skripta:
##   1. Lijep trenutak: preuzeta nagrada na Level Pathu (level_path_reward_popup → note_moment;
##      kamen 25 = pređena sezona). Prozor ide MOMENT_DELAY_SEC poslije (coini slete u header).
##   2. Pita se samo kad je sve tačno: tutorijal gotov · nije prvi dan igranja (lokalni datum prvog
##      pokretanja ≠ danas) · zadnji run nije poraz · od zadnjeg pitanja ≥ COOLDOWN_DAYS dana ·
##      igrač je na hubu bez poruke, Settingsa, lekcije vodiča, runde u Areni i ekrana P15.
##   3. Trenutak koji ne dočeka siguran trenutak za MOMENT_TTL_SEC propada (do sljedeće nagrade).
##   4. „Pitano" se upiše čim zamolimo Play: Play sam odlučuje hoće li prozor pokazati (kvota) i
##      nikad ne kaže je li igrač ocijenio.
##   5. Bez plugina (desktop, editor, testovi, iOS) ne radi ništa. Dugme „Rate" u Settingsu ostaje
##      link na Play (Google zabranjuje API na dugmetu); nikad nagrada za ocjenu.

signal review_requested(kind: String)

## Najmanji razmak između dva pitanja (dani). Google ionako ima svoju kvotu.
const COOLDOWN_DAYS := 60
## Koliko poslije lijepog trenutka (Claim) — da coini i cvijeće slete u header.
const MOMENT_DELAY_SEC := 1.6
## Trenutak propada ako u ovoliko sekundi ne dođe siguran trenutak (igrač ode u run…).
const MOMENT_TTL_SEC := 20.0
## Koliko često (dok trenutak čeka) gleda je li siguran trenutak.
const POLL_SEC := 0.25
const SINGLETON := "PlayInAppReview"
const STATE_PATH := "user://in_app_review.cfg"
const RealSaveGuard := preload("res://scripts/autoload/real_save_guard.gd")
## Vrste lijepih trenutaka (idu i u analitiku kao `m`).
const KIND_REWARD := "reward"
const KIND_SEASON := "season"
const KINDS: Array[String] = [KIND_REWARD, KIND_SEASON]

## Plugin: review_flow_finished.
const RESULT_DONE := 0
const RESULT_REQUEST_FAILED := 1
const RESULT_LAUNCH_FAILED := 2
const RESULT_NOT_STARTED := 3

## Zašto zadnji trenutak nije pitao ("" = pitao ili još čeka) — za testove i dijagnostiku.
var last_skip: String = ""
## Unix vrijeme zadnjeg pitanja (0 = nikad) i koliko puta je pitano.
var last_ask_unix: int = 0
var asks: int = 0
## Zadnji odgovor plugina (-1 = nijedan).
var last_result: int = -1

## Testovi: putanja stanja (default STATE_PATH).
var state_path: String = STATE_PATH
## Testovi: vrijeme u sekundama za kašnjenje / istek (default Time.get_ticks_msec / 1000).
var clock: Callable = Callable()
## Testovi: unix vrijeme za dane (default Time.get_unix_time_from_system).
var unix_clock: Callable = Callable()
## Testovi: siguran trenutak (default: hub, ništa otvoreno — vidi _is_safe_moment).
var safe_check: Callable = Callable()
## Testovi: analitika (name, props) (default /root/Analytics.note_review).
var track: Callable = Callable()

var _backend: Object = null
var _pending_kind: String = ""
var _pending_since: float = 0.0
var _poll_acc: float = 0.0
var _in_flow: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_state()
	if Engine.has_singleton(SINGLETON):
		set_backend(Engine.get_singleton(SINGLETON))


## Plugin (ili lažni backend u testu). Bez njega skripta ne radi ništa.
func set_backend(backend: Object) -> void:
	if _backend != null and _backend.is_connected("review_flow_finished", _on_flow_finished):
		_backend.disconnect("review_flow_finished", _on_flow_finished)
	_backend = backend
	if _backend != null:
		_backend.connect("review_flow_finished", _on_flow_finished)


func has_backend() -> bool:
	return _backend != null


## Čeka li lijep trenutak na siguran trenutak (testovi).
func pending_kind() -> String:
	return _pending_kind


## Lijep trenutak (nagrada na Level Pathu). Ako pravila dozvoljavaju, prozor ide malo kasnije.
func note_moment(kind: String) -> void:
	if _backend == null:
		return
	if not KINDS.has(kind):
		push_warning("InAppReview: unknown moment '%s'" % kind)
		return
	var why := block_reason()
	if not why.is_empty():
		last_skip = why
		return
	last_skip = ""
	# Sezona je ljepša od obične nagrade — ne spušta se ako obje stignu zaredom.
	if _pending_kind != KIND_SEASON:
		_pending_kind = kind
	_pending_since = _now()
	# Prva provjera odmah kad istekne kašnjenje, pa svakih POLL_SEC.
	_poll_acc = POLL_SEC


## Prazno = smije se pitati; inače razlog: tutorial · first_day · defeat · cooldown · in_flow.
func block_reason() -> String:
	if _in_flow:
		return "in_flow"
	var gs := get_node_or_null("/root/GameState")
	if gs == null:
		return "no_game"
	if not bool(gs.get("tutorial_complete")):
		return "tutorial"
	var now_unix := _now_unix()
	var first := int(gs.get("first_launch_unix"))
	if first <= 0 or ActivityLog.local_day_key(first) == ActivityLog.local_day_key(now_unix):
		return "first_day"
	if bool(gs.get("last_failed")):
		return "defeat"
	if last_ask_unix > 0 and now_unix - last_ask_unix < COOLDOWN_DAYS * 86400:
		return "cooldown"
	return ""


func _process(delta: float) -> void:
	if _pending_kind.is_empty():
		return
	var age := _now() - _pending_since
	if age < MOMENT_DELAY_SEC:
		return
	if age > MOMENT_TTL_SEC:
		last_skip = "expired"
		_pending_kind = ""
		return
	_poll_acc += delta
	if _poll_acc < POLL_SEC:
		return
	_poll_acc = 0.0
	if not _is_safe_moment():
		return
	# Pravila još jednom: između trenutka i sada je mogao biti poraz (run je počeo i završio).
	var why := block_reason()
	if not why.is_empty():
		last_skip = why
		_pending_kind = ""
		return
	_launch(_pending_kind)


func _launch(kind: String) -> void:
	_pending_kind = ""
	if _backend == null:
		return
	last_ask_unix = _now_unix()
	asks += 1
	_save_state()
	_track("review_prompt_shown", {"m": kind})
	_in_flow = true
	review_requested.emit(kind)
	_backend.call("request_review")


func _on_flow_finished(result: int, _error_code: int, _message: String) -> void:
	_in_flow = false
	last_result = result


func _is_safe_moment() -> bool:
	if safe_check.is_valid():
		return bool(safe_check.call())
	# Autoloadi po putanji: smoke testovi preloadaju skripte prije nego što autoloadi postoje.
	var gs := get_node_or_null("/root/GameState")
	if gs == null or not bool(gs.get("meta_hub_active")):
		return false
	var tree := get_tree()
	if tree.paused:
		return false
	var hub := tree.get_first_node_in_group("meta_hub")
	if hub == null:
		return false
	for check in ["is_nav_locked", "is_notice_open", "is_settings_open"]:
		if hub.has_method(check) and bool(hub.call(check)):
			return false
	var update := get_node_or_null("/root/AppUpdate")
	if update != null and (bool(update.call("is_blocking")) or int(update.get("phase")) != 0):
		return false
	var ads := get_node_or_null("/root/AdManager")
	if ads != null and ads.has_method("is_consent_form_open") and bool(ads.call("is_consent_form_open")):
		return false
	if Guide.is_running():
		return false
	return true


func _track(event: String, props: Dictionary) -> void:
	if track.is_valid():
		track.call(event, props)
		return
	var analytics := get_node_or_null("/root/Analytics")
	if analytics != null and analytics.has_method("note_review"):
		analytics.call("note_review", event, props)


func _now() -> float:
	if clock.is_valid():
		return float(clock.call())
	return Time.get_ticks_msec() / 1000.0


func _now_unix() -> int:
	if unix_clock.is_valid():
		return int(unix_clock.call())
	return int(Time.get_unix_time_from_system())


func _load_state() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(state_path) != OK:
		last_ask_unix = 0
		asks = 0
		return
	last_ask_unix = int(cfg.get_value("review", "last_ask_unix", 0))
	asks = int(cfg.get_value("review", "asks", 0))


func _save_state() -> void:
	if RealSaveGuard.writes_blocked():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("review", "last_ask_unix", last_ask_unix)
	cfg.set_value("review", "asks", asks)
	if cfg.save(state_path) != OK:
		push_warning("InAppReview: could not save %s" % state_path)


## Testovi: učitaj stanje iz state_path (poslije promjene putanje).
func reload_state() -> void:
	_load_state()

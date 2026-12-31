extends Node

## Reklame — stub na desktopu / u editoru; Poing AdMob (admob_backend.gd) + UMP pristanak na Androidu.
## Rewarded (×2 loot, revive; od builda 24 i Free coins, ×2 sanduka — iza prekidača) bira igrač i
## ostaje i poslije Remove Ads (Pillar 2).
## Interstitial (Retry na loot ekranu) je blago ograničen — InterstitialPacer.

signal rewarded_completed(placement: String)
signal rewarded_failed(placement: String, reason: String)
## Build 24 (J2): igrač je tapnuo rewarded dugme i zahtjev je krenuo (mjesto dozvoljeno, nije zauzeto) —
## Analytics broji zahtjeve po mjestu (`q_<mjesto>`), pa se vidi koliko ih reklama stigne.
signal rewarded_requested(placement: String)
## Interstitial je upravo prikazan (analitika broji po danu — RET-01).
signal interstitial_shown(placement: String)
## UMP + MobileAds gotovi (samo Android s pluginom). can_request = smiju se tražiti reklame.
signal ads_ready_changed(can_request: bool)
## Build 21 (10d): rewarded reklama je učitana unaprijed — „No ad · Retry“ na plijenu se vrati u Double / Revive.
signal rewarded_ready
## Build 21 (10d): reklama nije stigla / nije prikazana — za Aptabase `ad_fail`. placement = mjesto iz
## REWARDED_PLACEMENTS za zahtjev igrača, "rewarded" / "interstitial" za učitavanje unaprijed. reason: fail_reason().
signal ad_failed(placement: String, reason: String)
## Build 23 (analitika v2): AdMob paid event — procijenjena zarada jednog prikaza (mikro jedinice valute)
## i mjesto u igri (double_loot / revive / loot_retry). precision: AdValue.PrecisionType (0–3).
signal ad_paid(placement: String, value_micros: int, currency: String, precision: int)
## Build 23 (T16): ishod Googleovog UMP-a poslije starta — outcome not_required / obtained / required /
## unknown; form_shown = prozor je bio na ekranu; can_request = smiju se tražiti reklame.
signal consent_result(outcome: String, form_shown: bool, can_request: bool)

const CONFIG := preload("res://scripts/monetization/monetization_config.gd")
const ADMOB_PLUGIN_CFG := "res://addons/admob/plugin.cfg"
const ADMOB_BACKEND_SCRIPT := "res://scripts/monetization/admob_backend.gd"
## Debug build: dev prekidač „UMP as EEA" (Settings → Developer) da se forma vidi i izvan EU.
const DEBUG_CFG_PATH := "user://ads_debug.cfg"
const RealSaveGuard := preload("res://scripts/autoload/real_save_guard.gd")
const REWARDED_LOAD_TIMEOUT_SEC := 8.0
## Build 21 (10d): ponovni pokušaj učitavanja s razmakom (ranije 30 s zauvijek); uspjeh i povratak u
## igru kreću ispočetka.
const RETRY_STEPS_SEC: Array[float] = [30.0, 60.0, 120.0, 300.0]
## Ponovni UMP + init (start nije dao pristanak) najviše jednom u ovoliko.
const START_RETRY_GAP_MSEC := 60000
## Razlozi koji nisu greška reklame (igrač zatvorio prije kraja, dvostruki tap) — ne idu u ad_fail.
const NOT_AD_FAILURES: Array[String] = ["not_earned", "busy", "invalid_placement", "cancelled"]
## Nagrada ponekad stigne tik poslije „dismissed" — kratko sačekaj prije „nije odgledano".
const REWARD_GRACE_SEC := 0.5

enum Backend { STUB, ADMOB_PLUGIN }


## admob = Android s pluginom (prava reklama ili nema nagrade). fail = Android release bez
## plugina. stub = editor, Windows, debug APK bez plugina — 1,2 s „reklame" i nagrada.
static func reward_route(on_android: bool, debug_or_editor: bool, has_admob_plugin: bool = false) -> String:
	if on_android and has_admob_plugin:
		return "admob"
	if on_android and not debug_or_editor:
		return "fail"
	return "stub"


## Blago ograničenje interstitiala (odluka 2026-10-23): nikad prije završenog tutorijala ni u
## sesiji u kojoj je tutorijal završen, najviše jedna na 3 Retry-ja, najmanje 3 min razmaka
## (i od starta igre). Brojači žive samo u memoriji — novo pokretanje kreće ispočetka.
class InterstitialPacer:
	extends RefCounted

	const EVERY_N_RETRIES := 3
	const MIN_GAP_MSEC := 180000

	var retries: int = 0
	var last_shown_msec: int = 0

	func _init(session_start_msec: int = 0) -> void:
		last_shown_msec = session_start_msec

	func note_retry() -> void:
		retries += 1

	func is_due(now_msec: int, tutorial_done: bool, first_session: bool, ads_removed: bool) -> bool:
		if ads_removed or not tutorial_done or first_session:
			return false
		return retries >= EVERY_N_RETRIES and now_msec - last_shown_msec >= MIN_GAP_MSEC

	func mark_shown(now_msec: int) -> void:
		retries = 0
		last_shown_msec = now_msec


var backend: Backend = Backend.STUB
var backend_name: String = "stub"
var pacer := InterstitialPacer.new(Time.get_ticks_msec())
var _busy: bool = false
var _pending_placement: String = ""
var _ads: Object = null
var _can_request_ads: bool = false
var _first_session: bool = true
var _reward_earned: bool = false
var _reward_serial: int = 0
var _force_android: bool = false
## Build 21 (10d): po formatu ("rewarded" / "interstitial") — koji je pokušaj po redu, serijski broj
## zakazanog pokušaja (povratak u igru ga poništi) i kad je zadnji krenuo.
var _retry_attempt := {"rewarded": 0, "interstitial": 0}
var _retry_serial := {"rewarded": 0, "interstitial": 0}
var _last_try_msec := {"rewarded": 0, "interstitial": 0}
var _last_start_msec: int = -START_RETRY_GAP_MSEC
## Build 23: zadnji ishod pristanka {o, f, ok} (Analytics ga pročita ako se upali poslije starta).
var last_consent: Dictionary = {}
## Build 23: mjesto zadnje prikazane reklame po formatu — paid event stiže dok se prikazuje.
var _shown_placement := {"rewarded": "", "interstitial": ""}
## Build 23: reklama preko cijelog ekrana je gore — Android tada pauzira igru, a to nije izlazak
## (Analytics ne šalje zbir na toj pauzi).
var _ad_on_screen: bool = false
## Review N-13: čvor koji je tražio rewarded (ekran, popup) — WeakRef, null = pozivalac ga nije dao.
## Reklama koja se još UČITAVA (do REWARDED_LOAD_TIMEOUT_SEC) se otkaže kad on ode: izađe iz stabla
## (Camp / Retry s loot ekrana) ili stane (stranica huba van ekrana ili ispod Settingsa je
## PROCESS_MODE_DISABLED). Otkazana reklama se NE prikazuje — ne „prikaži pa plati iz autoloada":
## nagrade (Double, Revive, ×2) vežu se za stanje ekrana koji je otišao, a reklama koja iskoči u
## trenutku koji igrač nije izabrao krši Pillar 2 i AdMob pravilo da rewarded bira sam korisnik.
## Reklama koja je već na ekranu se ne prekida (igra je tada pauzirana, igrač je ne može napustiti).
var _requester: WeakRef = null


func _ready() -> void:
	# GameState je autoload prije nas — save je već učitan.
	_first_session = not GameState.tutorial_complete
	if _try_init_admob_plugin():
		backend = Backend.ADMOB_PLUGIN
		backend_name = "admob_plugin"
		if not OS.is_debug_build() and CONFIG.ADMOB_REWARDED_ANDROID_PROD.is_empty():
			push_warning("AdManager: release build uses Google TEST ad units — fill PRODUCTION IDS in monetization_config.gd")
		_last_start_msec = Time.get_ticks_msec()
		_ads.call("start", _debug_eea_enabled(), _on_ads_started)
	else:
		backend = Backend.STUB
		backend_name = "stub"


## Build 21 (10h T12): Googleov prozor za pristanak je otvoren (prvo pokretanje u EU) — lekcije vodiča
## čekaju da se zatvori (inače krenu ispod njega i igrač ih ne vidi).
func is_consent_form_open() -> bool:
	return _ads != null and bool(_ads.get("form_open"))


func is_ad_on_screen() -> bool:
	return _ad_on_screen


func is_stub_mode() -> bool:
	return backend == Backend.STUB


## Seam za GUT: lažni backend s istim metodama kao admob_backend.gd.
func attach_ads_backend(ads: Object) -> void:
	_ads = ads
	backend = Backend.ADMOB_PLUGIN
	backend_name = "admob_plugin"
	_connect_paid()


func _try_init_admob_plugin() -> bool:
	if OS.get_name() != "Android":
		return false
	# Poing klase su GDScript class_name — ClassDB ih ne vidi; plugin prepoznajemo po plugin.cfg.
	if not FileAccess.file_exists(ADMOB_PLUGIN_CFG) or not ResourceLoader.exists(ADMOB_BACKEND_SCRIPT):
		return false
	var script: Script = load(ADMOB_BACKEND_SCRIPT)
	if script == null:
		return false
	_ads = script.new()
	_connect_paid()
	return _ads != null


func _connect_paid() -> void:
	if _ads != null and _ads.has_method("set_paid_listener"):
		_ads.call("set_paid_listener", _on_backend_paid)


## format = "rewarded" / "interstitial" (iz admob_backend); mjesto je ono zadnje prikazano tog formata.
func _on_backend_paid(format: String, value_micros: int, currency: String, precision: int) -> void:
	var placement := str(_shown_placement.get(format, ""))
	ad_paid.emit(placement if not placement.is_empty() else format, value_micros, currency, precision)


func _on_ads_started(can_request: bool) -> void:
	_can_request_ads = can_request
	_report_consent(can_request)
	if can_request:
		_preload_rewarded()
		_preload_interstitial()
	ads_ready_changed.emit(can_request)


## Build 23 (T16): ishod pristanka za analitiku. Backend bez consent_outcome (stari lažni) = unknown.
func _report_consent(can_request: bool) -> void:
	var outcome := "unknown"
	var form := false
	if _ads != null and _ads.has_method("consent_outcome"):
		outcome = str(_ads.call("consent_outcome"))
		form = bool(_ads.get("form_shown"))
	last_consent = {"o": outcome, "f": form, "ok": can_request}
	consent_result.emit(outcome, form, can_request)


## Reklama unaprijed, da je spremna kad igrač tapne (na sporom telefonu load traje i 10+ s).
## Neuspjeh (mreža, no fill, 403) → novi pokušaj s razmakom RETRY_STEPS_SEC.
func _preload_rewarded() -> void:
	if _ads != null and _can_request_ads:
		_last_try_msec["rewarded"] = Time.get_ticks_msec()
		_ads.call("load_rewarded", CONFIG.rewarded_unit_id(), func(ok: bool) -> void:
			if ok:
				_retry_attempt["rewarded"] = 0
				rewarded_ready.emit()
			else:
				ad_failed.emit("rewarded", _backend_reason("rewarded"))
				_retry_later("rewarded", _preload_rewarded)
		)


func _preload_interstitial() -> void:
	if _ads != null and _can_request_ads and not GameState.ads_removed:
		_last_try_msec["interstitial"] = Time.get_ticks_msec()
		_ads.call("load_interstitial", CONFIG.interstitial_unit_id(), func(ok: bool) -> void:
			if ok:
				_retry_attempt["interstitial"] = 0
			else:
				ad_failed.emit("interstitial", _backend_reason("interstitial"))
				_retry_later("interstitial", _preload_interstitial)
		)


## Razmak za `attempt`-ti ponovni pokušaj (0 = prvi): 30 s, 1, 2, 5 min, dalje 5 min.
static func retry_delay(attempt: int) -> float:
	return RETRY_STEPS_SEC[clampi(attempt, 0, RETRY_STEPS_SEC.size() - 1)]


func _retry_later(kind: String, fn: Callable) -> void:
	if not is_inside_tree():
		return
	var delay := retry_delay(int(_retry_attempt[kind]))
	_retry_attempt[kind] = int(_retry_attempt[kind]) + 1
	_retry_serial[kind] = int(_retry_serial[kind]) + 1
	var serial: int = _retry_serial[kind]
	get_tree().create_timer(delay).timeout.connect(func() -> void:
		if serial == int(_retry_serial[kind]):
			fn.call()
	, CONNECT_ONE_SHOT)


## Učitavanje koje je palo (čeka zakazani pokušaj) — pokušaj odmah, razmak ispočetka.
func _retry_now(kind: String) -> void:
	if int(_retry_attempt[kind]) <= 0:
		return
	_retry_attempt[kind] = 0
	_retry_serial[kind] = int(_retry_serial[kind]) + 1
	if kind == "rewarded":
		_preload_rewarded()
	else:
		_preload_interstitial()


## Build 21 (10d): start nije dao pristanak (UMP greška, slab internet) → ponovi UMP + init. Najviše
## jednom u START_RETRY_GAP_MSEC i nikad dok start radi. true = krenulo.
func retry_start() -> bool:
	if _ads == null or _can_request_ads or not _ads.has_method("start"):
		return false
	if bool(_ads.get("starting")):
		return false
	var now := Time.get_ticks_msec()
	if now - _last_start_msec < START_RETRY_GAP_MSEC:
		return false
	_last_start_msec = now
	_ads.call("start", _debug_eea_enabled(), _on_ads_started)
	return true


## Plijen se otvorio: ako reklame ne rade, probaj sad (pristanak; rewarded koji čeka ≥ 30 s).
func ensure_ready() -> void:
	if backend != Backend.ADMOB_PLUGIN:
		return
	if not _can_request_ads:
		retry_start()
		return
	if int(_retry_attempt["rewarded"]) > 0 \
			and Time.get_ticks_msec() - int(_last_try_msec["rewarded"]) >= int(RETRY_STEPS_SEC[0] * 1000.0):
		_retry_now("rewarded")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and backend == Backend.ADMOB_PLUGIN:
		on_app_resumed()


## Povratak u igru: učitavanja koja čekaju idu odmah; pristanak ponovo, ali ne usred runa (Googleov
## prozor ne iskače dok Pip trči — plijen ga pokuša).
func on_app_resumed() -> void:
	if _can_request_ads:
		_retry_now("rewarded")
		_retry_now("interstitial")
	elif not _in_run():
		retry_start()


func _in_run() -> bool:
	if not is_inside_tree():
		return false
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path == GameState.SCENE_RUN


# --- Razlog greške i dijagnostika (Your stats, Aptabase ad_fail) ---

## Kod / poruka greške SDK-a → kratak razlog. HTTP greška (npr. partnersko licitiranje → 403) dolazi
## kao poruka „HttpError(responseCode=403, …)“.
static func fail_reason(code: int, message: String) -> String:
	var rx := RegEx.create_from_string("responseCode=(\\d+)")
	var m := rx.search(message)
	if m != null:
		return "http_%s" % m.get_string(1)
	match code:
		3:
			return "no_fill"
		2:
			return "network"
		1:
			return "invalid_request"
		0:
			return "internal"
	return "code_%d" % code


func _last_error(kind: String) -> Dictionary:
	if _ads == null:
		return {}
	var all: Variant = _ads.get("last_error")
	if not all is Dictionary:
		return {}
	var e: Variant = (all as Dictionary).get(kind, {})
	return e if e is Dictionary else {}


## Bez podataka iz backenda (stari lažni backend u testu) → no_fill, kao prije.
func _backend_reason(kind: String) -> String:
	var e := _last_error(kind)
	if e.is_empty():
		return "no_fill"
	return fail_reason(int(e.get("code", -1)), str(e.get("msg", "")))


static func _ago(sec: int) -> String:
	if sec < 60:
		return "just now"
	if sec < 3600:
		return "%d min ago" % (sec / 60)
	return "%d h ago" % (sec / 3600)


func _format_line(kind: String, ready: bool) -> String:
	if ready:
		return "ready"
	var e := _last_error(kind)
	if e.is_empty():
		return "loading" if _can_request_ads else "waiting for consent"
	var ago := int(Time.get_unix_time_from_system()) - int(e.get("at", 0))
	return "%s (code %d) · %s" % [fail_reason(int(e.get("code", -1)), str(e.get("msg", ""))).replace("_", " "),
		int(e.get("code", -1)), _ago(maxi(0, ago))]


## Build 21 (10d): stanje reklama za skriveni ekran Your stats (Settings → 5 tapova na verziju).
func diag_text() -> String:
	if backend != Backend.ADMOB_PLUGIN or _ads == null:
		return "Ads: test mode (no AdMob on this device)"
	var consent := str(_ads.call("consent_label")) if _ads.has_method("consent_label") else "?"
	var lines: Array[String] = [
		"Ads: AdMob · consent %s%s" % [consent, "" if _can_request_ads else " · ads off"],
		"Rewarded: " + _format_line("rewarded", bool(_ads.call("has_rewarded"))),
		"Interstitial: " + ("off (Remove Ads)" if GameState.ads_removed
			else _format_line("interstitial", bool(_ads.call("has_interstitial")))),
	]
	var msg := ""
	for kind in ["rewarded", "interstitial", "consent"]:
		var e := _last_error(kind)
		if not e.is_empty():
			msg = "%s: %s" % [kind, str(e.get("msg", ""))]
			break
	if not msg.is_empty():
		lines.append("Last error " + msg.left(140))
	return "\n".join(lines)


# --- Rewarded ---

## Build 24 (J2): mjesto čija reklama upravo traje ("" = nijedna) — dupli tap dobije „busy", a
## ekran po ovome zna da njegova reklama i dalje ide (ne prikazuje „No ad").
func busy_placement() -> String:
	return _pending_placement if _busy else ""


func can_request_rewarded() -> bool:
	if _busy:
		return false
	if backend == Backend.ADMOB_PLUGIN:
		return _can_request_ads
	return true


## Smije li se tražiti reklama za ovo mjesto: stara mjesta uvijek, nova (J2) samo kad im je prekidač
## uključen (data/ads/rewarded_spots.json) — isključeno mjesto ne daje ni reklamu ni nagradu.
func placement_open(placement: String) -> bool:
	if not CONFIG.REWARDED_PLACEMENTS.has(placement):
		return false
	if placement == CONFIG.PLACEMENT_DOUBLE_LOOT or placement == CONFIG.PLACEMENT_REVIVE:
		return true
	return GameState.rewarded_spots != null and GameState.rewarded_spots.is_on(placement)


## `requester` (N-13): ekran / popup koji čeka ishod. Kad izađe iz stabla, reklama koja se još učitava
## se otkaže (`rewarded_failed(placement, "cancelled")`); kad stane (stranica van ekrana), ne prikaže
## se kad stigne.
func request_rewarded(placement: String, requester: Node = null) -> void:
	if _busy:
		rewarded_failed.emit(placement, "busy")
		return
	if not placement_open(placement):
		rewarded_failed.emit(placement, "invalid_placement")
		return
	_busy = true
	_pending_placement = placement
	_set_requester(requester)
	rewarded_requested.emit(placement)
	# Muzika stoji dok reklama svira (i stub: 1,2 s „reklame").
	Sfx.set_ad_playing(true)
	var route := reward_route(
		OS.get_name() == "Android" or _force_android,
		OS.is_debug_build() or OS.has_feature("editor"),
		backend == Backend.ADMOB_PLUGIN
	)
	match route:
		"admob":
			_request_admob_rewarded(placement)
		"stub":
			_request_stub_rewarded(placement)
		_:
			_fail_rewarded(placement, "not_wired")


func _request_stub_rewarded(placement: String) -> void:
	_reward_serial += 1
	var serial := _reward_serial
	var timer := get_tree().create_timer(1.2)
	timer.timeout.connect(func() -> void:
		if not _busy or serial != _reward_serial:
			return
		if _requester_left():
			_cancel_loading(placement)
			return
		_finish_rewarded(placement)
	, CONNECT_ONE_SHOT)


func _request_admob_rewarded(placement: String) -> void:
	if not _can_request_ads:
		retry_start()
		_fail_rewarded(placement, "no_consent")
		return
	if bool(_ads.call("has_rewarded")):
		_show_admob_rewarded(placement)
		return
	_reward_serial += 1
	var serial := _reward_serial
	get_tree().create_timer(REWARDED_LOAD_TIMEOUT_SEC).timeout.connect(func() -> void:
		if _busy and serial == _reward_serial and _pending_placement == placement:
			_reward_serial += 1
			_fail_rewarded(placement, "timeout")
	, CONNECT_ONE_SHOT)
	_ads.call("load_rewarded", CONFIG.rewarded_unit_id(), func(ok: bool) -> void:
		if not _busy or serial != _reward_serial:
			return
		# N-13: ekran koji je tražio je otišao ili stao dok se reklama učitavala — ne iskače na drugom
		# ekranu (učitana reklama ostaje u backendu za sljedeći tap).
		if _requester_left():
			_cancel_loading(placement)
			return
		if ok:
			_show_admob_rewarded(placement)
		else:
			_reward_serial += 1
			_fail_rewarded(placement, _backend_reason("rewarded"))
	)


func _show_admob_rewarded(placement: String) -> void:
	_shown_placement["rewarded"] = placement
	_ad_on_screen = true
	_reward_serial += 1
	var serial := _reward_serial
	_reward_earned = false
	_ads.call(
		"show_rewarded",
		func() -> void: _reward_earned = true,
		func() -> void: _on_rewarded_closed(placement, serial),
		func() -> void:
			if serial == _reward_serial:
				_fail_rewarded(placement, "show_failed")
				_preload_rewarded()
	)


func _on_rewarded_closed(placement: String, serial: int) -> void:
	if serial != _reward_serial:
		return
	if _reward_earned:
		_finish_rewarded(placement)
		_preload_rewarded()
		return
	get_tree().create_timer(REWARD_GRACE_SEC).timeout.connect(func() -> void:
		if serial != _reward_serial or not _busy:
			return
		if _reward_earned:
			_finish_rewarded(placement)
		else:
			_fail_rewarded(placement, "not_earned")
		_preload_rewarded()
	, CONNECT_ONE_SHOT)


func _finish_rewarded(placement: String) -> void:
	_reward_serial += 1
	_busy = false
	_ad_on_screen = false
	_pending_placement = ""
	_set_requester(null)
	Sfx.set_ad_playing(false)
	rewarded_completed.emit(placement)


func _fail_rewarded(placement: String, reason: String) -> void:
	if backend == Backend.ADMOB_PLUGIN:
		push_warning("AdManager: rewarded %s failed — %s" % [placement, reason])
	_busy = false
	_ad_on_screen = false
	_pending_placement = ""
	_set_requester(null)
	Sfx.set_ad_playing(false)
	if backend == Backend.ADMOB_PLUGIN and not NOT_AD_FAILURES.has(reason):
		ad_failed.emit(placement, reason)
	rewarded_failed.emit(placement, reason)


# --- N-13: otkazivanje reklame koja se učitava ---

## Otkaže rewarded `placement` dok se još učitava (nije na ekranu). true = otkazano. Pozivaju je
## SceneRouter.change_to (bilo koja promjena scene) i izlazak `requester` čvora iz stabla.
func cancel_rewarded(placement: String = "") -> bool:
	if not _busy or _ad_on_screen:
		return false
	if not placement.is_empty() and placement != _pending_placement:
		return false
	_cancel_loading(_pending_placement)
	return true


func _cancel_loading(placement: String) -> void:
	_reward_serial += 1
	_fail_rewarded(placement, "cancelled")


func _set_requester(requester: Node) -> void:
	var old: Node = _requester.get_ref() as Node if _requester != null else null
	if old != null and old.tree_exiting.is_connected(_on_requester_exiting):
		old.tree_exiting.disconnect(_on_requester_exiting)
	_requester = null
	if requester == null:
		return
	_requester = weakref(requester)
	requester.tree_exiting.connect(_on_requester_exiting)


func _on_requester_exiting() -> void:
	cancel_rewarded()


## Ekran koji je tražio reklamu je otišao (oslobođen, van stabla) ili stao (stranica huba van ekrana).
func _requester_left() -> bool:
	if _requester == null:
		return false
	var n: Node = _requester.get_ref() as Node
	return n == null or not n.is_inside_tree() or not n.can_process()


# --- Interstitial ---

## Smije li ovaj build uopšte pokazati interstitial (Remove Ads ga gasi). Ne broji Retry.
func can_show_interstitial(_placement: String) -> bool:
	return not GameState.ads_removed


## Poziva se jednom po Retry-ju: broji priliku i kaže treba li reklama SADA (pacer + učitana).
## false = Retry ide odmah. Ako je red, a reklama još nije učitana, samo je naruči za sljedeći put.
func take_interstitial_turn(placement: String) -> bool:
	if not can_show_interstitial(placement):
		return false
	pacer.note_retry()
	if not pacer.is_due(Time.get_ticks_msec(), GameState.tutorial_complete, _first_session, GameState.ads_removed):
		return false
	if backend == Backend.ADMOB_PLUGIN:
		if not _can_request_ads:
			return false
		if not bool(_ads.call("has_interstitial")):
			_preload_interstitial()
			return false
	return true


func show_interstitial(placement: String, on_finished: Callable = Callable()) -> void:
	if not can_show_interstitial(placement):
		if on_finished.is_valid():
			on_finished.call()
		return
	pacer.mark_shown(Time.get_ticks_msec())
	interstitial_shown.emit(placement)
	Sfx.set_ad_playing(true)
	var done := func() -> void:
		_ad_on_screen = false
		Sfx.set_ad_playing(false)
		if on_finished.is_valid():
			on_finished.call()
	match backend:
		Backend.ADMOB_PLUGIN:
			_shown_placement["interstitial"] = placement
			_ad_on_screen = true
			_ads.call("show_interstitial", func() -> void:
				done.call()
				_preload_interstitial()
			)
		_:
			get_tree().create_timer(0.35).timeout.connect(done, CONNECT_ONE_SHOT)


# --- Privatnost (Settings → Privacy choices) ---

## UMP forma ako je igrač u regiji gdje Google to traži (EEA / UK / CH); inače politika privatnosti.
func show_privacy_options() -> void:
	if _ads != null and bool(_ads.call("privacy_options_required")):
		_ads.call("show_privacy_options", func() -> void:
			_can_request_ads = bool(_ads.call("can_request_ads"))
		)
		return
	OS.shell_open(UiSettings.PRIVACY_URL)


func is_debug_eea_enabled() -> bool:
	return _debug_eea_enabled()


## Dev: forma pristanka kao u EU (važi od sljedećeg pokretanja). Samo debug build.
func set_debug_eea(on: bool) -> void:
	if not OS.is_debug_build() or RealSaveGuard.writes_blocked():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("ump", "debug_eea", on)
	cfg.save(DEBUG_CFG_PATH)


## Dev: zaboravi pristanak — forma se pokaže na sljedećem pokretanju.
func reset_consent_for_dev() -> void:
	if _ads != null:
		_ads.call("reset_consent")


func _debug_eea_enabled() -> bool:
	if not OS.is_debug_build():
		return false
	var cfg := ConfigFile.new()
	if cfg.load(DEBUG_CFG_PATH) != OK:
		return false
	return bool(cfg.get_value("ump", "debug_eea", false))

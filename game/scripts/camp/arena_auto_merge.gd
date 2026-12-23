class_name ArenaAutoMerge
extends Node

## Build 22 · boost „Auto Merge" (docs/06-production/build-22/boost-auto-merge.md): svakih
## 8 / 6 / 4 / 2 s (nivo 1–4 staze `automerge` aktivne sezone) sam spoji jedan nasumičan par istih
## sjemenki u Areni. Ovaj čvor drži tajmer, bira par i vodi let; spoj sam (Journal, stash, T3
## trenutak) radi kontroler kroz isti `_apply_merge` kao ručni spoj.
##
## Pravila (brojevi = § 3 dokumenta):
##   1 izbor para — kandidat po `host.auto_merge_eligible(chip)`; A nasumično, B najbliži A-u;
##     tačka susreta ne smije biti uz budnog Nibbsa (PEST_CLEARANCE);
##   2 / 4 Build 22 P12 (vlasnik: „kada animacija krene da je ništa ne može zaustaviti"): let koji
##     je krenuo se UVIJEK završi spojem. Sjemenka u letu se ne može uhvatiti (dodir na nju ne radi
##     ništa i ne propada na sjemenku ispod — ArenaSeedChip ga proguta), a hvatanje / spajanje
##     drugih sjemenki (i iste grupe) ga ne dira. Igračeve sjemenke (i njihove grupe) se i dalje ne
##     biraju za NOVI let (pravilo 1);
##   3 sjemenka u letu nije jestiva (kontroler je izbacuje iz liste za Nibbsa);
##   5 tajmer teče samo kad je `pause_reason()` prazan; nema para → stoji pun i čeka. Pauza staje
##     samo tajmer / novi let — let u toku leti dalje;
##   6 za vrijeme leta stanje se ne mijenja; spoj je jedan poziv pri slijetanju. Kad stranica Arene
##     nestane ili igrač ode u Camp usred leta, kontroler zove `finish_now` (par sleti odmah).
##     `cancel` ostaje samo za izlaz iz stabla (ekran se gasi) i za sjemenku koja je nestala
##     (odbrana — ne bi se smjelo desiti).
##
## Kontroler (host) je netipiziran — merge_arena_controller.gd nema class_name.

## Nema para: nova provjera svakih RECHECK_SEC (ne svaki frejm).
const RECHECK_SEC := 0.2
## Poslije poništenog leta (odbrana: sjemenka nestala) sljedeći pokušaj za ovoliko, ne cijeli interval.
const CANCEL_RETRY_SEC := 1.0
## Najveći korak tajmera po frejmu — povratak iz pozadine ne „preskače" spojeve.
const MAX_STEP_SEC := 0.25
## Let: 0,32 s + udaljenost / 2400 px/s, najviše 0,55 s (uvijek kraće od najkraćeg intervala 2 s).
const FLY_MIN_SEC := 0.32
const FLY_MAX_SEC := 0.55
const FLY_PX_PER_SEC := 2400.0
## Reduce motion: ravna linija, fiksno trajanje, bez rasta.
const FLY_CALM_SEC := 0.30
## S-luk: visina 18 % udaljenosti, najviše 48 px; rast do 1,06× na pola leta.
const ARC_FRAC := 0.18
const ARC_MAX := 48.0
const FLY_GROW := 0.06
## Tačka susreta mora biti bar ovoliko daleko od budnog Nibbsa (auto spoj ga ne hrani).
const PEST_CLEARANCE := 170.0

signal flight_started(a: ArenaSeedChip, b: ArenaSeedChip, meet: Vector2)
signal flight_cancelled(reason: String)

var _host: Variant = null
var _t: float = 0.0
var _recheck: float = 0.0
var _rng := RandomNumberGenerator.new()
var _app_paused: bool = false
## Razlog pauze iz zadnjeg tick-a — značka ga čita umjesto da ga računa drugi put u istom frejmu.
var _reason: String = "off"
var _focus_lost: bool = false

## Let u toku: prazno = nema leta.
var _a: ArenaSeedChip = null
var _b: ArenaSeedChip = null
var _from_a: Vector2 = Vector2.ZERO
var _from_b: Vector2 = Vector2.ZERO
var _meet: Vector2 = Vector2.ZERO
var _fly_t: float = 0.0
var _fly_sec: float = FLY_MIN_SEC
var _arc: float = 0.0
var _calm: bool = false

## Za testove / analizu: letova, spojeva i poništenja u ovoj rundi, zadnji razlog poništenja.
var flights_this_round: int = 0
var merges_this_round: int = 0
var cancels_this_round: int = 0
var last_cancel_reason: String = ""
## P12: letova koje je `finish_now` spustio odmah (stranica nestala, odlazak u Camp) i zadnji razlog.
var finished_now_this_round: int = 0
var last_finish_reason: String = ""


func setup(host: Variant) -> void:
	_host = host
	name = "AutoMerge"
	_rng.randomize()
	# Tick zove kontroler iz svog _process (isti redoslijed kao Magnet / Nibbs); ovdje samo obavještenja.
	set_process(false)


## Testovi: ponovljiv izbor para.
func set_seed(value: int) -> void:
	_rng.seed = value


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			# P12: let u toku se ne poništava — petlja igre u pozadini stoji, pa par sleti čim se
			# igrač vrati (korak tajmera ≤ MAX_STEP_SEC). Stanje se za vrijeme leta ne mijenja, pa
			# ni ubijena aplikacija ne gubi ništa što ručni potez ne bi.
			_app_paused = true
		NOTIFICATION_APPLICATION_RESUMED:
			_app_paused = false
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			# Telefon: zavjesa obavještenja, poziv, drugi prozor. Desktop (dev, testovi van ekrana)
			# ignoriše fokus — prozor van ekrana nikad nema fokus.
			if OS.has_feature("mobile"):
				_focus_lost = true
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_focus_lost = false


func level() -> int:
	return int(_host.call("auto_merge_level")) if _host != null else 0


func interval() -> float:
	return UiCamp.auto_merge_interval(level())


## Zašto tajmer sada ne teče ("" = teče). Redoslijed = tabela pravila 5.
func pause_reason() -> String:
	if _host == null or level() <= 0:
		return "off"
	if not bool(_host.call("auto_merge_round_live")):
		return "no_round"
	if not bool(_host.call("auto_merge_page_visible")):
		return "hidden"
	if _app_paused or _focus_lost:
		return "background"
	if bool(_host.call("auto_merge_tutorial_blocks")):
		return "tutorial"
	if bool(_host.call("auto_merge_popup_open")):
		return "popup"
	return ""


## 0..1 — koliko je intervala prošlo (značka).
func progress() -> float:
	var sec := interval()
	if sec <= 0.0:
		return 0.0
	return clampf(_t / sec, 0.0, 1.0)


func is_ready() -> bool:
	var sec := interval()
	return sec > 0.0 and _t >= sec


func is_flying() -> bool:
	return _a != null


func flight_chips() -> Array[ArenaSeedChip]:
	var out: Array[ArenaSeedChip] = []
	if _a != null:
		out.append(_a)
		out.append(_b)
	return out


func meet_point() -> Vector2:
	return _meet


## Nova runda (prvo sipanje na prazno polje): tajmer od nule.
func reset_round() -> void:
	cancel("round")
	_t = 0.0
	_recheck = 0.0
	flights_this_round = 0
	merges_this_round = 0
	cancels_this_round = 0
	last_cancel_reason = ""
	finished_now_this_round = 0
	last_finish_reason = ""


## Razlog pauze izračunat u zadnjem tick-u (isti frejm) — za značku.
func last_pause_reason() -> String:
	return _reason


func tick(delta: float) -> void:
	var step := clampf(delta, 0.0, MAX_STEP_SEC)
	# P12: let koji je krenuo leti do kraja bez obzira na pauzu — pauza staje samo tajmer.
	if is_flying():
		_advance_flight(step)
	var reason := pause_reason()
	_reason = reason
	if reason == "off" or reason == "no_round":
		_t = 0.0
		return
	if not reason.is_empty():
		# Skriveno, pozadina, vodič ili popup: novi let ne kreće.
		return
	var sec := interval()
	_t = minf(_t + step, sec)
	if _t < sec or is_flying():
		return
	_recheck -= step
	if _recheck > 0.0:
		return
	_recheck = RECHECK_SEC
	try_fire()


## Pokušaj spoja odmah (tajmer pun). Vraća true ako je let krenuo.
func try_fire() -> bool:
	if is_flying() or _host == null:
		return false
	var pair := pick_pair()
	if pair.is_empty():
		return false
	_start_flight(pair["a"], pair["b"], pair["meet"])
	_t = 0.0
	_recheck = 0.0
	return true


## Pravilo 1: {a, b, meet} ili {} kad para nema.
func pick_pair() -> Dictionary:
	var chips: Array = _host.call("auto_merge_candidates")
	var groups := {}
	for raw in chips:
		var chip := raw as ArenaSeedChip
		var key := "%s:%d" % [chip.type_id, chip.tier]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(chip)
	var pool: Array[ArenaSeedChip] = []
	for key in groups:
		var group: Array = groups[key]
		if group.size() >= 2:
			for chip in group:
				pool.append(chip)
	var pest_center: Variant = _host.call("auto_merge_pest_center")
	# A nasumično; ako svi njegovi parovi padaju na Nibbsa, A se izbaci i bira se drugi.
	while not pool.is_empty():
		var idx := _rng.randi_range(0, pool.size() - 1)
		var a := pool[idx]
		var b := _nearest_partner(a, groups["%s:%d" % [a.type_id, a.tier]], pest_center)
		if b != null:
			return {"a": a, "b": b, "meet": _meet_for(a, b)}
		pool.remove_at(idx)
	return {}


## Najbliži partner; uz budnog Nibbsa prvi (po udaljenosti) čija tačka susreta nije uz njega.
## Tačka susreta (stezanje u polje, keepout zone) se računa samo dok se ne nađe dobar — ne za sve.
func _nearest_partner(a: ArenaSeedChip, group: Array, pest_center: Variant) -> ArenaSeedChip:
	var from := a.get_center()
	var others: Array = []
	for raw in group:
		if raw != a:
			others.append([from.distance_squared_to((raw as ArenaSeedChip).get_center()), raw])
	if others.is_empty():
		return null
	others.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	if not (pest_center is Vector2):
		return others[0][1] as ArenaSeedChip
	var pest := pest_center as Vector2
	for entry in others:
		var other := entry[1] as ArenaSeedChip
		if _meet_for(a, other).distance_to(pest) >= PEST_CLEARANCE:
			return other
	return null


func _meet_for(a: ArenaSeedChip, b: ArenaSeedChip) -> Vector2:
	var mid := (a.get_center() + b.get_center()) * 0.5
	return _host.call("auto_merge_settle_point", mid)


func _start_flight(a: ArenaSeedChip, b: ArenaSeedChip, meet: Vector2) -> void:
	_a = a
	_b = b
	_from_a = a.get_center()
	_from_b = b.get_center()
	_meet = meet
	_fly_t = 0.0
	_calm = UiMotion.on()
	var dist := _from_a.distance_to(_from_b)
	_fly_sec = FLY_CALM_SEC if _calm else clampf(FLY_MIN_SEC + dist / FLY_PX_PER_SEC, FLY_MIN_SEC, FLY_MAX_SEC)
	_arc = 0.0 if _calm else minf(dist * ARC_FRAC, ARC_MAX)
	for chip in [a, b]:
		chip.set_auto_flying(true)
		chip.z_index = 9
	flights_this_round += 1
	flight_started.emit(a, b, meet)


func _advance_flight(step: float) -> void:
	if not _flight_alive():
		cancel("lost")
		return
	_fly_t = minf(1.0, _fly_t + step / maxf(_fly_sec, 0.01))
	var k := _ease(_fly_t)
	var lift := sin(PI * k)
	_place(_a, _from_a, k, lift)
	_place(_b, _from_b, k, lift)
	if _fly_t >= 1.0:
		_land()


## S-luk: svaka sjemenka skreće na svoju lijevu stranu (u smjeru svog leta) — par se „zavrti".
func _place(chip: ArenaSeedChip, from: Vector2, k: float, lift: float) -> void:
	var pos := from.lerp(_meet, k)
	var span := _meet - from
	if _arc > 0.0 and span.length_squared() > 1.0:
		var dir := span.normalized()
		pos += Vector2(-dir.y, dir.x) * _arc * lift
	chip.set_center(pos)
	_host.call("auto_merge_sync_pos", chip)
	if not _calm:
		chip.scale = Vector2.ONE * (1.0 + FLY_GROW * lift)


static func _ease(t: float) -> float:
	if t < 0.5:
		return 4.0 * t * t * t
	var f := -2.0 * t + 2.0
	return 1.0 - f * f * f * 0.5


## Odbrana: sjemenka u letu se ne može uhvatiti ni pojesti (P12, pravilo 3), pa ovo pada samo ako
## je nešto mimo pravila skinulo sjemenku s polja.
func _flight_alive() -> bool:
	for chip in [_a, _b]:
		if chip == null or not is_instance_valid(chip) or chip.is_queued_for_deletion():
			return false
		if not bool(_host.call("auto_merge_has_chip", chip)):
			return false
		if chip.is_dragging():
			return false
	return true


func _land() -> void:
	var a := _a
	var b := _b
	var meet := _meet
	_end_flight()
	merges_this_round += 1
	_host.call("auto_merge_land", a, b, meet)


func _end_flight() -> void:
	for chip in [_a, _b]:
		if chip != null and is_instance_valid(chip):
			chip.set_auto_flying(false)
			if not chip.is_dragging():
				chip.z_index = 0
				chip.scale = Vector2.ONE
	_a = null
	_b = null


## P12: let u toku sleti ODMAH (spoj kao pri normalnom slijetanju). Kontroler zove kad stranica
## Arene nestane ili igrač ode u Camp — par se ne prekida, samo preskoči ostatak puta.
func finish_now(reason: String) -> void:
	if not is_flying():
		return
	if not _flight_alive():
		cancel("lost")
		return
	finished_now_this_round += 1
	last_finish_reason = reason
	_fly_t = 1.0
	_place(_a, _from_a, 1.0, 0.0)
	_place(_b, _from_b, 1.0, 0.0)
	_land()


## Poništi let: obje sjemenke ostanu gdje jesu, ništa se ne spoji. P12: samo izlaz iz stabla i
## nestala sjemenka (odbrana) — igrač, Nibbs, pauza i kraj runde ga više ne poništavaju.
func cancel(reason: String) -> void:
	if not is_flying():
		return
	var chips := flight_chips()
	_end_flight()
	cancels_this_round += 1
	last_cancel_reason = reason
	# Sljedeći pokušaj za 1 s (ne cijeli interval) — igrač nije „potrošio" spoj.
	_t = maxf(_t, interval() - CANCEL_RETRY_SEC)
	_recheck = 0.0
	if _host != null:
		_host.call("auto_merge_cancelled", chips, reason)
	flight_cancelled.emit(reason)


## Sjemenka nestaje s polja (Nibbs, vacuum, kraj runde) — ako je u letu, let se poništi prvo.
func forget(chip: ArenaSeedChip) -> void:
	if is_flying() and (chip == _a or chip == _b):
		cancel("lost")

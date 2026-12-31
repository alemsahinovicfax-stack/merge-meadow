class_name ArenaSeedLean
extends RefCounted

## Build 24 · C7 (dizajn-sljedeci-talas § 12.10): dok igrač drži sjemenku, do MAX_LEANERS najbližih
## sjemenki iste vrste i tiera nagnu crtež do ±LEAN_DEG prema njoj (za LEAN_SEC); na puštanje se vrate.
## Dodatak na puls istih (C1): puls kaže „ove idu zajedno“, nagib „ove su ti najbliže“.
## Nagib je rotacija CRTEŽA (`ArenaSeedChip.set_lean`), ne čvora: dodir, magnet, razmicanje i Auto
## Merge vide istu poziciju i isti oblik. Ne naginju se: sjemenka u ruci, par Auto Mergea (nišan i
## let — vrati se odmah na 0), sjemenka koju Nibbs jede, sjemenka koja još leti iz vreće.
## Reduce motion → ništa (kontroler postavlja `enabled`).
## Performanse (Arena do 200 sjemenki, FPS uslov § 12.10): kandidati (ista vrsta i tier) se izdvoje
## jednom pri hvatanju (i opet samo kad se broj sjemenki na polju promijeni); „8 najbližih“ se računa
## najviše svakih REFRESH_SEC i samo kad se prst pomjerio ≥ MOVE_PX; svaki frejm se pomjeri ugao
## samo crteža koji još nisu na cilju.

const MAX_LEANERS := 8
const LEAN_DEG := 6.0
const LEAN_SEC := 0.2
const REFRESH_SEC := 0.15
## Pri ovom vodoravnom razmaku (px) nagib je pun; bliže → manji (sjemenka tačno ispod ne „vrti glavom“).
const FULL_DX := 60.0
## Prst se mora pomjeriti bar ovoliko (px) da se skup najbližih računa ponovo.
const MOVE_PX := 12.0

var enabled: bool = true

var _held: ArenaSeedChip = null
## ArenaSeedChip → ciljni ugao (rad). Ko je ovdje, njegov crtež se pomjera prema cilju.
var _targets: Dictionary = {}
var _refresh_left: float = 0.0
## Sjemenke iste vrste i tiera kao držana (bez nje), izdvojene pri hvatanju.
## Netipiziran niz: sjemenka koju u međuvremenu pojede Nibbs / odnese spoj ostaje u nizu do
## sljedećeg izdvajanja, a tipiziran niz ne smije dati oslobođen objekat u petlju.
var _cands: Array = []
## Broj sjemenki na polju kad su kandidati izdvojeni (spoj, sipanje, Nibbs → izdvoji ponovo).
var _cands_field_n: int = -1
## Položaj držane sjemenke pri zadnjem računanju skupa.
var _last_at := Vector2.INF


## Igrač uhvati sjemenku.
func begin(held: ArenaSeedChip, chips: Array) -> void:
	_held = held
	_pick_candidates(chips)
	_refresh(chips)


## Igrač pusti sjemenku (ili je spoj odnio): svi se vrate na 0 kroz `tick`.
func end() -> void:
	_held = null
	_cands.clear()
	_cands_field_n = -1
	for c in _targets.keys():
		_targets[c] = 0.0


## Kraj runde / polje obrisano: odmah na 0, bez animacije.
func reset() -> void:
	_held = null
	_cands.clear()
	_cands_field_n = -1
	for c in _targets.keys():
		if is_instance_valid(c):
			(c as ArenaSeedChip).set_lean(0.0)
	_targets.clear()


func is_active() -> bool:
	return _held != null or not _targets.is_empty()


## Q-14: prati li nagib baš ovu sjemenku (dva prsta: puštanje druge ne gasi nagib).
func holds(chip: ArenaSeedChip) -> bool:
	return chip != null and is_instance_valid(_held) and _held == chip


## Sjemenke koje se trenutno naginju (ili vraćaju) — testovi.
func leaners() -> Array:
	var out: Array = []
	for c in _targets.keys():
		if is_instance_valid(c) and not is_zero_approx(float(_targets[c])):
			out.append(c)
	return out


## Zove se svaki frejm dok je `is_active()`; vraća true dok ima posla.
func tick(delta: float, chips: Array) -> bool:
	if _held != null:
		if not is_instance_valid(_held) or not _held.is_dragging():
			end()
		else:
			_refresh_left -= delta
			if chips.size() != _cands_field_n:
				_pick_candidates(chips)
				_refresh(chips)
			elif _refresh_left <= 0.0 and _held.position.distance_squared_to(_last_at) >= MOVE_PX * MOVE_PX:
				_refresh(chips)
	var step := deg_to_rad(LEAN_DEG) / LEAN_SEC * delta
	for c in _targets.keys():
		if not is_instance_valid(c):
			_targets.erase(c)
			continue
		var chip := c as ArenaSeedChip
		if not may_lean(chip):
			chip.set_lean(0.0)
			_targets.erase(c)
			continue
		var want := float(_targets[c])
		var was := chip.get_lean()
		if was == want:
			if want == 0.0:
				_targets.erase(c)
			continue
		var now := move_toward(was, want, step)
		chip.set_lean(now)
		if want == 0.0 and now == 0.0:
			_targets.erase(c)
	return is_active()


static func may_lean(chip: ArenaSeedChip) -> bool:
	return not (chip.is_dragging() or chip.is_auto_flying() or chip.is_auto_aimed()
		or chip.is_being_eaten() or chip.is_pouring_in())


## Ugao za sjemenku na `from` kad je sjemenka u ruci na `held_at`: vrh crteža prema ruci
## (Godot: + = u smjeru kazaljke, y ide dole).
static func lean_angle(from: Vector2, held_at: Vector2) -> float:
	return deg_to_rad(LEAN_DEG) * clampf((held_at.x - from.x) / FULL_DX, -1.0, 1.0)


## Sjemenke iste vrste i tiera kao držana — jednom pri hvatanju (poređenje stringova za 200
## sjemenki ne ide u svako računanje skupa).
func _pick_candidates(chips: Array) -> void:
	_cands.clear()
	_cands_field_n = chips.size()
	if not enabled or not is_instance_valid(_held):
		return
	var type_id := _held.type_id
	var tier := _held.tier
	for c in chips:
		if not is_instance_valid(c):
			continue
		var chip := c as ArenaSeedChip
		if chip != null and chip != _held and chip.tier == tier and chip.type_id == type_id:
			_cands.append(chip)


## Jedan prolaz kroz kandidate, bez sortiranja: čuva se samo MAX_LEANERS najbližih (umetanje u kratku
## listu); `may_lean` samo za one koji bi ušli. Sve sjemenke su iste veličine, pa je razmak
## `position`a isti kao razmak centara.
func _refresh(_chips: Array) -> void:
	_refresh_left = REFRESH_SEC
	var want := {}
	if enabled and is_instance_valid(_held):
		var at := _held.position
		_last_at = at
		var best_d: Array[float] = []
		var best_c: Array[ArenaSeedChip] = []
		var worst := INF
		for c in _cands:
			if not is_instance_valid(c):
				continue
			var chip: ArenaSeedChip = c
			var d := chip.position.distance_squared_to(at)
			if best_d.size() == MAX_LEANERS and d >= worst:
				continue
			if not may_lean(chip):
				continue
			var i := best_d.size()
			while i > 0 and best_d[i - 1] > d:
				i -= 1
			best_d.insert(i, d)
			best_c.insert(i, chip)
			if best_d.size() > MAX_LEANERS:
				best_d.resize(MAX_LEANERS)
				best_c.resize(MAX_LEANERS)
			if best_d.size() == MAX_LEANERS:
				worst = best_d[MAX_LEANERS - 1]
		var held_at := _held.get_center()
		for chip in best_c:
			want[chip] = lean_angle(chip.get_center(), held_at)
	# Ko više nije među najbližima vraća se na 0 (ne skače).
	for c in _targets.keys():
		if not want.has(c):
			want[c] = 0.0
	_targets = want

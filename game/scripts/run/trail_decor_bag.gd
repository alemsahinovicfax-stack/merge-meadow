class_name TrailDecorBag
extends RefCounted

## Trail v2 (docs/06-production/sljedeci-build/trail-ukrasi-v2.md § 5): redoslijed ukrasa u runu.
## Vreća: svi uključeni ukrasi promiješani (Fisher–Yates, svoj RNG), vade se jedan po jedan; prazna
## vreća = nova. Svaki dođe jednom dok se ne prođu svi, i nikad isti dvaput zaredom — ni preko
## granice vreće (prvi iz nove vreće se zamijeni ako je isti kao zadnji). Bez čvorova (GUT).

var _ids: Array[String] = []
var _bag: Array[String] = []
var _rng := RandomNumberGenerator.new()
## Zadnji izvađeni id ("" prije prvog).
var last: String = ""
## Koliko je vreća napunjeno (testovi).
var refills: int = 0


## `rng_seed` ≥ 0 = ponovljiv redoslijed (testovi, smoke); inače nasumično.
func _init(ids: Array = [], rng_seed: int = -1) -> void:
	for iid in ids:
		var s := str(iid)
		if not s.is_empty() and not _ids.has(s):
			_ids.append(s)
	if rng_seed >= 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()


func size() -> int:
	return _ids.size()


func ids() -> Array[String]:
	return _ids.duplicate()


## Sljedeći ukras ("" kad vreća nema nijedan id).
func next() -> String:
	if _ids.is_empty():
		return ""
	if _ids.size() == 1:
		last = _ids[0]
		return last
	if _bag.is_empty():
		_refill()
	last = _bag.pop_back()
	return last


func _refill() -> void:
	_bag = _ids.duplicate()
	for i in range(_bag.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := _bag[i]
		_bag[i] = _bag[j]
		_bag[j] = tmp
	# Vadi se s kraja: prvi iz nove vreće ne smije biti zadnji iz stare.
	var n := _bag.size()
	if _bag[n - 1] == last:
		var k := _rng.randi_range(0, n - 2)
		_bag[n - 1] = _bag[k]
		_bag[k] = last
	refills += 1

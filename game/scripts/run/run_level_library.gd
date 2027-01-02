extends Node

## Run leveli 1–25 (Level Path svake sezone; level N iste je težine u svakoj sezoni) i Endless
## rampa — sve iz data/run_levels/levels.json (balans ciklus 1, 2026-10-21).
##
## Endless nema kraja: kreće lagano i svakih ENDLESS_TIER_SEC s („Pace") postaje teži — brže,
## gušće, više prepreka i parova — dok Pip ne udari ili igrač ne izađe. Vrijednosti stepenice se
## interpoliraju između ključeva iz JSON-a; poslije zadnjeg ključa raste samo brzina.
## Ciklus 1b (2026-10-22, playtest „prelagano"): težina levela pomjerena +5 (u JSON-u), prepreke
## svojim tokom × obstacle_rate_mult, Endless kreće difficulty_offset_sec ispred sata.

const LEVELS_PATH := "res://data/run_levels/levels.json"
const MAX_RUN_LEVEL := 25
## FIX-TEL-4 (2026-11-14): level traje najviše 2 minute, ma šta pisalo u tabeli.
const MAX_LEVEL_SEC := 120.0
## FIX-TEL-2 (2026-11-12): Pace se mijenja svakih 10 s (bilo 20). Ključevi težine u levels.json
## ostaju na staroj skali (ENDLESS_KEY_SEC_PER_TIER s po stepenici), pa je Pace N iste težine
## kao prije — samo stiže duplo brže. Preteško? Stavi ENDLESS_KEY_SEC_PER_TIER na 10: stepenice
## ostaju na 10 s, a težina po sekundi se vraća na staro.
const ENDLESS_TIER_SEC := 10.0
const ENDLESS_KEY_SEC_PER_TIER := 20.0
const _RunLevelConfig := preload("res://scripts/run/run_level_config.gd")
## Polja koja se interpoliraju između Endless ključeva.
const _ENDLESS_FIELDS: Array[String] = [
	"scroll_speed_mult", "spawn_interval", "spawn_chance", "obstacle_chance",
	"pair_chance", "pickup_seed_chance", "rare2_mult", "rare3_mult",
]

var _by_id: Dictionary = {}
var _endless_keys: Array[Dictionary] = []
var _endless_after_speed: float = 0.0
var _endless_max: Dictionary = {}
var _endless_offset: float = 0.0
## FIX-TEL-4: korak težine po stepenici Pacea × toliko; spawn Endlessa toliko puta češći.
var _endless_pace_strength: float = 1.0
var _endless_spawn_rate: float = 1.0
var _obstacle_rate_mult: float = 1.0
var _loaded: bool = false

## Build 24 (BAL-01, docs/06-production/build-24/tezina-levela.md): pomoć za zid levela 15–25 iz
## levels.json "assist". Second wind je uključen (review N-28), blaža kriva isključena; isključeno = tabela.
## Blaža kriva: get_level(15…25) vraća kopiju s manje prepreka (obstacle_scale) i parova.
var gentle_curve_enabled: bool = false
## Second wind: poslije N padova zaredom na kamenu na kojem Pip stoji, manje prepreka (GameState).
## Važi na svakom levelu 1–25 (zid je od L15), samo na kamenu na kojem Pip stoji; besplatno, bez reklame.
var second_wind_enabled: bool = false
## #411 (vlasnik 2026-12-29: „ne želimo nikoga zarobiti … da svi pređu svih 25 levela"): stepenice iz
## levels.json "second_wind_steps" — [{fails, cut, pairs}], rastuće. Stepenica N vrijedi od `fails`
## padova zaredom; `cut` = dio redova prepreka koji otpada, `pairs` = množitelj šanse za par (1 = isto).
## Zadnja stepenica je mreža: slab igrač je prelazi (model: L25 ~70 % po pokušaju). Ista tabela je
## rezerva kad lista u JSON-u nedostaje ili nijedan red ne valja. Prije (build 24): 3 / 6 / 9 → 10 / 20 / 30 %.
const SECOND_WIND_DEFAULT_STEPS: Array[Dictionary] = [
	{"fails": 2, "cut": 0.25, "pairs": 1.0},
	{"fails": 3, "cut": 0.45, "pairs": 1.0},
	{"fails": 5, "cut": 0.7, "pairs": 0.0},
	{"fails": 7, "cut": 0.95, "pairs": 0.0},
]
## Najviše otpada ovoliko prepreka — level nikad nije prazan.
const SECOND_WIND_MAX_CUT := 0.95
var second_wind_steps: Array[Dictionary] = []
var _gentle_by_id: Dictionary = {}


## Config levela za igru: s blažom krivom kad je uključena (inače isto kao base_level).
func get_level(level_id: int):
	_ensure_loaded()
	var id := clampi(level_id, 1, MAX_RUN_LEVEL)
	if gentle_curve_enabled and _gentle_by_id.has(id):
		return _gentle_by_id[id]
	return base_level(id)


## Level iz tabele, bez blaže krive (smokei težine, poređenje krivih).
func base_level(level_id: int):
	_ensure_loaded()
	var id := clampi(level_id, 1, MAX_RUN_LEVEL)
	if _by_id.has(id):
		return _by_id[id]
	return _default_config(id)


## Level blaže krive (isti kao base_level gdje kriva nema red), bez obzira na prekidač.
func gentle_level(level_id: int):
	_ensure_loaded()
	var id := clampi(level_id, 1, MAX_RUN_LEVEL)
	return _gentle_by_id[id] if _gentle_by_id.has(id) else base_level(id)


## Prekidači iz koda (GUT, dev alati). Učita tabelu prvo, da je kasnije učitavanje ne pregazi.
func set_assist(gentle: bool, second_wind: bool) -> void:
	_ensure_loaded()
	gentle_curve_enabled = gentle
	second_wind_enabled = second_wind


## Vraća prekidače i brojeve na vrijednosti iz levels.json (GUT after_each).
func reload_assist() -> void:
	_loaded = false
	_ensure_loaded()


## Stepenica Second winda za `fails` padova zaredom (0…second_wind_max_step()), bez obzira na
## prekidač — analitika broji i kad je isključen (koliko bi često pomogao).
func second_wind_step(fails: int) -> int:
	_ensure_loaded()
	var step := 0
	for s in second_wind_steps:
		if fails >= int(s.fails):
			step += 1
	return step


## Koliko stepenica ima (zadnja = mreža). Build 25 formacije čitaju stepenicu runa prema ovome.
func second_wind_max_step() -> int:
	_ensure_loaded()
	return second_wind_steps.size()


## Od koliko padova zaredom vrijedi stepenica `step` (0 za stepenicu 0 ili nepostojeću).
func second_wind_fails_for(step: int) -> int:
	_ensure_loaded()
	if step < 1 or step > second_wind_steps.size():
		return 0
	return int(second_wind_steps[step - 1].fails)


## Dio redova prepreka koji otpada na stepenici `step` (0 = nema pomoći).
func second_wind_step_cut(step: int) -> float:
	_ensure_loaded()
	if step < 1 or second_wind_steps.is_empty():
		return 0.0
	return float(second_wind_steps[mini(step, second_wind_steps.size()) - 1].cut)


## Množitelj šanse za par prepreka na stepenici `step` (1 = isto).
func second_wind_step_pairs(step: int) -> float:
	_ensure_loaded()
	if step < 1 or second_wind_steps.is_empty():
		return 1.0
	return float(second_wind_steps[mini(step, second_wind_steps.size()) - 1].pairs)


## Koliki dio prepreka otpada u sljedećem pokušaju (0 = nema; isključen Second wind → uvijek 0).
func second_wind_cut(fails: int) -> float:
	if not second_wind_enabled:
		return 0.0
	return second_wind_step_cut(second_wind_step(fails))


## Kopija configa na stepenici `step`: manje redova prepreka (cut) i parova (pairs). Brzina, rampa,
## trajanje i plijen isti.
func with_second_wind(cfg, step: int):
	var c = cfg.copy()
	c.obstacle_scale = cfg.obstacle_scale * (1.0 - clampf(second_wind_step_cut(step), 0.0, SECOND_WIND_MAX_CUT))
	c.pair_chance = cfg.pair_chance * clampf(second_wind_step_pairs(step), 0.0, 1.0)
	return c


## Množitelj toka prepreka (levela i Endless; tutorijal ga ne koristi).
func obstacle_rate_mult() -> float:
	_ensure_loaded()
	return _obstacle_rate_mult


## Stepenica Endlessa u kojoj je run poslije `elapsed` s (0, 1, 2…).
func endless_tier(elapsed: float) -> int:
	return maxi(0, int(floor(elapsed / ENDLESS_TIER_SEC)))


## Config Endlessa za stepenicu u kojoj je `elapsed` (drži se do sljedeće stepenice).
func get_endless_config_at(elapsed: float):
	_ensure_loaded()
	var tier := endless_tier(elapsed)
	# Težina je difficulty_offset_sec ispred sata (Pace u HUD-u i dalje kreće od 0).
	var t := float(tier) * ENDLESS_KEY_SEC_PER_TIER * _endless_pace_strength + _endless_offset
	var cfg = _RunLevelConfig.new()
	cfg.id = tier + 1
	cfg.duration_sec = INF
	cfg.speed_ramp = 0.0
	cfg.obstacle_rate_mult = _obstacle_rate_mult
	if _endless_keys.is_empty():
		var base = get_level(1)
		for f in _ENDLESS_FIELDS:
			cfg.set(f, base.get(f))
		return cfg
	var last: Dictionary = _endless_keys[_endless_keys.size() - 1]
	if t >= float(last.t):
		for f in _ENDLESS_FIELDS:
			cfg.set(f, float(last.get(f, cfg.get(f))))
		var extra_tiers := (t - float(last.t)) / ENDLESS_KEY_SEC_PER_TIER
		cfg.scroll_speed_mult = float(last.scroll_speed_mult) + _endless_after_speed * extra_tiers
	else:
		var i := 0
		while i + 1 < _endless_keys.size() and float(_endless_keys[i + 1].t) <= t:
			i += 1
		var a: Dictionary = _endless_keys[i]
		var b: Dictionary = _endless_keys[mini(i + 1, _endless_keys.size() - 1)]
		var span := float(b.t) - float(a.t)
		var k := 0.0 if span <= 0.0 else (t - float(a.t)) / span
		for f in _ENDLESS_FIELDS:
			var va := float(a.get(f, cfg.get(f)))
			cfg.set(f, va + (float(b.get(f, va)) - va) * k)
	for f in _endless_max:
		cfg.set(f, minf(float(cfg.get(f)), float(_endless_max[f])))
	cfg.spawn_interval = cfg.spawn_interval / _endless_spawn_rate
	return cfg


func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_by_id.clear()
	_endless_keys.clear()
	if not FileAccess.file_exists(LEVELS_PATH):
		push_warning("RunLevelLibrary: missing %s" % LEVELS_PATH)
		return
	var file := FileAccess.open(LEVELS_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return
	_obstacle_rate_mult = maxf(1.0, float(parsed.get("obstacle_rate_mult", 1.0)))
	var levels: Variant = parsed.get("levels", [])
	if levels is Array:
		for entry in levels:
			if entry is Dictionary:
				var cfg = _RunLevelConfig.from_dict(entry, _RunLevelConfig)
				cfg.obstacle_rate_mult = _obstacle_rate_mult
				cfg.duration_sec = minf(cfg.duration_sec, MAX_LEVEL_SEC)
				_by_id[cfg.id] = cfg
	var endless: Variant = parsed.get("endless", {})
	if endless is Dictionary:
		var keys: Variant = endless.get("keys", [])
		if keys is Array:
			for k in keys:
				if k is Dictionary:
					_endless_keys.append(k)
		_endless_keys.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.t) < float(b.t))
		_endless_after_speed = maxf(0.0, float(endless.get("after_last_speed_per_tier", 0.0)))
		_endless_offset = maxf(0.0, float(endless.get("difficulty_offset_sec", 0.0)))
		_endless_pace_strength = maxf(0.1, float(endless.get("pace_strength", 1.0)))
		_endless_spawn_rate = maxf(0.1, float(endless.get("spawn_rate_mult", 1.0)))
		var mx: Variant = endless.get("max", {})
		if mx is Dictionary:
			_endless_max = mx
	_load_assist(parsed.get("assist", {}))


## levels.json "assist": prekidači i blaža kriva. Kriva nikad nije teža od tabele (scale ≤ 1, parovi ≤).
func _load_assist(assist: Variant) -> void:
	_gentle_by_id.clear()
	gentle_curve_enabled = false
	second_wind_enabled = false
	second_wind_steps = parse_second_wind_steps(null)
	if not assist is Dictionary:
		return
	var a: Dictionary = assist
	gentle_curve_enabled = bool(a.get("gentle_curve", false))
	second_wind_enabled = bool(a.get("second_wind", false))
	second_wind_steps = parse_second_wind_steps(a.get("second_wind_steps", null))
	var gentle: Variant = a.get("gentle", {})
	if not gentle is Dictionary:
		return
	for key in gentle:
		var row: Variant = gentle[key]
		var id := int(str(key)) if str(key).is_valid_int() else 0
		if not row is Dictionary or not _by_id.has(id):
			continue
		var base = _by_id[id]
		var cfg = base.copy()
		cfg.obstacle_scale = clampf(float(row.get("obstacle_scale", 1.0)), 0.2, 1.0)
		cfg.pair_chance = clampf(float(row.get("pair_chance", base.pair_chance)), 0.0, base.pair_chance)
		_gentle_by_id[id] = cfg


## "second_wind_steps" → ispravne stepenice: fails ≥ 1 i strogo rastu, cut u (0, MAX] i ne pada,
## pairs u [0, 1] i ne raste. Red koji krši pravilo se preskoči; bez ijednog ispravnog → rezerva.
static func parse_second_wind_steps(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		var last_fails := 0
		var last_cut := 0.0
		var last_pairs := 1.0
		for row in raw:
			if not row is Dictionary:
				continue
			var fails := int(row.get("fails", 0))
			var cut := float(row.get("cut", 0.0))
			var pairs := float(row.get("pairs", 1.0))
			if fails <= last_fails or cut <= 0.0 or cut > SECOND_WIND_MAX_CUT or cut < last_cut \
					or pairs < 0.0 or pairs > last_pairs:
				continue
			out.append({"fails": fails, "cut": cut, "pairs": pairs})
			last_fails = fails
			last_cut = cut
			last_pairs = pairs
	if out.is_empty():
		for d in SECOND_WIND_DEFAULT_STEPS:
			out.append(d.duplicate())
	return out


func _default_config(level_id: int):
	var cfg = _RunLevelConfig.new()
	cfg.id = level_id
	cfg.duration_sec = 60.0
	cfg.spawn_interval = 1.2
	cfg.spawn_chance = 0.7
	cfg.obstacle_chance = 0.1
	cfg.pickup_seed_chance = 0.3
	return cfg

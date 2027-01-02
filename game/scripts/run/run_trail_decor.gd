class_name RunTrailDecor
extends Node2D

## Build 24 (kozmetika 3): ukras pored staze u runu — stvari iz slota Trail.
## Trail v2 (docs/06-production/sljedeci-build/trail-ukrasi-v2.md § 5): igrač uključi VIŠE ukrasa, a
## run ih postavlja nasumičnim redom iz vreće (TrailDecorBag: svaki jednom po vreći, nikad isti
## dvaput zaredom). Sezonski ukras se vidi samo u runu svoje sezone, opšti svugdje.
## Samo izgled: bez Area2D, sudara i nagrade, ne broji se nigdje (Pillar 2).
## Pravila ekrana su ista kao u paketu 3 (docs/06-production/build-23/kozmetika-paket-3.md § 4):
##   * uvijek uz DESNI rub (centar x 995 u bazi 1080; lijevo je traka napretka); review N-14: u modu
##     za ljevake traka je zrcaljena u desni pojas, pa ukras ide uz LIJEVI rub (centar x 85);
##   * najviše JEDAN na ekranu;
##   * razmak po pređenom putu: prvi poslije 1600–2400 px skrola, pa svakih 2800–4400 px;
##   * kreće se s tlom (isti put kao Background.add_scroll), sloj iznad tla, ispod World i Pipa;
##   * pokret dijela samo dok staza teče i Reduce motion je isključen (pauza = stoji).
## Teksture svih ukrasa runa se učitaju u setup() — za vrijeme runa se ništa ne učitava.
## Px su baza 1080 (kao lane_background): na ekranu × (širina / 1080).

const CENTER_X := 995.0
const FIRST_MIN := 1600.0
const FIRST_MAX := 2400.0
const GAP_MIN := 2800.0
const GAP_MAX := 4400.0
## Istorija pojava u runu (testovi) — najviše ovoliko zadnjih.
const HISTORY_MAX := 256

## Ukras koji je zadnji izašao ("" prije prvog).
var item_id: String = ""
## Koliko se ukrasa pojavilo u ovom runu (testovi, telemetrija ne).
var spawn_count: int = 0
## Id-jevi pojava redom (zadnjih HISTORY_MAX; testovi i smoke).
var spawned_ids: Array[String] = []

## id → {def, tex, size, foot, animated}; samo ukrasi čija se slika učitala.
var _entries: Dictionary = {}
var _bag: TrailDecorBag = TrailDecorBag.new()
var _def: Dictionary = {}
var _tex: Array = []
var _size: Vector2 = Vector2.ZERO
var _foot: Vector2 = Vector2.ZERO
var _animated: bool = false
var _still: bool = false
var _active: bool = false
## Stopa ukrasa (px baze od vrha ekrana).
var _foot_y: float = 0.0
var _until_next: float = 0.0
var _t: float = 0.0
var _moved: bool = false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	set_process(false)


## `items` = uključeni ukrasi (Array id-jeva) ili jedan id (String; "" = ništa).
## `rng_seed` ≥ 0 = ponovljiv razmak i redoslijed (testovi). `season_id` = sezona runa: ostaju opšti
## ukrasi i ukrasi te sezone ("" = bez filtra).
func setup(items: Variant, rng_seed: int = -1, season_id: String = "") -> void:
	var ids: Array = []
	if items is String:
		if not (items as String).is_empty():
			ids.append(items)
	elif items is Array:
		ids = items
	_entries.clear()
	var order: Array[String] = []
	for iid in eligible_ids(ids, season_id):
		var def := CosmeticCatalog.get_trail_decor(iid)
		var tex := TrailDecorArt.load_textures(def)
		if tex.is_empty():
			continue
		_entries[iid] = {
			"def": def, "tex": tex, "size": TrailDecorArt.size_of(def), "foot": TrailDecorArt.foot_of(def),
			"animated": TrailDecorArt.is_animated(def),
		}
		order.append(iid)
	_still = bool(GameState.reduce_motion)
	if rng_seed >= 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	# Vreća ima svoj RNG (izveden iz istog sjemena): razmak i redoslijed su oba ponovljivi.
	_bag = TrailDecorBag.new(order, rng_seed * 7919 + 17 if rng_seed >= 0 else -1)
	item_id = ""
	spawned_ids.clear()
	_use("")
	spawn_count = 0
	_active = false
	_t = 0.0
	_until_next = _rng.randf_range(FIRST_MIN, FIRST_MAX)
	visible = false
	set_process(false)
	queue_redraw()


## Ukrasi koji se vide u runu sezone `season_id`: Trail stvari iz kataloga, opšte i one te sezone
## (`season_id` "" = sve), bez duplikata, istim redom.
static func eligible_ids(ids: Array, season_id: String) -> Array[String]:
	var out: Array[String] = []
	for v in ids:
		var iid := str(v)
		if iid.is_empty() or out.has(iid) or CosmeticCatalog.get_slot(iid) != CosmeticCatalog.SLOT_TRAIL:
			continue
		var s := CosmeticCatalog.get_item_season(iid)
		if not s.is_empty() and not season_id.is_empty() and s != season_id:
			continue
		out.append(iid)
	return out


func has_decor() -> bool:
	return not _entries.is_empty()


## Ukrasi ovog runa (poslije filtra sezone i učitavanja slike), redom uključivanja.
func run_ids() -> Array[String]:
	return _bag.ids()


## Isti put kao tlo (run_controller._shift_world → Background.add_scroll).
func add_scroll(distance: float) -> void:
	if _entries.is_empty() or distance <= 0.0:
		return
	_moved = true
	_until_next -= distance
	if _active:
		_foot_y += distance
		if _foot_y - _foot.y > _view_h():
			_active = false
			visible = false
			set_process(false)
	if not _active and _until_next <= 0.0:
		_spawn()
	if _active:
		_place()


func _spawn() -> void:
	_use(_bag.next())
	if _def.is_empty():
		return
	_active = true
	spawn_count += 1
	spawned_ids.append(item_id)
	if spawned_ids.size() > HISTORY_MAX:
		spawned_ids.remove_at(0)
	# Cijeli okvir iznad ekrana; ulazi odozgo kao prepreke.
	_foot_y = -(_size.y - _foot.y)
	_until_next = _rng.randf_range(GAP_MIN, GAP_MAX)
	_t = 0.0
	visible = true
	set_process(_animated and not _still)
	queue_redraw()


## Postavi trenutni ukras (već učitan u setup — ovdje se ništa ne učitava).
func _use(iid: String) -> void:
	var e: Dictionary = _entries.get(iid, {})
	item_id = iid if not e.is_empty() else ""
	_def = e.get("def", {})
	_tex = e.get("tex", [])
	_size = e.get("size", Vector2.ZERO)
	_foot = e.get("foot", Vector2.ZERO)
	_animated = bool(e.get("animated", false))


## N-14: centar ukrasa u px baze — zrcalno uz lijevi rub kad je traka napretka desno (ljevak).
static func center_x(left_handed: bool) -> float:
	return UiRun.BASE_W - CENTER_X if left_handed else CENTER_X


func _place() -> void:
	var sx := _sx()
	position = Vector2(center_x(GameState.left_handed) * sx, _foot_y * sx)
	scale = Vector2(sx, sx)


func _process(delta: float) -> void:
	if not _active:
		return
	if _moved:
		_t += delta
		queue_redraw()
	_moved = false


func _draw() -> void:
	if not _active or _def.is_empty():
		return
	var box := Rect2(Vector2(-_size.x * 0.5, -_foot.y), _size)
	TrailDecorArt.draw(
		self, _def, _tex, box, TrailDecorArt.part_xform(_def, _t, _still),
		TrailDecorArt.part_visible(_def, _t, _still)
	)


func _sx() -> float:
	var vp := get_viewport_rect().size
	return vp.x / 1080.0 if vp.x >= 2.0 else 1.0


## Visina ekrana u px baze.
func _view_h() -> float:
	var vp := get_viewport_rect().size
	return vp.y / _sx() if vp.y >= 2.0 else 1920.0


# --- testovi i smoke ---

func is_active() -> bool:
	return _active


## Okvir ukrasa u px baze 1080 (x 920–1070 za okvir širine 150; ljevak x 10–160).
func decor_rect_base() -> Rect2:
	return Rect2(Vector2(center_x(GameState.left_handed) - _size.x * 0.5, _foot_y - _foot.y), _size)


func is_on_screen() -> bool:
	if not _active:
		return false
	var r := decor_rect_base()
	return r.end.y > 0.0 and r.position.y < _view_h()


func anim_time() -> float:
	return _t


func until_next() -> float:
	return _until_next

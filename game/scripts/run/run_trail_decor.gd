class_name RunTrailDecor
extends Node2D

## Build 24 (kozmetika 3): ukras pored staze u runu — opremljena stvar iz slota Trail.
## Samo izgled: bez Area2D, sudara i nagrade, ne broji se nigdje (Pillar 2).
## Pravila (docs/06-production/build-23/kozmetika-paket-3.md § 4):
##   * uvijek uz DESNI rub (centar x 995 u bazi 1080; lijevo je traka napretka); review N-14: u modu
##     za ljevake traka je zrcaljena u desni pojas, pa ukras ide uz LIJEVI rub (centar x 85);
##   * najviše JEDAN na ekranu;
##   * razmak po pređenom putu: prvi poslije 1600–2400 px skrola, pa svakih 2800–4400 px;
##   * kreće se s tlom (isti put kao Background.add_scroll), sloj iznad tla, ispod World i Pipa;
##   * pokret dijela samo dok staza teče i Reduce motion je isključen (pauza = stoji).
## Px su baza 1080 (kao lane_background): na ekranu × (širina / 1080).

const CENTER_X := 995.0
const FIRST_MIN := 1600.0
const FIRST_MAX := 2400.0
const GAP_MIN := 2800.0
const GAP_MAX := 4400.0

var item_id: String = ""
## Koliko se ukrasa pojavilo u ovom runu (testovi, telemetrija ne).
var spawn_count: int = 0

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


## `p_item_id` = opremljena stvar slota Trail ("" = ništa). `rng_seed` ≥ 0 = ponovljiv razmak (testovi).
func setup(p_item_id: String, rng_seed: int = -1) -> void:
	item_id = p_item_id
	_def = CosmeticCatalog.get_trail_decor(p_item_id)
	_tex = TrailDecorArt.load_textures(_def)
	if _tex.is_empty():
		_def = {}
	_size = TrailDecorArt.size_of(_def)
	_foot = TrailDecorArt.foot_of(_def)
	_animated = TrailDecorArt.is_animated(_def)
	_still = bool(GameState.reduce_motion)
	if rng_seed >= 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	spawn_count = 0
	_active = false
	_t = 0.0
	_until_next = _rng.randf_range(FIRST_MIN, FIRST_MAX)
	visible = false
	set_process(false)
	queue_redraw()


func has_decor() -> bool:
	return not _def.is_empty()


## Isti put kao tlo (run_controller._shift_world → Background.add_scroll).
func add_scroll(distance: float) -> void:
	if _def.is_empty() or distance <= 0.0:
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
	_active = true
	spawn_count += 1
	# Cijeli okvir iznad ekrana; ulazi odozgo kao prepreke.
	_foot_y = -(_size.y - _foot.y)
	_until_next = _rng.randf_range(GAP_MIN, GAP_MAX)
	_t = 0.0
	visible = true
	set_process(_animated and not _still)
	queue_redraw()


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

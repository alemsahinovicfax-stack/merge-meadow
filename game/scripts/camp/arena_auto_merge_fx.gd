class_name ArenaAutoMergeFx
extends Control

## Build 22 · Auto Merge: „vrtlog" na mjestu auto spoja (boost-auto-merge.md § 2) — dva luka
## povjetarca koja se okrenu za četvrt kruga, rastu i izblijede za 0,32 s. Jedan čvor za cijelu
## Arenu (ponovo se koristi), crta se samo dok traje. Ne s Reduce motion (ukras, UiMotion.fx).

const SEC := 0.32
const R_FROM := 46.0
const R_TO := 104.0
const WIDTH := 9.0
const SWEEP := PI * 0.75
const TURN := PI * 0.5
const ALPHA := 0.85
const COLOR := Color("#FFFFFF")
## Rub: MINT 20 % tamnije (UiCamp.MINT_EDGE) — bijeli luk sam se gubi na svijetloj livadi.
const EDGE := Color("#7FC9AC")
const INK := Color("#2D3436")

var _t: float = 1.0
var _tween: Tween = null


## Koliko je puta vrtlog krenuo (testovi: Reduce motion ga ne pali).
var play_count: int = 0


func _ready() -> void:
	name = "AutoMergeFx"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(R_TO, R_TO) * 2.2
	pivot_offset = size * 0.5
	z_index = 8
	visible = false


## `at` = centar u koordinatama roditelja (polja).
func play(at: Vector2) -> void:
	if not UiMotion.fx() or not is_inside_tree():
		return
	play_count += 1
	position = at - size * 0.5
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_t = 0.0
	visible = true
	queue_redraw()
	_tween = create_tween()
	_tween.tween_method(_set_t, 0.0, 1.0, SEC).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(hide)


## Odmah ugasi (kraj runde, testovi).
func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_t = 1.0
	hide()


func is_playing() -> bool:
	return visible and _t < 1.0


func _set_t(v: float) -> void:
	_t = v
	queue_redraw()


func _draw() -> void:
	if _t >= 1.0:
		return
	var c := size * 0.5
	var r := lerpf(R_FROM, R_TO, _t)
	# Drži se jasan do pola, pa izblijedi (1 − t²).
	var a := ALPHA * (1.0 - _t * _t)
	var rot := TURN * _t
	for i in 2:
		var start := rot + PI * float(i)
		draw_arc(c, r, start, start + SWEEP, 18, Color(INK, a * 0.35), WIDTH + 8.0, true)
		draw_arc(c, r, start, start + SWEEP, 18, Color(EDGE, a), WIDTH + 4.0, true)
		draw_arc(c, r, start, start + SWEEP, 18, Color(COLOR, a), WIDTH, true)

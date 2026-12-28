class_name PipGiftBubble
extends Control

## Build 23 (G4 / G3): oblačić s poklonom iznad Pipa na Home polju — znak da Pip danas ima poklon
## (tap na Pipa ga preda). Dijete hosta Pipa (season_field_pip.gd), pa prati hod i perspektivu.
## Crtež bez teksture (nema importa): bijeli okrugli oblačić s dva kružića prema glavi i kutija s
## mašnom — lavanda = mali dnevni poklon (G4), zlatna = „Pip te čeka" (G3, povratak poslije pauze).
## Blago se njiše (Reduce motion: miran). Ne hvata dodir — polje odlučuje (SeasonField._pip_hit).
## Kad Pip priđe desnom rubu polja, oblačić pređe na lijevu stranu glave (da ne izađe s ekrana i ne
## pokrije pločicu Looks); histereza da ne skače tamo-amo dok Pip hoda.
## Plan: docs/06-production/build-23/G2-G4-dnevni-pokloni.md.
## FPS b24: crtež je u dva sloja (Node2D) nacrtana jednom — oblačić (`_body`, njihanje = pomak) i
## kutija (`_box`, nagib = rotacija sloja). Ranije se cijeli crtež (2 nova StyleBoxa, AA linije)
## crtao iznova svaki frejm: ~1,4 ms glavnog threada na laptopu, sad samo transformacija.

const SIDE := 104.0
## Mjesto u hostu Pipa (190 × 190, stopala na sredini dna): desno od glave, iznad ušiju.
const OFFSET := Vector2(112.0, -46.0)
const BOB_PX := 5.0
const BOB_PERIOD := 1.6
const TILT_DEG := 4.0
## Udio širine polja (sredina Pipa): desno od FLIP_LEFT_AT → oblačić lijevo, lijevo od
## FLIP_RIGHT_AT → opet desno. Početno mjesto Pipa (~0,70) ostaje s oblačićem desno.
const FLIP_LEFT_AT := 0.76
const FLIP_RIGHT_AT := 0.64

const KIND_DAILY := "daily"
const KIND_COMEBACK := "comeback"

var kind: String = ""
var _t: float = 0.0
var _bob: float = 0.0
var _tilt: float = 0.0
var _popping: bool = false
## true = oblačić lijevo od glave (Pip uz desni rub).
var on_left: bool = false
## Slojevi crteža: oblačić s repićem (pomak `_bob`) i kutija u njemu (rotacija `_tilt` oko centra).
var _body: _Layer = null
var _box: _Layer = null


## Sloj koji crta jednom (dok ga vlasnik ne zatraži ponovo); transformacija ga ne precrtava.
class _Layer:
	extends Node2D
	var paint: Callable

	func _draw() -> void:
		paint.call(self)


func _init() -> void:
	name = "PipGiftBubble"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(SIDE, SIDE)
	size = custom_minimum_size
	position = OFFSET
	pivot_offset = Vector2(SIDE * 0.5, SIDE)
	z_index = 2
	visible = false
	set_process(false)
	_body = _Layer.new()
	_body.name = "Body"
	_body.paint = _paint_body
	add_child(_body)
	_box = _Layer.new()
	_box.name = "Box"
	_box.paint = _paint_box
	_box.position = _center()
	_body.add_child(_box)


## "" = nema poklona (sakrij), "daily" ili "comeback".
func set_kind(p_kind: String) -> void:
	if _popping:
		return
	kind = p_kind
	visible = not kind.is_empty()
	scale = Vector2.ONE
	modulate.a = 1.0
	sync_side()
	_sync_process()
	_box.queue_redraw()


func has_gift() -> bool:
	return visible and not kind.is_empty() and not _popping


## Strana oblačića za Pipa na `rel_x` (0 = lijevi rub polja, 1 = desni), s histerezom.
static func side_left(rel_x: float, was_left: bool) -> bool:
	if was_left:
		return rel_x > FLIP_RIGHT_AT
	return rel_x > FLIP_LEFT_AT


## Prati Pipa: strana oblačića po položaju na polju (zove se i iz SeasonFielda pri sync).
func sync_side() -> void:
	var host := get_parent() as Control
	var field := host.get_parent() as Control if host != null else null
	if host == null or field == null or field.size.x <= 0.0:
		return
	var rel := (host.position.x + host.size.x * host.scale.x * 0.5) / field.size.x
	var left := side_left(rel, on_left)
	if left != on_left:
		on_left = left
		_body.queue_redraw()
	position = Vector2(host.size.x - OFFSET.x - SIDE, OFFSET.y) if on_left else OFFSET


## Poklon predan: oblačić iskoči (1 → 1,25) i nestane za 0,22 s (Reduce motion: odmah).
func pop_away() -> void:
	kind = ""
	if not visible:
		return
	if not UiMotion.fx():
		visible = false
		_sync_process()
		return
	_popping = true
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "scale", Vector2.ONE * 1.25, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 0.0, 0.22)
	tw.chain().tween_callback(func() -> void:
		_popping = false
		visible = false
		scale = Vector2.ONE
		modulate.a = 1.0
		_sync_process()
	)


## READY: Godot sam uključi _process na NOTIFICATION_READY (skripta ga ima), poslije ENTER_TREE —
## bez ovoga je skriven oblačić (zatvoreno polje) radio svaki frejm (FPS b24, greske-katalog #192).
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE or what == NOTIFICATION_READY:
		_sync_process()


func _sync_process() -> void:
	var on := visible and is_inside_tree() and is_visible_in_tree()
	set_process(on)
	if not on and (_bob != 0.0 or _tilt != 0.0):
		_bob = 0.0
		_tilt = 0.0
		_apply_pose()


func _process(delta: float) -> void:
	if not _popping:
		sync_side()
	if not UiMotion.idle_loops():
		if _bob != 0.0 or _tilt != 0.0:
			_bob = 0.0
			_tilt = 0.0
			_t = 0.0
			_apply_pose()
		return
	_t = fmod(_t + delta, BOB_PERIOD)
	var u := sin(TAU * _t / BOB_PERIOD)
	_bob = -BOB_PX * absf(u)
	_tilt = deg_to_rad(TILT_DEG) * u
	_apply_pose()


## Njihanje = pomak oblačića i nagib kutije (isti crtež, samo transformacija slojeva).
func _apply_pose() -> void:
	_body.position = Vector2(0.0, _bob)
	_box.rotation = _tilt


## Centar oblačića bez njihanja (sloj `_body` nosi pomak).
func _center() -> Vector2:
	return Vector2(SIDE * 0.5, SIDE * 0.42)


func _paint_body(ci: CanvasItem) -> void:
	var c := _center()
	var r := SIDE * 0.40
	# Repić prema glavi Pipa: dva kružića dolje (lijevo, ili desno kad je oblačić lijevo od glave).
	var s := -1.0 if on_left else 1.0
	_disc(ci, c + Vector2(-r * 0.78 * s, r * 0.98), 9.0)
	_disc(ci, c + Vector2(-r * 1.12 * s, r * 1.40), 5.5)
	_disc(ci, c, r)


func _paint_box(ci: CanvasItem) -> void:
	_draw_box(ci, SIDE * 0.40)


func _disc(ci: CanvasItem, at: Vector2, rad: float) -> void:
	ci.draw_circle(at, rad + 4.0, UiPopups.OUTLINE)
	ci.draw_circle(at, rad, UiPopups.WARM_WHITE)


## Kutija s poklopcem, trakom i mašnom, centrirana u (0, 0) sloja `_box`.
func _draw_box(ci: CanvasItem, r: float) -> void:
	var gold := kind == KIND_COMEBACK
	var fill := UiPopups.COIN_GOLD if gold else UiPopups.LAVENDER
	var ribbon := UiPopups.PINK if gold else UiPopups.WARM_WHITE
	var w := r * 1.05
	var body := Rect2(Vector2(-w * 0.5, -r * 0.18), Vector2(w, r * 0.72))
	var lid := Rect2(Vector2(-w * 0.58, -r * 0.40), Vector2(w * 1.16, r * 0.26))
	ci.draw_style_box(UiPopups._box(fill, 6, 3), body)
	ci.draw_style_box(UiPopups._box(fill, 6, 3), lid)
	var band := r * 0.20
	ci.draw_rect(Rect2(Vector2(-band * 0.5, lid.position.y + 3.0), Vector2(band, lid.size.y - 6.0)), ribbon)
	ci.draw_rect(Rect2(Vector2(-band * 0.5, body.position.y + 3.0), Vector2(band, body.size.y - 6.0)), ribbon)
	# Mašna: dvije petlje iznad poklopca.
	var knot := Vector2(0.0, lid.position.y - 2.0)
	for side in [-1.0, 1.0]:
		var loop := PackedVector2Array([
			knot,
			knot + Vector2(side * r * 0.34, -r * 0.26),
			knot + Vector2(side * r * 0.40, -r * 0.04),
		])
		ci.draw_colored_polygon(loop, ribbon)
		loop.append(knot)
		ci.draw_polyline(loop, UiPopups.OUTLINE, 3.0, true)
	ci.draw_circle(knot, 5.0, UiPopups.OUTLINE)
	ci.draw_circle(knot, 3.0, ribbon)

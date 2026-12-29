class_name ArenaAutoMergeBadge
extends Control

## Build 22 · Auto Merge: mala značka na Pipovom donjem desnom uglu (boost-auto-merge.md § 2).
## Bijeli krug s ink rubom, ikona boosta, mint prsten koji se puni kako teče tajmer. Pun prsten =
## boost čeka par. Poluprozirna dok je tajmer na pauzi (vodič, popup). Mjesto je u zoni Pipa: centar
## sjemenke tu ne smije (keepout Pipa + 120 px), pa ni rub sjemenke (r 67) ne dođe do značke.
##
## Crta se samo kad se stanje promijeni (prsten u koracima od 1/96 kruga), ne svaki frejm.
## Statični dio (krug, staza, dva ink ruba) je jedna tekstura iz SVG teksta, pečena jednom za
## sve značke — bilo je 15 draw poziva po frejmu (5 antialiased lukova), sad 3 (bench, § 6a).

const SIDE := 76.0
const ICON := 50.0
const RING_W := 8.0
const RING_STEPS := 96.0
const PAUSED_ALPHA := 0.45
const POP_PEAK := 1.12
const POP_SEC := 0.18
## Centar značke = Pipov donji desni ugao + ovaj pomak — vidi UiArena.PIP_*.
const PIP_OFFSET := Vector2(-10.0, -44.0)
## Pečenje statične podloge u 2× (oštro na 1440p telefonima, 152 px).
const BASE_RASTER := 2.0

static var _base_tex: Texture2D = null

var _progress: float = 0.0
var _shown_step: int = -1
var _paused: bool = false
var _icon: Texture2D = null
var _pop: Tween = null


func _ready() -> void:
	name = "AutoMergeBadge"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(SIDE, SIDE)
	size = custom_minimum_size
	pivot_offset = size * 0.5
	z_index = 6
	visible = false
	_icon = UiAssets.get_arena_icon("icon_auto_merge")
	if _base_tex == null:
		_base_tex = _bake_base()


## Položaj uz Pipa (koordinate polja) — zove kontroler iz _layout_arena_pip.
## Build 24 · K11: ljevak — Pip je dolje desno, značka na njegovom donjem LIJEVOM uglu (zrcalno).
func place_by_pip(pip_rect: Rect2, left_handed: bool = false) -> void:
	var corner := pip_rect.end + PIP_OFFSET
	if left_handed:
		corner.x = pip_rect.position.x - PIP_OFFSET.x
	position = corner - Vector2(SIDE * 0.5, SIDE * 0.5)


func set_state(show: bool, progress: float, paused: bool) -> void:
	if visible != show:
		visible = show
	if not show:
		return
	var step := int(floor(clampf(progress, 0.0, 1.0) * RING_STEPS))
	if step == _shown_step and paused == _paused:
		return
	_shown_step = step
	_progress = float(step) / RING_STEPS
	_paused = paused
	modulate.a = PAUSED_ALPHA if paused else 1.0
	queue_redraw()


func get_progress() -> float:
	return _progress


func is_paused_look() -> bool:
	return _paused


## Auto spoj je krenuo: kratak pop (ne s Reduce motion).
func pop() -> void:
	if not UiMotion.fx() or not is_inside_tree() or not visible:
		return
	if _pop != null and _pop.is_valid():
		_pop.kill()
	scale = Vector2.ONE
	_pop = create_tween()
	_pop.tween_property(self, "scale", Vector2.ONE * POP_PEAK, POP_SEC * 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_pop.tween_property(self, "scale", Vector2.ONE, POP_SEC * 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)


func _draw() -> void:
	var c := size * 0.5
	if _base_tex != null:
		draw_texture_rect(_base_tex, Rect2(Vector2.ZERO, Vector2(SIDE, SIDE)), false)
	else:
		_draw_base_fallback(c)
	# Puni dio prstena (mint) od vrha u smjeru kazaljke — samo vidljivi pojas između dva ink ruba.
	if _progress > 0.0:
		var band := _ring_band()
		var start := -PI * 0.5
		draw_arc(c, (band.x + band.y) * 0.5, start, start + TAU * _progress, maxi(4, int(48.0 * _progress)),
				UiCamp.MINT_EDGE, band.y - band.x, true)
	if _icon != null:
		draw_texture_rect(_icon, Rect2(c - Vector2(ICON, ICON) * 0.5, Vector2(ICON, ICON)), false)


## Pojas prstena koji se vidi: od vanjskog ruba unutarnje linije do unutarnjeg ruba vanjske linije.
static func _ring_band() -> Vector2:
	var r := SIDE * 0.5 - RING_W * 0.5
	var inner := r - RING_W * 0.5 - 1.0 + 1.0     # unutarnja linija (širina 2) završava ovdje
	var outer := SIDE * 0.5 - 3.0                  # vanjska linija (širina 3) počinje ovdje
	return Vector2(inner, outer)


## Podloga značke kao SVG tekst (bez čitanja fajla) → Image → tekstura. Isti oblik kao fallback.
static func _bake_base() -> Texture2D:
	var r := SIDE * 0.5 - RING_W * 0.5
	var ink := "#" + UiPopups.OUTLINE.to_html(false)
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 %d %d' width='%d' height='%d'>" % [SIDE, SIDE, SIDE, SIDE]
	svg += "<circle cx='%s' cy='%s' r='%s' fill='#%s'/>" % [SIDE * 0.5, SIDE * 0.5, r, UiPopups.WARM_WHITE.to_html(false)]
	svg += "<circle cx='%s' cy='%s' r='%s' fill='none' stroke='%s' stroke-opacity='0.14' stroke-width='%s'/>" % [SIDE * 0.5, SIDE * 0.5, r, ink, RING_W]
	svg += "<circle cx='%s' cy='%s' r='%s' fill='none' stroke='%s' stroke-width='3'/>" % [SIDE * 0.5, SIDE * 0.5, SIDE * 0.5 - 1.5, ink]
	svg += "<circle cx='%s' cy='%s' r='%s' fill='none' stroke='%s' stroke-opacity='0.55' stroke-width='2'/>" % [SIDE * 0.5, SIDE * 0.5, r - RING_W * 0.5 - 1.0, ink]
	svg += "</svg>"
	var img := Image.new()
	if img.load_svg_from_string(svg, BASE_RASTER) != OK or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)


## Ako SVG modul nije tu (ne bi trebalo), stari način crtanja.
func _draw_base_fallback(c: Vector2) -> void:
	var r := SIDE * 0.5 - RING_W * 0.5
	draw_circle(c, r, UiPopups.WARM_WHITE, true, -1.0, true)
	draw_arc(c, r, 0.0, TAU, 48, Color(UiPopups.OUTLINE, 0.14), RING_W, true)
	draw_arc(c, SIDE * 0.5 - 1.5, 0.0, TAU, 48, UiPopups.OUTLINE, 3.0, true)
	draw_arc(c, r - RING_W * 0.5 - 1.0, 0.0, TAU, 48, Color(UiPopups.OUTLINE, 0.55), 2.0, true)

class_name HomeGiftCard
extends Control

## DailyGiftCard 180 x 180 u Play redu (SeasonStage.dc.html): cream kartica, sanduk ~108 px,
## "Gift" i tacka dok je poklon spreman (Build 22 P7: zajednicka NotifyDot, ne roze crtez).
## FIX-TEL-7d (2026-12-09): pravi sanduk (SVG, scripts/art/daily_chest_gen.py) u tri stanja —
## spreman (blago se njiše), uzet (otvoren, prigušen), zaključan (tutorijal, katanac).
## FIX-TEL-8c (2026-12-09): 7d „spreman“ je bio lavanda poklon-kutija — skoro isto kao stari crtež,
## pa niko nije primijetio novu pločicu. Sad su sva tri stanja isti drveni sanduk sa zlatnim
## okovima i bravom: spreman = zatvoren + zlatni sjaj i iskrice, uzet = otvoren, prazan, prigušen,
## zaključan = zatvoren + čelični katanac. Bez teksture (nije importovana) crta se jednostavan
## drveni sanduk (ne više lavanda kutija).
## FPS b24: sanduk i natpis su slojevi (Node2D) nacrtani jednom; njihanje je rotacija sloja sanduka.
## Ranije je njihanje crtalo cijelu karticu iznova svaki frejm (nov StyleBox kartice, tekstura,
## tekst): ~0,5 ms glavnog threada na laptopu dok je poklon spreman.

const TEX_READY := "res://assets/home/daily_chest_ready.svg"
const TEX_OPEN := "res://assets/home/daily_chest_open.svg"
const TEX_LOCKED := "res://assets/home/daily_chest_locked.svg"
## SVG viewBox 160 x 140 crtan na 108 px širine; njihanje oko sredine dna (y 128 od 140).
const CHEST_W := 108.0
const CHEST_ASPECT := 140.0 / 160.0
const PIVOT_Y := 128.0 / 140.0
const LABEL_GAP := 6.0
const LABEL_H := 38.0
## Njihanje spremnog sanduka: ±4°, puni period 2,4 s. Reduce motion → miran.
const SWAY_DEG := 4.0
const SWAY_PERIOD := 2.4
const CARD_RADIUS := 32
## Boje fallback sanduka (iste kao SVG, scripts/art/daily_chest_gen.py).
const WOOD := Color("#D4874A")
const WOOD_LID := Color("#E89F5C")
const GOLD := Color("#FFD56B")

static var _tex_cache: Dictionary = {}

var claimable: bool = false:
	set(value):
		claimable = value
		_sync_sway()
		if _dot != null:
			_dot.set_on(value)
		_redraw_all()

## Tutorijal još traje — sanduk s katancem (main_menu: `not GameState.tutorial_complete`).
var locked: bool = false:
	set(value):
		locked = value
		_sync_sway()
		_redraw_all()

## U polju sezone kartica dobija tvrdu sjenu naljepnice (0 8 0) — na biranju
## sezone stoji na kartici i sjena joj ne treba.
var drop: bool = false:
	set(value):
		drop = value
		queue_redraw()

var _sway_t: float = 0.0
var _angle: float = 0.0
var _dot: NotifyDot = null
## Slojevi iznad kartice (redom: sanduk, natpis, pa tačka obavijesti) — isti redoslijed crtanja kao
## kad je sve crtala kartica.
var _chest: _Layer = null
var _label: _Layer = null


## Sloj koji crta jednom (dok ga kartica ne zatraži ponovo); rotacija ga ne precrtava.
class _Layer:
	extends Node2D
	var paint: Callable

	func _draw() -> void:
		paint.call(self)


func _init() -> void:
	custom_minimum_size = Vector2(UiStage.GIFT, UiStage.GIFT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	set_process(false)
	_chest = _Layer.new()
	_chest.name = "Chest"
	_chest.paint = _paint_chest
	add_child(_chest)
	_label = _Layer.new()
	_label.name = "Label"
	_label.paint = _paint_label
	add_child(_label)
	_dot = NotifyDot.attach(self, float(CARD_RADIUS))
	resized.connect(_sync_layers)


func notify_dot() -> NotifyDot:
	return _dot


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE:
		_sync_sway()
	if what == NOTIFICATION_ENTER_TREE:
		_sync_layers()


static func _texture(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_tex_cache[path] = tex
	return tex


## Tekstura sanduka za stanje "ready" / "open" / "locked" (null ako nije importovana) — da i
## popup poklona (main_menu) crta isti sanduk kao pločica.
static func texture_for(state: String) -> Texture2D:
	match state:
		"locked":
			return _texture(TEX_LOCKED)
		"ready":
			return _texture(TEX_READY)
	return _texture(TEX_OPEN)


## "ready" / "open" / "locked" — koju sliku sanduka kartica crta.
func chest_state() -> String:
	if locked:
		return "locked"
	return "ready" if claimable else "open"


func chest_texture() -> Texture2D:
	return texture_for(chest_state())


## Trenutni nagib sanduka (radijani) — 0 kad se ne njiše.
func chest_angle() -> float:
	return _angle


func _sways() -> bool:
	return claimable and not locked and is_inside_tree() and is_visible_in_tree()


func _sync_sway() -> void:
	var on := _sways()
	set_process(on)
	if not on and _angle != 0.0:
		_angle = 0.0
		_chest.rotation = 0.0


func _process(delta: float) -> void:
	if not _sways():
		_sync_sway()
		return
	if not UiMotion.idle_loops():
		# Reduce motion: sanduk stoji; prekidač se može upaliti i dok je kartica otvorena.
		if _angle != 0.0:
			_angle = 0.0
			_sway_t = 0.0
			_chest.rotation = 0.0
		return
	_sway_t = fmod(_sway_t + delta, SWAY_PERIOD)
	_angle = deg_to_rad(SWAY_DEG) * sin(TAU * _sway_t / SWAY_PERIOD)
	_chest.rotation = _angle


## Stanje (sanduk / katanac) se promijenilo: kartica, sanduk i natpis iznova.
func _redraw_all() -> void:
	queue_redraw()
	if _chest != null:
		_chest.queue_redraw()
		_label.queue_redraw()


## Sanduk se njiše oko sredine dna (pivot sloja); natpis prati širinu kartice.
func _sync_layers() -> void:
	if _chest == null:
		return
	var h := CHEST_W * CHEST_ASPECT
	var top := (size.y - h - LABEL_GAP - LABEL_H) * 0.5
	_chest.position = Vector2(size.x * 0.5, top + h * PIVOT_Y)
	_chest.rotation = _angle
	_chest.queue_redraw()
	_label.queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var card := UiStage.box(UiStage.CREAM, CARD_RADIUS, 3, UiStage.INK)
	if drop:
		card.shadow_color = UiHomeField.STICKER_DROP
		card.shadow_size = 1
		card.shadow_offset = Vector2(0, 8)
	draw_style_box(card, r)
	if chest_texture() == null:
		_draw_fallback_box()


func _paint_chest(ci: CanvasItem) -> void:
	var tex := chest_texture()
	if tex == null:
		return
	var h := CHEST_W * CHEST_ASPECT
	ci.draw_texture_rect(tex, Rect2(-CHEST_W * 0.5, -h * PIVOT_Y, CHEST_W, h), false)


func _paint_label(ci: CanvasItem) -> void:
	var f := UiStage.font(900, 38)
	UiStage.draw_text_centered(ci, f, 38, "Gift", Rect2(0.0, _label_top(), size.x, LABEL_H), UiStage.INK)


## Vrh natpisa „Gift": ispod sanduka (tekstura) ili ispod jednostavnog sanduka (bez teksture).
func _label_top() -> float:
	if chest_texture() != null:
		var h := CHEST_W * CHEST_ASPECT
		return (size.y - h - LABEL_GAP - LABEL_H) * 0.5 + h + LABEL_GAP
	return (size.y - 84.0 - 10.0 - 38.0) * 0.5 + 84.0 + 10.0


## Bez teksture: jednostavan drveni sanduk (tijelo, zaobljen poklopac, zlatni obod); vraća vrh natpisa.
## (Isti vrh računa `_label_top`.)
func _draw_fallback_box() -> float:
	var w := 96.0
	var top := (size.y - 84.0 - 10.0 - 38.0) * 0.5
	var x := (size.x - w) * 0.5
	var lid := Rect2(x, top, w, 40.0)
	var body := Rect2(x + 4.0, top + 34.0, w - 8.0, 50.0)
	draw_style_box(UiStage.box(WOOD, 12, 3, UiStage.INK), body)
	var lid_box := UiStage.box(WOOD_LID, 0, 3, UiStage.INK)
	lid_box.corner_radius_top_left = 30
	lid_box.corner_radius_top_right = 30
	draw_style_box(lid_box, lid)
	draw_style_box(UiStage.box(GOLD, 6, 3, UiStage.INK), Rect2(x - 4.0, top + 32.0, w + 8.0, 12.0))
	draw_style_box(UiStage.box(GOLD, 6, 3, UiStage.INK), Rect2(size.x * 0.5 - 11.0, top + 38.0, 22.0, 24.0))
	return body.end.y + 10.0

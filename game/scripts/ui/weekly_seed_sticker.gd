class_name WeeklySeedSticker
extends Control

## Build 24 · E3 — naljepnica „This week“ ispod dugmeta korpe na Home polju (dizajn-sljedeci-talas
## § 8.4 ekran 1; art kasnije iz cd-brief-ui-paket § 3.2, do tad stil Home naljepnica): sjemenka
## sedmice sezone polja + tekst. Poslije „Weekly bloom“ (bilo koja sezona) mint kvačica. Tap →
## oblačić (main_menu). Bez odbrojavanja. Nema sjemenke za sezonu → nevidljiva.

signal tapped

const W := 180.0
const H := 56.0
const RADIUS := 28
const ICON := 40.0
const FONT := 22
const FILL := Color("#FFE8B8")
## Kvačica poslije nagrade: mali mint bedž na donjem desnom uglu ikone (tekst ostaje cijeli).
const CHECK_R := 12.0
const S_THIS_WEEK := "This week"
const S_TIP := "Seed of the week: %s.\nIt drops more often this week.\nMerge one to T3 for %d coins."
const S_DONE := "Weekly bloom done!\nNew seeds next week."
## Oblačić s tri reda stoji duže od „Need N more coins“ (1,6 s).
const TIP_SEC := 4.0
const PlantIcon := preload("res://scripts/ui/home_basket_picker_icon.gd")

var type_id: String = ""
var done: bool = false
var _icon: Control = null
var _check: Control = null


func _ready() -> void:
	name = "WeeklySeedSticker"
	custom_minimum_size = Vector2(W, H)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_icon = PlantIcon.new()
	_icon.name = "SeedIcon"
	add_child(_icon)
	# Poslije add_child: _ready ikone digne najmanju veličinu na 72 (picker), ovdje je 40.
	_icon.set("icon_side", ICON)
	_icon.custom_minimum_size = Vector2(ICON, ICON)
	_icon.size = Vector2(ICON, ICON)
	_icon.position = Vector2(10.0, (H - ICON) * 0.5)
	_check = _Check.new()
	_check.position = Vector2(10.0 + ICON - CHECK_R - 2.0, H - CHECK_R * 2.0 - 6.0)
	add_child(_check)
	gui_input.connect(_on_gui_input)
	apply(type_id, done)


func apply(p_type_id: String, p_done: bool) -> void:
	type_id = p_type_id
	done = p_done
	visible = not type_id.is_empty()
	if _icon != null:
		_icon.set("type_id", type_id)
	if _check != null:
		_check.visible = done
	queue_redraw()


## Tekst oblačića za trenutno stanje (prije / poslije nagrade).
func tip_text() -> String:
	if done:
		return S_DONE
	return S_TIP % [GameState.get_seed_display_name(type_id), WeeklySeedDomain.WEEKLY_BLOOM_COINS]


func _draw() -> void:
	draw_style_box(UiHomeField.sticker(FILL, RADIUS), Rect2(Vector2.ZERO, size))
	var x := 10.0 + ICON + 6.0
	var right := size.x - 12.0
	var tw := UiHomeV3.text_w(900, FONT, S_THIS_WEEK, 0.0, true)
	var tx := x + maxf(0.0, (right - x - tw) * 0.5)
	UiHomeV3.draw_text(self, 900, FONT, S_THIS_WEEK, Vector2(tx, (size.y - FONT) * 0.5), UiHomeField.INK, 0.0, true)


## Kvačica ide preko ikone (dijete se crta poslije roditelja) — zato poseban čvor.
class _Check extends Control:
	func _init() -> void:
		name = "DoneCheck"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(CHECK_R, CHECK_R) * 2.0 + Vector2(4, 4)

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, CHECK_R, UiHomeField.MINT, true, -1.0, true)
		draw_arc(c, CHECK_R, 0.0, TAU, 24, UiHomeField.STICKER_EDGE, 2.0, true)
		var tick := PackedVector2Array([c + Vector2(-6, 0), c + Vector2(-2, 4), c + Vector2(6, -4)])
		draw_polyline(tick, UiHomeField.INK, 3.0, true)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		# Telefon: emulirani miš prati svaki dodir — tap ide samo kroz touch (kao dugme korpe).
		accept_event()
		return
	var pressed := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		pressed = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		pressed = (event as InputEventScreenTouch).pressed
	if not pressed:
		return
	accept_event()
	Sfx.play("ui_tap")
	tapped.emit()

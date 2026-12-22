class_name FieldUpgradesButton
extends Control

## Ulaz u nadogradnje (design_handoff_home_field_v2) — treca plocica iste porodice,
## gore desno. Nosi znak ︽ i mini trake nivoa (Magnet, Loot, Twin Seeds, Auto Merge — Camp v3),
## pa se napredak vidi prije tapa; peach tacka znaci da se nesto moze kupiti sada.
## FIX-TEL-8e: nivoi su tackice (kao 4 tacke u sheetu), tacka „moze" je peach — zlatna je samo raritet 3.
## Tri reda stanu jer je znak podignut (y 20) a redovi su gusci (korak 18 umjesto 20).
## Build 22 (Auto Merge, 4. staza): četiri reda — znak 74 na y 14, tačke 15, korak 19 (zadnji red
## završava na 168 od 180).

signal clicked

const GLYPH_BOX := 74.0
const GLYPH_Y := 14.0
const ROWS := 4
const SEGMENTS := 4
const ROW_Y0 := 96.0
const ROW_STEP := 19.0
const PIP := 15.0
const PIP_GAP := 8.0

var _magnet_level: int = 0
var _loot_level: int = 0
var _twin_level: int = 0
var _auto_level: int = 0
var _dot_on: bool = false
var _glyph: Panel = null
var _dot: Panel = null
var _rows: Array[Array] = []


func _ready() -> void:
	custom_minimum_size = Vector2(UiHomeField.TILE, UiHomeField.TILE)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_stylebox_override("panel", UiHomeField.tile())
	_build()
	gui_input.connect(_on_gui_input)
	set_levels(_magnet_level, _loot_level, _twin_level, _dot_on, _auto_level)


func set_levels(magnet: int, loot: int, twin: int, ready_dot: bool, auto_merge: int = 0) -> void:
	_magnet_level = magnet
	_loot_level = loot
	_twin_level = twin
	_auto_level = auto_merge
	_dot_on = ready_dot
	if _rows.is_empty():
		return
	for r in ROWS:
		var level: int = [_magnet_level, _loot_level, _twin_level, _auto_level][r]
		var segs: Array = _rows[r]
		for i in segs.size():
			var seg: Panel = segs[i]
			seg.add_theme_stylebox_override(
				"panel", _pip_style(i < level)
			)
	if _dot:
		_dot.visible = ready_dot


func is_dot_visible() -> bool:
	return _dot != null and _dot.visible


func _draw() -> void:
	var sb := get_theme_stylebox("panel") as StyleBoxFlat
	if sb:
		draw_style_box(sb, Rect2(Vector2.ZERO, size))


func _build() -> void:
	var glyph_x := (float(UiHomeField.TILE) - GLYPH_BOX) * 0.5
	_glyph = Panel.new()
	_glyph.name = "Glyph"
	_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glyph.add_theme_stylebox_override("panel", UiHomeField.tile_icon(UiHomeField.MINT))
	_glyph.position = Vector2(glyph_x, GLYPH_Y)
	_glyph.size = Vector2(GLYPH_BOX, GLYPH_BOX)
	_glyph.draw.connect(_draw_chevrons.bind(_glyph))
	add_child(_glyph)

	var row_w := SEGMENTS * PIP + (SEGMENTS - 1) * PIP_GAP
	var row_x := (float(UiHomeField.TILE) - float(row_w)) * 0.5
	_rows.clear()
	for r in ROWS:
		var segs: Array = []
		for i in SEGMENTS:
			var seg := Panel.new()
			seg.name = "Seg_%d_%d" % [r, i]
			seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			seg.position = Vector2(
				row_x + i * (PIP + PIP_GAP),
				ROW_Y0 + r * ROW_STEP
			)
			seg.size = Vector2(PIP, PIP)
			add_child(seg)
			segs.append(seg)
		_rows.append(segs)

	_dot = Panel.new()
	_dot.name = "UpgradeDot"
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dot.add_theme_stylebox_override("panel", UiHomeField.corner_dot(UiHomeField.PEACH))
	_dot.size = Vector2(UiHomeField.DOT, UiHomeField.DOT)
	_dot.position = Vector2(UiHomeField.DOT_OFFSET)
	_dot.visible = false
	add_child(_dot)


## Dvostruki chevron nagore — panel se ne oslanja na glyph iz fonta.
func _draw_chevrons(host: Panel) -> void:
	var w := host.size.x
	var cx := w * 0.5
	var half := w * 0.26
	for i in 2:
		var y := w * (0.40 + 0.22 * float(i))
		host.draw_polyline(
			PackedVector2Array([
				Vector2(cx - half, y),
				Vector2(cx, y - half * 0.62),
				Vector2(cx + half, y),
			]),
			UiHomeField.STICKER_EDGE,
			7.0,
			true
		)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		# Telefon: emulirani miš prati svaki dodir — tap ide samo kroz touch.
		accept_event()
		return
	var tapped := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		tapped = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		tapped = (event as InputEventScreenTouch).pressed
	if not tapped:
		return
	accept_event()
	Sfx.play("ui_tap")
	clicked.emit()


## Tačka nivoa: puna = mint s ink rubom, prazna = blijedi krug (isti jezik kao kartica u sheetu).
static func _pip_style(filled: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(int(PIP))
	sb.corner_detail = 8
	sb.anti_aliasing = true
	if filled:
		sb.bg_color = UiHomeField.MINT
		sb.set_border_width_all(2)
		sb.border_color = UiHomeField.STICKER_EDGE
	else:
		sb.bg_color = UiHomeField.SEGMENT_EMPTY
	return sb

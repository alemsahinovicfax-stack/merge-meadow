class_name FieldBasketButton
extends Control

## Korpa u polju sezone (design_handoff_home_field_v2) — plocica 180 x 180 iz iste
## porodice kao Gift iznad nje. Tri stanja: zakljucana (lokot) · prazna (sjeme +
## prsten paznje, jedini loop na ekranu) · izabrano (portret + "+20%", FIX-TEL-9g).
## Build 22 P7: tacka (NotifyDot) kad picker nudi vrjednije sjeme koje jos nisi vidio.

const BASKET_VISUAL := preload("res://scripts/ui/home_basket_visual.gd")
const LABEL_PX := 44
const LABEL_MIN_PX := 30
const PILL_AIR := 12.0

signal clicked

var _state: String = "locked"
var _ring: Panel = null
var _frame: Panel = null
var _well: Panel = null
var _visual: Control = null
var _lock: TextureRect = null
var _pill: PanelContainer = null
var _label: Label = null
var _attention: Tween = null
var _dot: NotifyDot = null
## Build 24 · K10: znak rijetkosti izabrane vrste (gornji lijevi ugao okvira crteža).
var _rarity_mark: RarityMark = null


func _ready() -> void:
	custom_minimum_size = Vector2(UiHomeField.TILE, UiHomeField.TILE)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_build()
	gui_input.connect(_on_gui_input)
	apply_state(_state, "")


## state: locked | empty | chosen
func apply_state(state: String, type_id: String) -> void:
	_state = state
	if _frame == null:
		return
	add_theme_stylebox_override(
		"panel", UiHomeField.tile("locked" if state == "locked" else "normal")
	)
	var locked := state == "locked"
	_frame.add_theme_stylebox_override("panel", _frame_style(state, type_id))
	_well.visible = not locked
	_visual.visible = not locked
	_lock.visible = locked
	if not locked:
		_visual.call("set_loadout_type", type_id if state == "chosen" else "")
	if _rarity_mark != null:
		_rarity_mark.visible = state == "chosen"
		if state == "chosen":
			_rarity_mark.rarity = GameState.get_seed_rarity(type_id)
	var chosen := state == "chosen"
	_pill.visible = chosen
	_label.text = UiHomeField.basket_label(state)
	_fit_label(chosen)
	_label.add_theme_color_override(
		"font_color", UiHomeField.INK_SOFT if locked else UiHomeField.INK
	)
	_set_attention(state == "empty")
	queue_redraw()


## FIX-TEL-8e · okvir crteža: izabrano = podloga boje RARITETA vrste (UiPalette) s ink rubom;
## prazno = neutralni krem; zaključano = sivo. Nema više zlatnog okvira ni tamnog bunara za sve.
func _frame_style(state: String, type_id: String) -> StyleBoxFlat:
	var radius := 18
	match state:
		"locked":
			return UiHomeField.art_frame_locked(UiHomeField.TILE_ICON)
		"chosen":
			return UiPalette.rarity_frame_style(GameState.get_seed_rarity(type_id), radius, 3, true)
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiPalette.TIER_FRAME_BG
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(3)
	sb.border_color = UiHomeField.STICKER_EDGE
	sb.corner_detail = 12
	sb.anti_aliasing = true
	return sb


func get_state() -> String:
	return _state


## FIX-TEL-9g · „+20%" je širi od starog „×2": u piluli se font smanji da ostane bar 12 px zraka
## sa svake strane (44 → ~38); van pilule („Choose" / „Basket") ostaje 44.
func _fit_label(in_pill: bool) -> void:
	var px := LABEL_PX
	if in_pill:
		var max_w := _pill.size.x - PILL_AIR * 2.0
		var font := _label.get_theme_font("font")
		while px > LABEL_MIN_PX and font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > max_w:
			px -= 2
	_label.add_theme_font_size_override("font_size", px)


func label_font_px() -> int:
	return _label.get_theme_font_size("font_size") if _label != null else 0


func is_attention_running() -> bool:
	return _attention != null and _attention.is_running()


func stop_attention() -> void:
	_set_attention(false)


func shake() -> void:
	if not UiMotion.fx():
		return
	pivot_offset = size * 0.5
	var t := create_tween()
	t.tween_property(self, "position:x", position.x - 10.0, 0.05)
	t.tween_property(self, "position:x", position.x + 10.0, 0.08)
	t.tween_property(self, "position:x", position.x, 0.05)


func _draw() -> void:
	var sb := get_theme_stylebox("panel") as StyleBoxFlat
	if sb:
		draw_style_box(sb, Rect2(Vector2.ZERO, size))


func _build() -> void:
	_ring = Panel.new()
	_ring.name = "AttentionRing"
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.add_theme_stylebox_override("panel", UiHomeField.attention_ring())
	_ring.size = Vector2(UiHomeField.TILE, UiHomeField.TILE)
	_ring.visible = false
	add_child(_ring)

	var frame_side := float(UiHomeField.TILE_ICON)
	var frame_x := (float(UiHomeField.TILE) - frame_side) * 0.5
	_frame = Panel.new()
	_frame.name = "Frame"
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.position = Vector2(frame_x, 17.0)
	_frame.size = Vector2(frame_side, frame_side)
	add_child(_frame)

	var inset := 7.0
	_well = Panel.new()
	_well.name = "Well"
	_well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# FIX-TEL-8e: bunar je proziran — boju nosi okvir (raritet izabrane vrste / neutralno).
	_well.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_well.position = Vector2(inset, inset)
	_well.size = Vector2(frame_side - inset * 2.0, frame_side - inset * 2.0)
	_frame.add_child(_well)

	_visual = BASKET_VISUAL.new()
	_visual.name = "BasketVisual"
	_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.position = Vector2.ZERO
	_visual.size = _well.size
	_well.add_child(_visual)

	_lock = TextureRect.new()
	_lock.name = "LockIcon"
	_lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lock.texture = UiAssets.get_chrome_icon("icon_lock")
	_lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_lock.size = Vector2(44, 44)
	_lock.position = (Vector2(frame_side, frame_side) - _lock.size) * 0.5
	_frame.add_child(_lock)

	_rarity_mark = RarityMark.attach(_frame, 1, UiPalette.RARITY_MARK_SMALL)
	_rarity_mark.visible = false

	_pill = PanelContainer.new()
	_pill.name = "BonusPill"
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill.add_theme_stylebox_override("panel", UiHomeField.bonus_pill())
	_pill.position = Vector2(24.0, 111.0)
	_pill.size = Vector2(float(UiHomeField.TILE) - 48.0, 52.0)
	add_child(_pill)

	_label = Label.new()
	_label.name = "Label"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.position = Vector2(0.0, 111.0)
	_label.size = Vector2(UiHomeField.TILE, 52.0)
	_label.add_theme_font_override("font", UiStage.font(900, LABEL_PX))
	_label.add_theme_font_size_override("font_size", LABEL_PX)
	add_child(_label)

	_dot = NotifyDot.attach(self, float(UiHomeField.TILE_RADIUS))
	_dot.name = "BasketDot"


func set_dot(on: bool) -> void:
	if _dot != null:
		_dot.set_on(on)


func is_dot_visible() -> bool:
	return _dot != null and _dot.visible


func notify_dot() -> NotifyDot:
	return _dot


func _set_attention(on: bool) -> void:
	if _ring == null:
		return
	if not on:
		if _attention:
			_attention.kill()
			_attention = null
		_ring.visible = false
		_ring.scale = Vector2.ONE
		_ring.modulate.a = 0.0
		return
	if _attention and _attention.is_running():
		return
	_ring.visible = true
	# FIX-TEL-6b: Reduce motion — prsten oko prazne korpe stoji, ne pulsira.
	if not UiMotion.idle_loops():
		_ring.scale = Vector2.ONE
		_ring.modulate.a = 0.7
		return
	_attention = UiHomeField.tween_attention(_ring)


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

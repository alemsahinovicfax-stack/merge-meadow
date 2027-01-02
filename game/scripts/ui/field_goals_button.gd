extends Control

## Build 23 · G1 Daily Goals: pločica „Goals" na Home polju, lijevo ispod Gifta (UiHomeField.GOALS_RECT).
## Ista porodica kao Gift / Boosts / Basket / Looks: krem naljepnica 180, rub 3, tvrda sjena 8.
## Peach znak s tri reda (kvačica + crta), ispod tri tačkice napretka (puna mint = zadatak gotov)
## i natpis „Goals". Tačka (NotifyDot, ista u cijeloj igri) dok nagrada čeka tap.
## Bez class_name (preload u main_menu): nova globalna klasa traži osvježen keš klasa.
## Plan: docs/06-production/build-23/daily-goals.md.

signal clicked

const S_LABEL := "Goals"
const GLYPH_BOX := 74.0
const GLYPH_Y := 16.0
const PIPS := 3
const PIP := 20.0
const PIP_GAP := 12.0
const PIP_Y := 100.0
const LABEL_Y := 130.0
const LABEL_PX := 38
## Pločica sama pogleda stanje jednom u sekundi (ponoć, zadatak završen na drugoj stranici).
const POLL_SEC := 1.0

var _done: int = 0
var _dot_on: bool = false
var _pressed: bool = false
var _dot: NotifyDot = null
var _poll_t: float = 0.0


func _ready() -> void:
	name = "GoalsButton"
	custom_minimum_size = Vector2(UiHomeField.TILE, UiHomeField.TILE)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_dot = NotifyDot.attach(self, float(UiHomeField.TILE_RADIUS))
	_dot.name = "GoalsDot"
	set_process(is_visible_in_tree())
	refresh()


## Stanje iz GameState (gotovi zadaci, ima li nagrade za tap).
func refresh() -> void:
	# Prvo nagrada: has_daily_goal_reward otkotrlja novi dan (ponoć), pa tek onda brojimo tačkice.
	var ready := GameState.has_daily_goal_reward()
	set_state(GameState.daily_goals.done_count() if GameState.daily_goals_active() else 0, ready)


func set_state(done: int, dot_on: bool) -> void:
	done = clampi(done, 0, PIPS)
	if done != _done:
		_done = done
		queue_redraw()
	_dot_on = dot_on
	if _dot != null:
		_dot.set_on(dot_on)


func done_count() -> int:
	return _done


func is_dot_visible() -> bool:
	return _dot_on


func notify_dot() -> NotifyDot:
	return _dot


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE:
		set_process(is_inside_tree() and is_visible_in_tree())


func _process(delta: float) -> void:
	_poll_t += delta
	if _poll_t < POLL_SEC:
		return
	_poll_t = 0.0
	refresh()


func _draw() -> void:
	var tile := UiHomeField.tile()
	if _pressed:
		tile = UiHomeField.pressed_sticker(tile)
	draw_style_box(tile, Rect2(Vector2.ZERO, size))
	var glyph := Rect2((size.x - GLYPH_BOX) * 0.5, GLYPH_Y, GLYPH_BOX, GLYPH_BOX)
	draw_style_box(UiHomeField.tile_icon(UiHomeField.PEACH), glyph)
	_draw_checklist(glyph)
	var row_w := PIPS * PIP + (PIPS - 1) * PIP_GAP
	var x0 := (size.x - row_w) * 0.5
	for i in PIPS:
		var c := Vector2(x0 + PIP * 0.5 + i * (PIP + PIP_GAP), PIP_Y + PIP * 0.5)
		if i < _done:
			draw_circle(c, PIP * 0.5, UiHomeField.STICKER_EDGE)
			draw_circle(c, PIP * 0.5 - 2.0, UiHomeField.MINT)
		else:
			draw_circle(c, PIP * 0.5, UiHomeField.SEGMENT_EMPTY)
	var f := UiStage.font(900, LABEL_PX)
	UiStage.draw_text_centered(self, f, LABEL_PX, S_LABEL, Rect2(0.0, LABEL_Y, size.x, 38.0), UiHomeField.STICKER_EDGE)


## Znak: tri reda — mala kvačica lijevo i crta desno (lista zadataka), ink na peach.
func _draw_checklist(g: Rect2) -> void:
	var ink := UiHomeField.STICKER_EDGE
	for i in 3:
		var y := g.position.y + g.size.y * (0.27 + 0.23 * float(i))
		var x := g.position.x + g.size.x * 0.2
		draw_polyline(PackedVector2Array([
			Vector2(x, y), Vector2(x + 6.0, y + 6.0), Vector2(x + 16.0, y - 6.0)
		]), ink, 5.0, true)
		draw_line(Vector2(x + 26.0, y), Vector2(g.end.x - g.size.x * 0.18, y), ink, 6.0, true)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		# Telefon: emulirani miš prati svaki dodir — tap ide samo kroz touch.
		accept_event()
		return
	var pressed := false
	var released := false
	var pos := Vector2.ZERO
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		pressed = mb.pressed
		released = not mb.pressed
		pos = mb.position
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		pressed = st.pressed
		released = not st.pressed
		pos = st.position
	else:
		return
	accept_event()
	if pressed:
		_pressed = true
		queue_redraw()
		return
	if released:
		var was := _pressed
		_pressed = false
		queue_redraw()
		if was and Rect2(Vector2.ZERO, size).has_point(pos):
			Sfx.play("ui_tap")
			clicked.emit()

class_name HubPressable
extends Control

## Klik-zona hub chromea (tab, Settings) — isti input obrazac kao UiClickButton
## (BaseButton lomi klik na desktopu, greske-katalog #5): touch klikne na pritisak, miš na otpuštanje.
## Podklasa crta stanje u _apply_state().
##
## Redizajn (O2, plan-ugradnje § 6.2): `action_on_release = true` — radnja ide na PUŠTANJE i van
## skrol liste, kao u kitu. Zvuk van liste ide na pritisak (odmah, kao do sada), u skrol listi na
## puštanje (pritisak može postati skrol). Prst koji sklizne s dugmeta, povuče dalje od TAP_SLOP ili
## pokrene swipe huba ne okida radnju. Podrazumijevano je `false`: ostatak huba radi kao prije.

signal clicked

## Zvuk tapa (AudioManager id); "" = bez — dugme čija radnja pušta svoj zvuk (kupovina, Play).
var tap_sfx: String = "ui_tap"
## O2: radnja na puštanje i van skrol liste (novi ekrani redizajna). Postaviti prije ili poslije
## _ready — ne mijenja ponašanje u skrol listi (tamo je radnja i do sada na puštanje).
var action_on_release: bool = false

var disabled: bool = false:
	set(value):
		disabled = value
		if disabled:
			_pressing = false
			_touch_down = false
			_sound_done = false
			_track_input(false)
		mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
		_apply_state()

const DRAG_SCROLL := preload("res://scripts/ui/drag_scroll.gd")

var _pressing: bool = false
## Dugme u ScrollContaineru: dodir prolazi do skrola, tap tek na puštanje (DragScroll.in_scroll).
var _in_scroll: bool = false
var _touch_travel: float = 0.0
## Prst je dolje na dugmetu u skrolu. Odvojeno od _pressing: mouse_exited (raspored se
## pomjeri, emulirani miš) gasi _pressing usred dodira, a tap se ne smije izgubiti.
var _touch_down: bool = false
## action_on_release: zvuk je već pušten na pritisak (radnja na puštanje ga ne ponavlja).
var _sound_done: bool = false
## action_on_release: gdje je prst pao (globalno) — _input prati pomak i kad GUI ne vidi drag
## (swipe huba ga pojede u svom _input).
var _press_global: Vector2 = Vector2.ZERO


func _ready() -> void:
	_in_scroll = DRAG_SCROLL.in_scroll(self)
	mouse_filter = Control.MOUSE_FILTER_PASS if _in_scroll else Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE
	gui_input.connect(_on_gui_input)
	mouse_exited.connect(_on_mouse_exited)
	set_process_input(false)


func is_pressing() -> bool:
	return _pressing


func _apply_state() -> void:
	pass


func _set_pressing(on: bool) -> void:
	if _pressing == on:
		return
	_pressing = on
	_apply_state()


func _on_gui_input(event: InputEvent) -> void:
	if disabled or SceneRouter.is_input_blocked():
		if event is InputEventMouseButton or (event is InputEventScreenTouch and not _in_scroll):
			accept_event()
		return
	if action_on_release:
		_on_gui_input_release(event)
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		# Telefon (emulate_mouse_from_touch): emulirani miš stiže prije touch-a — klik ide samo kroz touch.
		if mouse.device == InputEvent.DEVICE_ID_EMULATION:
			accept_event()
			return
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			_set_pressing(true)
		else:
			var was_pressing := _pressing
			_set_pressing(false)
			if was_pressing:
				_emit_clicked()
		accept_event()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if _in_scroll:
			# Bez accept_event: isti dodir mora stići do ScrollContainera.
			if touch.pressed:
				_touch_travel = 0.0
				_touch_down = true
				_set_pressing(true)
			else:
				var was_down := _touch_down
				_touch_down = false
				_set_pressing(false)
				if was_down:
					_emit_clicked()
			return
		if touch.pressed:
			_set_pressing(true)
			_emit_clicked()
		else:
			_set_pressing(false)
		accept_event()
	elif event is InputEventScreenDrag and _in_scroll and _touch_down:
		_touch_travel += (event as InputEventScreenDrag).relative.length()
		if _touch_travel > DRAG_SCROLL.TAP_SLOP:
			cancel_press()


## O2 (action_on_release): pritisak = stanje (+ zvuk van liste), puštanje na dugmetu = radnja.
func _on_gui_input_release(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.device == InputEvent.DEVICE_ID_EMULATION:
			accept_event()
			return
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			_sound_done = false
			_set_pressing(true)
			if not _in_scroll:
				_play_press_sound()
		else:
			var was_pressing := _pressing
			_set_pressing(false)
			if was_pressing and _release_inside(mouse.position):
				_emit_clicked()
			_sound_done = false
		accept_event()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.index != 0:
			return
		if touch.pressed:
			_touch_travel = 0.0
			_touch_down = true
			_sound_done = false
			_press_global = get_global_transform_with_canvas() * touch.position
			_set_pressing(true)
			_track_input(true)
			if not _in_scroll:
				_play_press_sound()
		else:
			var was_down := _touch_down
			_touch_down = false
			_track_input(false)
			_set_pressing(false)
			if was_down and _release_inside(touch.position):
				_emit_clicked()
			_sound_done = false
		# U skrol listi bez accept_event: isti dodir mora stići do ScrollContainera.
		if not _in_scroll:
			accept_event()
	elif event is InputEventScreenDrag and _touch_down:
		_touch_travel += (event as InputEventScreenDrag).relative.length()
		if _touch_travel > DRAG_SCROLL.TAP_SLOP:
			cancel_press()


## Puštanje se broji samo na dugmetu (uz TAP_SLOP tolerancije za prst).
func _release_inside(local_pos: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).grow(DRAG_SCROLL.TAP_SLOP).has_point(local_pos)


## action_on_release: _input radi samo dok je prst dolje (stotine dugmadi ne plaćaju ništa).
func _track_input(on: bool) -> void:
	if is_processing_input() != on:
		set_process_input(on)


## action_on_release: GUI ne vidi drag i puštanje kad ih swipe huba (SwipePager._input) pojede.
## Dugme je dublje u stablu od pagera, pa _input vidi pomak prije njega i odustane na vrijeme.
func _input(event: InputEvent) -> void:
	if not _touch_down:
		_track_input(false)
		return
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == 0 and drag.position.distance_to(_press_global) > DRAG_SCROLL.TAP_SLOP:
			cancel_press()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.index == 0 and not touch.pressed:
			# GUI dobija puštanje odmah poslije _input; ako ga je neko pojeo, dugme ne ostane dolje.
			_drop_stale_press.call_deferred()


func _drop_stale_press() -> void:
	if _touch_down:
		cancel_press()


func _on_mouse_exited() -> void:
	_set_pressing(false)


## TouchScroller: gesta je postala skrol — dugme pod prstom ne klikne.
func cancel_press() -> void:
	_touch_down = false
	_sound_done = false
	_track_input(false)
	_set_pressing(false)


## Podklasa može birati zvuk po stanju (ShopBuyButton).
func _tap_sound() -> String:
	return tap_sfx


func _play_press_sound() -> void:
	var s := _tap_sound()
	if not s.is_empty():
		Sfx.play(s)
	_sound_done = true


## Radnja dugmeta. Zvuk ide ovdje, osim ako ga je action_on_release već pustio na pritisak.
## Podklasa koja prepiše ovu funkciju zove super() za zvuk i signal.
func _emit_clicked() -> void:
	if not _sound_done:
		var s := _tap_sound()
		if not s.is_empty():
			Sfx.play(s)
	_sound_done = false
	clicked.emit()

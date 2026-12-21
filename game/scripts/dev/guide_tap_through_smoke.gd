extends SceneTree

## Build 21 (10h T5): korak vodiča s gestom „tap" i ciljem — dodir u reflektoru prolazi do dugmeta
## ispod (Play, cvijet, tab) i završi korak; dodir van reflektora ne radi ništa. Mišem i prstom
## (InputEventScreenTouch). Ranije je ruka pokazivala tap, a overlay ga je progutao.
## Pokretanje: godot --headless --path game -s res://scripts/dev/guide_tap_through_smoke.gd

const BTN := Rect2(300, 700, 360, 160)

var _failed := false
## Guide / GuideOverlay preko load(): ime klase bi vuklo PopupButton → SceneRouter prije autoloada.
var _guide: GDScript
var _overlay: GDScript
var _presses := 0


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("guide_tap_through_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _click(pos: Vector2, touch: bool) -> void:
	for pressed in [true, false]:
		var ev: InputEvent
		if touch:
			var t := InputEventScreenTouch.new()
			t.position = pos
			t.pressed = pressed
			ev = t
		else:
			var m := InputEventMouseButton.new()
			m.position = pos
			m.global_position = pos
			m.button_index = MOUSE_BUTTON_LEFT
			m.pressed = pressed
			ev = m
		root.push_input(ev)
		await _frames(2)
	await _frames(2)


func _lesson(host: Node, id: String, last: bool, btn: Button) -> Object:
	var steps: Array = []
	if not last:
		steps.append({"title": "First", "text": "Tap the button.", "target": func() -> Rect2: return _guide.call("rect_of", btn),
			"gesture": "tap"})
		steps.append({"title": "Then", "text": "Read this."})
	else:
		steps.append({"title": "Read", "text": "Read this first."})
		steps.append({"title": "Play", "text": "Tap the button.", "target": func() -> Rect2: return _guide.call("rect_of", btn),
			"gesture": "tap"})
	var o: Object = _overlay.call("start", host, id, steps)
	await _frames(3)
	return o


func _run() -> void:
	root.size = Vector2i(1080, 1920)
	_guide = load("res://scripts/ui/guide/guide.gd")
	_overlay = load("res://scripts/ui/guide/guide_overlay.gd")
	var gs: Node = root.get_node("GameState")
	var host := Control.new()
	host.name = "Host"
	host.size = Vector2(1080, 1920)
	root.add_child(host)
	var btn := Button.new()
	btn.name = "Target"
	btn.position = BTN.position
	btn.size = BTN.size
	host.add_child(btn)
	btn.pressed.connect(func() -> void: _presses += 1)
	await _frames(3)
	var centre := BTN.get_center()

	for touch in [false, true]:
		var how := "touch" if touch else "mouse"
		if touch:
			# Prst: GUI prima dodir i bez emulacije miša (kao na telefonu, gdje dugmad slušaju touch).
			ProjectSettings.set_setting("input_devices/pointing/emulate_mouse_from_touch", true)
		(gs.get("tutorial") as Object).call("guide_reset")
		# a) tap van reflektora: ništa (overlay ga drži, dugme ne radi).
		var o: Object = await _lesson(host, "t_last_" + how, true, btn)
		o.call("press_next")
		await _frames(3)
		if not bool(o.call("tap_through")):
			_fail("%s: tap step with a target should be tap-through" % how)
		var p0 := _presses
		await _click(Vector2(100, 1700), touch)
		if _presses != p0 or not bool(o.call("is_running")):
			_fail("%s: a tap outside the spotlight must do nothing" % how)
		# b) tap u reflektoru na zadnjem koraku: dugme radi i lekcija je gotova (viđena).
		await _click(centre, touch)
		if _presses != p0 + 1:
			_fail("%s: the button under the spotlight should get the tap (presses %d → %d)" % [how, p0, _presses])
		if is_instance_valid(o) and bool(o.call("is_running")):
			_fail("%s: tapping the target on the last step should finish the lesson" % how)
		if bool(gs.call("guide_should_show", "t_last_" + how)):
			_fail("%s: the lesson should be marked seen" % how)
		await _frames(2)
		# c) tap korak usred lekcije: dugme radi, lekcija ide na sljedeći korak.
		o = await _lesson(host, "t_mid_" + how, false, btn)
		var p1 := _presses
		await _click(centre, touch)
		if _presses != p1 + 1 or not bool(o.call("is_running")) or int(o.get("step_i")) != 1:
			_fail("%s: mid-lesson tap step → button tapped and next step (presses %d, step %d)" % [
				how, _presses - p1, int(o.get("step_i"))])
		# Sljedeći korak nema cilj: overlay opet drži cijeli ekran.
		var p2 := _presses
		await _click(centre, touch)
		if _presses != p2:
			_fail("%s: a step without a tap target must block the button" % how)
		o.call("skip")
		await _frames(3)

	if _failed:
		print("guide_tap_through_smoke FAILED")
		quit(1)
		return
	print("guide_tap_through_smoke OK")
	quit(0)

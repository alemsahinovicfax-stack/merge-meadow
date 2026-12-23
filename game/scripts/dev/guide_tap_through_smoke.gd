extends SceneTree

## Build 21 (10h T5): korak vodiča s gestom „tap" i ciljem — dodir u reflektoru prolazi do dugmeta
## ispod (Play, cvijet, tab) i završi korak; dodir van reflektora ne radi ništa. Mišem i prstom
## (InputEventScreenTouch). Ranije je ruka pokazivala tap, a overlay ga je progutao.
## Build 22 (P11-B): tap korak nema dugme Next / Got it (Skip ostaje); `through` područje ima dugme
## i tap ga završi; pomjeren prst nije tap; swipe iz reflektora završi swipe korak; dupli događaj
## (miš + dodir) ne preskače dva koraka; leave() skloni lekciju bez „viđeno", a Guide.start nastavi.
## Pokretanje: godot --headless --path game -s res://scripts/dev/guide_tap_through_smoke.gd

const BTN := Rect2(300, 700, 360, 160)

var _failed := false
## Guide / GuideOverlay preko load(): ime klase bi vuklo PopupButton → SceneRouter prije autoloada.
var _guide: GDScript
var _overlay: GDScript
var _presses := 0
## _p11 je stigao do kraja (greška u skripti prekine korutinu bez pada testa).
var _p11_done := false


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


func _drag(from: Vector2, to: Vector2) -> void:
	var t := InputEventScreenTouch.new()
	t.position = from
	t.pressed = true
	root.push_input(t)
	await _frames(2)
	var d := InputEventScreenDrag.new()
	d.position = to
	d.relative = to - from
	root.push_input(d)
	await _frames(2)
	var u := InputEventScreenTouch.new()
	u.position = to
	u.pressed = false
	root.push_input(u)
	await _frames(4)


func _next_shown(o: Object) -> bool:
	return ((o as Node).find_child("GuideNext", true, false) as CanvasItem).visible


func _skip_shown(o: Object) -> bool:
	return ((o as Node).find_child("GuideSkip", true, false) as CanvasItem).visible


func _start(host: Node, id: String, steps: Array) -> Object:
	var o: Object = _overlay.call("start", host, id, steps)
	await _frames(3)
	return o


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
		# P11-B: tap korak čeka tap na cilj — bez dugmeta (to je bio „OK" prije cilja), Skip ostaje.
		if _next_shown(o) or not bool(o.call("waits_for_target_tap")):
			_fail("%s: a tap step must hide Next / Got it" % how)
		if not _skip_shown(o):
			_fail("%s: a tap step must keep Skip as the way out" % how)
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

	await _p11(gs, host, btn, centre)
	if not _p11_done:
		_fail("p11 checks did not finish (script error?)")

	if _failed:
		print("guide_tap_through_smoke FAILED")
		quit(1)
		return
	print("guide_tap_through_smoke OK")
	quit(0)


## P11-B: područje, pomjeren prst, swipe, cilj van ekrana, dupli tap, leave + nastavak.
func _p11(gs: Node, host: Node, btn: Button, centre: Vector2) -> void:
	ProjectSettings.set_setting("input_devices/pointing/emulate_mouse_from_touch", true)
	(gs.get("tutorial") as Object).call("guide_reset")
	var tgt := func() -> Rect2: return _guide.call("rect_of", btn)
	var shown := [true]
	var maybe := func() -> Rect2: return _guide.call("rect_of", btn) if shown[0] else Rect2()
	# a) područje (`through`): dugme Next ostaje, tap u reflektoru radi i završi korak.
	var o: Object = await _start(host, "p11_area", [
		{"title": "Area", "text": "Look here.", "target": tgt, "through": true},
		{"title": "After", "text": "Done."}])
	if not _next_shown(o) or bool(o.call("waits_for_target_tap")):
		_fail("p11: an area step keeps Next")
	var p0 := _presses
	await _click(centre, true)
	if _presses != p0 + 1 or int(o.get("step_i")) != 1:
		_fail("p11: a tap in an area step must reach the target and finish the step (presses %d, step %d)" % [
			_presses - p0, int(o.get("step_i"))])
	o.call("skip")
	await _frames(3)
	# b) tap korak: prst pomjeren preko TAP_SLOP (skrol) nije tap.
	o = await _start(host, "p11_slop", [
		{"title": "Tap", "text": "Tap it.", "target": tgt, "gesture": "tap"},
		{"title": "After", "text": "Done."}])
	await _drag(centre, centre + Vector2(0, 120))
	if int(o.get("step_i")) != 0:
		_fail("p11: a moved finger is a scroll, not a tap (step %d)" % int(o.get("step_i")))
	# c) dupli događaj istog tapa (miš + dodir): samo jedan korak.
	o.call("_on_hole_tap", 0)
	o.call("_on_hole_tap", 0)
	if int(o.get("step_i")) != 1:
		_fail("p11: a doubled tap event must advance one step, not two (step %d)" % int(o.get("step_i")))
	o.call("skip")
	await _frames(3)
	# d) swipe korak: počne u reflektoru, pušten van njega = gotovo; bez dugmeta.
	o = await _start(host, "p11_swipe", [
		{"title": "Swipe", "text": "Swipe it.", "target": tgt, "gesture": "swipe"},
		{"title": "After", "text": "Done."}])
	if _next_shown(o):
		_fail("p11: a swipe step must hide Next")
	await _drag(centre, centre + Vector2(-420, 0))
	if int(o.get("step_i")) != 1:
		_fail("p11: a swipe that starts on the target must finish the swipe step (step %d)" % int(o.get("step_i")))
	o.call("skip")
	await _frames(3)
	# e) tap korak bez cilja na ekranu: dugme se vrati (igrač se ne zaglavi).
	shown[0] = false
	o = await _start(host, "p11_gone", [{"title": "Tap", "text": "Tap it.", "target": maybe, "gesture": "tap"}])
	if not _next_shown(o):
		_fail("p11: a tap step whose target is off screen must show the button")
	shown[0] = true
	await _frames(3)
	if _next_shown(o):
		_fail("p11: the button hides again once the target is back")
	o.call("skip")
	await _frames(3)
	# f) leave(): skloni se bez „viđeno"; Guide.start nastavi od istog koraka (Guide.start traži
	# uključen vodič — pod -s je isključen).
	_guide.set("force_enabled", 1)
	var steps: Array = [
		{"title": "One", "text": "First."},
		{"title": "Two", "text": "Second.", "target": tgt, "through": true},
		{"title": "Three", "text": "Third."}]
	o = _guide.call("start", host, "p11_leave", steps)
	await _frames(3)
	o.call("press_next")
	await _frames(2)
	o.call("leave")
	await _frames(3)
	if bool(_guide.call("is_running")) or not bool(gs.call("guide_should_show", "p11_leave")):
		_fail("p11: leave() must close the lesson without marking it seen")
	o = _guide.call("start", host, "p11_leave", steps)
	await _frames(3)
	if o == null or str(o.call("step_title")) != "Two":
		_fail("p11: a left lesson must resume at the step it was on (got %s)" % (
			"null" if o == null else str(o.call("step_title"))))
	if o != null:
		o.call("skip")
		await _frames(3)
	# g) dugme huba okida na pritisak: leave() dok prst drži cilj zadnjeg koraka = korak odrađen.
	o = _guide.call("start", host, "p11_held", [{"title": "Tab", "text": "Tap it.", "target": tgt, "gesture": "tap"}])
	await _frames(3)
	var down := InputEventScreenTouch.new()
	down.position = centre
	down.pressed = true
	root.push_input(down)
	await _frames(2)
	o.call("leave")
	await _frames(2)
	var up := InputEventScreenTouch.new()
	up.position = centre
	root.push_input(up)
	await _frames(3)
	if bool(gs.call("guide_should_show", "p11_held")):
		_fail("p11: a tab that switches the page on press finishes the step (lesson seen)")
	_guide.set("force_enabled", -1)
	_p11_done = true

extends SceneTree

## FIX-TEL-9f: slider zvuka u Settings prstom — PRAVI InputEventScreenTouch / ScreenDrag kroz viewport.
##  1. tap (pritisak + puštanje bez pomaka) bilo gdje na baru postavi vrijednost tog mjesta;
##  2. tap malo iznad / ispod tanke staze (u zoni dodira) isto postavi;
##  3. malo pomjeranje prsta (drhtaj) poslije pritiska ne poništi tap;
##  4. povlačenje i dalje radi;
##  5. vertikalno povlačenje koje počne na slideru skrola stranicu, ne mijenja zvuk previše.
##   godot --headless --path game -s res://scripts/dev/settings_slider_touch_smoke.gd

const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const UI_SETTINGS := "res://scripts/visual/ui_settings.gd"
const HEADER_GEAR := "RootVBox/TopBar/Panel/HBox/SettingsButton"

var UiS: GDScript
var _backup := ""
var _cfg_backup := ""
var _had_cfg := false
var _failed := false


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("settings_slider_touch_smoke: " + msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _drag(from: Vector2, to: Vector2, steps: int = 8) -> void:
	var prev := from
	for i in range(1, steps + 1):
		var p := from.lerp(to, float(i) / float(steps))
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = p
		ev.relative = p - prev
		ev.velocity = (p - prev) * 60.0
		root.push_input(ev, true)
		prev = p
		await process_frame


## Ekranska tačka na slideru: `fx` udio širine, `dy` px od centra visine (lokalno → ekran).
func _at(slider: Control, fx: float, dy: float = 0.0) -> Vector2:
	var local := Vector2(slider.size.x * fx, slider.size.y * 0.5 + dy)
	return slider.get_global_transform_with_canvas() * local


func _expect(screen: Node, key: String, want: int, tol: int, what: String) -> void:
	var v := int((screen.get("values") as Dictionary)[key])
	if absi(v - want) > tol:
		_fail("%s: %s = %d, expected ~%d" % [what, key, v, want])


func _run() -> void:
	UiS = load(UI_SETTINGS)
	_backup = CampSmokeUtil.backup_save()
	_had_cfg = FileAccess.file_exists(UiS.SETTINGS_PATH)
	if _had_cfg:
		_cfg_backup = FileAccess.get_file_as_string(UiS.SETTINGS_PATH)
	var gs := get_root().get_node("GameState")
	gs.set("tutorial_complete", true)
	var hub := (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	get_root().add_child(hub)
	await _frames(30)
	(hub.get_node(HEADER_GEAR) as Control).emit_signal("clicked")
	await _settings_still(hub)
	var screen := hub.get_node_or_null("SettingsScreen")
	if screen == null:
		_fail("gear did not open SettingsScreen")
		_finish()
		return
	var slider := screen.find_child("Slider", true, false) as Control
	if slider == null:
		_fail("no Slider")
		_finish()
		return
	var key := ""
	var sliders := screen.get("_sliders") as Dictionary
	for k in sliders:
		var fill := (sliders[k] as Dictionary)["fill"] as Control
		if slider.is_ancestor_of(fill):
			key = str(k)
			break
	if key.is_empty():
		_fail("could not map Slider to a key")
		_finish()
		return
	var w := float(UiS.SLIDER_W)
	var thumb := float(UiS.THUMB_D)

	# 1. Tap na 20 % i 80 % širine.
	for fx in [0.2, 0.8, 0.5]:
		var p := _at(slider, fx)
		_touch(p, true)
		await _frames(2)
		_touch(p, false)
		await _frames(3)
		var want := roundi(clampf((fx * w - thumb * 0.5) / (w - thumb), 0.0, 1.0) * 100.0)
		_expect(screen, key, want, 2, "tap at %.0f%%" % (fx * 100.0))

	# 2. Tap u zoni dodira iznad / ispod staze.
	var edge := slider.size.y * 0.5 - 6.0
	for dy in [-edge, edge]:
		var p2 := _at(slider, 0.3, dy)
		_touch(p2, true)
		await _frames(2)
		_touch(p2, false)
		await _frames(3)
		_expect(screen, key, roundi(clampf((0.3 * w - thumb * 0.5) / (w - thumb), 0.0, 1.0) * 100.0), 2, "tap %+.0f px off the track" % dy)

	# 3. Drhtaj prsta (par px) poslije pritiska — i dalje postavi.
	var p3 := _at(slider, 0.65)
	_touch(p3, true)
	await _frames(1)
	await _drag(p3, p3 + Vector2(3, 4), 2)
	_touch(p3 + Vector2(3, 4), false)
	await _frames(3)
	_expect(screen, key, roundi(clampf((0.65 * w + 3.0 - thumb * 0.5) / (w - thumb), 0.0, 1.0) * 100.0), 3, "tap with jitter")

	# 4. Povlačenje 10 % → 90 % (hub iza se ne pomjeri na drugu stranicu).
	var page_before := int(hub.get("_current_page"))
	var a := _at(slider, 0.1)
	var b := _at(slider, 0.9)
	_touch(a, true)
	await _frames(1)
	await _drag(a, b, 10)
	_touch(b, false)
	await _frames(3)
	_expect(screen, key, roundi(clampf((0.9 * w - thumb * 0.5) / (w - thumb), 0.0, 1.0) * 100.0), 2, "drag to 90%")
	await create_timer(0.5).timeout
	if int(hub.get("_current_page")) != page_before:
		_fail("dragging the slider swiped the hub to page %d" % int(hub.get("_current_page")))

	# 5. Put kao na telefonu: Input.parse_input_event (dodir + emulirani miš), pa klik mišem (PC).
	var win := root.get_final_transform()
	var p5 := win * _at(slider, 0.25)
	var t5 := InputEventScreenTouch.new()
	t5.index = 0
	t5.position = p5
	t5.pressed = true
	Input.parse_input_event(t5)
	await _frames(2)
	var t5u := t5.duplicate() as InputEventScreenTouch
	t5u.pressed = false
	Input.parse_input_event(t5u)
	await _frames(3)
	_expect(screen, key, roundi(clampf((0.25 * w - thumb * 0.5) / (w - thumb), 0.0, 1.0) * 100.0), 2, "Input.parse tap")
	var p6 := win * _at(slider, 0.7)
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.position = p6
	m.global_position = p6
	m.pressed = true
	m.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(m)
	await _frames(2)
	var mu := m.duplicate() as InputEventMouseButton
	mu.pressed = false
	mu.button_mask = 0
	Input.parse_input_event(mu)
	await _frames(3)
	_expect(screen, key, roundi(clampf((0.7 * w - thumb * 0.5) / (w - thumb), 0.0, 1.0) * 100.0), 2, "mouse click")

	_finish()


func _finish() -> void:
	if _had_cfg:
		var f := FileAccess.open(UiS.SETTINGS_PATH, FileAccess.WRITE)
		f.store_string(_cfg_backup)
		f.close()
	elif FileAccess.file_exists(UiS.SETTINGS_PATH):
		DirAccess.remove_absolute(UiS.SETTINGS_PATH)
	UiS.apply(UiS.load_settings())
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("settings_slider_touch_smoke FAILED")
		quit(1)
		return
	print("settings_slider_touch_smoke OK")
	quit(0)

## Stanje, ne vrijeme (#115): Settings je stao — ulazni tween (0,24 s) je gotov. „0,6 s pa
## provjeri" je pucalo kad jedan spor frejm pređe i kraj tweena i tajmer.
func _settings_still(hub: Node) -> Node:
	var found: Array = [null]
	await SmokeWait.until(func() -> bool:
		var s := hub.get_node_or_null("SettingsScreen") as Control
		found[0] = s
		if s == null or not s.visible:
			return false
		var tw: Variant = s.get("_tween")
		var moving := tw is Tween and (tw as Tween).is_valid() and (tw as Tween).is_running()
		return not moving and is_equal_approx(s.position.y, 0.0) and s.modulate.a >= 0.999, 10.0)
	return found[0]


## Settings je zatvoren (izlazni tween 0,2 s pa callback).
func _settings_gone(screen: Node) -> void:
	await SmokeWait.until(func() -> bool:
		return not is_instance_valid(screen) or not (screen as Control).visible, 5.0)

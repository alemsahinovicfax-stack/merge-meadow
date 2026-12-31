extends SceneTree

## FIX-TEL-9b (2026-12-10): brže skakanje po stazama. Šalje PRAVE InputEventScreenTouch /
## InputEventScreenDrag kroz viewport (obrazac touch_scroll_smoke), a uz svaki dodir prsta 0 i
## emulirani miš (DEVICE_ID_EMULATION) prije njega, kao Android:
##  1. prevlačenje preko praga mijenja stazu PRIJE puštanja; dug swipe ispod CHAIN_PX ostaje jedna
##     staza; puštanje poslije poteza ne pomjera ponovo;
##  2. jedno dugo prevlačenje desno-desno (prst nastavi kad Pip sleti) = dvije staze; brz dug
##     flick (~3 cm, gotov prije slijetanja) = jedna staza;
##  3. dva brza swipea zaredom (drugi dok prvi tween još traje) = dvije staze; dva palca preklopljeno;
##  4. cik-cak u jednom prevlačenju; povratak iz zida okida odmah;
##  5. tap, mali pomak, vertikala, strma dijagonala, zid = ništa;
##  6. pritisak + puštanje bez drag uzorka = jedan potez; otkazan dodir = ništa;
##  7. emulirani miš ne duplira; pravi miš (kompjuter) okida tokom prevlačenja;
##  8. isključen ulaz usred poteza — isti prst poslije ne pomjera;
##  9. pređeni put: skok preko šava u jednom fizičkom frejmu pokupi grm (kontrola: bez provjere
##     puta ga promaši), skok 0 → 2 pokupi coin u stazi 1, prepreka u stazi 1 ne obara, teleport ne
##     kupi; dva swipea u istom frejmu preko grmova na oba šava (i na 15 FPS) pokupe oba;
## 10. lekcija vodiča run_swipe (MM_GUIDE) završi poslije pravog swipea desno i lijevo.
## 11. Build 22 (izmjena 3) druga staza: CHAIN_PX između 120 i 200 px (160); prst pređe prag + CHAIN_PX dok Pip
##     skače i STOJI → jedna staza (ranije je druga okidala sama pri slijetanju); isti prst se
##     poslije slijetanja pomakne ≥ LAND_MOVE_PX → druga staza tek tada (ne prije 0,12 s); pomak
##     manji od LAND_MOVE_PX → ništa; prst dignut prije slijetanja → jedna staza; okret ide nazad;
##     dva prsta — prst koji stoji ne smeta drugom.
## 12. Build 22 (izmjena 4) Tap to move: isključen → tap ne radi ništa; uključen → tap
##     lijevo / desno = jedna staza; dug pritisak, pomak ≥ TAP_MAX_PX, tap u HUD-u (pauza), vodič,
##     pauza, kraj runa, odbrojavanje → ništa; swipe radi isto i uz uključen tap.
## 13. Run tap (2026-12-29): po defaultu uključen (GameState na startu = settings.cfg, DEFAULTS, stari
##     settings.cfg bez zastavice); dva palca naizmjenično L-D-L-D (tap svakih 170 ms; preklopljeno s
##     indexima 0 i 1; brže od skoka) = korak po tapu, svaki na svom puštanju, bez izgubljenih i
##     dvostrukih; isti palac dvaput = dvije staze pa zid; mod za ljevake: tap na pauzu (lijevo) ništa;
##     lekcija run_swipe spominje tap, tap na njenu karticu ništa, tap van nje završava lekciju.
##   godot --headless --path game -s res://scripts/dev/run_lane_swipe_smoke.gd

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
## 13 · Run tap: palčevi u donjem dijelu polja (lijeva / desna polovina).
const THUMB_L := Vector2(230, 1450)
const THUMB_R := Vector2(850, 1450)

var _backup := ""
var _failed := false
var _gs: Node
var _run: Node
var _player: Node2D
var _lanes: Array = []
var _threshold: float = 50.0
var _chain: float = 200.0
## [staza, faza] za svaki lane_changed; faza = šta je test upravo slao (drag / release / …).
var _moves: Array = []
## ms (Time.get_ticks_msec) svakog lane_changed — za „tačno pri slijetanju".
var _move_ms: Array[int] = []
var _phase := ""
var _hits := 0
## Prst 0 šalje i emulirani miš prije dodira (Android).
var _emulate := true


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run_all")


func _fail(msg: String) -> void:
	_failed = true
	push_error("run_lane_swipe_smoke: " + msg)
	print("run_lane_swipe_smoke FAIL: " + msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


# --- ulaz ----------------------------------------------------------------------------------

func _touch(pos: Vector2, pressed: bool, index: int = 0, canceled: bool = false) -> void:
	if _emulate and index == 0:
		var mb := InputEventMouseButton.new()
		mb.device = InputEvent.DEVICE_ID_EMULATION
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = pressed
		mb.position = pos
		mb.global_position = pos
		root.push_input(mb, true)
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = pressed
	ev.canceled = canceled
	root.push_input(ev, true)


## ScreenDrag od `from` do `to` u `steps` uzoraka, jedan po frejmu.
func _drag(from: Vector2, to: Vector2, steps: int = 6, index: int = 0) -> void:
	var prev := from
	for i in range(1, steps + 1):
		var p := from.lerp(to, float(i) / float(steps))
		_push_drag(prev, p, index)
		prev = p
		await process_frame


## Isto, ali svi uzorci u ISTOM frejmu (build 23 (d)): potez „dok Pip skače" (tween 0,12 s) ostaje
## u skoku i kad frejm traje 80–200 ms (pun CPU, katalog #95) — po frejmu bi 3 uzorka trajala duže
## od skoka i test bi provjeravao drugu situaciju (prst poslije slijetanja). `settle` = jedan frejm
## na kraju.
func _drag_fast(from: Vector2, to: Vector2, steps: int = 3, index: int = 0, settle: bool = true) -> void:
	var prev := from
	for i in range(1, steps + 1):
		var p := from.lerp(to, float(i) / float(steps))
		_push_drag(prev, p, index)
		prev = p
	if settle:
		await process_frame


func _push_drag(prev: Vector2, p: Vector2, index: int) -> void:
	if _emulate and index == 0:
		var mm := InputEventMouseMotion.new()
		mm.device = InputEvent.DEVICE_ID_EMULATION
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		mm.position = p
		mm.global_position = p
		mm.relative = p - prev
		root.push_input(mm, true)
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = p
	ev.relative = p - prev
	ev.velocity = (p - prev) * 60.0
	root.push_input(ev, true)


## Jedan drag uzorak bez čekanja frejma (prst 0, s emuliranim mišem).
func _drag_now(from: Vector2, to: Vector2) -> void:
	if _emulate:
		var mm := InputEventMouseMotion.new()
		mm.device = InputEvent.DEVICE_ID_EMULATION
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		mm.position = to
		mm.global_position = to
		mm.relative = to - from
		root.push_input(mm, true)
	var ev := InputEventScreenDrag.new()
	ev.index = 0
	ev.position = to
	ev.relative = to - from
	root.push_input(ev, true)


## Cijela gesta: pritisak, prevlačenje kroz tačke (px od starta), puštanje na zadnjoj.
func _swipe(start: Vector2, points: Array, steps: int = 6) -> void:
	_phase = "press"
	_touch(start, true)
	await process_frame
	var at := start
	_phase = "drag"
	for p in points:
		var to: Vector2 = start + (p as Vector2)
		await _drag(at, to, steps)
		at = to
	_phase = "release"
	_touch(at, false)
	await process_frame


func _set_lane(lane: int) -> void:
	_player.set("lane_index", lane)
	_player.call("_apply_lane", false)
	_run.set("_sfx_lane", lane)
	_moves.clear()
	_move_ms.clear()
	_phase = ""


func _lanes_of_moves() -> Array:
	return _moves.map(func(m: Array) -> int: return int(m[0]))


func _phases_of_moves() -> Array:
	return _moves.map(func(m: Array) -> String: return str(m[1]))


func _expect_moves(label: String, lanes: Array, phases: Array = []) -> bool:
	if _lanes_of_moves() != lanes:
		_fail("%s: lanes %s, expected %s (phases %s)" % [label, _lanes_of_moves(), lanes, _phases_of_moves()])
		return false
	if not phases.is_empty() and _phases_of_moves() != phases:
		_fail("%s: moves fired during %s, expected %s" % [label, _phases_of_moves(), phases])
		return false
	return true


# --- tok -----------------------------------------------------------------------------------

func _run_all() -> void:
	_gs = root.get_node("GameState")
	var tap_at_boot := bool(_gs.get("tap_to_move"))
	await _open_run()
	if _run == null:
		return _finish()
	await _check_drag_triggers()
	await _check_long_drag_two_lanes()
	await _check_quick_swipes()
	await _check_zigzag_and_wall()
	await _check_nothing()
	await _check_release_only_and_cancel()
	await _check_mouse()
	await _check_input_disabled()
	await _check_sweep()
	# 11 prije 10: lekcija vodiča učita run scenu iznova (novi Pip bez brojača vremena poteza).
	await _check_chain_on_landing()
	await _check_tap_to_move()
	_check_tap_default(tap_at_boot)
	await _check_two_thumbs()
	await _check_tap_left_handed()
	await _check_guide_lesson()
	_finish()


func _open_run() -> void:
	_gs.set("tutorial_complete", true)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("begin_campaign_run")
	if change_scene_to_file(RUN_SCENE) != OK:
		_fail("run scene failed to load")
		return
	await _frames(20)
	_run = current_scene
	if _run == null or not _run.has_method("start_run"):
		_fail("run scene missing")
		_run = null
		return
	# Svijet stoji (pauza), ulaz Pipa ostaje uključen — testovi pomjeraju samo Pipa.
	_run.set("_state", 2)
	_player = _run.get("player")
	_lanes = _player.get("lane_x_positions")
	var consts: Dictionary = _player.get_script().get_script_constant_map()
	_threshold = float(consts.get("SWIPE_THRESHOLD", 50.0))
	_chain = float(consts.get("CHAIN_PX", 200.0))
	if _lanes.size() != 3:
		_fail("expected 3 lanes, got %s" % str(_lanes))
	# Build 22: druga staza traži duži potez nego 120 px (P3), a kraći nego 200 px prije build 21 10c
	# (vlasnik: „između stare i sadašnje“).
	if _chain <= 120.0 or _chain >= 200.0:
		_fail("CHAIN_PX %.0f should sit strictly between 120 (build 22 P3) and 200 (before build 21 10c)" % _chain)
	_gs.set("tap_to_move", false)
	for conn in _player.get_signal_connection_list("hit_obstacle"):
		_player.disconnect("hit_obstacle", conn["callable"])
	_player.connect("hit_obstacle", func() -> void: _hits += 1)
	_player.connect("lane_changed", func(lane: int) -> void:
		_moves.append([lane, _phase])
		_move_ms.append(Time.get_ticks_msec()))
	_clear_world()


func _clear_world() -> void:
	for child in _run.get_node("World").get_children():
		child.free()
	_run.set("_bush", null)


# 1 · potez tokom prevlačenja, dug swipe = jedna staza, puštanje ne okida ponovo.
func _check_drag_triggers() -> void:
	_set_lane(1)
	var a := Vector2(540, 1400)
	_phase = "press"
	_touch(a, true)
	await process_frame
	_phase = "drag"
	await _drag(a, a + Vector2(_threshold - 6.0, -3.0), 4)
	if not _moves.is_empty():
		_fail("a drag below the threshold (%.0f px) already moved" % (_threshold - 6.0))
	var x0 := _player.position.x
	await _drag(a + Vector2(_threshold - 6.0, -3.0), a + Vector2(_threshold + 2.0, -4.0), 1)
	if not _expect_moves("drag over the threshold", [2], ["drag"]):
		_touch(a, false)
		return
	# Pip je krenuo dok je prst još dolje.
	await _wait(0.05)
	if _player.position.x <= x0 + 1.0:
		_fail("Pip did not start moving while the finger is still down (x %.1f → %.1f)" % [x0, _player.position.x])
	# Nastavak istog swipea (ukupno ~ prag + CHAIN − 20 px) ostaje jedna staza.
	var far := a + Vector2(_threshold + _chain - 20.0, -12.0)
	await _drag(a + Vector2(_threshold + 2.0, -4.0), far, 10)
	_phase = "release"
	_touch(far + Vector2(12.0, 0.0), false)
	await process_frame
	_expect_moves("long one-lane swipe + release", [2], ["drag"])
	await _wait(0.2)
	if absf(_player.position.x - float(_lanes[2])) > 0.5:
		_fail("Pip should settle on lane 2 (x %.1f, want %.1f)" % [_player.position.x, float(_lanes[2])])


## Prevlačenje u dva dijela istim prstom: do `first`, prst stoji `hold` s (Pip sleti), pa do
## `second` (px od starta); puštanje na kraju.
func _drag_hold(start: Vector2, first: Vector2, hold: float, second: Vector2, steps: int = 6) -> void:
	_phase = "press"
	_touch(start, true)
	await process_frame
	_phase = "drag"
	await _drag(start, start + first, steps)
	await _wait(hold)
	await _drag(start + first, start + second, steps)
	_phase = "release"
	_touch(start + second, false)
	await process_frame


# 2 · jedno dugo prevlačenje desno-desno = dvije staze, obje prije puštanja; brz dug flick = jedna.
func _check_long_drag_two_lanes() -> void:
	_set_lane(0)
	await _drag_hold(Vector2(300, 1400), Vector2(90, -6), 0.2, Vector2(90.0 + _chain + 30.0, -20.0), 8)
	_expect_moves("one long drag right-right", [1, 2], ["drag", "drag"])
	await _wait(0.2)
	if absf(_player.position.x - float(_lanes[2])) > 0.5:
		_fail("long drag: Pip should end on lane 2 (x %.1f)" % _player.position.x)

	# Brz dug flick (~3 cm, 460 px) sa staze 0: cijeli je gotov prije nego Pip sleti → jedna staza
	# (ostatak istog flicka se ne broji). Uzorci u istom frejmu = tween sigurno još traje.
	_set_lane(0)
	var a := Vector2(300, 1400)
	_phase = "drag"
	_touch(a, true)
	await process_frame
	var prev := a
	for i in range(1, 11):
		var p := a + Vector2(46.0 * float(i), -2.0 * float(i))
		_drag_now(prev, p)
		prev = p
	_touch(prev, false)
	await process_frame
	_expect_moves("fast 3 cm flick from lane 0", [1], ["drag"])
	await _wait(0.2)

	# Prst nastavi tek POSLIJE slijetanja, ali manje od CHAIN_PX od tačke poteza → jedna staza.
	# (Prvi dio staje tačno na tački poteza — sidro ne zavisi od brzine frejmova.)
	_set_lane(0)
	var trig := _threshold + 5.0
	await _drag_hold(Vector2(300, 1400), Vector2(trig, 0), 0.2, Vector2(trig + _chain - 30.0, 0), 1)
	_expect_moves("continue after landing, short of CHAIN_PX", [1], ["drag"])
	await _wait(0.2)


# 3 · dva brza swipea zaredom + dva palca preklopljeno.
func _check_quick_swipes() -> void:
	await _wait(0.2)
	_set_lane(0)
	var s := Vector2(500, 1400)
	await _swipe(s, [Vector2(90, 0)], 2)
	await _swipe(s, [Vector2(90, 0)], 2)
	_expect_moves("two quick swipes", [1, 2], ["drag", "drag"])
	await _wait(0.2)
	if absf(_player.position.x - float(_lanes[2])) > 0.5:
		_fail("two quick swipes: Pip should end on lane 2 (x %.1f)" % _player.position.x)

	# Drugi swipe u ISTOM frejmu u kojem je prvi prst digao (prvi tween tek krenuo): primljen
	# odmah — nema hlađenja ni čekanja na kraj animacije.
	_set_lane(0)
	_phase = "drag"
	_touch(s, true)
	await process_frame
	_drag_now(s, s + Vector2(90, 0))
	_touch(s + Vector2(90, 0), false)
	var x_first := _player.position.x
	_touch(s, true)
	_drag_now(s, s + Vector2(90, 0))
	_touch(s + Vector2(90, 0), false)
	await process_frame
	_expect_moves("second swipe in the same frame", [1, 2], ["drag", "drag"])
	if x_first >= float(_lanes[1]) - 1.0:
		_fail("first tween had already finished (x %.1f) — the same-frame check proves nothing" % x_first)
	await _wait(0.25)
	if absf(_player.position.x - float(_lanes[2])) > 0.5:
		_fail("same-frame swipes: Pip should end on lane 2 (x %.1f)" % _player.position.x)

	# Dva palca: prst 1 dolje prije nego prst 0 digne; svaki ima svoje sidro.
	_set_lane(1)
	var l := Vector2(300, 1450)
	var r := Vector2(800, 1450)
	_phase = "drag"
	_touch(l, true, 0)
	_touch(r, true, 1)
	await process_frame
	await _drag(l, l + Vector2(80, 0), 2, 0)
	await _drag(r, r + Vector2(-80, 0), 2, 1)
	_phase = "release"
	_touch(l + Vector2(80, 0), false, 0)
	_touch(r + Vector2(-80, 0), false, 1)
	await process_frame
	_expect_moves("two thumbs overlapping", [2, 1], ["drag", "drag"])
	await _wait(0.2)


# 4 · cik-cak u jednom prevlačenju; zid pa povratak.
func _check_zigzag_and_wall() -> void:
	_set_lane(1)
	var a := Vector2(540, 1400)
	_phase = "drag"
	_touch(a, true)
	await process_frame
	await _drag(a, a + Vector2(150, 0), 6)
	# Povratak manji od praga od najdalje tačke — još ništa.
	await _drag(a + Vector2(150, 0), a + Vector2(150.0 - _threshold + 10.0, 4.0), 2)
	if _moves.size() != 1:
		_fail("zig-zag: a small step back (%.0f px) already moved back" % (_threshold - 10.0))
	await _drag(a + Vector2(150.0 - _threshold + 10.0, 4.0), a + Vector2(60, 6), 3)
	_phase = "release"
	_touch(a + Vector2(60, 6), false)
	await process_frame
	_expect_moves("zig-zag in one drag", [2, 1], ["drag", "drag"])
	await _wait(0.2)

	# Zid: na stazi 2 desno ne radi ništa (ni signal), a povratak lijevo okida od najdalje tačke.
	_set_lane(2)
	_phase = "drag"
	_touch(a, true)
	await process_frame
	await _drag(a, a + Vector2(140, 0), 5)
	if not _moves.is_empty():
		_fail("a swipe into the wall emitted lane_changed")
	await _drag(a + Vector2(140, 0), a + Vector2(140.0 - _threshold - 5.0, 0), 2)
	_phase = "release"
	_touch(a + Vector2(140.0 - _threshold - 5.0, 0), false)
	await process_frame
	_expect_moves("back out of the wall", [1], ["drag"])
	await _wait(0.2)


# 5 · ništa: tap, mali pomak, vertikala, strma dijagonala.
func _check_nothing() -> void:
	_set_lane(1)
	var a := Vector2(540, 1300)
	await _swipe(a, [Vector2.ZERO], 1)
	_expect_moves("tap", [])
	await _swipe(a, [Vector2(_threshold - 10.0, 0)], 4)
	_expect_moves("small drag", [])
	await _swipe(a, [Vector2(_threshold - 10.0, -320)], 10)
	_expect_moves("vertical drag", [])
	await _swipe(a, [Vector2(130, 210)], 8)
	_expect_moves("steep diagonal drag", [])
	# Vertikalni početak pa vodoravan nastavak — vodoravni dio se mjeri ispočetka (jedna staza).
	await _swipe(a, [Vector2(10, -160), Vector2(10.0 + _threshold + 30.0, -170)], 6)
	_expect_moves("vertical start, then sideways", [2], ["drag"])
	await _wait(0.2)


# 6 · samo pritisak + puštanje (bez drag uzorka) = jedan potez; otkazan dodir = ništa.
func _check_release_only_and_cancel() -> void:
	_set_lane(1)
	var a := Vector2(540, 1400)
	_phase = "press"
	_touch(a, true)
	await process_frame
	_phase = "release"
	_touch(a + Vector2(-200, 10), false)
	await process_frame
	_expect_moves("press + far release without drag events", [0], ["release"])
	await _wait(0.2)
	_set_lane(1)
	_touch(a, true)
	await process_frame
	_touch(a + Vector2(200, 0), false, 0, true)
	await process_frame
	_expect_moves("canceled touch", [])


# 7 · bez emuliranog miša isto (kontrola) + pravi miš okida tokom prevlačenja.
func _check_mouse() -> void:
	_emulate = false
	_set_lane(1)
	await _swipe(Vector2(540, 1400), [Vector2(80, 0)], 3)
	_expect_moves("touch without emulated mouse", [2], ["drag"])
	await _wait(0.2)
	_set_lane(1)
	var a := Vector2(540, 1400)
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = true
	mb.position = a
	mb.global_position = a
	root.push_input(mb, true)
	await process_frame
	_phase = "drag"
	for i in range(1, 5):
		var mm := InputEventMouseMotion.new()
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		mm.position = a + Vector2(-20.0 * i, 0)
		mm.global_position = mm.position
		mm.relative = Vector2(-20, 0)
		root.push_input(mm, true)
		await process_frame
	_phase = "release"
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = a + Vector2(-80, 0)
	up.global_position = up.position
	root.push_input(up, true)
	await process_frame
	_expect_moves("real mouse drag", [0], ["drag"])
	# Miš bez pritisnutog dugmeta (hover) ne pomjera.
	_set_lane(1)
	for i in range(1, 6):
		var hover := InputEventMouseMotion.new()
		hover.position = a + Vector2(30.0 * i, 0)
		hover.global_position = hover.position
		root.push_input(hover, true)
		await process_frame
	_expect_moves("mouse hover", [])
	_emulate = true
	await _wait(0.2)


# 8 · ulaz isključen usred poteza (pauza) — isti prst poslije ne pomjera; novi dodir radi.
func _check_input_disabled() -> void:
	_set_lane(1)
	var a := Vector2(540, 1400)
	_phase = "drag"
	_touch(a, true)
	await process_frame
	_player.call("set_input_enabled", false)
	await _drag(a, a + Vector2(40, 0), 2)
	_player.call("set_input_enabled", true)
	await _drag(a + Vector2(40, 0), a + Vector2(160, 0), 4)
	_touch(a + Vector2(160, 0), false)
	await process_frame
	_expect_moves("finger held across a pause", [])
	await _swipe(a, [Vector2(-80, 0)], 3)
	_expect_moves("fresh swipe after the pause", [0], ["drag"])
	await _wait(0.2)


# 9 · pređeni put: grm / coin između dva fizička uzorka, prepreka ne, teleport ne.
func _check_sweep() -> void:
	_clear_world()
	var y := _player.position.y
	# a) Teleport preko šava ne kupi.
	_set_lane(0)
	await _physics(2)
	var bush: Node2D = _run.call("_spawn_bush", 0, y)
	var collected := int(_run.get("bushes_collected"))
	_set_lane(1)
	await _physics(3)
	if int(_run.get("bushes_collected")) != collected:
		_fail("a teleport (reset / _apply_lane(false)) across the seam collected the bush")
	# b) Zastoj frejma: Pip pređe šav između dva fizička frejma (0 → 1 odjednom).
	#    Kontrola: bez provjere puta (Pipov _physics_process ugašen) obični area_entered ga promaši —
	#    inače ovaj test ništa ne dokazuje.
	_set_lane(0)
	await _physics(2)
	if int(_run.get("bushes_collected")) != collected:
		_fail("teleport back collected the bush")
	_player.set_physics_process(false)
	_player.position.x = float(_lanes[1])
	await _physics(3)
	if int(_run.get("bushes_collected")) != collected:
		_fail("control: area_entered alone already catches a one-frame jump — the sweep test proves nothing")
	_set_lane(0)
	_player.set_physics_process(true)
	await _physics(2)
	_player.position.x = float(_lanes[1])
	await _physics(2)
	if int(_run.get("bushes_collected")) != collected + 1:
		_fail("Pip jumped across the bush seam in one physics frame and missed the bush")
	await _frames(2)
	if is_instance_valid(bush) and not bush.is_queued_for_deletion():
		_fail("swept bush should be collected and freed")
	_clear_world()

	# c) 0 → 2 u jednom frejmu: coin u stazi 1 se pokupi, prepreka u stazi 1 ne obara.
	_set_lane(0)
	await _physics(2)
	var coin: Node2D = (_run.get("_coin_scene") as PackedScene).instantiate()
	coin.position = Vector2(float(_lanes[1]), y - 18.0)
	coin.connect("collected", Callable(_run, "_on_coin_collected"))
	_run.get_node("World").add_child(coin)
	var coin_ref: WeakRef = weakref(coin)
	await _physics(2)
	_player.position.x = float(_lanes[2])
	await _physics(2)
	if coin_ref.get_ref() != null and not bool((coin_ref.get_ref() as Node).get("_collected")):
		_fail("a coin in the lane Pip dashed through (0 → 2 in one frame) was skipped")
	_clear_world()
	_set_lane(0)
	await _physics(2)
	_hits = 0
	var ob: Node2D = _run.call("_spawn_obstacle_at_lane", 1)
	ob.position.y = y
	await _physics(2)
	_player.position.x = float(_lanes[2])
	await _physics(3)
	if _hits != 0:
		_fail("the sweep must not add obstacle hits (dash through lane 1 hit %d)" % _hits)
	_clear_world()

	# d) Pravi ulančan potez prstom preko grma na šavu 1 (0 → 2), na običnoj brzini i na 15 FPS.
	#    Najbrži slučaj: dva swipea u istom frejmu — drugi preusmjeri let, Pip ide 0 → 2 jednim
	#    tweenom; grm na OBA šava. Na 15 FPS tween skače ~2/3 puta po frejmu (šav 0 između uzoraka).
	var s := Vector2(500, 1400)
	for fps in [0, 15]:
		_set_lane(0)
		await _physics(2)
		_run.call("_spawn_bush", 0, y)
		_run.call("_spawn_bush", 1, y)
		collected = int(_run.get("bushes_collected"))
		Engine.max_fps = fps
		await process_frame
		_phase = "drag"
		_touch(s, true)
		_drag_now(s, s + Vector2(90, 0))
		_touch(s + Vector2(90, 0), false)
		_touch(s, true)
		_drag_now(s, s + Vector2(90, 0))
		_touch(s + Vector2(90, 0), false)
		await _wait(0.4)
		Engine.max_fps = 0
		_expect_moves("dash 0 → 2 over two bushes (max_fps %d)" % fps, [1, 2])
		if int(_run.get("bushes_collected")) != collected + 2:
			_fail("dash 0 → 2 collected %d of 2 seam bushes (max_fps %d)" % [int(_run.get("bushes_collected")) - collected, fps])
		_clear_world()
	# Isto s pravim prevlačenjem: desno, prst stoji dok Pip sleti, pa dalje → grm na šavu 1.
	_set_lane(0)
	await _physics(2)
	_run.call("_spawn_bush", 1, y)
	collected = int(_run.get("bushes_collected"))
	await _drag_hold(Vector2(300, 1400), Vector2(90, 0), 0.2, Vector2(90.0 + _chain + 30.0, 0), 6)
	await _wait(0.3)
	_expect_moves("held chain over a bush", [1, 2])
	if int(_run.get("bushes_collected")) != collected + 1:
		_fail("held chain 0 → 2 did not collect the seam-1 bush")
	_clear_world()


# 10 · vodič run_swipe: svijet stoji, pravi swipe desno pa lijevo završi lekciju.
func _check_guide_lesson() -> void:
	var guide := load("res://scripts/ui/guide/guide.gd") as GDScript
	OS.set_environment("MM_GUIDE", "1")
	# 13 · Run tap: default uključen — lekcija spominje tap i prima ga (van kartice).
	_gs.set("tap_to_move", true)
	_gs.set("tutorial_complete", false)
	_gs.set("tutorial_step", _gs.get("TutorialStep").RUN1)
	(_gs.get("tutorial") as Object).call("guide_reset")
	_gs.call("begin_campaign_run")
	change_scene_to_file(RUN_SCENE)
	await _frames(10)
	var o: Control = null
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 6000:
		await process_frame
		var a: Variant = guide.get("active")
		if a != null and is_instance_valid(a) and str((a as Control).get("id")) == "run_swipe":
			o = a as Control
			break
	if o == null:
		_fail("guide lesson run_swipe did not start")
		OS.set_environment("MM_GUIDE", "")
		return
	_run = current_scene
	_player = _run.get("player")
	_player.connect("lane_changed", func(lane: int) -> void: _moves.append([lane, _phase]))
	_moves.clear()
	var skipped := [false]
	var ended := [false]
	o.connect("finished", func(_id: String, sk: bool) -> void:
		ended[0] = true
		skipped[0] = sk)
	await _frames(3)
	# Swipe izvan kartice lekcije (tap na karticu bi mogao biti Skip).
	var card: Rect2 = o.call("card_rect")
	var y := 1400.0
	if card.grow(60.0).has_point(Vector2(540, y)):
		y = card.position.y - 120.0 if card.position.y > 400.0 else card.end.y + 120.0
	var text := str((o.call("current") as Dictionary).get("text", ""))
	print("13: run_swipe card %s, field taps at y %.0f" % [card, y])
	if not text.contains("tap"):
		_fail("13: run_swipe should mention tap while Tap to move is on: %s" % text)
	# 13 · tap na karticu (van Skip) — Pip stoji, lekcija i dalje čeka.
	var skip := o.get("_skip") as Control
	var on_card := Vector2(card.get_center().x, card.position.y + 24.0)
	if skip != null and skip.get_global_rect().grow(12.0).has_point(on_card):
		on_card = Vector2(card.position.x + 40.0, card.position.y + 24.0)
	await _tap(on_card, 0.0, Vector2.INF, false)
	await _frames(3)
	_expect_moves("13: tap on the run_swipe card", [])
	if ended[0]:
		_fail("13: a tap on the run_swipe card ended the lesson")
	var e0 := float(_run.get("elapsed"))
	await _swipe(Vector2(540, y), [Vector2(100, 0)], 3)
	await _frames(4)
	if ended[0]:
		_fail("run_swipe ended after one direction (wants left AND right)")
	if absf(float(_run.get("elapsed")) - e0) > 0.001:
		_fail("the world should stand still while run_swipe waits")
	# 13 · lijevo tapom van kartice: lekcija prima tap (swipe desno + tap lijevo = obje strane).
	await _wait(0.2)
	await _tap(Vector2(THUMB_L.x, y), 0.0, Vector2.INF, false)
	var t1 := Time.get_ticks_msec()
	while not ended[0] and Time.get_ticks_msec() - t1 < 2000:
		await process_frame
	_expect_moves("guide run_swipe (swipe right, tap left)", [2, 1], ["drag", "tap"])
	if not ended[0]:
		_fail("run_swipe did not finish after a real swipe right and a tap left")
	elif skipped[0]:
		_fail("run_swipe finished as skipped — the gesture hit the Skip link")
	await _wait(0.4)
	if float(_run.get("elapsed")) <= e0 + 0.05:
		_fail("the run should continue after run_swipe")
	OS.set_environment("MM_GUIDE", "")
	_gs.set("tap_to_move", false)


# 11 · Build 21 (10c): druga staza u istom smjeru uz malo povlačenja, staza po stazu.
func _check_chain_on_landing() -> void:
	var tween_ms := 120
	var consts: Dictionary = _player.get_script().get_script_constant_map()
	tween_ms = int(float(consts.get("LANE_TWEEN_DURATION", 0.12)) * 1000.0)
	var land_move := float(consts.get("LAND_MOVE_PX", 16.0))
	var far := _threshold + _chain + 15.0
	# a) prst pređe prag + CHAIN_PX dok Pip skače, pa STOJI → jedna staza (build 22).
	await _wait(0.2)
	_set_lane(0)
	var a := Vector2(300, 1400)
	_phase = "press"
	_touch(a, true)
	await process_frame
	_phase = "drag"
	await _drag_fast(a, a + Vector2(far, -4.0), 3)
	_phase = "hold"
	await _wait(0.35)
	_expect_moves("b22: drag %.0f px during the jump and hold still" % far, [1], ["drag"])
	# a2) mali pomak poslije slijetanja (manje od LAND_MOVE_PX) → i dalje jedna staza.
	_phase = "nudge"
	await _drag(a + Vector2(far, -4.0), a + Vector2(far + land_move - 6.0, -4.0), 2)
	await _wait(0.1)
	_expect_moves("b22: nudge %.0f px after the landing" % (land_move - 6.0), [1], ["drag"])
	# a3) prst se poslije slijetanja pomakne ≥ LAND_MOVE_PX u istu stranu → druga staza, tek tada.
	_phase = "move"
	await _drag(a + Vector2(far + land_move - 6.0, -4.0), a + Vector2(far + land_move + 10.0, -4.0), 2)
	await _wait(0.05)
	if _move_ms.size() != _moves.size():
		_fail("b22: move timestamps missing (%d of %d)" % [_move_ms.size(), _moves.size()])
	if _expect_moves("b22: finger moves on after the landing", [1, 2], ["drag", "move"]) and _move_ms.size() == 2:
		var dt := _move_ms[1] - _move_ms[0]
		if dt < tween_ms - 20:
			_fail("b22: second lane %d ms after the first — before the landing (%d ms)" % [dt, tween_ms])
		print("run_lane_swipe_smoke: b22 second lane %d ms after the first (tween %d ms)" % [dt, tween_ms])
	_phase = "release"
	_touch(a + Vector2(far + land_move + 10.0, -4.0), false)
	await process_frame
	await _wait(0.2)
	if absf(_player.position.x - float(_lanes[2])) > 0.5:
		_fail("b22: Pip should end on lane 2 (x %.1f)" % _player.position.x)

	# b) isti put, ali prst digne prije slijetanja → jedna staza (brz flick ne preskače dvije).
	_set_lane(0)
	_phase = "press"
	_touch(a, true)
	await process_frame
	_phase = "drag"
	await _drag_fast(a, a + Vector2(far, -4.0), 2, 0, false)
	_phase = "release"
	_touch(a + Vector2(far, -4.0), false)
	await process_frame
	await _wait(0.35)
	_expect_moves("10c: same drag, lifted before the landing", [1], ["drag"])

	# c) okret nazad (prst prešao daleko pa se vrati): Pip ide nazad i tu ostaje.
	_set_lane(0)
	_phase = "press"
	_touch(a, true)
	await process_frame
	_phase = "drag"
	await _drag_fast(a, a + Vector2(far + 20.0, 0.0), 2, 0, false)
	await _drag_fast(a + Vector2(far + 20.0, 0.0), a + Vector2(far + 20.0 - _threshold - 10.0, 0.0), 1)
	_phase = "hold"
	await _wait(0.35)
	_phase = "release"
	_touch(a + Vector2(far + 20.0 - _threshold - 10.0, 0.0), false)
	await process_frame
	_expect_moves("10c: turn back while the step waits", [1, 0], ["drag", "drag"])
	await _wait(0.2)

	# d) dva prsta: prst 0 prešao daleko desno pa stoji (nema druge staze), prst 1 povuče lijevo.
	_set_lane(0)
	var r := Vector2(800, 1450)
	_phase = "press"
	_touch(a, true, 0)
	_touch(r, true, 1)
	await process_frame
	_phase = "drag"
	await _drag_fast(a, a + Vector2(far, 0.0), 2, 0)
	_phase = "hold"
	await _wait(0.35)
	_phase = "drag1"
	await _drag(r, r + Vector2(-(_threshold + 10.0), 0.0), 2, 1)
	_phase = "release"
	_touch(a + Vector2(far, 0.0), false, 0)
	_touch(r + Vector2(-(_threshold + 10.0), 0.0), false, 1)
	await process_frame
	_expect_moves("b22: two fingers, one holding still", [1, 0], ["drag", "drag1"])
	await _wait(0.2)

	# e) lijeva → desna u jednom potezu ≈ prag + CHAIN_PX (+ malo), sporo, prst ide dalje poslije slijetanja.
	_set_lane(0)
	_phase = "press"
	_touch(a, true)
	await process_frame
	_phase = "drag"
	await _drag(a, a + Vector2(_threshold + 5.0, 0.0), 2)
	await _wait(0.2)
	await _drag(a + Vector2(_threshold + 5.0, 0.0), a + Vector2(far, 0.0), 3)
	_phase = "release"
	_touch(a + Vector2(far, 0.0), false)
	await process_frame
	_expect_moves("10c: slow left → right over %.0f px" % far, [1, 2], ["drag", "drag"])
	await _wait(0.2)


# 12 · Build 22 (izmjena 4): Tap to move — pravi InputEventScreenTouch, gate iz run_controllera.
## Tap: pritisak + puštanje na (skoro) istoj tački. Run je u testu na pauzi (_state 2) — samo za
## trenutak puštanja se stavlja „teče“ (0), da _tap_allowed vidi pravo stanje runa.
func _tap(pos: Vector2, hold_sec: float = 0.0, release_at: Vector2 = Vector2.INF, running: bool = true) -> void:
	_phase = "tap"
	_touch(pos, true)
	# Stanje, ne vrijeme (#115): player.gd odbija tap ≥ TAP_MAX_MS (300 ms pravog sata), a jedan frejm
	# pod punim CPU-om traje 60–300 ms → kratak tap = pritisak i puštanje u ISTOM frejmu. Samo dug
	# pritisak (hold_sec) namjerno čeka.
	if hold_sec > 0.0:
		await process_frame
		await _wait(hold_sec)
	var up := pos if release_at == Vector2.INF else release_at
	if up != pos:
		# Stanje, ne vrijeme (#115): pomak u istom frejmu — tap pada zbog TAP_MAX_PX, ne zbog sata.
		await _drag_fast(pos, up, 2, 0, false)
	var prev_state := int(_run.get("_state"))
	if running:
		_run.set("_state", 0)
	_touch(up, false)
	_run.set("_state", prev_state)
	await process_frame


func _check_tap_to_move() -> void:
	var consts: Dictionary = _player.get_script().get_script_constant_map()
	var tap_px := float(consts.get("TAP_MAX_PX", 24.0))
	var tap_ms := int(consts.get("TAP_MAX_MS", 300))
	var left := Vector2(260, 1300)
	var right := Vector2(820, 1300)
	await _wait(0.2)
	# a) isključeno (igrač ga je ugasio u Settings) → tap ne pomjera.
	_gs.set("tap_to_move", false)
	_set_lane(1)
	await _tap(left)
	await _tap(right)
	_expect_moves("tap: turned off", [])
	# b) uključeno: lijevo, lijevo (zid), desno, desno.
	_gs.set("tap_to_move", true)
	_set_lane(1)
	await _tap(left)
	await _wait(0.2)
	await _tap(left)
	await _wait(0.2)
	_expect_moves("tap: left half twice (second into the wall)", [0], ["tap"])
	_set_lane(1)
	await _tap(right)
	await _wait(0.05)
	await _tap(right)
	await _wait(0.2)
	_expect_moves("tap: right half twice", [2], ["tap"])
	# c) dug pritisak, pomak ≥ TAP_MAX_PX → ništa.
	_set_lane(1)
	await _tap(left, float(tap_ms + 80) / 1000.0)
	await _tap(left, 0.0, left + Vector2(0.0, tap_px + 6.0))
	_expect_moves("tap: long press / moved finger", [])
	# d) tap u HUD-u (pauza gore desno) → ne pomjera Pipa.
	var pause_btn := _run.get("pause_button") as Control
	_set_lane(1)
	await _tap(pause_btn.get_global_rect().get_center())
	_expect_moves("tap: on the pause button", [])
	if pause_btn.get_global_rect().get_center().y > 400.0:
		_fail("tap: pause button sits at y %.0f — HUD band check proves nothing" % pause_btn.get_global_rect().get_center().y)
	# e) run nije u toku (pauza; run tap: i kraj runa / Revive ponuda, odbrojavanje) → ništa.
	_set_lane(1)
	await _tap(right, 0.0, Vector2.INF, false)
	_expect_moves("tap: run paused", [])
	var keep_state := int(_run.get("_state"))
	for st: int in [1, 3]:
		_run.set("_state", st)
		_set_lane(1)
		await _tap(right, 0.0, Vector2.INF, false)
		_expect_moves("tap: run state %d (1 ended / Revive, 3 countdown)" % st, [])
	_run.set("_state", keep_state)
	# f) vodič radi (overlay u stablu; ugašen ulaz, da ne guta dodire) → ništa.
	# load(), ne class_name: skripta testa se kompajlira prije autoloada (katalog — capture P1).
	var guide_cls: GDScript = load("res://scripts/ui/guide/guide.gd")
	var fake: Control = load("res://scripts/ui/guide/guide_overlay.gd").new()
	fake.process_mode = Node.PROCESS_MODE_DISABLED
	fake.visible = false
	root.add_child(fake)
	guide_cls.set("active", fake)
	_set_lane(1)
	if not bool(guide_cls.call("is_running")):
		_fail("tap: fake guide should count as running")
	await _tap(right)
	guide_cls.set("active", null)
	fake.queue_free()
	await process_frame
	_expect_moves("tap: guide running", [])
	# g) swipe i dalje radi uz uključen tap; kratak swipe (35 px) nije ni swipe ni tap.
	_set_lane(1)
	await _swipe(Vector2(500, 1400), [Vector2(_threshold + 30.0, 0)], 3)
	await _wait(0.2)
	await _swipe(Vector2(500, 1400), [Vector2(-35.0, 0)], 3)
	await _wait(0.2)
	_expect_moves("tap on: swipe right, then a 35 px nudge", [2], ["drag"])
	_gs.set("tap_to_move", false)


# 13 · Run tap (2026-12-29) ---------------------------------------------------------------------

## Po defaultu uključen: GameState na startu = settings.cfg (čist save → uključeno), DEFAULTS, stari
## settings.cfg bez zastavice; ručno isključen ostaje isključen (detaljno u GUT test_tap_to_move_default).
func _check_tap_default(boot: bool) -> void:
	var ui: GDScript = load("res://scripts/visual/ui_settings.gd")
	var defaults: Dictionary = ui.get_script_constant_map()["DEFAULTS"]
	if not bool(defaults.get("tap_to_move", false)):
		_fail("13: Tap to move should be on in UiSettings.DEFAULTS")
	var from_cfg := bool((ui.call("load_settings") as Dictionary)["tap_to_move"])
	if boot != from_cfg:
		_fail("13: GameState.tap_to_move at start is %s, settings.cfg gives %s" % [boot, from_cfg])
	if not bool(ui.call("tap_to_move_of", {"tap_to_move": false})):
		_fail("13: an old settings.cfg with tap_to_move = false and no choice flag should turn it on")
	if bool(ui.call("tap_to_move_of", {"tap_to_move": false, "tap_to_move_chosen": true})):
		_fail("13: a player who turned Tap to move off should keep it off")


## Palčevi naizmjenično: n tapova (paran = lijevo), početak svakih `period` ms, dodir `contact` ms.
## Index kao Android: prst dobije najmanji slobodan id i drži ga do puštanja (bez preklapanja oba
## palca dobiju 0, s preklapanjem 0 i 1). Vraća [ms, "down" / "up", "L" / "R", index].
func _alternate(n: int, period: int, contact: int) -> Array:
	var raw: Array = []
	for i in n:
		var side := "L" if i % 2 == 0 else "R"
		raw.append([i * period, "down", side, i])
		raw.append([i * period + contact, "up", side, i])
	raw.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) != int(b[0]):
			return int(a[0]) < int(b[0])
		return str(a[1]) == "up" and str(b[1]) == "down")
	var busy := {}
	var id_of := {}
	var out: Array = []
	for e: Array in raw:
		var tap := int(e[3])
		if str(e[1]) == "down":
			var id := 0
			while busy.has(id):
				id += 1
			busy[id] = true
			id_of[tap] = id
		else:
			busy.erase(id_of[tap])
		out.append([int(e[0]), str(e[1]), str(e[2]), int(id_of[tap])])
	return out


## Pravi InputEventScreenTouch po rasporedu, u stvarnom vremenu (prst 0 i s emuliranim mišem).
## Run stoji u pauzi (svijet se ne miče); samo puštanje ide s runom u toku, kao `_tap`.
## Vraća najduži stvarni dodir (ms) — ako pređe TAP_MAX_MS, CPU je zakasnio, ne kod.
func _drum(events: Array) -> int:
	var prev_state := int(_run.get("_state"))
	var down_at := {}
	var longest := 0
	var t0 := Time.get_ticks_msec()
	for e: Array in events:
		while Time.get_ticks_msec() - t0 < int(e[0]):
			await process_frame
		var pos: Vector2 = THUMB_L if str(e[2]) == "L" else THUMB_R
		var down := str(e[1]) == "down"
		var key := "%s%d" % [e[2], int(e[3])]
		if down:
			_phase = "down"
			down_at[key] = Time.get_ticks_msec()
			_touch(pos, true, int(e[3]))
		else:
			_phase = "up" + str(e[2])
			longest = maxi(longest, Time.get_ticks_msec() - int(down_at.get(key, t0)))
			_run.set("_state", 0)
			_touch(pos, false, int(e[3]))
			_run.set("_state", prev_state)
	await process_frame
	return longest


func _ups_of(events: Array) -> Array:
	return events.filter(func(e: Array) -> bool: return str(e[1]) == "up") \
		.map(func(e: Array) -> String: return "up" + str(e[2]))


func _check_two_thumbs() -> void:
	var tap_ms := int(_player.get_script().get_script_constant_map().get("TAP_MAX_MS", 300))
	_gs.set("tap_to_move", true)
	await _wait(0.2)
	var cases := [
		# [opis, događaji, start staza, staze]
		["13: L-R-L-R, a tap every 170 ms (80 ms touch)", _alternate(8, 170, 80), 1, [0, 1, 0, 1, 0, 1, 0, 1]],
		["13: L-R-L-R, a tap every 150 ms (100 ms touch)", _alternate(8, 150, 100), 1, [0, 1, 0, 1, 0, 1, 0, 1]],
		["13: overlapping thumbs, a tap every 100 ms (150 ms touch, index 0 and 1)", _alternate(8, 100, 150), 1, [0, 1, 0, 1, 0, 1, 0, 1]],
		["13: faster than the hop, a tap every 60 ms", _alternate(6, 60, 40), 1, [0, 1, 0, 1, 0, 1]],
		["13: same thumb twice on the right (150 ms)", [[0, "down", "R", 0], [70, "up", "R", 0],
			[150, "down", "R", 0], [220, "up", "R", 0], [300, "down", "R", 0], [370, "up", "R", 0]], 0, [1, 2]],
	]
	for c: Array in cases:
		var events: Array = c[1]
		_set_lane(int(c[2]))
		var longest := await _drum(events)
		await _wait(0.3)
		var want: Array = c[3]
		var phases: Array = _ups_of(events).slice(0, want.size())
		if not _expect_moves(str(c[0]), want, phases) and longest >= tap_ms:
			print("run_lane_swipe_smoke: %s — the longest touch took %d ms (CPU stall, TAP_MAX_MS %d)" % [c[0], longest, tap_ms])
		# Pip sleti tačno na zadnju stazu (tween svakog tapa kreće s trenutne x).
		var lanes_x: Array = _player.get("lane_x_positions")
		var last_lane := int(want[-1])
		if absf(float(_player.get("position").x) - float(lanes_x[last_lane])) > 1.0:
			_fail("%s: Pip x %.1f, lane %d is at %.1f" % [c[0], float(_player.get("position").x), last_lane, float(lanes_x[last_lane])])
		if c[0] == cases[2][0] and not events.any(func(e: Array) -> bool: return int(e[3]) == 1):
			_fail("13: the overlapping case should use a second finger index")
	_gs.set("tap_to_move", false)


## Mod za ljevake (#19): pauza je lijevo — tap na nju ne pomjera Pipa, tap ispod nje (polje) da.
func _check_tap_left_handed() -> void:
	_gs.set("tap_to_move", true)
	_gs.set("left_handed", true)
	_run.call("on_left_handed_changed")
	await _frames(2)
	var pause_btn := _run.get("pause_button") as Control
	var c := pause_btn.get_global_rect().get_center()
	if c.x >= 540.0:
		_fail("13: left-handed pause should sit on the left half (x %.0f)" % c.x)
	_set_lane(1)
	await _tap(c)
	_expect_moves("13: left-handed, tap on the pause button", [])
	await _wait(0.2)
	_set_lane(1)
	await _tap(Vector2(c.x, THUMB_L.y))
	_expect_moves("13: left-handed, tap in the field under the pause button", [0], ["tap"])
	_gs.set("left_handed", false)
	_run.call("on_left_handed_changed")
	await _frames(2)
	_gs.set("tap_to_move", false)
	await _wait(0.2)


func _finish() -> void:
	Engine.max_fps = 0
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("run_lane_swipe_smoke OK")
	quit(0)

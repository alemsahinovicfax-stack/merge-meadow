extends SceneTree

## FIX-TEL-9b (2026-12-10): latencija poteza po stazama — iste geste za novi i (opciono) stari
## player.gd. Geste su u px baze (širina je uvijek 1080 px baze; telefon ~70 mm → ~15 px = 1 mm),
## prst se uzorkuje svakih 1 ms, a Input ga isporuči jednom po frejmu (60 Hz, zadnja pozicija
## frejma — kao use_accumulated_input na telefonu). Uz svaki dodir ide i emulirani miš
## (DEVICE_ID_EMULATION), prije dodira, kao na Androidu.
## Događaji idu u STVARNOM vremenu (Pipov tween teče kao na telefonu — novi kod gleda da li je Pip
## sletio); potez se desi sinhrono u _input, pa je trenutak poteza = planirani trenutak isporuke
## događaja koji ga je okinuo („kašnjenje rasporeda" = koliko je headless frejm zakasnio).
##   godot --headless --path game -s res://scripts/dev/run_lane_swipe_bench.gd [-- --old=C:/put/player_old.gd]

const FRAME := 1.0 / 60.0
const STEP := 0.001
const LANES: Array[float] = [270.0, 540.0, 810.0]
const START := Vector2(540, 1400)
## Pragovi za tabelu „kad prst pređe N px" (izbor SWIPE_THRESHOLD).
const PROBE_PX := [30.0, 40.0, 50.0, 60.0]

var _moves: Array = []
var _now: float = 0.0


## Gesta: start_lane + potezi prsta. Potez: gap (ms prst gore prije pritiska), legs [[dx, dy, ms]]
## (smoothstep — prst krene i stane mekano), hold (ms prst miruje prije puštanja).
func _gestures() -> Array:
	return [
		{"name": "kratak flick 1 cm (160 px / 90 ms)", "lane": 1,
			"strokes": [{"gap": 0, "legs": [[160, -10, 90]], "hold": 0}]},
		{"name": "dug flick 2 cm (300 px / 140 ms)", "lane": 1,
			"strokes": [{"gap": 0, "legs": [[300, -20, 140]], "hold": 0}]},
		{"name": "swipe pa drži 120 ms (250 px / 150 ms)", "lane": 1,
			"strokes": [{"gap": 0, "legs": [[250, 0, 150]], "hold": 120}]},
		{"name": "spor potez 2 cm sa staze 0 (300 px / 350 ms)", "lane": 0,
			"strokes": [{"gap": 0, "legs": [[300, 0, 350]], "hold": 30}]},
		{"name": "spor potez 3 cm sa staze 0 (460 px / 400 ms)", "lane": 0,
			"strokes": [{"gap": 0, "legs": [[460, 0, 400]], "hold": 30}]},
		{"name": "dva flicka desno, prst gore 70 ms", "lane": 0,
			"strokes": [{"gap": 0, "legs": [[160, 0, 90]], "hold": 0},
				{"gap": 70, "legs": [[160, 0, 90]], "hold": 0}]},
		{"name": "flick desno pa lijevo, prst gore 70 ms", "lane": 1,
			"strokes": [{"gap": 0, "legs": [[160, 0, 90]], "hold": 0},
				{"gap": 70, "legs": [[-160, 0, 90]], "hold": 0}]},
		{"name": "cik-cak u jednom prevlačenju", "lane": 1,
			"strokes": [{"gap": 0, "legs": [[150, 0, 100], [-200, 0, 120]], "hold": 0}]},
		{"name": "dug potez 0 → 2 (600 px / 350 ms)", "lane": 0,
			"strokes": [{"gap": 0, "legs": [[600, 0, 350]], "hold": 0}]},
		# Gdje počinje druga staza u JEDNOM swipeu sa ivične staze (CHAIN_PX).
		{"name": "flick 2 cm sa staze 0 (300 px / 140 ms)", "lane": 0,
			"strokes": [{"gap": 0, "legs": [[300, -20, 140]], "hold": 0}]},
		{"name": "flick 2,5 cm sa staze 0 (380 px / 160 ms)", "lane": 0,
			"strokes": [{"gap": 0, "legs": [[380, -20, 160]], "hold": 0}]},
		{"name": "flick 3 cm sa staze 0 (460 px / 180 ms)", "lane": 0,
			"strokes": [{"gap": 0, "legs": [[460, -20, 180]], "hold": 0}]},
		# Build 21 (10c): kratko povlačenje za dvije staze i granice jedne staze.
		{"name": "flick 1,5 cm sa staze 0 (230 px / 110 ms)", "lane": 0,
			"strokes": [{"gap": 0, "legs": [[230, -15, 110]], "hold": 0}]},
		{"name": "povuci 130 px pa drži 150 ms (sa staze 0)", "lane": 0,
			"strokes": [{"gap": 0, "legs": [[130, 0, 120]], "hold": 150}]},
		{"name": "spor potez 1,2 cm sa staze 0 (180 px / 300 ms)", "lane": 0,
			"strokes": [{"gap": 0, "legs": [[180, 0, 300]], "hold": 30}]},
		{"name": "spor potez 1 cm sa staze 0 (150 px / 300 ms)", "lane": 0,
			"strokes": [{"gap": 0, "legs": [[150, 0, 300]], "hold": 30}]},
		# Build 22 (izmjena 3, dorada): granica druge staze 120 → 160 px — potezi baš u toj zoni,
		# prst se još miče poslije Pipovog slijetanja (to je „kad drži prst").
		{"name": "spor potez 1,3 cm sa staze 0 (200 px / 400 ms)", "lane": 0,
			"strokes": [{"gap": 0, "legs": [[200, 0, 400]], "hold": 30}]},
		{"name": "spor potez 1,5 cm sa staze 0 (230 px / 400 ms)", "lane": 0,
			"strokes": [{"gap": 0, "legs": [[230, 0, 400]], "hold": 30}]},
		{"name": "spor potez 1,7 cm sa staze 0 (260 px / 400 ms)", "lane": 0,
			"strokes": [{"gap": 0, "legs": [[260, 0, 400]], "hold": 30}]},
	]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var scripts: Array = [["novi", load("res://scripts/run/player.gd")]]
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--old="):
			var path := str(a).substr(6)
			var s := GDScript.new()
			s.source_code = FileAccess.get_file_as_string(path)
			if s.source_code.is_empty() or s.reload() != OK:
				push_error("run_lane_swipe_bench: cannot load %s" % path)
				quit(1)
				return
			scripts.push_front(["stari", s])
	print("run_lane_swipe_bench — frejm %.1f ms, isporuka po frejmu, vrijeme od pritiska prsta" % (FRAME * 1000.0))
	for g in _gestures():
		print("")
		print("· %s (start staza %d)" % [g["name"], g["lane"]])
		print("    prst pređe %s px u: %s ms" % [
			"/".join(PROBE_PX.map(func(p: float) -> String: return str(int(p)))),
			"/".join(PROBE_PX.map(func(p: float) -> String: return "%.0f" % (_cross_time(g, p) * 1000.0)))])
		for pair in scripts:
			var res := await _measure(pair[1], g)
			print("    %-5s staze %s · potezi u %s ms · prag(50) → 1. potez %s ms · kašnjenje rasporeda ≤ %.1f ms" % [
				pair[0], str(res["lanes"]), str(res["times"]), res["lag"], float(res["slip"]) * 1000.0])
	print("")
	print("run_lane_swipe_bench OK")
	quit(0)


## Prvi trenutak (s) kad je prst ≥ px vodoravno od svog pritiska (prvi potez geste).
func _cross_time(g: Dictionary, px: float) -> float:
	var t0 := 0.0
	for st in g["strokes"]:
		t0 += float(st["gap"]) / 1000.0
		var dur := _stroke_len(st)
		var t := 0.0
		while t <= dur + 0.0005:
			var p := _stroke_pos(st, t) - START
			if absf(p.x) >= px:
				return t0 + t
			t += STEP
		t0 += dur
	return -1.0


func _stroke_len(st: Dictionary) -> float:
	var s := float(st["hold"]) / 1000.0
	for leg in st["legs"]:
		s += float(leg[2]) / 1000.0
	return s


func _stroke_pos(st: Dictionary, t: float) -> Vector2:
	var p := START
	var left := t
	for leg in st["legs"]:
		var d := float(leg[2]) / 1000.0
		var k := clampf(left / d, 0.0, 1.0)
		var e := k * k * (3.0 - 2.0 * k)
		p += Vector2(float(leg[0]), float(leg[1])) * e
		left -= d
		if left <= 0.0:
			break
	return p


func _measure(script: Script, g: Dictionary) -> Dictionary:
	var p := Area2D.new()
	p.set_script(script)
	var pv := Node2D.new()
	pv.name = "PipVisual"
	p.add_child(pv)
	root.add_child(p)
	await process_frame
	p.call("setup_lanes", LANES.duplicate())
	p.set("lane_index", int(g["lane"]))
	p.call("_apply_lane", false)
	_moves.clear()
	p.connect("lane_changed", func(lane: int) -> void: _moves.append([_now, lane]))
	# Raspored isporuke: [vrijeme, vrsta, pozicija].
	var events: Array = []
	var t0 := 0.0
	for st in g["strokes"]:
		t0 += float(st["gap"]) / 1000.0
		var dur := _stroke_len(st)
		events.append([_deliver(t0), "press", START])
		var f := _deliver(t0 + 0.0001)
		while f < t0 + dur:
			events.append([f, "drag", _stroke_pos(st, f - t0)])
			f += FRAME
		events.append([_deliver(t0 + dur), "drag", _stroke_pos(st, dur)])
		events.append([_deliver(t0 + dur), "release", _stroke_pos(st, dur)])
		t0 += dur
	var last := START
	var start_us := Time.get_ticks_usec()
	var slip := 0.0
	for ev in events:
		_now = float(ev[0])
		# Stvarno vrijeme: čekaj frejmove do planiranog trenutka (Pipov tween teče između).
		while float(Time.get_ticks_usec() - start_us) / 1000000.0 < _now:
			await process_frame
		slip = maxf(slip, float(Time.get_ticks_usec() - start_us) / 1000000.0 - _now)
		var pos: Vector2 = ev[2]
		match str(ev[1]):
			"press":
				_push_touch(pos, true)
				last = pos
			"drag":
				if pos != last:
					_push_drag(pos, pos - last)
					last = pos
			"release":
				_push_touch(pos, false)
	p.queue_free()
	await process_frame
	var times: Array = []
	var lanes: Array = []
	for m in _moves:
		times.append(int(round(float(m[0]) * 1000.0)))
		lanes.append(int(m[1]))
	var cross := _cross_time(g, 50.0)
	var lag := "—"
	if not _moves.is_empty() and cross >= 0.0:
		lag = "%.0f" % ((float(_moves[0][0]) - cross) * 1000.0)
	return {"lanes": lanes, "times": times, "lag": lag, "slip": slip}


## Frejm (60 Hz) u kojem Input isporuči događaj nastao u trenutku t.
func _deliver(t: float) -> float:
	return ceilf(t / FRAME - 0.0001) * FRAME


func _push_touch(pos: Vector2, pressed: bool) -> void:
	var mb := InputEventMouseButton.new()
	mb.device = InputEvent.DEVICE_ID_EMULATION
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = pressed
	mb.position = pos
	mb.global_position = pos
	root.push_input(mb, true)
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _push_drag(pos: Vector2, rel: Vector2) -> void:
	var mm := InputEventMouseMotion.new()
	mm.device = InputEvent.DEVICE_ID_EMULATION
	mm.button_mask = MOUSE_BUTTON_MASK_LEFT
	mm.position = pos
	mm.global_position = pos
	mm.relative = rel
	root.push_input(mm, true)
	var ev := InputEventScreenDrag.new()
	ev.index = 0
	ev.position = pos
	ev.relative = rel
	ev.velocity = rel / FRAME
	root.push_input(ev, true)

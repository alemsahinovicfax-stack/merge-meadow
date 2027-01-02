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
## Run tap (2026-12-29, Tap to move po defaultu uključen):
##  · „+tap" red: isti swipe uz uključen tap (tap_gate pušta sve) — staze i 1. potez moraju biti isti
##    kao bez tapa (inače bench završi s „run_lane_swipe_bench DIFF"; vidi _same_moves);
##  · tap geste: dva palca L-D-L-D (index kao Android: najmanji slobodan), brže od skoka, isti palac,
##    tap s pomakom prsta (granica TAP_MAX_PX);
##  · trošak _input: µs po tapu (pritisak + puštanje) — tap isključen / uključen bez koraka / s korakom.

const FRAME := 1.0 / 60.0
const STEP := 0.001
const LANES: Array[float] = [270.0, 540.0, 810.0]
const START := Vector2(540, 1400)
## Pragovi za tabelu „kad prst pređe N px" (izbor SWIPE_THRESHOLD).
const PROBE_PX := [30.0, 40.0, 50.0, 60.0]
## Run tap: palčevi (lijeva / desna polovina širine 1080) i broj tapova za mjerenje troška.
const THUMB_X := [230.0, 850.0]
const COST_TAPS := 3000
const COST_REPEATS := 5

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
	var gs := root.get_node("GameState")
	var tap_was := bool(gs.get("tap_to_move"))
	var diff := false
	print("run_lane_swipe_bench — frejm %.1f ms, isporuka po frejmu, vrijeme od pritiska prsta" % (FRAME * 1000.0))
	for g in _gestures():
		print("")
		print("· %s (start staza %d)" % [g["name"], g["lane"]])
		print("    prst pređe %s px u: %s ms" % [
			"/".join(PROBE_PX.map(func(p: float) -> String: return str(int(p)))),
			"/".join(PROBE_PX.map(func(p: float) -> String: return "%.0f" % (_cross_time(g, p) * 1000.0)))])
		var plain: Dictionary = {}
		for pair in scripts:
			var res := await _measure(pair[1], g, false)
			plain = res
			print("    %-5s staze %s · potezi u %s ms · prag(50) → 1. potez %s ms · kašnjenje rasporeda ≤ %.1f ms" % [
				pair[0], str(res["lanes"]), str(res["times"]), res["lag"], float(res["slip"]) * 1000.0])
		# Run tap: isti swipe uz uključen tap (novi kod) — mora biti isto kao bez tapa.
		var tapped := await _measure(scripts[-1][1], g, true)
		var same := _same_moves(plain, tapped)
		diff = diff or not same
		var verdict := "RAZLIKA"
		if same:
			verdict = "isto kao bez tapa" if tapped["times"] == plain["times"] \
				else "iste staze, isti 1. potez (kasniji čeka slijetanje u stvarnom vremenu)"
		print("    %-5s staze %s · potezi u %s ms · kašnjenje rasporeda ≤ %.1f ms · %s" % [
			"+tap", str(tapped["lanes"]), str(tapped["times"]), float(tapped["slip"]) * 1000.0, verdict])
	print("")
	print("— Run tap: tap geste (Tap to move uključen, tap_gate pušta), potez = u frejmu puštanja prsta")
	for g in _tap_gestures():
		print("")
		print("· %s (start staza %d, %d tapova)" % [g["name"], g["lane"], _count_ups(g["events"])])
		for pair in scripts:
			var res := await _measure_taps(pair[1], g)
			print("    %-5s staze %s · potezi u %s ms · na svom puštanju %d / %d · kašnjenje rasporeda ≤ %.1f ms" % [
				pair[0], str(res["lanes"]), str(res["times"]), res["on_up"], res["moves"], float(res["slip"]) * 1000.0])
	print("")
	print("— Run tap: trošak _input (%d tapova, medijan od %d, µs po tapu = pritisak + puštanje + emulirani miš)" % [
		COST_TAPS, COST_REPEATS])
	for pair in scripts:
		await _input_cost(pair[0], pair[1])
	gs.set("tap_to_move", tap_was)
	print("")
	print("run_lane_swipe_bench DIFF" if diff else "run_lane_swipe_bench OK")
	quit(1 if diff else 0)


## Run tap: swipe uz uključen tap = isti kao bez njega — iste staze i isti 1. potez (okida ga događaj
## prsta, u planiranom trenutku). Vrijeme kasnijeg poteza (druga staza poslije slijetanja) se ne poredi:
## zavisi od Pipovog tweena u stvarnom vremenu, pa i stari / novi s istom logikom odstupaju za
## 1–4 frejma (2026-12-31: dug potez 0 → 2, stari 200 ms, novi 267 ms).
func _same_moves(a: Dictionary, b: Dictionary) -> bool:
	if a["lanes"] != b["lanes"]:
		return false
	var ta: Array = a["times"]
	var tb: Array = b["times"]
	if ta.size() != tb.size():
		return false
	return ta.is_empty() or absf(float(ta[0]) - float(tb[0])) < 0.5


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


func _spawn(script: Script, lane: int) -> Area2D:
	var p := Area2D.new()
	p.set_script(script)
	var pv := Node2D.new()
	pv.name = "PipVisual"
	p.add_child(pv)
	root.add_child(p)
	await process_frame
	p.call("setup_lanes", LANES.duplicate())
	p.set("lane_index", lane)
	p.call("_apply_lane", false)
	return p


## `tap_on`: Tap to move uključen i tap_gate pušta sve (run tap); inače isključen, kao prije.
func _set_tap(p: Area2D, tap_on: bool) -> void:
	root.get_node("GameState").set("tap_to_move", tap_on)
	if tap_on:
		p.set("tap_gate", func(_at: Vector2) -> bool: return true)


func _measure(script: Script, g: Dictionary, tap_on: bool = false) -> Dictionary:
	var p := await _spawn(script, int(g["lane"]))
	_set_tap(p, tap_on)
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


# --- Run tap ---------------------------------------------------------------------------------

## Tap geste: [ms, "down" / "drag" / "up", x, index, dy]; y = START.y (+ dy pomak prsta).
func _tap_gestures() -> Array:
	return [
		{"name": "dva palca L-D-L-D, tap svakih 170 ms (dodir 80 ms)", "lane": 1,
			"events": _alternate(8, 170, 80, 0.0)},
		{"name": "dva palca L-D-L-D, tap svakih 150 ms (dodir 100 ms)", "lane": 1,
			"events": _alternate(8, 150, 100, 0.0)},
		{"name": "dva palca preklopljeno: tap svakih 100 ms, dodir 150 ms (index 0 i 1)", "lane": 1,
			"events": _alternate(8, 100, 150, 0.0)},
		{"name": "brže od skoka: tap svakih 60 ms (dodir 40 ms)", "lane": 1,
			"events": _alternate(6, 60, 40, 0.0)},
		{"name": "isti palac desno tri puta (150 ms) sa staze 0", "lane": 0,
			"events": [[0, "down", 850.0, 0, 0.0], [70, "up", 850.0, 0, 0.0], [150, "down", 850.0, 0, 0.0],
				[220, "up", 850.0, 0, 0.0], [300, "down", 850.0, 0, 0.0], [370, "up", 850.0, 0, 0.0]]},
		{"name": "tap s pomakom prsta 12 px (~0,8 mm)", "lane": 1, "events": _alternate(2, 200, 80, 12.0)},
		{"name": "tap s pomakom prsta 20 px (~1,3 mm)", "lane": 1, "events": _alternate(2, 200, 80, 20.0)},
		{"name": "tap s pomakom prsta 30 px (~2 mm, iznad TAP_MAX_PX 24 — ni tap ni swipe)", "lane": 1,
			"events": _alternate(2, 200, 80, 30.0)},
	]


## n tapova naizmjenično (paran = lijevo), početak svakih `period` ms, dodir `contact` ms, pomak `drift` px
## (okomito, na pola dodira). Index kao Android: najmanji slobodan id dok je prst dolje.
func _alternate(n: int, period: int, contact: int, drift: float) -> Array:
	var raw: Array = []
	for i in n:
		var x: float = THUMB_X[i % 2]
		raw.append([i * period, "down", x, i, 0.0])
		if drift > 0.0:
			raw.append([i * period + int(float(contact) * 0.5), "drag", x, i, drift])
		raw.append([i * period + contact, "up", x, i, drift])
	raw.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) != int(b[0]):
			return int(a[0]) < int(b[0])
		return str(a[1]) == "up" and str(b[1]) != "up")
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
		elif str(e[1]) == "up":
			busy.erase(id_of[tap])
		out.append([int(e[0]), str(e[1]), float(e[2]), int(id_of[tap]), float(e[4])])
	return out


func _count_ups(events: Array) -> int:
	return events.filter(func(e: Array) -> bool: return str(e[1]) == "up").size()


func _measure_taps(script: Script, g: Dictionary) -> Dictionary:
	var p := await _spawn(script, int(g["lane"]))
	_set_tap(p, true)
	_moves.clear()
	p.connect("lane_changed", func(lane: int) -> void: _moves.append([_now, lane]))
	var ups: Array = []
	var start_us := Time.get_ticks_usec()
	var slip := 0.0
	for e: Array in g["events"]:
		_now = _deliver(float(e[0]) / 1000.0)
		while float(Time.get_ticks_usec() - start_us) / 1000000.0 < _now:
			await process_frame
		slip = maxf(slip, float(Time.get_ticks_usec() - start_us) / 1000000.0 - _now)
		var pos := Vector2(float(e[2]), START.y)
		match str(e[1]):
			"down":
				_push_touch(pos, true, int(e[3]))
			"drag":
				_push_drag(pos + Vector2(0.0, float(e[4])), Vector2(0.0, float(e[4])), int(e[3]))
			"up":
				ups.append(_now)
				_push_touch(pos + Vector2(0.0, float(e[4])), false, int(e[3]))
	await process_frame
	p.queue_free()
	await process_frame
	var times: Array = []
	var lanes: Array = []
	var on_up := 0
	for m in _moves:
		times.append(int(round(float(m[0]) * 1000.0)))
		lanes.append(int(m[1]))
		if ups.has(m[0]):
			on_up += 1
	return {"lanes": lanes, "times": times, "on_up": on_up, "moves": _moves.size(), "slip": slip}


## µs po tapu kroz pravi push_input (Player je jedini čvor s _input): isključen tap, uključen tap koji
## gate odbija (samo provjera), uključen tap s korakom (provjera + tween staze, kao swipe potez) i, za
## poređenje, swipe potez (pritisak, 3 uzorka, puštanje).
func _input_cost(label: String, script: Script) -> void:
	var modes := ["tap isključen", "tap uključen, gate odbija", "tap uključen, korak", "swipe potez (poređenje)"]
	for mode: String in modes:
		var p := await _spawn(script, 1)
		var gs := root.get_node("GameState")
		gs.set("tap_to_move", mode != "tap isključen")
		var allow := mode != "tap uključen, gate odbija"
		p.set("tap_gate", func(_at: Vector2) -> bool: return allow)
		var runs: Array[float] = []
		for _r in COST_REPEATS:
			var t0 := Time.get_ticks_usec()
			for i in COST_TAPS:
				var pos := Vector2(THUMB_X[i % 2], START.y)
				if mode.begins_with("swipe"):
					var dx := 90.0 if i % 2 == 0 else -90.0
					_push_touch(START, true)
					for k in range(1, 4):
						_push_drag(START + Vector2(dx * float(k) / 3.0, 0.0), Vector2(dx / 3.0, 0.0))
					_push_touch(START + Vector2(dx, 0.0), false)
				else:
					_push_touch(pos, true)
					_push_touch(pos, false)
			runs.append(float(Time.get_ticks_usec() - t0) / float(COST_TAPS))
			await process_frame
		runs.sort()
		print("    %-5s %-30s %6.2f µs (min %.2f, max %.2f)" % [label, mode, runs[runs.size() >> 1], runs[0], runs[-1]])
		p.queue_free()
		await process_frame


## Frejm (60 Hz) u kojem Input isporuči događaj nastao u trenutku t.
func _deliver(t: float) -> float:
	return ceilf(t / FRAME - 0.0001) * FRAME


## Emulirani miš ide samo uz prst 0 (Android / Godot emulacija dodira).
func _push_touch(pos: Vector2, pressed: bool, index: int = 0) -> void:
	if index == 0:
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
	root.push_input(ev, true)


func _push_drag(pos: Vector2, rel: Vector2, index: int = 0) -> void:
	if index == 0:
		var mm := InputEventMouseMotion.new()
		mm.device = InputEvent.DEVICE_ID_EMULATION
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		mm.position = pos
		mm.global_position = pos
		mm.relative = rel
		root.push_input(mm, true)
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = pos
	ev.relative = rel
	ev.velocity = rel / FRAME
	root.push_input(ev, true)

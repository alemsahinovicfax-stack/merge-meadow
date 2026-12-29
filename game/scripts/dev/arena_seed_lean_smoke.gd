extends SceneTree

## Build 24 · C7 — iste sjemenke se „pogledaju“ (dizajn-sljedeci-talas § 12.10), PRAVI
## InputEventScreenTouch / ScreenDrag kroz viewport. Tajmer Arene se vrti ručno (`_process(DT)`).
##   1  prst uhvati djetelinu: tačno 8 najbližih djetelina T1 nagne crtež prema prstu (do ±6°, za
##      0,2 s); tratinčice i djetelina T2 ne; čvor sjemenke se ne okreće (dodir isti)
##   2  prst ode u drugi ugao: za REFRESH_SEC se naginje 8 najbližih NOVOM mjestu, ostale se vrate
##   3  puštanje: sve uspravne za 0,25 s (i T2 ako je magnet spojio par pri puštanju)
##   4  Reduce motion: ništa se ne naginje
##   5  Auto Merge (nivo 4): par djetelina leti, igrač uhvati treću — par u letu ostaje uspravan,
##      sleti i spoji se; držana sjemenka ostaje pod prstom u pozi vučenja; slobodne se naginju
## Pokretanje: godot --headless --path game -s res://scripts/dev/arena_seed_lean_smoke.gd

const ARENA := "res://scenes/camp/merge_arena.tscn"
const DT := 1.0 / 60.0
const COLS := [0.12, 0.37, 0.62, 0.87]
const ROWS := [0.15, 0.38, 0.61, 0.84]

var _backup := ""
var _failed := false
var _gs: Node
var _arena: Node
var _auto: Node
var _lean: Object
var _next_id := 9800
var _season := ""
var AM: GDScript
var LEAN: GDScript
var CHIP: GDScript


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("arena_seed_lean_smoke: %s" % msg)


func _check(ok: bool, msg: String) -> bool:
	if not ok:
		_fail(msg)
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _step(sec: float) -> void:
	var n := int(ceil(sec / DT - 0.001))
	for i in n:
		_arena.call("_process", DT)
		if i % 6 == 5:
			await process_frame
	await process_frame


func _pt(frac: Vector2) -> Vector2:
	var b: Rect2 = _arena.call("_playfield_bounds")
	return b.position + b.size * frac


func _screen_of(chip: Control) -> Vector2:
	return chip.get_global_rect().get_center()


func _screen_pt(frac: Vector2) -> Vector2:
	var pf: Control = _arena.get("playfield")
	return pf.get_global_transform_with_canvas() * _pt(frac)


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _drag(from: Vector2, to: Vector2, steps: int = 12) -> void:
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
		_arena.call("_process", DT)
		await process_frame


func _set_level(level: int) -> void:
	(_gs.call("_upgrade_row", _season) as Dictionary)["automerge"] = level


func _clear() -> void:
	_arena.call("_clear_field_chips")
	_arena.set("_session_open", false)
	_arena.call("_clear_combo")
	_gs.set("seed_bag", {})
	await _frames(2)


func _spawn(entries: Array) -> Array:
	var data: Array = []
	for e in entries:
		_next_id += 1
		data.append({"chip_id": _next_id, "type_id": str(e[0]), "tier": int(e[1])})
	_arena.call("_start_session_if_needed")
	var chips: Array = _arena.call("_spawn_poured_chips", data)
	for i in chips.size():
		var chip: Node = chips[i]
		chip.call("_ensure_art")
		chip.call("set_center", _pt(entries[i][2]))
		_arena.call("_sync_chip_pos", chip)
	return chips


## Ugao crteža (stvarni, iz čvora Tilt — roditelja crteža Art).
func _art_rot(chip: Control) -> float:
	var tilt := chip.get_node_or_null("Tilt") as Node2D
	return tilt.rotation if tilt != null else 0.0


func _leaning(chips: Array) -> Array:
	var out: Array = []
	for c in chips:
		if is_instance_valid(c) and absf(_art_rot(c)) > 0.0001:
			out.append(c)
	return out


## 8 najbližih iste vrste i tiera (bez držane), po centrima sada.
func _nearest8(held: Control, chips: Array) -> Array:
	var near: Array = []
	for c in chips:
		if not is_instance_valid(c) or c == held:
			continue
		if str(c.get("type_id")) != str(held.get("type_id")) or int(c.get("tier")) != int(held.get("tier")):
			continue
		near.append([(c.call("get_center") as Vector2).distance_to(held.call("get_center")), c])
	near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var out: Array = []
	for i in mini(8, near.size()):
		out.append(near[i][1])
	return out


func _same_set(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for x in a:
		if not b.has(x):
			return false
	return true


func _names(chips: Array) -> String:
	var parts: Array = []
	for c in chips:
		parts.append(str(Vector2i(c.call("get_center"))))
	return ", ".join(parts)


func _restore_and_quit() -> void:
	_gs.set("reduce_motion", false)
	_set_level(0)
	CampSmokeUtil.restore_save(self, _backup)
	_gs.call("load_player_save")
	if _failed:
		print("arena_seed_lean_smoke FAILED")
		quit(1)
		return
	print("arena_seed_lean_smoke OK")
	quit(0)


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = get_root().get_node("GameState")
	AM = load("res://scripts/camp/arena_auto_merge.gd")
	LEAN = load("res://scripts/camp/arena_seed_lean.gd")
	CHIP = load("res://scripts/camp/arena_seed_chip.gd")
	_season = str(_gs.get("active_season_id"))
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.set("reduce_motion", false)
	_set_level(0)
	_gs.set("seed_bag", {})
	change_scene_to_file(ARENA)
	await _frames(14)
	_arena = current_scene
	if _arena == null or not _arena.has_method("get_seed_lean"):
		_fail("Arena without the seed lean")
		_restore_and_quit()
		return
	_auto = _arena.call("get_auto_merge")
	_lean = _arena.call("get_seed_lean")
	_arena.set_process(false)
	var pest: Node = _arena.get("_pest")
	if pest != null:
		pest.set_process(false)
	await _case_grid()
	await _case_reduce_motion()
	await _case_auto_merge()
	await _clear()
	_restore_and_quit()


## Mreža 4×4: držana djetelina u (1,1), donji desni ugao prazan (tamo ide prst), 2 tratinčice,
## 1 djetelina T2, ostalo 11 djetelina T1. Mali pomaci (bez jednakih udaljenosti na granici 8.).
func _case_grid() -> void:
	await _clear()
	var entries: Array = []
	var held_i := -1
	var k := 0
	for r in ROWS.size():
		for c in COLS.size():
			var at := Vector2(COLS[c] + 0.006 * k, ROWS[r] + 0.004 * ((k * 7) % 5))
			k += 1
			if r == 3 and c == 3:
				continue
			if r == 1 and c == 1:
				held_i = entries.size()
				entries.append(["clover", 1, at])
			elif (r == 0 and c == 2) or (r == 2 and c == 0):
				entries.append(["daisy", 1, at])
			elif r == 1 and c == 2:
				entries.append(["clover", 2, at])
			else:
				entries.append(["clover", 1, at])
	var chips := _spawn(entries)
	# Vrsta ima put do T3 → puštanje ne vraća polje u vreću (_resolve_t3_starved_types).
	_gs.set("seed_bag", {"clover": 8, "daisy": 8})
	var held: Control = chips[held_i]
	var others: Array = []
	for c in chips:
		if c != held:
			others.append(c)
	var clovers_before := _count("clover")
	var p0 := _screen_of(held)
	_touch(p0, true)
	_check(bool(held.call("is_dragging")), "1: the finger holds the clover")
	await _step(0.25)
	var leaning := _leaning(others)
	var want := _nearest8(held, chips)
	_check(want.size() == 8, "1: test grid has 8 nearest (%d)" % want.size())
	_check(_same_set(leaning, want), "1: exactly the 8 nearest same seeds lean — leaning [%s], want [%s]" % [_names(leaning), _names(want)])
	var full := deg_to_rad(float(LEAN.get_script_constant_map()["LEAN_DEG"]))
	for c in leaning:
		var dx: float = (held.call("get_center") as Vector2).x - (c.call("get_center") as Vector2).x
		var rot := _art_rot(c)
		_check(absf(rot) <= full + 0.0001, "1: at most ±6° (%.2f°)" % rad_to_deg(rot))
		_check(is_zero_approx(dx) or signf(rot) == signf(dx), "1: the top leans toward the finger (dx %.0f, %.2f°)" % [dx, rad_to_deg(rot)])
		_check(is_zero_approx((c as Control).rotation), "1: the seed node itself is not rotated")
	for c in chips:
		if str(c.get("type_id")) == "daisy" or int(c.get("tier")) == 2:
			_check(is_zero_approx(_art_rot(c)), "1: %s T%d does not lean" % [c.get("type_id"), c.get("tier")])
	_check(is_zero_approx(_art_rot(held)), "1: the held seed's drawing is upright (the node carries the -3° drag tilt)")
	# 2: prst u prazan donji desni ugao.
	var p1 := _screen_pt(Vector2(COLS[3], ROWS[3]))
	await _drag(p0, p1, 14)
	await _step(float(LEAN.get_script_constant_map()["REFRESH_SEC"]) + 0.25)
	leaning = _leaning(others)
	want = _nearest8(held, chips)
	_check(_same_set(leaning, want), "2: after the finger moves, the 8 nearest to the new spot lean — leaning [%s], want [%s]" % [_names(leaning), _names(want)])
	var toward := 0
	var right := 0
	for c in leaning:
		var dx: float = (held.call("get_center") as Vector2).x - (c.call("get_center") as Vector2).x
		if signf(_art_rot(c)) == signf(dx):
			toward += 1
		if _art_rot(c) > 0.0:
			right += 1
	_check(toward == leaning.size(), "2: all lean toward the finger's new spot (%d / %d)" % [toward, leaning.size()])
	_check(right >= 5, "2: most now lean right, toward the right corner (%d / %d)" % [right, leaning.size()])
	# 3: puštanje.
	_touch(p1, false)
	await _step(0.25)
	_check(_leaning(chips).is_empty(), "3: all upright 0.25 s after release ([%s])" % _names(_leaning(chips)))
	_check(not bool(_lean.call("is_active")), "3: nothing left for the lean to do")
	# Puštanje u uglu može spojiti djetelinu koju je magnet privukao — to je igra, ne nagib; i nova
	# T2 (ako je nastala) stoji uspravno.
	_check(_leaning(_arena.get("_chips")).is_empty(), "3: every seed on the field upright (clovers %d → %d)" % [clovers_before, _count("clover")])


func _case_reduce_motion() -> void:
	await _clear()
	_gs.set("reduce_motion", true)
	var chips := _spawn([
		["clover", 1, Vector2(0.2, 0.3)], ["clover", 1, Vector2(0.6, 0.3)], ["clover", 1, Vector2(0.8, 0.7)],
	])
	_gs.set("seed_bag", {"clover": 8})
	var p0 := _screen_of(chips[0])
	_touch(p0, true)
	await _step(0.3)
	_check(_leaning(chips).is_empty(), "4: Reduce motion — nothing leans")
	_touch(p0, false)
	await _step(0.1)
	_gs.set("reduce_motion", false)


func _case_auto_merge() -> void:
	await _clear()
	_set_level(4)
	_auto.call("set_seed", 11)
	var chips := _spawn([
		["clover", 1, Vector2(0.15, 0.2)], ["clover", 1, Vector2(0.85, 0.2)],
		["clover", 1, Vector2(0.2, 0.75)], ["clover", 1, Vector2(0.8, 0.75)], ["clover", 1, Vector2(0.5, 0.8)],
	])
	_gs.set("seed_bag", {"clover": 8})
	_auto.call("reset_round")
	_auto.set("_t", float(_auto.call("interval")))
	_auto.set("_recheck", 0.0)
	await _step(DT)
	if bool(_auto.call("is_aiming")):
		await _step(float(AM.get_script_constant_map()["AIM_SEC"]) + DT)
	if not _check(bool(_auto.call("is_flying")), "5: an Auto Merge flight starts"):
		_set_level(0)
		return
	await _step(0.06)
	var pair: Array = _auto.call("flight_chips")
	var merges := int(_auto.get("merges_this_round"))
	var held: Control = null
	for c in chips:
		if not pair.has(c):
			held = c
			break
	var press := _screen_of(held)
	_touch(press, true)
	_check(bool(held.call("is_dragging")), "5: the finger holds a free clover during the flight")
	for i in 6:
		await _step(0.05)
		for c in pair:
			if is_instance_valid(c) and bool(c.call("is_auto_flying")):
				_check(is_zero_approx(_art_rot(c)), "5: a flying seed stays upright")
	var free_leaning := 0
	for c in chips:
		if c != held and not pair.has(c) and absf(_art_rot(c)) > 0.0001:
			free_leaning += 1
	_check(free_leaning == 2, "5: the 2 free clovers lean while the pair flies (%d)" % free_leaning)
	await _step(0.6)
	_check(int(_auto.get("merges_this_round")) == merges + 1, "5: the pair landed and merged")
	_check(bool(held.call("is_dragging")) and _screen_of(held).distance_to(press) < 12.0, "5: the held clover stays under the finger")
	_check(absf(held.rotation - float(CHIP.get_script_constant_map()["DRAG_ROT"])) < 0.001 and is_zero_approx(_art_rot(held)), "5: the held clover keeps its drag pose")
	for c in _arena.get("_chips"):
		if int(c.get("tier")) == 2:
			_check(is_zero_approx(_art_rot(c)), "5: the new T2 does not lean (another tier)")
	_touch(press, false)
	await _step(0.3)
	_check(_leaning(_arena.get("_chips")).is_empty(), "5: all upright after release")
	_set_level(0)


func _count(type_id: String) -> int:
	var n := 0
	for raw in _arena.get("_chips"):
		var chip := raw as Control
		if is_instance_valid(chip) and str(chip.get("type_id")) == type_id:
			n += 1
	return n

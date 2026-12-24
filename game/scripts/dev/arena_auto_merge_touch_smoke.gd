extends SceneTree

## Build 22 · Auto Merge — prst na sjemenci u letu, PRAVI InputEventScreenTouch / ScreenDrag kroz viewport
## (boost-auto-merge.md § 3, pravila 2 i 4). Tajmer Arene se vrti ručno (`_process(DT)`).
## Build 22 P12 (vlasnik: „kada animacija krene da je ništa ne može zaustaviti"):
##   1  prst na sjemenku u letu (pritisak + vučenje): ništa se ne uhvati — ni ona ni sjemenka ispod;
##      par sleti i spoji se;
##   2  tap (pritisak + puštanje) na sjemenku u letu: let ide dalje i spoji se, polje dosljedno;
##   3  igrač drži sjemenku jedne grupe: par druge grupe se sam spoji, držana sjemenka ostaje u prstu;
##   4  tap na prazno polje usred leta ne mijenja ništa — par sleti i spoji se;
##   5  brza igra na nivou 4: igrač ručno spaja (i istu grupu) i tapka sjemenke u letu za vrijeme
##      letova — svaki let koji je krenuo sleti tačno jednom, nijedan se ne poništi.
## Build 22 P13 (vlasnik: „auto merge ne može iz ruke igrača uzeti sjeme … nego da uzme neko drugo"):
##   6  prst stigne na sjemenku dok njen par NIŠANI (izabran, još miruje): igrač je uhvati i zadrži,
##      par se odbaci, leti drugi par; jedini par u ruci → čeka; upravo puštena sjemenka se ne bira
##      dok ne prođe TOUCH_GRACE_SEC, onda opet može.
## Pokretanje: godot --headless --path game -s res://scripts/dev/arena_auto_merge_touch_smoke.gd

const ARENA := "res://scenes/camp/merge_arena.tscn"
const DT := 1.0 / 60.0

var _backup := ""
var _failed := false
var _gs: Node
var _arena: Node
var _auto: Node
var _next_id := 9700
var _season := ""
var AM: GDScript


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("arena_auto_merge_touch_smoke: %s" % msg)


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


## Centar sjemenke u koordinatama viewporta (gdje prst dodiruje ekran).
func _screen_of(chip: Control) -> Vector2:
	return chip.get_global_rect().get_center()


## Tačka polja (udio) u koordinatama viewporta.
func _screen_pt(frac: Vector2) -> Vector2:
	var pf: Control = _arena.get("playfield")
	return pf.get_global_transform_with_canvas() * _pt(frac)


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _drag(from: Vector2, to: Vector2, steps: int = 10) -> void:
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
	var row: Dictionary = _gs.call("_upgrade_row", _season)
	row["automerge"] = level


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
		chip.call("set_center", _pt(entries[i][2]))
		_arena.call("_sync_chip_pos", chip)
	return chips


func _flying() -> bool:
	return bool(_auto.call("is_flying"))


func _merges() -> int:
	return int(_auto.get("merges_this_round"))


func _fill_timer() -> void:
	_auto.set("_t", float(_auto.call("interval")))
	_auto.set("_recheck", 0.0)


func _fire_now() -> bool:
	_fill_timer()
	await _step(DT)
	# P13 · pravilo 4b: izabran par prvo nišani AIM_SEC (miruje, može se uhvatiti), pa leti.
	if bool(_auto.call("is_aiming")):
		await _step(float(_auto.get_script().get("AIM_SEC")) + DT)
	return _flying()


func _field_consistent(tag: String) -> void:
	var chips: Array = _arena.get("_chips")
	var data: Dictionary = _arena.get("_chip_data")
	_check(chips.size() == data.size(), "%s: chip data (%d) matches the field (%d)" % [tag, data.size(), chips.size()])
	for chip in chips:
		_check(not bool(chip.call("is_auto_flying")), "%s: nothing left marked flying" % tag)
		var d: Dictionary = data.get(int(chip.get("chip_id")), {})
		_check(not d.is_empty() and int(d.get("tier", 0)) == int(chip.get("tier")), "%s: chip data tier matches" % tag)


func _restore_and_quit() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	_gs.call("load_player_save")
	if _failed:
		print("arena_auto_merge_touch_smoke FAILED")
		quit(1)
		return
	print("arena_auto_merge_touch_smoke OK")
	quit(0)


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = get_root().get_node("GameState")
	AM = load("res://scripts/camp/arena_auto_merge.gd")
	_season = str(_gs.get("active_season_id"))
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.set("seed_bag", {})
	change_scene_to_file(ARENA)
	await _frames(14)
	_arena = current_scene
	_auto = _arena.call("get_auto_merge") if _arena != null and _arena.has_method("get_auto_merge") else null
	if _auto == null:
		_fail("Auto Merge missing in the Arena")
		_restore_and_quit()
		return
	_arena.set_process(false)
	_auto.call("set_seed", 11)
	_set_level(4)
	await _case_grab_and_drag()
	await _case_tap_flying()
	await _case_hold_other_group()
	await _case_tap_empty_field()
	await _case_rapid_player()
	await _case_grab_aimed()
	await _clear()
	_restore_and_quit()


func _case_grab_and_drag() -> void:
	await _clear()
	var all := _spawn([
		["clover", 1, Vector2(0.15, 0.2)], ["clover", 1, Vector2(0.85, 0.2)],
		["clover", 1, Vector2(0.2, 0.55)], ["clover", 1, Vector2(0.8, 0.55)],
	])
	if not _check(await _fire_now(), "1: flight starts"):
		return
	await _step(0.12)
	var pair: Array = _auto.call("flight_chips")
	var a: Control = pair[0]
	var press := _screen_of(a)
	_touch(press, true)
	_check(_flying() and int(_auto.get("cancels_this_round")) == 0, "1: finger on a flying seed keeps the flight (P12)")
	for chip in all:
		_check(not bool(chip.call("is_dragging")), "1: nothing is grabbed — not the flying seed, not one under it")
	var target := _screen_pt(Vector2(0.5, 0.38))
	await _drag(press, target)
	await _step(0.6)
	_check(not _flying() and _merges() == 1, "1: the pair landed and merged under the finger")
	for chip in all:
		_check(not is_instance_valid(chip) or not bool(chip.call("is_dragging")), "1: dragging the finger moved no seed")
	_touch(target, false)
	await _frames(2)
	_field_consistent("1")


func _case_tap_flying() -> void:
	await _clear()
	_spawn([
		["clover", 1, Vector2(0.15, 0.2)], ["clover", 1, Vector2(0.85, 0.2)],
		["clover", 1, Vector2(0.2, 0.55)], ["clover", 1, Vector2(0.8, 0.55)],
	])
	if not _check(await _fire_now(), "2: flight starts"):
		return
	await _step(0.2)
	var pair: Array = _auto.call("flight_chips")
	var a: Control = pair[0]
	var at := _screen_of(a)
	_touch(at, true)
	_touch(at, false)
	await _frames(2)
	_check(_flying() and int(_auto.get("cancels_this_round")) == 0, "2: tap does not stop the flight (P12)")
	_check(not bool(a.call("is_dragging")), "2: tap does not leave a seed in the finger")
	await _step(0.6)
	_check(not _flying() and _merges() == 1, "2: the tapped pair lands and merges")
	_field_consistent("2")


func _case_hold_other_group() -> void:
	await _clear()
	var c := _spawn([
		["clover", 1, Vector2(0.15, 0.2)], ["clover", 1, Vector2(0.85, 0.2)], ["clover", 1, Vector2(0.5, 0.3)],
		["daisy", 1, Vector2(0.2, 0.55)], ["daisy", 1, Vector2(0.8, 0.55)],
	])
	var held: Control = c[0]
	var press := _screen_of(held)
	_touch(press, true)
	_check(bool(held.call("is_dragging")), "3: finger holds a clover")
	await _step(2.2 + float(AM.AIM_SEC))
	var pair: Array = _auto.call("flight_chips")
	_check(pair.size() == 2 and str(pair[0].get("type_id")) == "daisy", "3: the daisy pair flies while a clover is held")
	await _step(0.6)
	_check(_merges() == 1, "3: daisy pair merged")
	_check(bool(held.call("is_dragging")) and int(held.get("tier")) == 1, "3: held clover never taken")
	_check((_screen_of(held)).distance_to(press) < 12.0, "3: held clover still under the finger")
	_touch(press, false)
	await _frames(2)
	_field_consistent("3")


func _case_tap_empty_field() -> void:
	await _clear()
	_spawn([["clover", 1, Vector2(0.15, 0.2)], ["clover", 1, Vector2(0.85, 0.2)], ["daisy", 1, Vector2(0.5, 0.6)]])
	if not _check(await _fire_now(), "4: flight starts"):
		return
	await _step(0.1)
	var empty := _screen_pt(Vector2(0.5, 0.42))
	_touch(empty, true)
	_touch(empty, false)
	_check(_flying(), "4: tap on an empty spot keeps the flight")
	await _step(0.6)
	_check(_merges() == 1, "4: pair landed and merged")
	_field_consistent("4")


## Dvije ne-leteće sjemenke iste grupe za ručni spoj; prvo iz grupe para u letu (najteži slučaj).
func _manual_pair(flying: Array) -> Array:
	var groups := {}
	for raw in _arena.get("_chips"):
		var chip := raw as Control
		if not is_instance_valid(chip) or chip.is_queued_for_deletion():
			continue
		if bool(chip.call("is_auto_flying")) or bool(chip.call("is_dragging")) or int(chip.get("tier")) >= 3:
			continue
		var key := "%s:%d" % [str(chip.get("type_id")), int(chip.get("tier"))]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(chip)
	var prefer := ""
	if not flying.is_empty():
		prefer = "%s:%d" % [str(flying[0].get("type_id")), int(flying[0].get("tier"))]
	if groups.has(prefer) and (groups[prefer] as Array).size() >= 2:
		return [(groups[prefer] as Array)[0], (groups[prefer] as Array)[1]]
	for key in groups:
		if (groups[key] as Array).size() >= 2:
			return [(groups[key] as Array)[0], (groups[key] as Array)[1]]
	return []


func _stock_field() -> void:
	var entries: Array = []
	for i in 12:
		var type_id := "clover" if i % 2 == 0 else "daisy"
		entries.append([type_id, 1, Vector2(0.12 + 0.25 * float(i % 4), 0.14 + 0.24 * float(i / 4))])
	_spawn(entries)


func _case_rapid_player() -> void:
	await _clear()
	_auto.call("set_seed", 5)
	var started: Array[int] = [0]
	var on_start := func(_a: Variant, _b: Variant, _m: Variant) -> void:
		started[0] += 1
	_auto.connect("flight_started", on_start)
	_stock_field()
	var during := 0
	var taps := 0
	var elapsed := 0.0
	while elapsed < 16.0:
		if (_arena.get("_chips") as Array).size() < 10:
			_stock_field()
		if not _flying():
			await _step(DT * 2.0)
			elapsed += DT * 2.0
			continue
		var pair: Array = _auto.call("flight_chips")
		if taps < 4:
			var at := _screen_of(pair[0])
			_touch(at, true)
			_touch(at, false)
			taps += 1
		var move := _manual_pair(pair)
		if move.is_empty():
			await _step(DT)
			elapsed += DT
			continue
		var x: Control = move[0]
		var y: Control = move[1]
		var from := _screen_of(x)
		_touch(from, true)
		if not bool(x.call("is_dragging")):
			_touch(from, false)
			await _step(DT)
			elapsed += DT
			continue
		await _drag(from, _screen_of(y), 6)
		# Meta može nestati za vrijeme vučenja (Magnet spoj, Nibbs) — pusti prst gdje je bio cilj.
		var drop_at := _screen_of(y) if is_instance_valid(y) else (_screen_of(x) if is_instance_valid(x) else from)
		_touch(drop_at, false)
		await _frames(1)
		elapsed += DT * 6.0
		var x_gone := not is_instance_valid(x) or x.is_queued_for_deletion() or not (_arena.get("_chips") as Array).has(x)
		var y_up := is_instance_valid(y) and int(y.get("tier")) >= 2
		if x_gone or y_up:
			during += 1
	# Kraj: sačekaj da zadnji par (nišan P13 + let) sleti; poslije odbačenog nišana tajmer je pun,
	# pa novi par može krenuti i u ovom koraku — zato petlja, ne fiksno vrijeme.
	var tail := 0.0
	while tail < 3.0 and (bool(_auto.call("is_aiming")) or _flying() or tail < 0.1):
		await _step(DT * 3.0)
		tail += DT * 3.0
	_auto.disconnect("flight_started", on_start)
	print("5: flights %d, merges %d, by hand during flights %d, taps on flying seeds %d" % [started[0], _merges(), during, taps])
	_check(started[0] >= 5, "5: several flights in 16 s at level 4 (%d)" % started[0])
	_check(int(_auto.get("flights_this_round")) == started[0], "5: one round (no reset mid-test)")
	_check(not _flying(), "5: last flight landed")
	_check(_merges() == started[0], "5: every started flight landed exactly once (%d flights, %d merges)" % [started[0], _merges()])
	_check(int(_auto.get("cancels_this_round")) == 0, "5: no flight was cancelled (%d)" % int(_auto.get("cancels_this_round")))
	_check(during >= 4, "5: the player merged by hand during flights (%d)" % during)
	_check(taps >= 4, "5: the player tapped flying seeds (%d)" % taps)
	_field_consistent("5")


func _case_grab_aimed() -> void:
	# Po 4 iste (2 grupe): nijedna vrsta nije „izgladnjela" (bez puta do ★3 Arena usisa ostatak).
	await _clear()
	_auto.call("set_seed", 11)
	_spawn([
		["clover", 1, Vector2(0.15, 0.12)], ["clover", 1, Vector2(0.85, 0.12)],
		["clover", 1, Vector2(0.15, 0.36)], ["clover", 1, Vector2(0.85, 0.36)],
		["daisy", 1, Vector2(0.15, 0.6)], ["daisy", 1, Vector2(0.85, 0.6)],
		["daisy", 1, Vector2(0.15, 0.84)], ["daisy", 1, Vector2(0.85, 0.84)],
	])
	_fill_timer()
	await _step(DT)
	if not _check(bool(_auto.call("is_aiming")) and not _flying(), "6: pair aims first (not flying yet)"):
		return
	var aimed: Array = _auto.call("aim_chips")
	var mine: Control = aimed[0]
	var group := str(mine.get("type_id"))
	var press := _screen_of(mine)
	_touch(press, true)
	_check(bool(mine.call("is_dragging")), "6: the finger catches the aimed seed")
	await _step(DT)
	_check(str(_auto.get("last_drop_reason")) == "grab", "6: aim dropped because the player grabbed (%s)" % str(_auto.get("last_drop_reason")))
	var next: Array = _auto.call("aim_chips")
	_check(next.size() == 2 and str(next[0].get("type_id")) != group and str(next[1].get("type_id")) != group,
		"6: Auto Merge aims at the other group, not the hand")
	await _step(float(AM.AIM_SEC) + 0.7)
	_check(_merges() == 1, "6: the other pair merged (%d)" % _merges())
	_check(bool(mine.call("is_dragging")) and int(mine.get("tier")) == 1, "6: the seed stays in the hand")
	_check(_screen_of(mine).distance_to(press) < 12.0, "6: the held seed never moved")
	_check(int(_auto.get("cancels_this_round")) == 0, "6: no flight cancelled")
	_touch(press, false)
	await _frames(2)
	_field_consistent("6a")

	# Jedina grupa je u ruci → čeka; upravo puštena sjemenka nije u sljedećem paru, a poslije
	# TOUCH_GRACE_SEC opet može.
	await _clear()
	var c := _spawn([
		["clover", 1, Vector2(0.15, 0.15)], ["clover", 1, Vector2(0.85, 0.15)],
		["clover", 1, Vector2(0.15, 0.75)], ["clover", 1, Vector2(0.85, 0.75)],
	])
	var held: Control = c[0]
	var at := _screen_of(held)
	_touch(at, true)
	_fill_timer()
	await _step(1.0)
	_check(not bool(_auto.call("is_aiming")) and not _flying(), "6: the only group is in the hand → wait")
	_touch(at, false)
	await _frames(2)
	await _step(float(AM.RECHECK_SEC) + 2.0 * DT)
	var first: Array = _auto.call("aim_chips")
	_check(first.size() == 2 and not first.has(held), "6: the just released seed is not in the next pair")
	var m0 := _merges()
	await _step(float(AM.AIM_SEC) + 0.7)
	_check(_merges() == m0 + 1, "6: the other two merged")
	var waited := 0.0
	while waited < 3.0 and not bool(_auto.call("is_aiming")) and not _flying():
		await _step(DT * 3.0)
		waited += DT * 3.0
	var later: Array = _auto.call("aim_chips") if bool(_auto.call("is_aiming")) else _auto.call("flight_chips")
	_check(is_instance_valid(held) and later.has(held), "6: after the grace the released seed can be picked again")
	await _step(float(AM.AIM_SEC) + 0.7)
	_field_consistent("6b")
	for chip in (_arena.get("_chips") as Array):
		_check(not bool(chip.call("is_auto_aimed")) or bool(_auto.call("is_aiming")), "6: no stray aim ring")

extends SceneTree

## Boost Auto Merge — lov na greške (docs/06-production/build-22/boost-auto-merge-bugovi.md).
## Svaki slučaj = jedan red tabele. Dodir ide kao na telefonu: emulirani miš (device EMULATION) PRIJE
## svog InputEventScreenTouch / ScreenDrag (greske-katalog #60), drugi prst samo touch (index 1).
## Tajmer Arene se vrti ručno (`_process(DT)`), pa su vremena tačna.
##   tap_flying            vlasnik 1: tap na sjemenku u letu — let staje, sjemenka ne skoči, nema spoja
##   grab_flying_to_partner vlasnik 1: uhvati u letu, odvuci na partnera — ručni spoj (combo 1)
##   grab_partner          utrka: uhvati drugu iz para dok prva leti; prva stoji dok prst drži
##   same_group_press      utrka: pritisak na treću iste grupe u istom frejmu kad bi let krenuo / usred leta
##   drop_and_land         utrka: ručni spoj i slijetanje auto spoja u istom frejmu
##   hold_never_stolen     vlasnik 3: 8 s drži sjemenku na nivou 4 — grupa nikad ne leti, sjemenka prati prst
##   multitouch            dva prsta na dvije grupe — nijedna od njih ne leti (AM-01); treći prst uhvati let
##   touch_on_overlap      prst na sjemenku u letu koja je preko druge sjemenke — uhvati onu koja leti (AM-02)
##   land_next_to_finger   auto spoj sleti tik uz mirnu sjemenku u prstu — ne gura je (AM-03)
##   cancel_next_to_finger uhvati sjemenku u letu tik uz drugu — prekid je ne gura (AM-04)
##   clear_fx_while_holding auto spoj potroši zadnji par dok prst drži sjemenku — „Field cleared" je ne smanji (AM-05)
##   nibbs_path            vlasnik 2: Nibbs na putanji leta, meta i usta na sjemenci u letu — ne jede je
##   nibbs_only_pair       Nibbs budan, na polju je samo par koji leti
##   long_frames           dug frejm / povratak iz pozadine — najviše jedan spoj po frejmu, bez naleta
##   field_states          prazno / jedna sjemenka / nijedan par / ★3 par / T1+T2 — čeka, ništa ne leti
##   t3_rules              ★3 auto spoj: stash +1, Journal ★3 nagrada jednom, make_t3, combo i RET-01 ne
##   save_mid_flight       save + load usred leta i poslije ★3 slijetanja — stash +1 tačno jednom
##   season_switch         promjena sezone usred leta: nova sezona nivo 0 (poništi) / nivo 2 (sleti, interval 6)
##   level_change          nivo 4 → 0 usred leta (poništi), kupovina 1 → 2 usred leta (sleti), stari red
##   reduce_motion         ravna linija, bez rasta, 0,30 s
##   full_round            cijela runda iz vreće bez igrača (Nibbs spava): nema gubitka ni dupliranja
## Pokretanje: godot --headless --path game -s res://scripts/dev/arena_auto_merge_bughunt_smoke.gd

const ARENA := "res://scenes/camp/merge_arena.tscn"
const DT := 1.0 / 60.0
const STATE_SLEEPING_NEST := 0
const STATE_HUNTING := 2
const STATE_EATING := 3

var _backup := ""
var _failed := false
var _case := ""
var _gs: Node
var _arena: Node
var _auto: Node
var _pest: Node
var _next_id := 13000
var _season := ""
var AM: GDScript


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("arena_auto_merge_bughunt_smoke [%s]: %s" % [_case, msg])


func _check(ok: bool, msg: String) -> bool:
	if not ok:
		_fail(msg)
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Ručni korak Arene (Magnet, Nibbs, Auto Merge, combo — isti _process kao u igri).
func _step(sec: float, each: Callable = Callable()) -> void:
	var n := int(ceil(sec / DT - 0.001))
	for i in n:
		_arena.call("_process", DT)
		if each.is_valid():
			each.call()
		if i % 6 == 5:
			await process_frame
	await process_frame


func _pt(frac: Vector2) -> Vector2:
	var b: Rect2 = _arena.call("_playfield_bounds")
	return b.position + b.size * frac


func _set_level(level: int) -> void:
	var row: Dictionary = _gs.call("_upgrade_row", _season)
	row["automerge"] = level


## Vreća drži po 20 od svake vrste: vacuum pravila (vrsta < 4 sjemenke ne može do ★3 → u vreću,
## usamljeni T2 → u vreću) ne smiju pomesti sjemenke testa. `_auto_pouring` = dosipanje iz vreće
## (≤ 12 sjemenki) ne mijenja polje usred slučaja; full_round ga vraća.
func _clear() -> void:
	_release_all()
	_arena.set("_auto_pouring", false)
	_arena.call("_clear_field_chips")
	_arena.set("_session_open", false)
	_arena.call("_clear_combo")
	_gs.set("seed_bag", {"clover": 20, "daisy": 20, "tulip": 20})
	_arena.set("_auto_pouring", true)
	_pest.call("reset_to_nest")
	_gs.set("reduce_motion", false)
	(_arena.call("get_auto_merge_fx") as Node).call("stop")
	await _frames(2)


## entries: [[type_id, tier, Vector2 udio polja], ...]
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


func _field() -> Array:
	return (_arena.get("_chips") as Array).duplicate()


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
	return _flying()


func _count(type_id: String, tier: int) -> int:
	var n := 0
	for chip in _field():
		if str(chip.get("type_id")) == type_id and int(chip.get("tier")) == tier:
			n += 1
	return n


## Polje i podaci su isti skup sjemenki (isti id, vrsta, tier) — nema duhova ni dupliranja.
func _consistent(tag: String) -> bool:
	var data: Dictionary = _arena.get("_chip_data")
	var chips := _field()
	var ok := _check(data.size() == chips.size(), "%s: chip data %d vs field %d" % [tag, data.size(), chips.size()])
	for chip in chips:
		var id := int(chip.get("chip_id"))
		if not _check(data.has(id), "%s: chip %d missing from chip data" % [tag, id]):
			ok = false
			continue
		var row: Dictionary = data[id]
		ok = _check(str(row.get("type_id")) == str(chip.get("type_id")) and int(row.get("tier")) == int(chip.get("tier")),
			"%s: chip %d data differs from the field" % [tag, id]) and ok
		ok = _check(not bool(chip.call("is_auto_flying")) or _flying(), "%s: chip %d marked flying after the flight" % [tag, id]) and ok
	return ok


# ── dodir kao na telefonu ────────────────────────────────────────────────────

var _down := {}


func _screen_of(chip: Control) -> Vector2:
	return chip.get_global_transform_with_canvas() * (chip.size * 0.5)


func _emu_button(pos: Vector2, pressed: bool) -> void:
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = pressed
	m.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	m.position = pos
	m.global_position = pos
	m.device = InputEvent.DEVICE_ID_EMULATION
	root.push_input(m, true)


func _press(pos: Vector2, index: int = 0) -> void:
	if index == 0:
		_emu_button(pos, true)
	var t := InputEventScreenTouch.new()
	t.index = index
	t.position = pos
	t.pressed = true
	root.push_input(t, true)
	_down[index] = pos


func _move(pos: Vector2, index: int = 0) -> void:
	var prev: Vector2 = _down.get(index, pos)
	if index == 0:
		var mm := InputEventMouseMotion.new()
		mm.position = pos
		mm.global_position = pos
		mm.relative = pos - prev
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		mm.device = InputEvent.DEVICE_ID_EMULATION
		root.push_input(mm, true)
	var d := InputEventScreenDrag.new()
	d.index = index
	d.position = pos
	d.relative = pos - prev
	d.velocity = (pos - prev) * 60.0
	root.push_input(d, true)
	_down[index] = pos


func _release(index: int = 0) -> void:
	if not _down.has(index):
		return
	var pos: Vector2 = _down[index]
	if index == 0:
		_emu_button(pos, false)
	var t := InputEventScreenTouch.new()
	t.index = index
	t.position = pos
	t.pressed = false
	root.push_input(t, true)
	_down.erase(index)


func _release_all() -> void:
	for index in _down.keys():
		_release(int(index))


## Prst ide od-do u koracima, Arena tiče između (kao pravi frejmovi).
func _drag_to(to: Vector2, index: int = 0, steps: int = 10) -> void:
	var from: Vector2 = _down.get(index, to)
	for i in range(1, steps + 1):
		_move(from.lerp(to, float(i) / float(steps)), index)
		_arena.call("_process", DT)
		await process_frame


func _restore_and_quit() -> void:
	_release_all()
	paused = false
	CampSmokeUtil.restore_save(self, _backup)
	_gs.call("load_player_save")
	if _failed:
		print("arena_auto_merge_bughunt_smoke FAILED")
		quit(1)
		return
	print("arena_auto_merge_bughunt_smoke OK")
	quit(0)


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = get_root().get_node("GameState")
	AM = load("res://scripts/camp/arena_auto_merge.gd")
	_season = str(_gs.get("active_season_id"))
	var tut: Variant = _gs.get("tutorial")
	tut.set("merged", true)
	_gs.set("seed_bag", {})
	_set_level(0)
	change_scene_to_file(ARENA)
	await _frames(14)
	_arena = current_scene
	if _arena == null or not _arena.has_method("get_auto_merge"):
		_fail("arena controller has no Auto Merge")
		_restore_and_quit()
		return
	_auto = _arena.call("get_auto_merge")
	_pest = _arena.get_node_or_null("RootVBox/Playfield/MuncherPest")
	if _auto == null or _pest == null:
		_fail("Auto Merge node or Nibbs missing")
		_restore_and_quit()
		return
	_arena.set_process(false)
	_auto.call("set_seed", 23)
	for c in [
		"tap_flying", "grab_flying_to_partner", "grab_partner", "same_group_press", "drop_and_land",
		"hold_never_stolen", "multitouch", "touch_on_overlap", "land_next_to_finger", "cancel_next_to_finger", "clear_fx_while_holding",
		"nibbs_path", "nibbs_only_pair",
		"long_frames", "field_states", "t3_rules", "save_mid_flight", "season_switch", "level_change", "reduce_motion", "full_round",
	]:
		_case = c
		await _clear()
		await call("_case_" + c)
		_release_all()
	_case = "end"
	await _clear()
	_restore_and_quit()


# ── vlasnik 1: tap / hvatanje sjemenke u letu ────────────────────────────────

func _case_tap_flying() -> void:
	_set_level(4)
	var c := _spawn([["clover", 1, Vector2(0.06, 0.3)], ["clover", 1, Vector2(0.94, 0.3)], ["daisy", 1, Vector2(0.5, 0.85)]])
	if not _check(await _fire_now(), "pair flies"):
		return
	await _step(0.18)
	if not _check(_flying(), "still flying after 0.18 s"):
		return
	var a: Control = c[0]
	var b: Control = c[1]
	var a_at: Vector2 = a.call("get_center")
	var b_at: Vector2 = b.call("get_center")
	_press(_screen_of(a))
	_check(not _flying(), "finger on a flying seed stops the flight at once (before the next frame)")
	_check(str(_auto.get("last_cancel_reason")) == "grab", "cancel reason grab, got %s" % _auto.get("last_cancel_reason"))
	_check(bool(a.call("is_dragging")), "tapped seed is in the finger")
	_check((a.call("get_center") as Vector2).distance_to(a_at) < 1.0, "tapped seed does not jump")
	_check((b.call("get_center") as Vector2).distance_to(b_at) < 40.0, "partner stays where it was")
	await _step(DT)
	_release()
	_check(not bool(a.call("is_dragging")), "released")
	var snap: float = _gs.get_script().get_script_constant_map()["ARENA_SNAP_DISTANCE"]
	var far := (a.call("get_center") as Vector2).distance_to(b.call("get_center")) > snap
	if far:
		_check(_count("clover", 1) == 2 and _count("clover", 2) == 0, "short tap far from the partner merges nothing")
		_check(int(_arena.call("get_combo_count")) == 0, "no combo from a cancelled flight")
	_consistent("after tap")
	# Novi pokušaj za ~1 s: par sleti.
	await _step(1.15)
	_check(_flying() or _count("clover", 2) == 1, "retry within ~1 s of the cancel")
	await _step(0.7)
	_check(not _flying() and _count("clover", 2) == 1 and _count("clover", 1) == 0, "retry lands one clover T2")
	_check(int(_arena.call("get_combo_count")) == (1 if not far else 0), "auto merge adds no combo")
	_consistent("after retry")


func _case_grab_flying_to_partner() -> void:
	_set_level(4)
	var c := _spawn([["clover", 1, Vector2(0.06, 0.3)], ["clover", 1, Vector2(0.94, 0.3)]])
	if not _check(await _fire_now(), "pair flies"):
		return
	await _step(0.15)
	var a: Control = c[0]
	var b: Control = c[1]
	_press(_screen_of(a))
	if not _check(not _flying() and bool(a.call("is_dragging")), "grab mid-flight"):
		return
	await _drag_to(_screen_of(b), 0, 14)
	_check(not _flying(), "nothing flies while the finger holds the pair")
	_release()
	_check(_count("clover", 2) == 1 and _count("clover", 1) == 0, "drop on the partner = one manual merge")
	_check(int(_arena.call("get_combo_count")) == 1, "manual merge counts in combo")
	_check(_merges() == 0, "auto merge counter untouched")
	_consistent("after manual merge")


func _case_grab_partner() -> void:
	_set_level(4)
	var c := _spawn([["clover", 1, Vector2(0.06, 0.3)], ["clover", 1, Vector2(0.94, 0.3)], ["daisy", 1, Vector2(0.5, 0.85)]])
	if not _check(await _fire_now(), "pair flies"):
		return
	await _step(0.15)
	var a: Control = c[0]
	var b: Control = c[1]
	_press(_screen_of(b))
	_check(not _flying() and bool(b.call("is_dragging")), "grabbing the second seed of the pair stops the flight")
	var a_at: Vector2 = a.call("get_center")
	await _drag_to(_pt(Vector2(0.9, 0.85)) + (_screen_of(b) - (b.call("get_center") as Vector2)), 0, 8)
	var moved := [false]
	await _step(3.0, func() -> void:
		if (a.call("get_center") as Vector2).distance_to(a_at) > 0.5:
			moved[0] = true
		if bool(a.call("is_auto_flying")) or bool(b.call("is_auto_flying")):
			moved[0] = true)
	_check(not moved[0], "while the finger holds one of the pair, the other never moves or flies")
	_check(bool(b.call("is_dragging")), "seed still in the finger after 3 s")
	_release()
	_consistent("after release")


func _case_same_group_press() -> void:
	_set_level(4)
	var c := _spawn([
		["clover", 1, Vector2(0.06, 0.3)], ["clover", 1, Vector2(0.94, 0.3)], ["clover", 1, Vector2(0.5, 0.85)],
	])
	# Isti frejm: tajmer pun, prst pritisne treću clover PRIJE _process — clover ne smije poletjeti.
	_fill_timer()
	_press(_screen_of(c[2]))
	await _step(DT)
	_check(not _flying(), "press in the same frame as the timer fires keeps the group on the ground")
	_release()
	# Usred leta: prst na treću iste grupe → let staje, ručni spoj s jednom od njih radi.
	if not _check(await _fire_now(), "pair flies after release"):
		return
	await _step(0.12)
	var flying: Array = _auto.call("flight_chips")
	var third: Control = null
	for chip in c:
		if not flying.has(chip):
			third = chip
	if not _check(third != null, "third clover found"):
		return
	_press(_screen_of(third))
	_check(not _flying() and str(_auto.get("last_cancel_reason")) == "held_group", "same group press cancels (held_group)")
	var target: Control = flying[0]
	await _drag_to(_screen_of(target), 0, 12)
	_release()
	_check(_count("clover", 2) == 1 and _count("clover", 1) == 1, "manual merge with a stopped seed of the pair")
	_consistent("after same-group merge")


func _case_drop_and_land() -> void:
	_set_level(4)
	var c := _spawn([
		["clover", 1, Vector2(0.06, 0.25)], ["clover", 1, Vector2(0.94, 0.25)],
		["daisy", 1, Vector2(0.3, 0.8)], ["daisy", 1, Vector2(0.62, 0.8)],
	])
	var x: Control = c[2]
	var y: Control = c[3]
	_press(_screen_of(x))
	if not _check(await _fire_now(), "clover pair flies while a daisy is held"):
		return
	var flying: Array = _auto.call("flight_chips")
	_check(not flying.has(x) and not flying.has(y), "held group not in the flight")
	await _drag_to(_screen_of(y) + Vector2(30, 0), 0, 6)
	# Do zadnjeg frejma leta, pa puštanje i slijetanje u istom frejmu.
	var guard := 0
	while _flying() and float(_auto.get("_fly_t")) + DT / float(_auto.get("_fly_sec")) < 1.0 and guard < 120:
		_arena.call("_process", DT)
		guard += 1
	await process_frame
	_release()
	_arena.call("_process", DT)
	await _frames(2)
	_check(not _flying(), "flight landed in the release frame")
	_check(_count("daisy", 2) == 1 and _count("clover", 2) == 1, "both merges happened (manual daisy + auto clover)")
	_check(_count("daisy", 1) == 0 and _count("clover", 1) == 0, "no T1 left")
	_consistent("after double merge")


# ── vlasnik 3: mehanika nikad ne otima sjeme iz prsta ───────────────────────

func _case_hold_never_stolen() -> void:
	_set_level(4)
	var c := _spawn([
		["clover", 1, Vector2(0.2, 0.2)], ["clover", 1, Vector2(0.8, 0.2)], ["clover", 1, Vector2(0.5, 0.4)],
		["daisy", 1, Vector2(0.1, 0.6)], ["daisy", 1, Vector2(0.4, 0.6)], ["daisy", 1, Vector2(0.7, 0.6)],
		["daisy", 1, Vector2(0.9, 0.75)], ["tulip", 1, Vector2(0.2, 0.85)], ["tulip", 1, Vector2(0.6, 0.9)],
	])
	var x: Control = c[2]
	_press(_screen_of(x))
	var bad := []
	var t := [0.0]
	await _step(8.0, func() -> void:
		t[0] += DT
		if int(t[0] * 60.0) % 5 == 0:
			_move((_down[0] as Vector2) + Vector2(sin(t[0] * 3.0), cos(t[0] * 2.0)) * 2.0)
		if not bool(x.call("is_dragging")) or bool(x.call("is_auto_flying")) or not (_arena.get("_chips") as Array).has(x):
			bad.append("held seed lost at %.2f s" % t[0])
		for chip in _arena.get("_chips"):
			if str(chip.get("type_id")) == "clover" and int(chip.get("tier")) == 1 and bool(chip.call("is_auto_flying")):
				bad.append("held group flew at %.2f s" % t[0])
		if _screen_of(x).distance_to(_down[0]) > 30.0:
			bad.append("held seed left the finger at %.2f s" % t[0]))
	_check(bad.is_empty(), "never steals from the finger: %s" % ", ".join(bad.slice(0, 3)))
	_check(_merges() >= 2, "other groups still auto merge while one seed is held (got %d)" % _merges())
	_check(_count("clover", 1) == 3, "all three clovers still T1")
	_release()
	_consistent("after hold")


func _case_multitouch() -> void:
	_set_level(4)
	var c := _spawn([
		["clover", 1, Vector2(0.1, 0.15)], ["clover", 1, Vector2(0.5, 0.15)], ["clover", 1, Vector2(0.9, 0.15)],
		["daisy", 1, Vector2(0.1, 0.45)], ["daisy", 1, Vector2(0.5, 0.45)], ["daisy", 1, Vector2(0.9, 0.45)],
		["tulip", 1, Vector2(0.2, 0.8)], ["tulip", 1, Vector2(0.8, 0.8)],
	])
	var x: Control = c[1]
	var y: Control = c[4]
	_press(_screen_of(x), 0)
	_press(_screen_of(y), 1)
	_check(bool(x.call("is_dragging")) and bool(y.call("is_dragging")), "two fingers hold two seeds")
	var bad := []
	await _step(5.0, func() -> void:
		for chip in _arena.get("_chips"):
			var tid := str(chip.get("type_id"))
			if (tid == "clover" or tid == "daisy") and bool(chip.call("is_auto_flying")):
				if not bad.has(tid):
					bad.append(tid))
	_check(bad.is_empty(), "no held group flies with two fingers down (flew: %s)" % ", ".join(bad))
	_check(_count("tulip", 2) == 1, "the free tulip pair still merges")
	# Treći prst uhvati sjemenku u letu (samo touch, index 2): let staje.
	var more := _spawn([["tulip", 1, Vector2(0.06, 0.65)], ["tulip", 1, Vector2(0.94, 0.65)]])
	if _check(await _fire_now(), "second tulip pair flies"):
		var flying: Array = _auto.call("flight_chips")
		_check(flying.has(more[0]) or flying.has(more[1]), "the new tulip pair is the one flying")
		await _step(0.1)
		_press(_screen_of(flying[0]), 2)
		_check(not _flying() and bool((flying[0] as Node).call("is_dragging")), "third finger grabs a flying seed and stops the flight")
		_release(2)
	_release(1)
	_release(0)
	_consistent("after two fingers")


## Sjemenka u letu je nacrtana iznad (z 9); prst tu mora uhvatiti nju, ne onu ispod.
func _case_touch_on_overlap() -> void:
	_set_level(4)
	var c := _spawn([["clover", 1, Vector2(0.06, 0.3)], ["clover", 1, Vector2(0.94, 0.3)]])
	var under := (_spawn([["daisy", 1, Vector2(0.5, 0.85)]]) as Array)[0] as Control
	if not _check(await _fire_now(), "pair flies"):
		return
	await _step(0.2)
	var a: Control = c[0]
	under.call("set_center", a.call("get_center"))
	_press(_screen_of(a))
	_check(bool(a.call("is_dragging")), "finger on the drawn flying seed grabs it")
	_check(not bool(under.call("is_dragging")), "the seed drawn under it is not grabbed")
	_check(not _flying(), "flight stopped")
	_release()


## Par sleti tik uz sjemenku koju prst drži MIRNO (bez ScreenDrag): razmicanje poslije spoja je
## gurnulo i držanu sjemenku, pa je ostala pomaknuta ispod prsta dok se prst ne pomjeri.
func _case_land_next_to_finger() -> void:
	_set_level(4)
	var c := _spawn([["clover", 1, Vector2(0.2, 0.5)], ["clover", 1, Vector2(0.8, 0.5)], ["daisy", 1, Vector2(0.5, 0.15)]])
	var x: Control = c[2]
	_press(_screen_of(x))
	if not _check(await _fire_now(), "clover pair flies while a daisy is held"):
		return
	# Prst (i daisy) ide tik do tačke susreta, pa stoji mirno dok par sleti.
	var meet: Vector2 = _auto.call("meet_point")
	var finger := _screen_of(x) + (meet + Vector2(0, -60) - (x.call("get_center") as Vector2))
	await _drag_to(finger, 0, 4)
	var held_at: Vector2 = x.call("get_center")
	await _step(0.7)
	_check(_count("clover", 2) == 1, "pair landed next to the finger")
	var drift := (x.call("get_center") as Vector2).distance_to(held_at)
	_check(drift < 1.0, "held seed is not pushed by the landing merge (moved %.1f px)" % drift)
	_check(bool(x.call("is_dragging")), "still in the finger")
	_release()
	_consistent("after landing next to the finger")


## Prst uhvati člana para kad su skoro spojeni: drugi stane tik uz prst — razmicanje drugog ne smije
## gurnuti uhvaćenu sjemenku ispod prsta.
func _case_cancel_next_to_finger() -> void:
	_set_level(4)
	var c := _spawn([["clover", 1, Vector2(0.3, 0.5)], ["clover", 1, Vector2(0.7, 0.5)]])
	if not _check(await _fire_now(), "pair flies"):
		return
	var a: Control = c[0]
	var b: Control = c[1]
	var guard := 0
	while _flying() and (a.call("get_center") as Vector2).distance_to(b.call("get_center")) > 90.0 and guard < 60:
		_arena.call("_process", DT)
		guard += 1
	if not _check(_flying(), "still flying when the pair is 90 px apart"):
		return
	var at: Vector2 = a.call("get_center")
	_press(_screen_of(a))
	var drift := (a.call("get_center") as Vector2).distance_to(at)
	_check(drift < 1.0, "grabbed seed is not pushed when its partner stops next to it (moved %.1f px)" % drift)
	_check(not _flying(), "flight cancelled")
	_release()


## Auto spoj potroši zadnji par na polju dok prst drži sjemenku bez para: „Field cleared" bljesak
## je skalirao i sjemenku u prstu (1 → 1,12 → 1), pa je ostala u prstu manja nego što drag traži.
func _case_clear_fx_while_holding() -> void:
	_set_level(4)
	var c := _spawn([["clover", 1, Vector2(0.06, 0.3)], ["clover", 1, Vector2(0.94, 0.3)], ["daisy", 1, Vector2(0.5, 0.85)]])
	var x: Control = c[2]
	_press(_screen_of(x))
	# Tweenovi (lift, bljesak) idu po stvarnom vremenu, ne po ručnom _step.
	await create_timer(0.3).timeout
	var held_scale: float = (x.scale as Vector2).x
	_check(held_scale > 1.1, "held seed is lifted (scale %.2f)" % held_scale)
	if not _check(await _fire_now(), "clover pair flies"):
		_release()
		return
	await _step(0.7)
	_check(bool(_arena.call("did_play_clear_vfx_this_pour")), "no pairs left → Field cleared plays")
	var lo := 99.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 700:
		await process_frame
		lo = minf(lo, (x.scale as Vector2).x)
	var now: float = (x.scale as Vector2).x
	_check(lo > held_scale - 0.01 and absf(now - held_scale) < 0.01,
		"held seed keeps its lifted size during Field cleared (lift %.2f, min %.2f, end %.2f)" % [held_scale, lo, now])
	_release()


# ── vlasnik 2: Nibbs na putanji ─────────────────────────────────────────────

func _case_nibbs_path() -> void:
	_set_level(4)
	var c := _spawn([
		["clover", 1, Vector2(0.06, 0.2)], ["clover", 1, Vector2(0.94, 0.2)], ["daisy", 1, Vector2(0.5, 0.85)],
	])
	_pest.set("_state", STATE_HUNTING)
	_pest.set("_pest_center", _pt(Vector2(0.5, 0.95)))
	_pest.set("_target_chip", c[2])
	if not _check(await _fire_now(), "pair flies with Nibbs hunting"):
		return
	var flying: Array = _auto.call("flight_chips")
	var bad := []
	await _step(0.6, func() -> void:
		if not _flying():
			return
		# Nibbs stoji na sjemenci u letu, usta na njoj, i bira metu svaki frejm.
		var on: Control = flying[0]
		_pest.set("_pest_center", on.call("get_center"))
		_pest.set("_target_reeval", 0.0)
		var target: Variant = _pest.call("get_target_chip")
		if target != null and flying.has(target):
			bad.append("target")
		for chip in flying:
			if is_instance_valid(chip) and bool(chip.call("is_being_eaten")):
				bad.append("eaten"))
	_check(bad.is_empty(), "Nibbs never targets or eats a flying seed (%s)" % ", ".join(bad.slice(0, 3)))
	_check(_count("clover", 2) == 1, "pair landed as a clover T2")
	# Jede usred leta (EATING, meta = treća sjemenka uz putanju): let ide dalje, sjemenka u letu ostaje.
	await _clear()
	_set_level(4)
	c = _spawn([
		["clover", 1, Vector2(0.06, 0.2)], ["clover", 1, Vector2(0.94, 0.2)], ["daisy", 1, Vector2(0.5, 0.25)],
	])
	_pest.set("_state", STATE_SLEEPING_NEST)
	if not _check(await _fire_now(), "pair flies past the daisy"):
		return
	_pest.set("_state", STATE_HUNTING)
	_pest.set("_target_chip", c[2])
	_pest.set("_pest_center", (c[2] as Control).call("get_center"))
	await _step(1.2)
	_check(_count("clover", 2) == 1, "pair landed while Nibbs ate next to the path")
	_check(not is_instance_valid(c[2]) or not (_arena.get("_chips") as Array).has(c[2]), "Nibbs ate only his own target (the daisy)")
	_consistent("after Nibbs")


func _case_nibbs_only_pair() -> void:
	_set_level(4)
	var c := _spawn([["clover", 1, Vector2(0.06, 0.2)], ["clover", 1, Vector2(0.94, 0.2)]])
	_pest.set("_state", STATE_SLEEPING_NEST)
	if not _check(await _fire_now(), "pair flies"):
		return
	_pest.set("_state", STATE_HUNTING)
	_pest.set("_target_chip", null)
	_pest.set("_pest_center", (c[0] as Control).call("get_center"))
	var bad := []
	await _step(0.7, func() -> void:
		var target: Variant = _pest.call("get_target_chip")
		if target != null and (target == c[0] or target == c[1]) and _flying():
			bad.append("target"))
	_check(bad.is_empty(), "no flying seed becomes Nibbs's target when it is the only food")
	_check(_count("clover", 2) == 1, "pair landed")
	_consistent("after only pair")


# ── spori frejmovi, pozadina ────────────────────────────────────────────────

func _case_long_frames() -> void:
	_set_level(4)
	var entries: Array = []
	for i in 12:
		entries.append(["clover", 1, Vector2(0.1 + 0.16 * float(i % 6), 0.2 + 0.5 * float(i / 6))])
	_spawn(entries)
	var bad := []
	for i in 12:
		var before := _merges()
		var was_flying := _flying()
		_pest.call("reset_to_nest")
		_arena.call("_process", 5.0)
		if _merges() - before > 1:
			bad.append("frame %d: %d merges" % [i, _merges() - before])
		if not was_flying and _merges() > before:
			bad.append("frame %d: started and landed in one frame" % i)
		await process_frame
	_check(bad.is_empty(), "long frames: at most one merge per frame (%s)" % ", ".join(bad.slice(0, 3)))
	# Korak tajmera je najviše 0,25 s po frejmu: 12 dugih frejmova = 3 s igre = jedan spoj (nivo 4, 2 s).
	_check(_merges() >= 1 and _merges() <= 2, "12 frames of 5 s count as 3 s: one merge, no catch-up burst (got %d)" % _merges())
	# Pozadina usred leta: let poništen, povratak poslije sat vremena = jedan let, ne nalet.
	_fill_timer()
	await _step(DT)
	if _check(_flying(), "flight before background"):
		_auto.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		_check(not _flying() and str(_auto.get("last_cancel_reason")) == "background", "background cancels the flight")
		_arena.call("_process", 3600.0)
		_check(not _flying(), "nothing flies while in background")
		_auto.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		var before := _merges()
		_arena.call("_process", 3600.0)
		_arena.call("_process", 3600.0)
		_check(_merges() - before <= 1, "back after an hour: at most one merge in two long frames (got %d)" % (_merges() - before))
		await _step(1.0)
		_check(_merges() - before <= 2, "back after an hour: no burst in the next second (got %d)" % (_merges() - before))
	_consistent("after long frames")


# ── stanja polja ─────────────────────────────────────────────────────────────

func _case_field_states() -> void:
	_set_level(4)
	var badge: Control = _arena.call("get_auto_merge_badge")
	await _step(3.0)
	_check(str(_auto.call("pause_reason")) == "no_round" and not badge.visible, "empty field: no_round, badge hidden")
	var one := _spawn([["clover", 1, Vector2(0.3, 0.3)]])
	await _step(3.0)
	_check(not _flying() and bool(_auto.call("is_ready")), "one seed: timer full, waits")
	_spawn([["daisy", 1, Vector2(0.7, 0.3)], ["tulip", 1, Vector2(0.5, 0.7)]])
	await _step(1.0)
	_check(not _flying() and _merges() == 0, "no pair: waits")
	_spawn([["clover", 3, Vector2(0.2, 0.8)], ["clover", 3, Vector2(0.8, 0.8)]])
	await _step(1.0)
	_check(not _flying(), "★3 seeds never fly (max tier)")
	_spawn([["daisy", 2, Vector2(0.9, 0.5)]])
	await _step(1.0)
	_check(not _flying(), "T1 + T2 of one type is not a pair")
	_spawn([["clover", 1, Vector2(0.6, 0.5)]])
	await _step(0.25)
	_check(_flying(), "pair appears → flies within 0.25 s")
	await _step(0.7)
	_check(_count("clover", 2) == 1, "clover pair merged")
	_check(not is_instance_valid(one[0]) or _count("clover", 1) == 0, "first clover used")
	_consistent("field states")


func _case_t3_rules() -> void:
	_set_level(4)
	var stash: Dictionary = _gs.get("garden_crystal_stash")
	var claimed: Dictionary = _gs.get("journal_t3_claimed")
	claimed.erase("clover")
	var kept: Dictionary = _gs.get("collection_kept_tiers")
	kept["clover"] = 2
	var stash0 := int(stash.get("clover", 0))
	var coins0 := int(_gs.get("wallet_coins"))
	var act: Object = _gs.get("activity")
	act.set("first_merge_sec", -1)
	var dom: Object = _gs.get("arena_domain")
	dom.call("ensure_daily_task")
	dom.set("daily_kind", "make_t3")
	dom.set("daily_progress", 0)
	dom.set("daily_goal", 5)
	_spawn([["clover", 2, Vector2(0.2, 0.3)], ["clover", 2, Vector2(0.8, 0.3)]])
	if not _check(await _fire_now(), "T2 pair flies"):
		return
	await _step(0.1)
	_check(not bool(_gs.call("is_journal_t3_claimable", "clover")), "mid-flight: no ★3 yet, nothing to claim")
	_check(int(stash.get("clover", 0)) == stash0, "mid-flight: stash unchanged")
	_check(int(_gs.get("wallet_coins")) == coins0, "mid-flight: coins unchanged")
	await _step(0.6)
	_check(int(stash.get("clover", 0)) == stash0 + 1, "★3 auto merge stashes exactly one crystal")
	_check(_count("clover", 3) == 0 and _field().is_empty(), "★3 leaves the field")
	_check(int(act.get("first_merge_sec")) == -1, "RET-01 first merge stays the player's")
	_check(int(_arena.call("get_combo_count")) == 0, "no combo from the boost")
	_check(int(kept.get("clover", 0)) == 3, "Journal records clover ★3")
	_check(int(dom.get("daily_progress")) == 1, "Arena daily make_t3 counts the auto ★3 (got %d)" % int(dom.get("daily_progress")))
	_check(bool(_gs.call("is_journal_t3_claimable", "clover")), "Journal ★3 reward is claimable after the auto ★3")
	_check(int(_gs.get("wallet_coins")) == coins0, "auto ★3 itself pays no coins (reward waits for the tap)")
	var first := int(_gs.call("claim_journal_t3", "clover"))
	var second := int(_gs.call("claim_journal_t3", "clover"))
	_check(first > 0 and second == 0, "Journal ★3 reward pays once (%d, %d)" % [first, second])
	# Druga runda: još jedan auto ★3 iste vrste ne otvara nagradu ponovo.
	_spawn([["clover", 2, Vector2(0.2, 0.3)], ["clover", 2, Vector2(0.8, 0.3)]])
	if _check(await _fire_now(), "second T2 pair flies"):
		await _step(0.7)
	_check(int(stash.get("clover", 0)) == stash0 + 2, "second ★3 stashed")
	_check(not bool(_gs.call("is_journal_t3_claimable", "clover")), "no second Journal reward for the same flower")
	# combo_5: šest auto spojeva zaredom ne smije puniti dnevni combo zadatak (combo je vještina).
	dom.set("daily_kind", "combo_5")
	dom.set("daily_progress", 0)
	var entries: Array = []
	for i in 12:
		entries.append(["daisy", 1, Vector2(0.1 + 0.16 * float(i % 6), 0.2 + 0.5 * float(i / 6))])
	_spawn(entries)
	await _step(14.0, func() -> void: _pest.call("reset_to_nest"))
	_check(_merges() >= 6, "six+ auto merges in a row (%d)" % _merges())
	_check(int(dom.get("daily_progress")) == 0 and int(_arena.call("get_combo_count")) == 0, "combo_5 daily and combo untouched by auto merges")


## Save usred leta i poslije slijetanja ★3 (snimi → učitaj s diska): let ne mijenja ništa u saveu,
## slijetanje doda tačno jedan ★3 u stash — ni dupliranja ni gubitka.
func _case_save_mid_flight() -> void:
	_set_level(4)
	var stash0 := int((_gs.get("garden_crystal_stash") as Dictionary).get("clover", 0))
	var bag0 := int((_gs.get("seed_bag") as Dictionary).get("clover", 0))
	var c := _spawn([["clover", 2, Vector2(0.06, 0.3)], ["clover", 2, Vector2(0.94, 0.3)]])
	if not _check(await _fire_now(), "T2 pair flies"):
		return
	await _step(0.1)
	_gs.call("save_player_save")
	_gs.call("load_player_save")
	_check(_flying(), "loading the save does not disturb the flight")
	_check(int((_gs.get("garden_crystal_stash") as Dictionary).get("clover", 0)) == stash0, "save mid-flight: stash unchanged")
	_check(int((_gs.get("seed_bag") as Dictionary).get("clover", 0)) == bag0, "save mid-flight: bag unchanged")
	_check((_arena.get("_chip_data") as Dictionary).size() == 2, "chip data still two T2 mid-flight")
	for chip in c:
		_check(int(((_arena.get("_chip_data") as Dictionary)[chip.get("chip_id")] as Dictionary).get("tier")) == 2, "chip data tier 2 mid-flight")
	await _step(0.7)
	_check(_field().is_empty(), "★3 left the field")
	_gs.call("save_player_save")
	_gs.call("load_player_save")
	var stash1 := int((_gs.get("garden_crystal_stash") as Dictionary).get("clover", 0))
	_check(stash1 == stash0 + 1, "after landing + reload: exactly one ★3 more (%d → %d)" % [stash0, stash1])
	_check(int((_gs.get("seed_bag") as Dictionary).get("clover", 0)) == bag0, "bag unchanged by the ★3")
	_gs.call("save_player_save")
	_gs.call("load_player_save")
	_check(int((_gs.get("garden_crystal_stash") as Dictionary).get("clover", 0)) == stash1, "second reload: no duplicate ★3")


## Aktivna sezona se promijeni usred leta (nivo boosta je po sezoni): druga sezona bez boosta →
## let poništen; druga sezona s nivoom 2 → let ide dalje i sleti, interval 6 s.
func _case_season_switch() -> void:
	_set_level(4)
	var other := str(_gs.call("next_locked_free_id"))
	if not _check(not other.is_empty() and other != _season, "a second season exists"):
		return
	var other_row: Dictionary = _gs.call("_upgrade_row", other)
	other_row["automerge"] = 0
	_spawn([["clover", 1, Vector2(0.06, 0.3)], ["clover", 1, Vector2(0.94, 0.3)]])
	if not _check(await _fire_now(), "pair flies"):
		return
	_gs.set("active_season_id", other)
	await _step(DT)
	_check(not _flying() and _count("clover", 1) == 2 and str(_auto.call("pause_reason")) == "off",
		"season without the boost: flight cancelled, both seeds stay, boost off")
	_gs.set("active_season_id", _season)
	other_row["automerge"] = 2
	if not _check(await _fire_now(), "pair flies again"):
		_gs.set("active_season_id", _season)
		return
	_gs.set("active_season_id", other)
	await _step(0.7)
	_check(_count("clover", 2) == 1, "season with level 2: flight lands")
	_check(is_equal_approx(float(_auto.call("interval")), 6.0), "interval follows the active season (6 s)")
	_gs.set("active_season_id", _season)
	other_row["automerge"] = 0
	_consistent("season switch")


func _case_level_change() -> void:
	_set_level(4)
	var c := _spawn([["clover", 1, Vector2(0.06, 0.3)], ["clover", 1, Vector2(0.94, 0.3)]])
	if not _check(await _fire_now(), "pair flies"):
		return
	await _step(0.1)
	_set_level(0)
	await _step(DT)
	_check(not _flying() and _count("clover", 1) == 2, "level 0 mid-flight: flight cancelled, both seeds stay")
	_check(not (c[0] as Node).call("is_auto_flying") and not (c[1] as Node).call("is_auto_flying"), "no seed stays marked flying")
	await _step(3.0)
	_check(not _flying() and _merges() == 0, "level 0: nothing more flies")
	# Kupovina 1 → 2 usred leta (Boosts sheet): let sleti, novi interval 6 s.
	_set_level(1)
	_gs.set("wallet_coins", 100000)
	var flower := str(_gs.call("upgrade_flower_type", _season, 1))
	var stash: Dictionary = _gs.get("garden_crystal_stash")
	stash[flower] = 50
	if not _check(await _fire_now(), "L1 pair flies"):
		return
	_check(bool(_gs.call("try_upgrade_automerge")), "upgrade 1 → 2 bought mid-flight")
	await _step(0.7)
	_check(_count("clover", 2) == 1, "flight still lands after the purchase")
	_check(is_equal_approx(float(_auto.call("interval")), 6.0), "new interval 6 s")
	# Red sezone bez ključa (stari save) → nivo 0, ništa ne leti.
	var row: Dictionary = _gs.call("_upgrade_row", _season)
	row.erase("automerge")
	_check(int(_gs.call("get_auto_merge_level")) == 0, "row without automerge key reads level 0")
	row["automerge"] = 0
	_consistent("level change")


func _case_reduce_motion() -> void:
	_set_level(4)
	_gs.set("reduce_motion", true)
	var c := _spawn([["clover", 1, Vector2(0.1, 0.2)], ["clover", 1, Vector2(0.9, 0.6)]])
	var from: Vector2 = (c[0] as Control).call("get_center")
	if not _check(await _fire_now(), "pair flies"):
		return
	var meet: Vector2 = _auto.call("meet_point")
	var bad := []
	var frames := [0]
	await _step(0.4, func() -> void:
		if not _flying():
			return
		frames[0] += 1
		var p: Vector2 = (c[0] as Control).call("get_center")
		var seg := meet - from
		var off := absf(seg.normalized().cross(p - from))
		if off > 1.0:
			bad.append("off line %.1f" % off)
		if not ((c[0] as Control).scale as Vector2).is_equal_approx(Vector2.ONE):
			bad.append("scale"))
	_check(bad.is_empty(), "Reduce motion: straight line, no growth (%s)" % ", ".join(bad.slice(0, 3)))
	_check(frames[0] >= 16 and frames[0] <= 19, "Reduce motion flight ~0.30 s (%d frames)" % frames[0])
	_check(_count("clover", 2) == 1, "landed")


## Cijela runda iz vreće, igrač ne dira ništa, Nibbs spava: na kraju je svako sjeme ili u vreći ili u
## ★3 cvijetu (4 sjemenke) — ništa nije nestalo ni udvostručeno.
func _case_full_round() -> void:
	_set_level(4)
	_arena.set("_auto_pouring", false)
	_gs.set("_debug_leftover_bag_applied", true)
	# 220 sjemenki: runda smije uzeti 200 (cap), 20 ostaje u vreći za sljedeću.
	_gs.set("seed_bag", {"clover": 90, "daisy": 70, "tulip": 60})
	var stash: Dictionary = _gs.get("garden_crystal_stash")
	var s0 := 0
	for k in stash:
		s0 += int(stash[k])
	var bag0 := 220
	_arena.call("_on_bag_clicked")
	await _frames(3)
	_check(bool(_arena.call("is_session_open")) and _field().size() > 0, "round started from the bag")
	var guard := 0
	var max_field := [0]
	while bool(_arena.call("is_session_open")) and guard < 160:
		_pest.call("reset_to_nest")
		await _step(5.0, func() -> void:
			_pest.call("reset_to_nest")
			max_field[0] = maxi(max_field[0], (_arena.get("_chips") as Array).size()))
		if _field().is_empty():
			await create_timer(0.6).timeout
		guard += 1
	_check(not bool(_arena.call("is_session_open")), "round ended by itself (auto merge + vacuum), %d × 5 s" % guard)
	var bag := 0
	var sb: Dictionary = _gs.get("seed_bag")
	for k in sb:
		bag += int(sb[k])
	var s1 := 0
	for k in stash:
		s1 += int(stash[k])
	_check(bag + 4 * (s1 - s0) == bag0, "seeds conserved: bag %d + 4 × ★3 %d = %d (started with %d)" % [bag, s1 - s0, bag + 4 * (s1 - s0), bag0])
	_check(_merges() > 10, "many auto merges in the round (%d)" % _merges())
	_check(int(_arena.call("get_session_poured")) == 200, "round took exactly the 200 cap (%d)" % int(_arena.call("get_session_poured")))
	_check(max_field[0] <= 30, "field never above 30 seeds (%d)" % max_field[0])

class_name MergeHintStage
extends Control

## Shop › Boosters · pozornica Merge Hinta u sheetu (U3a; spec shop-boosters § 2 „Merge Hint —
## pozornica", petlja 10 s; prototip redesign_bench_merge_hint.gd, faza 2). Prava Arena: livada
## (ArenaMeadowBg), 13 sjemenki ArenaSeedChip, prava oznaka MergeHintMark, Pip (UiPip), Muncher
## (MuncherRig). Svijet je 984 x 880; kad je pozornica niža (kratak ekran) dno ostaje (Pip i
## sjemenke se vide), gornji dio se reže.
##   0–0,78 usipanje iz sredine dna (0,6 → 1, 0,42 s back out, razmak 0,04 s) · 0,9 prst pritisne A
##   · 1,0 A u ruci, puls na istima, oznaka na B · 1,4–2,2 prevlačenje · 2,2 T2 (pop), Pip merge_t2
##   · 2,55–2,95 prst na T2 · 3,05 drži T2, oznaka na D · 3,4–4,15 prevlačenje · 4,15 T3: čip odmah
##   ode, prsten 260 (0,4 → 1,9, alfa 0,75 → 0, 0,22 s), kristal leti u ugao (0,52 s CUBIC IN, → 0,45)
##   · Pip merge_t3 · Muncher zaleđen 1 s · Muncher hoda (110,5 px/s) i jede druge (0,5 s) · 9,1–9,8
##   usisavanje u sredinu dna (0,38 s CUBIC IN, razmak 0,05 s, → 0,34) · Muncher blijedi 0,3 s na šavu.
## Bez iskri, bljeska, opruge, leta cvijeta i vela (P5). Tiho (B1 A): usipanje je vlastito (ne
## ArenaSeedChip.play_pour_in — ona pušta `seed_land`), Pip ima sfx_budget 0; ostali čvorovi nemaju zvuk.
## Petlja radi samo dok je sheet otvoren (`start()` / `stop()`): zatvoren = `_process` ugašen, svijet
## PROCESS_MODE_DISABLED (tweenovi, AnimationPlayeri, puls sjemenki stoje).
## Reduce motion (pravilo 10): 3 mirne slike (drži / označeno / spojeno), smjena svake 2,4 s kroz
## Timer, `_process` ugašen, svijet ugašen poslije svake slike (jedno crtanje po smjeni), bez zvuka.
## Gradnja u komadima ≤ 2,5 ms (`build_steps()`), prvo crtanje dio po dio (`predraw_parts()`).

signal step_changed(index: int)

const W := 984.0
const H := 880.0
const SEASON := "country_bloom"
const LOOP := 10.0
const MUNCH_SPEED := 110.5
const EAT_SEC := 0.5
const POUR_STAGGER := 0.04
const VACUUM_LEAD := 0.9
const VACUUM_SEC := 0.38
const VACUUM_STAGGER := 0.05
const VACUUM_END_SCALE := 0.34
const T3_RING_SIZE := 260.0
const T3_RING_WIDTH := 12.0
const T3_RING_START := 0.4
const T3_RING_END := 1.9
const T3_RING_SEC := 0.22
const T3_FLY_SEC := 0.52
const T3_FLY_END_SCALE := 0.45
const RM_SHOT_SEC := 2.4
const MUNCHER_HOME := Vector2(820, 720)
const MUNCHER_SCALE := 0.9
const PIP_BOX := 220.0
const PIP_SKIN := "classic"
const RIPPLE_SEC := 0.4
const FINGER_Z := 80
## Vremena petlje (spec § 2; arena.js stateHint).
const T_FIN := 0.35
const T_PRESS1 := 0.9
const T_LIFT1 := 1.0
const T_DRAG1 := 1.4
const T_DROP1 := 2.2
const T_MOVE2 := 2.55
const T_PRESS2 := 2.95
const T_LIFT2 := 3.05
const T_DRAG2 := 3.4
const T_DROP2 := 4.15
const T_FLY_END := T_DROP2 + T3_RING_SEC + T3_FLY_SEC
const FINGER_OFF := Vector2(1150, 1080)
const FINGER_TIP := Vector2(-40, -80)
const FINGER_TIP_OFF := Vector2(6, 8)

var _world: Control
var _bg: ArenaMeadowBg
var _seeds: Array[Dictionary] = []
var _mark: MergeHintMark
var _muncher: MuncherRig
var _pip: UiPip
var _finger: Sprite2D
var _tex_point: Texture2D
var _tex_press: Texture2D
var _wave: _Wave
var _bar: ColorRect
var _rm_timer: Timer
var _built: bool = false
var _running: bool = false
var _rm: bool = false
var _time: float = 0.0
var _cycle: int = -1
var _events: Dictionary = {}
var _step: int = -2
var _rm_shot: int = -1
var _fx_nodes: Array[Node] = []
var _m_pos: Vector2 = MUNCHER_HOME
var _m_target: int = -1
var _m_eat: float = 0.0
var _m_state: String = ""
var _m_frozen_until: float = -1.0
var _m_doze: bool = false
var _predraw_nodes: Array[Node] = []


func _init() -> void:
	name = "MergeHintStage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	size = Vector2(W, H)
	set_process(false)


func _ready() -> void:
	add_to_group(UiMotion.RM_GROUP)
	# Godot sam uključi `_process` na ulazu u stablo (skripta ga ima): petlja stoji dok je sheet zatvoren.
	set_process(_running and not _rm)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _world != null:
		_world.position = Vector2(0.0, size.y - H)
		if _bar != null:
			_bar.position = Vector2(0.0, size.y - UiShopBoosters.STAGE_BAR_H)


func is_built() -> bool:
	return _built


func is_running() -> bool:
	return _running


func is_rm() -> bool:
	return _rm


func loop_time() -> float:
	return fposmod(_time, LOOP)


func current_step() -> int:
	return _step


## Komadi gradnje (svaki ≤ ~2,5 ms; `force` = rezerva bez čekanja na pozadinske poslove).
## Callable vraća true kad je komad gotov (false = pozovi ponovo sljedeći frejm).
func build_steps() -> Array[Callable]:
	return [_b_world, _b_meadow, _b_seeds_a, _b_seeds_b, _b_mark, _b_hands, _b_bar, _b_muncher_atlas, _b_muncher,
		_b_muncher_pose, _b_pip_atlas, _b_pip, _b_pip_pose, _b_done]


func _b_world(_force: bool = false) -> bool:
	MuncherRig.request_atlas()
	UiPip.request_atlas(PIP_SKIN)
	UiShopBoosters.request_tex(UiShopBoosters.HAND_POINT)
	UiShopBoosters.request_tex(UiShopBoosters.HAND_PRESS)
	FlowerAssets.prefetch([_main_type()], 3)
	_world = Control.new()
	_world.name = "World"
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.size = Vector2(W, H)
	_world.position = Vector2(0.0, size.y - H)
	_world.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_world)
	_bg = ArenaMeadowBg.new()
	_bg.name = "Meadow"
	_bg.size = Vector2(W, H)
	_world.add_child(_bg)
	_bg.set_season(SEASON)
	return true


func _b_meadow(force: bool = false) -> bool:
	if force:
		while not _bg.prepare_step(100000):
			pass
		return true
	return _bg.prepare_step(1000)


func _b_seeds_a(_force: bool = false) -> bool:
	return _b_seeds(0, 7)


func _b_seeds_b(_force: bool = false) -> bool:
	return _b_seeds(7, 13)


## Sjemenke A, B (T1), D (T2) glavne vrste + 10 drugih na stalnim mjestima (svaka 4. je T2).
func _b_seeds(from: int, to: int) -> bool:
	if _seeds.is_empty():
		_plan_seeds()
	for i in range(from, mini(to, _seeds.size())):
		var m: Dictionary = _seeds[i]
		var chip := ArenaSeedChip.new()
		chip.name = "Seed_%d" % i
		chip.setup(i, str(m["type"]), m["home"], int(m["tier0"]))
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_world.add_child(chip)
		m["chip"] = chip
	return true


func _plan_seeds() -> void:
	var main := _main_type()
	var others: Array[String] = []
	for r in _roster():
		if r != main:
			others.append(r)
	if others.is_empty():
		others.append("clover")
	var spots: Array = [[main, 1, Vector2(230, 560)], [main, 1, Vector2(430, 470)], [main, 2, Vector2(700, 560)]]
	var free: Array[Vector2] = [
		Vector2(140, 200), Vector2(330, 160), Vector2(540, 220), Vector2(760, 170), Vector2(880, 330),
		Vector2(150, 380), Vector2(610, 360), Vector2(850, 540), Vector2(480, 700), Vector2(300, 730),
	]
	for i in free.size():
		spots.append([others[i % others.size()], 1 + int(i % 4 == 3), free[i]])
	for sp in spots:
		_seeds.append({"type": str(sp[0]), "tier0": int(sp[1]), "home": sp[2], "chip": null,
			"visible": true, "eaten": false, "gone_t": -1.0})


func _roster() -> Array[String]:
	var out: Array[String] = []
	var def: SeasonDef = SeasonCatalog.get_def(SEASON)
	if def != null:
		for t in def.seed_type_ids:
			out.append(str(t))
	if out.is_empty():
		out = ["clover", "daisy", "buttercup", "tulip", "sunflower"]
	return out


func _main_type() -> String:
	var r := _roster()
	return "daisy" if r.has("daisy") else (r[1] if r.size() > 1 else r[0])


func _b_mark(_force: bool = false) -> bool:
	_mark = MergeHintMark.new()
	_world.add_child(_mark)
	_wave = _Wave.new()
	_wave.visible = false
	_wave.z_index = FINGER_Z - 1
	_world.add_child(_wave)
	return true


## Prst: pečene slike iz pozadinskog threada (load na glavnom je bio ~10 ms u jednom komadu).
func _b_hands(force: bool = false) -> bool:
	if not force and not (UiShopBoosters.tex_ready(UiShopBoosters.HAND_POINT) and UiShopBoosters.tex_ready(UiShopBoosters.HAND_PRESS)):
		return false
	_tex_point = UiShopBoosters.hand(false, force)
	_tex_press = UiShopBoosters.hand(true, force)
	_finger = Sprite2D.new()
	_finger.name = "Finger"
	_finger.texture = _tex_point
	_finger.z_index = FINGER_Z
	_finger.visible = false
	_world.add_child(_finger)
	return true


func _b_bar(_force: bool = false) -> bool:
	_bar = ColorRect.new()
	_bar.name = "LoopBar"
	_bar.color = UiShopV2.PEACH
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.position = Vector2(0.0, size.y - UiShopBoosters.STAGE_BAR_H)
	_bar.size = Vector2(0.0, UiShopBoosters.STAGE_BAR_H)
	add_child(_bar)
	_rm_timer = Timer.new()
	_rm_timer.name = "RmShots"
	_rm_timer.wait_time = RM_SHOT_SEC
	_rm_timer.timeout.connect(_next_rm_shot)
	add_child(_rm_timer)
	return true


## Atlas Munchera: raster u threadu; ovaj komad ga preuzme (tekstura na glavnom), čvor tek sljedeći.
func _b_muncher_atlas(force: bool = false) -> bool:
	if force:
		MuncherRig.atlas()
		return true
	return MuncherRig.atlas_ready()


func _b_muncher(_force: bool = false) -> bool:
	_muncher = MuncherRig.new()
	_muncher.name = "Muncher"
	_muncher.position = MUNCHER_HOME + Vector2(0, 20)
	_muncher.scale = Vector2.ONE * MUNCHER_SCALE
	_world.add_child(_muncher)
	return true


## Prvi klip (gradi Animation) u svom komadu: rig (build u _ready) je sam ~4–6 ms na laptopu.
func _b_muncher_pose(_force: bool = false) -> bool:
	_muncher.play("m_hunt_front")
	return true


func _b_pip_atlas(force: bool = false) -> bool:
	if force:
		UiPip.atlas_for(PIP_SKIN)
		return true
	if UiPip.atlas_ready(PIP_SKIN):
		return true
	UiPip.request_atlas(PIP_SKIN)
	return false


func _b_pip(_force: bool = false) -> bool:
	_pip = UiPip.new()
	_pip.name = "Pip"
	_pip.view = "front"
	_pip.skin = PIP_SKIN
	_pip.follow_equipped = false
	_pip.box_px = PIP_BOX
	# Pregled je tih (B1 A): klipovi merge_t2 / merge_t3 bez svojih zvukova.
	_pip.sfx_budget = 0
	_pip.position = Vector2(110, H - 40)
	_world.add_child(_pip)
	return true


func _b_pip_pose(_force: bool = false) -> bool:
	_pip.set_loop("idle")
	return true


func _b_done(_force: bool = false) -> bool:
	_built = true
	_compose_rest()
	return true


## Mirno stanje dok sheet nije otvoren: prvi trenutak „drži" (pa prvo otvaranje ne pokaže prazno).
func _compose_rest() -> void:
	_reset_seeds(false)
	_redraw_meadow()
	_set_finger((_seeds[0]["home"] as Vector2), true, 1.0)
	_set_step(-1)
	if _bar != null:
		_bar.size.x = 0.0


## Livada se obnavlja iz svog _process, a svijet stoji (PROCESS_MODE_DISABLED) dok je sheet
## zatvoren: crtež se ovdje traži direktno (livada i njen sloj rasutih elemenata).
func _redraw_meadow() -> void:
	_bg.queue_redraw()
	for c in _bg.get_children():
		if c is CanvasItem:
			(c as CanvasItem).queue_redraw()


# --- start / stop ---


func start() -> void:
	if not _built:
		return
	_running = true
	_rm = UiMotion.on()
	_time = 0.0
	_cycle = -1
	_events = {}
	_rm_shot = -1
	_m_frozen_until = -1.0
	_m_pos = MUNCHER_HOME
	if _rm:
		set_process(false)
		_bar.size.x = 0.0
		_next_rm_shot()
		_rm_timer.start()
	else:
		_world.process_mode = Node.PROCESS_MODE_INHERIT
		_pip.still = false
		_pip.set_loop("idle")
		set_process(true)
		_tick(0.0)


func stop() -> void:
	_running = false
	set_process(false)
	if _rm_timer != null:
		_rm_timer.stop()
	if _world == null:
		return
	_clear_fx()
	_world.process_mode = Node.PROCESS_MODE_DISABLED
	if _built:
		_compose_rest()


## Settings → Reduce motion promijenjen dok je sheet otvoren: petlja / slike odmah po novom.
func on_reduce_motion_changed() -> void:
	if _running:
		stop()
		start()


func _process(delta: float) -> void:
	if not _built or not _running:
		set_process(false)
		return
	_time += delta
	_tick(delta)


# --- petlja ---


func _once(key: String) -> bool:
	if _events.has(key):
		return false
	_events[key] = true
	return true


func _tick(delta: float) -> void:
	var t := fposmod(_time, LOOP)
	var n := int(_time / LOOP)
	if n != _cycle:
		_cycle = n
		_events = {}
		_reset_seeds(true)
	var a: Dictionary = _seeds[0]
	var b: Dictionary = _seeds[1]
	var d: Dictionary = _seeds[2]
	_tick_pour()
	_tick_seam(t)
	_bar.size.x = size.x * t / LOOP
	_set_step(_step_at(t))
	# Prst (arena.js stateHint) i sjemenka u ruci.
	var fp := FINGER_OFF
	var fs := 1.0
	var fa := 0.0
	var ha: Vector2 = a["home"]
	var hb: Vector2 = b["home"]
	var hd: Vector2 = d["home"]
	if t >= T_FIN:
		fa = 1.0
		fp = FINGER_OFF.lerp(ha, _cubic_out(_seg(t, T_FIN, T_PRESS1)))
	if t >= T_PRESS1 and t < T_DROP1:
		fs = lerpf(1.0, 0.9, _cubic_out(_seg(t, T_PRESS1, T_LIFT1)))
	if t >= T_LIFT1 and t < T_DROP1:
		var f := _cubic_in_out(_seg(t, T_DRAG1, T_DROP1))
		fp = ha.lerp(hb, f) + Vector2(sin(f * PI) * -38.0, sin(f * PI) * 10.0)
		_move(a, fp)
	if t >= T_DROP1:
		fs = lerpf(0.9, 1.0, _cubic_out(_seg(t, T_DROP1, T_DROP1 + 0.15)))
		var k := _cubic_out(_seg(t, T_DROP1, T_MOVE2))
		fp = hb + Vector2(30.0, 40.0) * k
		if t >= T_MOVE2:
			fp = (hb + Vector2(30.0, 40.0)).lerp(hb, _cubic_in_out(_seg(t, T_MOVE2, T_PRESS2)))
		if t >= T_PRESS2:
			fs = lerpf(1.0, 0.9, _cubic_out(_seg(t, T_PRESS2, T_LIFT2)))
	if t >= T_LIFT2 and t < T_DROP2:
		var f2 := _cubic_in_out(_seg(t, T_DRAG2, T_DROP2))
		fp = hb.lerp(hd, f2) + Vector2(sin(f2 * PI) * 30.0, sin(f2 * PI) * -24.0)
		_move(b, fp)
	if t >= T_DROP2:
		fs = lerpf(0.9, 1.0, _cubic_out(_seg(t, T_DROP2, T_DROP2 + 0.15)))
		fp = hd + Vector2(60.0, 90.0) * _cubic_out(_seg(t, T_DROP2, T_DROP2 + 0.6))
		fa = 1.0 - _seg(t, T_DROP2 + 0.2, T_DROP2 + 0.55)
	_set_finger(fp, fs < 0.999, fa, fs)
	# Talas dodira.
	_tick_ripple(t, T_PRESS1, ha)
	_tick_ripple(t, T_PRESS2, hb)
	# Spajanje 1: A → B (T2).
	if t >= T_LIFT1 and _once("lift_a"):
		_lift(a, true)
		_pulse(b, true)
		_mark.set_target(b["chip"])
	if t >= T_DROP1 and _once("merge_1"):
		_merge(a, b, 2)
		_pip.play("merge_t2")
	# Spajanje 2: B (T2) → D (T2) → T3.
	if t >= T_LIFT2 and _once("lift_b"):
		_lift(b, true)
		_pulse(d, true)
		_mark.set_target(d["chip"])
	if t >= T_DROP2 and _once("merge_2"):
		_lift(b, false)
		_hide(b)
		_pulse(d, false)
		_mark.set_target(null)
		_hide(d)
		_t3_moment(hd, str(d["type"]))
		_pip.play("merge_t3")
		_m_frozen_until = _time + 1.0
		_muncher.play("m_freeze")
	_tick_muncher(delta, t)
	_mark.follow()


static func _step_at(t: float) -> int:
	if t >= T_LIFT1 and t < T_DRAG1:
		return 0
	if t >= T_DRAG1 and t < T_DROP1:
		return 1
	if t >= T_DROP1 and t < T_LIFT2:
		return 2
	if t >= T_LIFT2 and t < T_DRAG2:
		return 0
	if t >= T_DRAG2 and t < T_DROP2:
		return 1
	if t >= T_DROP2 and t < T_FLY_END + 0.4:
		return 2
	return -1


func _set_step(i: int) -> void:
	if i == _step:
		return
	_step = i
	step_changed.emit(i)


func _set_finger(at: Vector2, pressed: bool, alpha: float, s: float = 1.0) -> void:
	_finger.visible = alpha > 0.01
	if not _finger.visible:
		return
	_finger.texture = _tex_press if pressed and _tex_press != null else _tex_point
	# Vrh prsta je u slici na (−40, −80) od sredine (hand_*.svg: (−50, −100) u viewBoxu, × 0,8), a
	# dodir je 6 / 8 px desno-dolje od sjemenke (arena.js): sredina slike = dodir − vrh × s.
	_finger.position = at + FINGER_TIP_OFF - FINGER_TIP * s
	_finger.scale = Vector2.ONE * s
	_finger.modulate.a = alpha


func _tick_ripple(t: float, t0: float, at: Vector2) -> void:
	var p := _seg(t, t0, t0 + RIPPLE_SEC)
	if t < t0 or p >= 1.0:
		if _wave.visible and is_equal_approx(float(_wave.get_meta("t0", -1.0)), t0):
			_wave.visible = false
		return
	_wave.set_meta("t0", t0)
	_wave.visible = true
	_wave.position = at
	_wave.r = lerpf(30.0, 86.0, _cubic_out(p))
	_wave.modulate.a = 0.9 * (1.0 - p)
	_wave.queue_redraw()


func _reset_seeds(pour: bool) -> void:
	_clear_fx()
	_m_doze = false
	_m_target = -1
	_m_eat = 0.0
	_m_state = ""
	for i in _seeds.size():
		var m: Dictionary = _seeds[i]
		m["visible"] = true
		m["eaten"] = false
		m["gone_t"] = -1.0
		m.erase("vac")
		var chip: ArenaSeedChip = m["chip"]
		if chip == null:
			continue
		if chip.is_dragging():
			chip._end_drag()
		chip.call("_kill_tweens")
		chip.pulse_highlight = false
		chip.set_being_eaten(false)
		chip.call("_kill_tweens")
		chip.visible = true
		chip.modulate.a = 1.0
		chip.scale = Vector2.ONE
		chip.rotation = 0.0
		chip.set_tier(int(m["tier0"]))
		chip.set_center(m["home"])
		if pour:
			m["pour_t0"] = _time + i * POUR_STAGGER
			m["pour_from"] = _mouth()
			chip.visible = false
		else:
			m.erase("pour_t0")
	if _mark != null:
		_mark.clear_now()
	if _muncher != null:
		_m_pos = MUNCHER_HOME
		_muncher.position = _m_pos + Vector2(0, 20)
		_muncher.modulate.a = 1.0
		_muncher.play("m_hunt_front")
	if _wave != null:
		_wave.visible = false


## Usipanje (tiho, vlastito): sjemenka leti iz `pour_from` na svoje mjesto, 0,6 → 1, back out.
func _tick_pour() -> void:
	for m in _seeds:
		if not m.has("pour_t0"):
			continue
		var chip: ArenaSeedChip = m["chip"]
		var u := (_time - float(m["pour_t0"])) / ArenaSeedChip.POUR_SEC
		if u < 0.0:
			chip.visible = false
			continue
		chip.visible = bool(m["visible"])
		if u >= 1.0:
			m.erase("pour_t0")
			chip.set_center(m["home"])
			chip.scale = Vector2.ONE
			continue
		var k := _back_out(u)
		chip.set_center((m["pour_from"] as Vector2).lerp(m["home"], k))
		chip.scale = Vector2.ONE * lerpf(ArenaSeedChip.POUR_START_SCALE, 1.0, k)


## Šav: 0,9 s prije kraja usisavanje (ArenaVacuumFly), Muncher blijedi 0,3 s (i ulazi 0,3 s).
func _tick_seam(t: float) -> void:
	if t >= LOOP - VACUUM_LEAD and _once("vacuum"):
		var k := 0
		for m in _seeds:
			if not bool(m["visible"]) or bool(m["eaten"]):
				continue
			_vacuum_fly(m, k * VACUUM_STAGGER)
			k += 1
	var fade_out := clampf((t - (LOOP - VACUUM_LEAD)) / 0.3, 0.0, 1.0)
	var fade_in := clampf(t / 0.3, 0.0, 1.0)
	_muncher.modulate.a = minf(fade_in, 1.0 - fade_out)


func _vacuum_fly(m: Dictionary, delay: float) -> void:
	var chip: ArenaSeedChip = m["chip"]
	var ghost := ArenaVacuumFly.new()
	_world.add_child(ghost)
	ghost.setup(str(m["type"]), chip.tier, chip.get_center())
	_fx_nodes.append(ghost)
	_hide(m)
	m.erase("pour_t0")
	var tw := ghost.create_tween()
	tw.tween_interval(maxf(0.001, delay))
	tw.tween_property(ghost, "position", _mouth() - ghost.size * 0.5, VACUUM_SEC).set_trans(
		Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(ghost, "scale", Vector2.ONE * VACUUM_END_SCALE, VACUUM_SEC).set_trans(
		Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(_free_fx.bind(ghost))


## Arena T3 (merge_arena_controller._play_t3_moment): prsten 260, pa kristal u gornji desni ugao.
func _t3_moment(origin: Vector2, type_id: String) -> void:
	var ring := _make_t3_ring(origin)
	_fx_nodes.append(ring)
	var ring_tw := ring.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	ring_tw.tween_property(ring, "scale", Vector2.ONE * UiMotion.peak(T3_RING_END), T3_RING_SEC)
	ring_tw.tween_property(ring, "modulate:a", 0.0, T3_RING_SEC)
	ring_tw.chain().tween_callback(_free_fx.bind(ring))
	var ghost := _make_crystal(origin, type_id)
	_fx_nodes.append(ghost)
	var target := Vector2(W - UiArena.CRYSTAL_EXIT_INSET.x, UiArena.CRYSTAL_EXIT_INSET.y)
	var fly := ghost.create_tween()
	fly.tween_interval(T3_RING_SEC)
	fly.tween_property(ghost, "position", target - ghost.size * 0.5, T3_FLY_SEC).set_trans(
		Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	fly.parallel().tween_property(ghost, "scale", Vector2.ONE * T3_FLY_END_SCALE, T3_FLY_SEC).set_trans(
		Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	fly.parallel().tween_property(ghost, "modulate:a", 0.0, T3_FLY_SEC * 0.5).set_delay(T3_FLY_SEC * 0.5)
	fly.tween_callback(_free_fx.bind(ghost))


func _make_t3_ring(origin: Vector2) -> Panel:
	var ring := Panel.new()
	ring.name = "T3Ring"
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.z_index = 70
	ring.add_theme_stylebox_override("panel", UiArena.ring_style(999.0, T3_RING_WIDTH, UiArena.FLASH))
	ring.size = Vector2(T3_RING_SIZE, T3_RING_SIZE)
	ring.pivot_offset = ring.size * 0.5
	ring.position = origin - ring.size * 0.5
	ring.scale = Vector2.ONE * T3_RING_START
	ring.modulate.a = 0.75
	_world.add_child(ring)
	return ring


func _make_crystal(origin: Vector2, type_id: String) -> ArenaVacuumFly:
	var ghost := ArenaVacuumFly.new()
	_world.add_child(ghost)
	ghost.setup(type_id, 3, origin)
	ghost.z_index = 71
	return ghost


func _free_fx(node: Node) -> void:
	_fx_nodes.erase(node)
	if is_instance_valid(node):
		node.queue_free()


func _clear_fx() -> void:
	for fx in _fx_nodes:
		if is_instance_valid(fx):
			fx.queue_free()
	_fx_nodes.clear()


func _tick_muncher(delta: float, t: float) -> void:
	if _time < _m_frozen_until:
		return
	if _m_frozen_until > 0.0:
		# Zaleđen 1 s (T3, pravilo igre) → odmrzavanje, pa lov dalje.
		_m_frozen_until = -1.0
		_m_state = ""
		_muncher.play("m_thaw")
	if _m_eat > 0.0:
		_m_eat -= delta
		if _m_eat <= 0.0 and _m_target >= 0:
			var m: Dictionary = _seeds[_m_target]
			_hide(m)
			m["gone_t"] = _time
			_m_target = -1
			_muncher.play("m_hunt_front")
		return
	# Pojedene se vrate poslije 2 s (usipanje odozdo), osim pred usisavanje.
	for i in range(3, _seeds.size()):
		var s: Dictionary = _seeds[i]
		if bool(s["visible"]) or float(s["gone_t"]) <= 0.0 or _time - float(s["gone_t"]) <= 2.0:
			continue
		if t >= LOOP - VACUUM_LEAD - ArenaSeedChip.POUR_SEC:
			continue
		var chip: ArenaSeedChip = s["chip"]
		s["visible"] = true
		s["eaten"] = false
		s["gone_t"] = -1.0
		chip.set_being_eaten(false)
		chip.call("_kill_tweens")
		chip.modulate.a = 1.0
		s["pour_t0"] = _time
		s["pour_from"] = (s["home"] as Vector2) + Vector2(0, 300)
	if _m_target < 0:
		var best := -1
		var bd := 1e9
		for i in range(3, _seeds.size()):
			var s2: Dictionary = _seeds[i]
			if not bool(s2["visible"]) or s2.has("pour_t0"):
				continue
			var dd := _m_pos.distance_to(s2["home"])
			if dd < bd:
				bd = dd
				best = i
		_m_target = best
		if best < 0:
			return
	var tgt: Dictionary = _seeds[_m_target]
	var to: Vector2 = tgt["home"]
	var dv := to - _m_pos
	if t + EAT_SEC > LOOP - VACUUM_LEAD:
		# Zalogaj ne bi završio prije usisavanja → zadrijema.
		if not _m_doze:
			_m_doze = true
			_m_state = "m_doze"
			_muncher.play("m_doze")
		return
	if dv.length() < 30.0:
		_m_eat = EAT_SEC
		tgt["eaten"] = true
		(tgt["chip"] as ArenaSeedChip).set_being_eaten(true)
		_muncher.play("m_eat_side", dv.x < 0.0)
		return
	_m_pos += dv.normalized() * minf(dv.length(), MUNCH_SPEED * delta)
	_muncher.position = _m_pos + Vector2(0, 20)
	var view := "m_hunt_side" if absf(dv.x) > absf(dv.y) else ("m_hunt_front" if dv.y > 0.0 else "m_hunt_back")
	if view != _m_state:
		_m_state = view
		_muncher.play(view, dv.x < 0.0)


func _lift(m: Dictionary, on: bool) -> void:
	var chip: ArenaSeedChip = m["chip"]
	if on:
		chip._begin_drag(chip.size * 0.5)
	else:
		chip._end_drag()


func _pulse(m: Dictionary, on: bool) -> void:
	(m["chip"] as ArenaSeedChip).pulse_highlight = on


func _move(m: Dictionary, c: Vector2) -> void:
	(m["chip"] as ArenaSeedChip).set_center(c)


func _hide(m: Dictionary) -> void:
	m["visible"] = false
	(m["chip"] as ArenaSeedChip).visible = false


func _merge(from: Dictionary, into: Dictionary, tier: int) -> void:
	_lift(from, false)
	_hide(from)
	_pulse(into, false)
	# Oznaka izblijedi (MergeHintMark, kao u Areni).
	_mark.set_target(null)
	var chip: ArenaSeedChip = into["chip"]
	chip.set_tier(tier)
	chip.play_merge_pop()


## Sredina dna (igra je uzima kad vreće nema: merge_arena_controller._bag_mouth_local).
func _mouth() -> Vector2:
	return Vector2(W * 0.5, H - 24.0)


# --- Reduce motion: 3 mirne slike ---


func rm_shot() -> int:
	return _rm_shot


func _next_rm_shot() -> void:
	_rm_shot = (_rm_shot + 1) % 3
	_world.process_mode = Node.PROCESS_MODE_INHERIT
	_reset_seeds(false)
	var a: Dictionary = _seeds[0]
	var b: Dictionary = _seeds[1]
	var hold: ArenaSeedChip = a["chip"]
	match _rm_shot:
		0, 1:
			_lift(a, true)
			_still_chip(hold, ArenaSeedChip.DRAG_SCALE, ArenaSeedChip.DRAG_ROT)
			_set_finger(a["home"], true, 1.0, 0.9)
			if _rm_shot == 1:
				_pulse(b, true)
				_still_chip(b["chip"], 1.0, 0.0)
				_mark.set_target(b["chip"])
				_still_mark()
		2:
			_hide(a)
			var into: ArenaSeedChip = b["chip"]
			into.set_tier(2)
			_still_chip(into, 1.0, 0.0)
			_set_finger(b["home"], false, 1.0, 1.0)
	_set_step(_rm_shot)
	_pip.pose("merge_t2" if _rm_shot == 2 else "idle")
	_muncher.play("m_hunt_front")
	_muncher.body.seek(0.0, true)
	_muncher.body.pause()
	# Jedno crtanje po slici: svijet stoji do sljedeće smjene (Timer je van svijeta).
	_world.process_mode = Node.PROCESS_MODE_DISABLED


## Sjemenka bez tweena i bez pulsa u _process (RM: prsten pun, ništa se ne vrti).
func _still_chip(chip: ArenaSeedChip, s: float, rot: float) -> void:
	chip.call("_kill_tweens")
	chip.scale = Vector2.ONE * s
	chip.rotation = rot
	chip.set_process(false)
	if chip.pulse_highlight:
		chip.call("_update_ring")


func _still_mark() -> void:
	_mark.call("_kill_tween")
	_mark.visible = true
	_mark.scale = Vector2.ONE
	_mark.modulate.a = 1.0
	_mark.follow()


# --- prvo crtanje (pravila 14, 16) ---


## Dijelovi koje sheet nacrta ispod pokrova, jedan po frejmu: livada, sjemenke, likovi, pa prvi
## trenuci petlje (oznaka vidljiva s alfom 1, sjemenka u ruci, prsten para, prsten T3, kristal +
## usisana sjemenka, prst). Poslije `predraw_restore()` ništa od toga ne ostaje.
func predraw_parts() -> Array[Callable]:
	return [_pd_meadow, _pd_seeds, _pd_rigs, _pd_mark, _pd_drag, _pd_pulse, _pd_ring, _pd_crystal, _pd_finger,
		_pd_press]


func _pd_meadow() -> void:
	_bg.visible = true
	_redraw_meadow()
	for m in _seeds:
		(m["chip"] as ArenaSeedChip).visible = false
	_muncher.visible = false
	_pip.visible = false


func _pd_seeds() -> void:
	for m in _seeds:
		(m["chip"] as ArenaSeedChip).visible = true


func _pd_rigs() -> void:
	_muncher.visible = true
	_pip.visible = true


## Oznaka vidljiva s alfom 1 (pravilo 16: prvo crtanje MergeHintMark je skupo).
func _pd_mark() -> void:
	_mark.position = (_seeds[1]["home"] as Vector2) - _mark.size * 0.5
	_mark.scale = Vector2.ONE
	_mark.modulate.a = 1.0
	_mark.visible = true
	_mark.queue_redraw()


func _pd_drag() -> void:
	var ca: ArenaSeedChip = _seeds[0]["chip"]
	ca._begin_drag(ca.size * 0.5)


func _pd_pulse() -> void:
	(_seeds[1]["chip"] as ArenaSeedChip).pulse_highlight = true


func _pd_ring() -> void:
	_predraw_nodes.append(_make_t3_ring(_seeds[2]["home"]))


## Kristal T3 i usisana sjemenka (ArenaVacuumFly).
func _pd_crystal() -> void:
	_predraw_nodes.append(_make_crystal(_seeds[2]["home"], str(_seeds[2]["type"])))
	var ghost := ArenaVacuumFly.new()
	_world.add_child(ghost)
	ghost.setup(str(_seeds[3]["type"]), 1, _seeds[3]["home"])
	_predraw_nodes.append(ghost)


## Prst i talas dodira (prvi debeli luk je skup — pravilo 17).
func _pd_finger() -> void:
	_set_finger(_seeds[0]["home"], false, 1.0)
	var w2 := _Wave.new()
	w2.position = _seeds[0]["home"]
	w2.r = 60.0
	_world.add_child(w2)
	_predraw_nodes.append(w2)


func _pd_press() -> void:
	_set_finger(_seeds[0]["home"], true, 1.0, 0.9)


func predraw_restore() -> void:
	for n in _predraw_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_predraw_nodes.clear()
	if not _built:
		return
	_bg.visible = true
	_muncher.visible = true
	_pip.visible = true
	if not _running:
		_compose_rest()


# --- easing ---


static func _seg(t: float, a: float, b: float) -> float:
	return clampf((t - a) / maxf(0.0001, b - a), 0.0, 1.0)


static func _cubic_out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


static func _cubic_in_out(x: float) -> float:
	return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) * 0.5


static func _back_out(x: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)


## Talas dodira (krug iz prsta, 30 → 86, alfa 0,9 → 0, 0,4 s).
class _Wave:
	extends Node2D

	var r: float = 30.0

	func _draw() -> void:
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(1, 1, 1, 0.9), 6.0, true)

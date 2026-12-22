class_name RunProgressRail
extends Control

## Build 22 P8 (izmjena 14, smjer D): traka napretka = 9 kamenova u lijevom pojasu (x 24–140)
## i mali Pip CIJELIM TIJELOM u nošenom skinu (ili Mochi) koji skače s kamena na kamen.
##   · kamen k = progress 0, 1/8 … 1; pređeni kamenovi su mint, sljedeći je cilj (krem + mint rub),
##     ostali providni; trenutni lagano pulsira (prsten u shaderu);
##   · skok (HOP_SEC): čučanj → luk sa stretchom → doskok sa squashom, kamen malo propadne,
##     digne se prašina — jedan Tween po skoku, nula posla između skokova;
##   · između skokova Pip lagano diše (shader s TIME, ishodište su stopala);
##   · na vrhu je cilj: pupoljak koji se u zadnjih 17 % otvori u breskvast cvijet; na 100 % cvijet
##     poskoči i dobije mint prsten;
##   · Reduce motion: bez luka, disanja i pulsa — Pip se mekim fadeom pojavi na sljedećem kamenu.
## Sve mjere su px baze 1080 × 1920, lokalno od UiRun.RAIL_RECT (traka se skalira s _ui_scale).
## U Endlessu je sakrivena (nema cilja).

const FLAG_TEX := "res://assets/run/progress/progress_flag.svg"

const STONES := 9
const JUMPS := STONES - 1
## Srednji i zadnji kamen su veći (pola puta, cilj).
const MID_STONE := 4
## Centri kamenova (globalno u bazi): dno 1120 → vrh 416, cik-cak ±10 oko x 82.
const STONE_X := 82.0
const STONE_ZIG := 10.0
const STONE_Y0 := 1120.0
const STONE_GAP := 88.0
const STONE_RX := 36.0
const STONE_RX_BIG := 44.0
const STONE_RY := 0.62
## Pip: okvir SVG-a 256 px, stopala na 238 / 256 (pip_idle.svg). Okvir 100 px → Pip ~85 px visok.
const PIP_FRAME := 100.0
const PIP_FEET := 238.0 / 256.0
## Mochi (proceduralan): visina 52 · s, stopala na +26 · s od centra.
const MOCHI_SCALE := 1.6
## Stopala stoje malo ispod vrha elipse kamena (izgleda kao da stoji NA kamenu).
const FEET_ON_STONE := 0.3
## Cilj: cvijet iznad zadnjeg kamena.
const GOAL_STEM := 140.0
const GOAL_R := 30.0
const PETALS := 5
## Skok.
const HOP_SEC := 0.42
const HOP_ARC := 60.0
const HOP_CROUCH := 0.16
const HOP_LAND := 0.78
const DIP_PX := 7.0
const DUST := 5
const OPEN_SEC := 0.45
const FADE_OUT := 0.12
const FADE_IN := 0.18
const LOW_REMAINING := 0.17

const INK := Color("#2D3436")
const CREAM := Color("#FFF8F0")
const MINT := Color("#A8E6CF")
const MINT_DEEP := Color("#5FBF98")
const PEACH := Color("#FFB88C")
const GOLD := Color("#FFD56B")
const LEAF := Color("#7FC79B")
const LEAF_DEEP := Color("#4E9C6C")

## Disanje (Pip) i puls (prsten trenutnog kamena): canvas_item shaderi s TIME, nula GDScripta.
const BREATHE_CODE := """
shader_type canvas_item;
uniform float motion = 1.0;
void vertex() {
	float s = motion * (0.5 + 0.5 * sin(TIME * 6.2831853 / 1.7));
	VERTEX.y *= 1.0 + 0.04 * s;
	VERTEX.x *= 1.0 - 0.025 * s;
}
"""
const PULSE_CODE := """
shader_type canvas_item;
uniform float motion = 1.0;
varying float pulse;
void vertex() {
	pulse = motion * (0.5 + 0.5 * sin(TIME * 6.2831853 / 1.4));
	VERTEX *= 1.0 + 0.10 * pulse;
}
void fragment() {
	COLOR.a *= motion > 0.5 ? 0.45 + 0.55 * (1.0 - pulse) : 0.8;
}
"""

static var _breathe_shader: Shader
static var _pulse_shader: Shader

var hopper: Node2D
var finish_ring: Panel
var goal: Node2D

var _stones: Array[_Stone] = []
var _dust: Array[_Dust] = []
var _pulse: _Pulse
var _pip_mat: ShaderMaterial
var _pulse_mat: ShaderMaterial
var _progress: float = -1.0
var _stone: int = 0
var _low: bool = false
var _finished: bool = false
var _hop: Tween
var _goal_tween: Tween
var _hops: int = 0
var _hop_from: Vector2
var _hop_to: Vector2
var _hop_stone: int = 0


func _init() -> void:
	name = "ProgressRail"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = UiRun.RAIL_RECT.position
	size = UiRun.RAIL_RECT.size
	if _breathe_shader == null:
		_breathe_shader = Shader.new()
		_breathe_shader.code = BREATHE_CODE
		_pulse_shader = Shader.new()
		_pulse_shader.code = PULSE_CODE
	_build()


func _build() -> void:
	for i in STONES:
		var st := _Stone.new()
		st.name = "Stone%d" % i
		st.rx = stone_rx(i)
		st.position = stone_center(i)
		st.base_y = st.position.y
		_stones.append(st)
		add_child(st)
	_pulse = _Pulse.new()
	_pulse.name = "StonePulse"
	_pulse_mat = ShaderMaterial.new()
	_pulse_mat.shader = _pulse_shader
	_pulse.material = _pulse_mat
	add_child(_pulse)
	move_child(_pulse, 0)

	finish_ring = Panel.new()
	finish_ring.name = "FinishRing"
	finish_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring_side := (GOAL_R + 24.0) * 2.0
	finish_ring.size = Vector2.ONE * ring_side
	finish_ring.position = goal_center() - finish_ring.size * 0.5
	var rs := StyleBoxFlat.new()
	rs.draw_center = false
	rs.border_color = UiRun.RAIL_FILL
	rs.set_border_width_all(6)
	rs.set_corner_radius_all(int(ring_side * 0.5))
	rs.corner_detail = 16
	finish_ring.add_theme_stylebox_override("panel", rs)
	finish_ring.visible = false
	add_child(finish_ring)

	goal = _Goal.new()
	goal.name = "Goal"
	goal.position = goal_center()
	add_child(goal)

	for i in DUST:
		var d := _Dust.new()
		d.visible = false
		_dust.append(d)
		add_child(d)

	hopper = _Hopper.new()
	hopper.name = "ProgressPip"
	(hopper as _Hopper).companion_id = GameState.get_active_companion_id()
	_pip_mat = ShaderMaterial.new()
	_pip_mat.shader = _breathe_shader
	hopper.material = _pip_mat
	add_child(hopper)


## Centar kamena i (lokalno u traci).
static func stone_center(i: int) -> Vector2:
	var zig := STONE_ZIG if i % 2 == 0 else -STONE_ZIG
	return Vector2(STONE_X + zig, STONE_Y0 - STONE_GAP * float(i)) - UiRun.RAIL_RECT.position


static func stone_rx(i: int) -> float:
	return STONE_RX_BIG if i == STONES - 1 or i == MID_STONE else STONE_RX


## Gdje stoje stopala na kamenu i.
static func feet_on(i: int) -> Vector2:
	return stone_center(i) - Vector2(0.0, stone_rx(i) * STONE_RY * FEET_ON_STONE)


static func goal_center() -> Vector2:
	return stone_center(STONES - 1) - Vector2(0.0, GOAL_STEM)


## Kamen na kojem Pip stoji za dati napredak (0 … 8).
static func stone_for(progress: float) -> int:
	return clampi(int(floor(clampf(progress, 0.0, 1.0) * float(JUMPS) + 0.0001)), 0, JUMPS)


## Novi run: Pip na prvom kamenu, kamenovi ispočetka, pupoljak zatvoren.
func reset() -> void:
	_finished = false
	_kill(_hop)
	_kill(_goal_tween)
	finish_ring.visible = false
	_low = false
	(goal as _Goal).set_open(0.0)
	goal.scale = Vector2.ONE
	_progress = -1.0
	_place(0)
	_hops = 0
	_apply_motion()
	set_progress(0.0)


func set_progress(p: float) -> void:
	var v := clampf(p, 0.0, 1.0)
	if is_equal_approx(v, _progress):
		return
	_progress = v
	var k := stone_for(v)
	if k != _stone:
		_apply_motion()
		if k == _stone + 1 and is_visible_in_tree():
			_jump_to(k)
		else:
			_place(k)
	var low := 1.0 - v < LOW_REMAINING
	if low != _low:
		_low = low
		_open_goal(low)


## Reduce motion se promijenio (pauza → Settings): disanje i puls stanu / krenu odmah.
func sync_motion() -> void:
	_apply_motion()


func get_progress() -> float:
	return maxf(_progress, 0.0)


func is_low() -> bool:
	return _low


func current_stone() -> int:
	return _stone


## Broj skokova od zadnjeg reset() (testovi).
func hop_count() -> int:
	return _hops


func is_hopping() -> bool:
	return _hop != null and _hop.is_valid() and _hop.is_running()


## 100 %: Pip na zadnjem kamenu, cvijet poskoči (1,18) i dobije mint prsten.
func finish() -> void:
	set_progress(1.0)
	if _finished:
		return
	_finished = true
	finish_ring.visible = true
	(goal as _Goal).set_open(1.0)
	_kill(_goal_tween)
	if UiMotion.on():
		return
	_goal_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_goal_tween.tween_property(goal, "scale", Vector2.ONE * 1.18, 0.16)
	_goal_tween.tween_property(goal, "scale", Vector2.ONE, 0.2)


## Centar cvijeta (globalno) — odatle kreće prsten „Time!".
func flag_center() -> Vector2:
	return get_global_transform_with_canvas() * goal_center()


## Prikaz skoka u tački t (0 … 1) — tween ga zove; slike i testovi ga zovu direktno.
func hop_pose(from_stone: int, t: float) -> void:
	var to_stone := mini(from_stone + 1, JUMPS)
	_hop_from = feet_on(from_stone)
	_hop_to = feet_on(to_stone)
	_hop_stone = to_stone
	_hop_at(t)


func _jump_to(k: int) -> void:
	_kill(_hop)
	var from := _stone
	_stone = k
	_hops += 1
	_refresh_stones()
	if UiMotion.on():
		_pulse.position = _stones[k].position
		_hop = create_tween()
		_hop.tween_property(hopper, "modulate:a", 0.0, FADE_OUT)
		_hop.tween_callback(func() -> void: hopper.position = feet_on(k))
		_hop.tween_property(hopper, "modulate:a", 1.0, FADE_IN)
		return
	_hop_from = feet_on(from)
	_hop_to = feet_on(k)
	_hop_stone = k
	_hop = create_tween()
	_hop.tween_method(_hop_at, 0.0, 1.0, HOP_SEC)
	_hop.tween_callback(_end_hop)


## t < HOP_CROUCH: čučanj na mjestu; do HOP_LAND: luk (stretch); poslije: doskok (squash), kamen
## propadne pa se vrati, prašina se raširi i nestane.
func _hop_at(t: float) -> void:
	var land := _stones[_hop_stone]
	hopper.modulate.a = 1.0
	if t < HOP_CROUCH:
		var c := sin(t / HOP_CROUCH * PI * 0.5)
		hopper.position = _hop_from
		hopper.scale = Vector2(1.0 + 0.12 * c, 1.0 - 0.14 * c)
		_set_dust(-1.0)
		land.position.y = land.base_y
		return
	if t < HOP_LAND:
		var u := (t - HOP_CROUCH) / (HOP_LAND - HOP_CROUCH)
		var e := u * u * (3.0 - 2.0 * u)
		hopper.position = _hop_from.lerp(_hop_to, e) - Vector2(0.0, HOP_ARC * sin(u * PI))
		var stretch := sin(u * PI)
		hopper.scale = Vector2(1.0 - 0.08 * stretch, 1.0 + 0.12 * stretch)
		_pulse.position = _stones[_hop_stone].position
		_set_dust(-1.0)
		land.position.y = land.base_y
		return
	var w := (t - HOP_LAND) / (1.0 - HOP_LAND)
	var sq := sin(clampf(w, 0.0, 1.0) * PI) * (1.0 - w * 0.4)
	var dip := sin(clampf(w, 0.0, 1.0) * PI) * DIP_PX
	land.position.y = land.base_y + dip
	hopper.position = _hop_to + Vector2(0.0, dip)
	hopper.scale = Vector2(1.0 + 0.14 * sq, 1.0 - 0.16 * sq)
	_set_dust(w)


func _end_hop() -> void:
	_place(_stone)


## Prašina pri doskoku: w < 0 = sakrivena; 0 … 1 = širi se, diže i nestaje.
func _set_dust(w: float) -> void:
	if w < 0.0 or not UiMotion.fx():
		for d in _dust:
			d.visible = false
		return
	var at := _hop_to
	for i in DUST:
		var d := _dust[i]
		var side := -1.0 if i % 2 == 0 else 1.0
		var spread := (0.35 + 0.2 * float(i)) * side
		d.visible = true
		d.position = at + Vector2(spread * 46.0 * w, -10.0 * w - 4.0 * float(i % 3) * w)
		d.scale = Vector2.ONE * (0.6 + 0.6 * w)
		d.modulate.a = 0.85 * (1.0 - w)


## Bez animacije: Pip na kamenu k.
func _place(k: int) -> void:
	_kill(_hop)
	_stone = k
	hopper.position = feet_on(k)
	hopper.scale = Vector2.ONE
	hopper.modulate.a = 1.0
	for st in _stones:
		st.position.y = st.base_y
	_set_dust(-1.0)
	_pulse.position = _stones[k].position
	_pulse.rx = _stones[k].rx
	_pulse.queue_redraw()
	_refresh_stones()


func _refresh_stones() -> void:
	for i in STONES:
		var state := _Stone.AHEAD
		if i <= _stone:
			state = _Stone.DONE
		elif i == _stone + 1:
			state = _Stone.NEXT
		_stones[i].set_state(state)
	if _pulse.rx != _stones[_stone].rx:
		_pulse.rx = _stones[_stone].rx
		_pulse.queue_redraw()


func _open_goal(open: bool) -> void:
	_kill(_goal_tween)
	var g := goal as _Goal
	if not open:
		g.set_open(0.0)
		return
	if UiMotion.on() or not is_visible_in_tree():
		g.set_open(1.0)
		return
	_goal_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_goal_tween.tween_method(g.set_open, 0.0, 1.0, OPEN_SEC)


func _apply_motion() -> void:
	var m := 0.0 if UiMotion.on() else 1.0
	_pip_mat.set_shader_parameter("motion", m)
	_pulse_mat.set_shader_parameter("motion", m)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		_apply_motion()


static func _kill(t: Tween) -> void:
	if t != null and t.is_valid():
		t.kill()


## Kamen: elipsa s tvrdom sjenom. Crta se samo kad mu se promijeni stanje.
class _Stone:
	extends Node2D

	const AHEAD := 0
	const NEXT := 1
	const DONE := 2

	var rx: float = 36.0
	var base_y: float = 0.0
	var state: int = -1

	func set_state(s: int) -> void:
		if s == state:
			return
		state = s
		queue_redraw()

	func _draw() -> void:
		var ry := rx * RunProgressRail.STONE_RY
		var pts := PackedVector2Array()
		var sh := PackedVector2Array()
		for k in 28:
			var a := TAU * float(k) / 28.0
			pts.append(Vector2(cos(a) * rx, sin(a) * ry))
			sh.append(Vector2(cos(a) * rx, sin(a) * ry + 7.0))
		var fill := Color(RunProgressRail.CREAM, 0.30)
		var rim := Color(RunProgressRail.CREAM, 0.75)
		var shadow := Color(RunProgressRail.INK, 0.35)
		match state:
			DONE:
				fill = RunProgressRail.MINT
				rim = RunProgressRail.INK
				shadow = Color(RunProgressRail.INK, 0.75)
			NEXT:
				fill = Color(RunProgressRail.CREAM, 0.85)
				rim = RunProgressRail.MINT_DEEP
				shadow = Color(RunProgressRail.INK, 0.55)
		draw_colored_polygon(sh, shadow)
		draw_colored_polygon(pts, fill)
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, rim, 4.0, true)
		if state == DONE:
			draw_colored_polygon(PackedVector2Array([Vector2(-rx * 0.5, -rx * 0.28), Vector2(rx * 0.1, -rx * 0.42),
				Vector2(rx * 0.2, -rx * 0.3), Vector2(-rx * 0.4, -rx * 0.16)]), Color(1, 1, 1, 0.45))


## Prsten oko trenutnog kamena; puls (skala + prozirnost) radi shader.
class _Pulse:
	extends Node2D

	var rx: float = 36.0

	func _draw() -> void:
		var r := rx + 9.0
		var pts := PackedVector2Array()
		for k in 33:
			var a := TAU * float(k) / 32.0
			pts.append(Vector2(cos(a) * r, sin(a) * r * RunProgressRail.STONE_RY))
		draw_polyline(pts, RunProgressRail.MINT, 6.0, true)


## Pip (nošeni skin) ili Mochi cijelim tijelom; ishodište = stopala. Crta se jednom.
class _Hopper:
	extends Node2D

	var companion_id: String = ""

	func _ready() -> void:
		queue_redraw()

	func _draw() -> void:
		var tex: Texture2D = null
		if companion_id.is_empty() or companion_id == CompanionConfig.ID_PIP:
			tex = PipAssets.get_texture()
		if tex != null:
			var f := RunProgressRail.PIP_FRAME
			draw_texture_rect(tex, Rect2(-f * 0.5, -f * RunProgressRail.PIP_FEET, f, f), false)
			return
		var s := RunProgressRail.MOCHI_SCALE
		if companion_id == CompanionConfig.ID_MOCHI:
			MochiDraw.draw_mochi(self, Vector2(0.0, -26.0 * s), s)
		else:
			PipDraw.draw_pip(self, Vector2(0.0, -26.0 * s), s)


## Cilj: stabljika s pupoljkom; set_open(0 … 1) ga otvori u breskvast cvijet (crta ponovo samo dok
## se otvara — 0,45 s).
class _Goal:
	extends Node2D

	var open: float = -1.0

	func set_open(v: float) -> void:
		var c := clampf(v, 0.0, 1.0)
		if is_equal_approx(c, open):
			return
		open = c
		queue_redraw()

	func _draw() -> void:
		var stem_bottom := Vector2(0.0, RunProgressRail.GOAL_STEM - 30.0)
		draw_line(stem_bottom, Vector2(0.0, 10.0), RunProgressRail.INK, 9.0, true)
		draw_line(stem_bottom, Vector2(0.0, 10.0), RunProgressRail.LEAF_DEEP, 5.0, true)
		_leaf(Vector2(0.0, 44.0), -0.7)
		_leaf(Vector2(0.0, 30.0), PI + 0.7)
		var r := RunProgressRail.GOAL_R
		var o := maxf(open, 0.0)
		if o <= 0.01:
			# Pupoljak: zelena čaška, breskvasti vrh koji viri.
			var bud := PackedVector2Array()
			for k in 25:
				var a := PI * float(k) / 24.0
				bud.append(Vector2(cos(a) * 16.0, -sin(a) * 26.0))
			draw_colored_polygon(bud, RunProgressRail.PEACH)
			var cl := bud.duplicate()
			cl.append(bud[0])
			draw_polyline(cl, RunProgressRail.INK, 3.0, true)
			draw_circle(Vector2(0.0, 2.0), 15.0, RunProgressRail.INK)
			draw_circle(Vector2(0.0, 2.0), 12.0, RunProgressRail.LEAF)
			return
		var pr := r * (0.45 + 0.45 * o)
		var dist := r * (0.25 + 0.55 * o)
		for i in RunProgressRail.PETALS:
			var a := TAU * float(i) / float(RunProgressRail.PETALS) - PI * 0.5
			var pc := Vector2(cos(a), sin(a)) * dist
			draw_circle(pc, pr + 3.0, RunProgressRail.INK)
		for i in RunProgressRail.PETALS:
			var a := TAU * float(i) / float(RunProgressRail.PETALS) - PI * 0.5
			var pc := Vector2(cos(a), sin(a)) * dist
			draw_circle(pc, pr, RunProgressRail.PEACH)
			draw_circle(pc - Vector2(0.0, pr * 0.3), pr * 0.35, Color(1, 1, 1, 0.35))
		draw_circle(Vector2.ZERO, r * 0.42 + 3.0, RunProgressRail.INK)
		draw_circle(Vector2.ZERO, r * 0.42, RunProgressRail.GOLD)

	func _leaf(at: Vector2, angle: float) -> void:
		var pts := PackedVector2Array()
		var length := 30.0
		for i in 13:
			var t := float(i) / 12.0 * PI
			pts.append(Vector2(length * 0.5 - cos(t) * length * 0.5, sin(t) * length * 0.24))
		for i in range(12, -1, -1):
			var t := float(i) / 12.0 * PI
			pts.append(Vector2(length * 0.5 - cos(t) * length * 0.5, -sin(t) * length * 0.24))
		draw_set_transform(at, angle, Vector2.ONE)
		draw_colored_polygon(pts, RunProgressRail.LEAF)
		draw_polyline(pts, RunProgressRail.INK, 2.5, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Oblačić prašine pri doskoku. Crta se jednom; skok mijenja samo transform i prozirnost.
class _Dust:
	extends Node2D

	func _ready() -> void:
		queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 8.0, Color("#E8DCC8"))
		draw_arc(Vector2.ZERO, 8.0, 0.0, TAU, 16, Color(RunProgressRail.INK, 0.35), 2.0, true)

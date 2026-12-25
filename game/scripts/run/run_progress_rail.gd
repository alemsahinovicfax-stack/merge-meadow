class_name RunProgressRail
extends Control

## Build 22 P8 (izmjena 14, smjer D) — traka napretka, CIKLUS 2 („puni upgrade“, 2026-12-22).
## Lijevi pojas: 9 toplih riječnih kamenova (pijesak / taupe / sivo-smeđe, tekstura, odsjaj,
## busen trave) i Pip cijelim tijelom (nošeni skin ili Mochi), ~1,5× veći nego u ciklusu 1, s
## mekom sjenom, koji skače s kamena na kamen. Build 22 P13: Pip je novi rig (UiPip, pogled spreda,
## petlja idle, svaki skin i Sir Pip), ne više stari pip_idle.svg sa shaderom obruba. Iza trake je mekani tamni pojas
## (gradijent bez ivica). Na vrhu je humka s cvijetom koji raste kroz SVE faze:
## sjeme → klica → listići → pupoljak → pupoljak se otvara (pred kraj, breskvasto) → pun cvijet.
##   · skok (HOP_SEC): čučanj → luk sa stretchom i nagibom → doskok sa squashom; kamen propadne i
##     zanjiše se, digne se prašina; na kamenu koji Pip napusti nikne mahovina s cvjetićem;
##   · između skokova: rig diše, trepće i mrda ušima (idle petlja riga); trenutni kamen ima
##     topli sjaj koji pulsira (breskvast pred kraj); cvijet se lagano njiše;
##   · nova faza cvijeta = mali „pop“ s iskricama kad Pip doskoči;
##   · kraj (finish): Pip skoči do cvijeta, cvijet procvjeta, latice i iskrice, zlatni prsten;
##   · Reduce motion: bez luka, popova, čestica i shader animacija — Pip se mekim fadeom
##     premjesti, faze i kraj se samo zamijene.
## Performanse: sva umjetnost (kamenovi, oznake, humka + 7 sličica cvijeta, prašina, latice,
## iskrice, sjena, sjaj) se nacrta JEDNOM u atlas (SubViewport, UPDATE_ONCE). Po frejmu traka crta
## nekoliko tekstura (atlas sprajtovi se batchaju), nijedan _process: skok / pop / prasak su tweenovi.
## Mjere su px baze 1080 × 1920 (globalno); lokalno = minus UiRun.RAIL_RECT.position.
## U Endlessu je sakrivena (nema cilja).

const FLAG_TEX := "res://assets/run/progress/progress_flag.svg"

const STONES := 9
const JUMPS := STONES - 1
## Srednji i zadnji kamen su veći (pola puta, cilj).
const MID_STONE := 4
## Centri kamenova (globalno): dno y 1440 → vrh 576, cik-cak x 64 / 106 (parni lijevo).
const STONE_X := 85.0
const STONE_ZIG := 21.0
const STONE_Y0 := 1440.0
const STONE_GAP := 108.0
const STONE_RX := 32.0
const STONE_RX_BIG := 38.0
const STONE_RY := 0.6
## Pip: kutija riga (UiPip box_px, okvir pogleda spreda 256) — ishodište riga su stopala.
## 140 → Pip ~126 px visok (uši ~230 / 256 okvira), kao stari crtež (~127 px).
const PIP_FRAME := 140.0
## Build 24 (H6): kap znoja uz glavu Pipa na traci (px od stopala; glava je ~0,55–0,95 okvira).
const BonusFxScript := preload("res://scripts/run/run_bonus_fx.gd")
const SWEAT_AT := Vector2(34, -106)
const SWEAT_PX := 24.0
const SWEAT_FALL := 16.0
const SWEAT_SEC := 0.8
## Mochi (proceduralan): visina 52 · s, stopala na +26 · s od centra.
const MOCHI_SCALE := 2.4
## Stopala stoje malo iznad centra kamena (izgleda kao da stoji NA kamenu).
const FEET_ON_STONE := 0.3
## Cilj (globalno): stabljika raste iz humke desno iznad zadnjeg kamena; glava cvijeta FLOWER_HEAD
## iznad podnožja. U finalu Pip doskoči na lijevi dio humke (FINALE_FEET), pored cvijeta.
const FLOWER_BASE := Vector2(116.0, 462.0)
const FLOWER_HEAD := Vector2(0.0, -128.0)
const MOUND := Vector2(-16.0, 10.0)
const FINALE_FEET := Vector2(54.0, 466.0)
const GOAL_R := 40.0

## Faze cvijeta (logičke) = sličice u atlasu; FRAME_OPENING je međukorak pupoljak → otvoren.
const SEED := 0
const SPROUT := 1
const LEAVES := 2
const BUD := 3
const OPEN := 4
const FULL := 5
const FRAME_OPENING := 6
const FLOWER_FRAMES := 7
const PHASE_NAMES := ["seed", "sprout", "leaves", "bud", "open", "full", "opening"]
## Vrh biljke po sličici (od podnožja stabljike) — odatle iskrice pri popu.
const FRAME_TIP := [Vector2(0, -14), Vector2(0, -40), Vector2(-2, -80), Vector2(0, -144),
	Vector2(0, -150), Vector2(0, -128), Vector2(0, -144)]

## Skok.
const HOP_SEC := 0.5
const HOP_ARC := 72.0
const HOP_CROUCH := 0.2
const HOP_LAND := 0.76
const HOP_LEAN := 0.16
const DIP_PX := 8.0
const WOBBLE := 0.11
const DUST := 6
## Pop faze cvijeta i iskrice.
const POP_UP := 0.12
const POP_DOWN := 0.24
const TWINKLE_SEC := 0.5
## Kraj.
const FINALE_SEC := 0.56
const FINALE_ARC := 96.0
const BLOOM_SEC := 0.9
const BURST_PETALS := 8
const SPARKS := 5
const FADE_OUT := 0.12
const FADE_IN := 0.18
const LOW_REMAINING := 0.17

## Tamni pojas iza trake (globalno): x 0 … BAND_RIGHT, y BAND_TOP … BAND_BOTTOM, meki rubovi.
const BAND_RIGHT := 168.0
const BAND_TOP := 200.0
const BAND_BOTTOM := 1700.0
const BAND_ALPHA := 0.4
const BAND_COLOR := Color("#10201A")

const INK := Color("#2D3436")
const CREAM := Color("#FFF8F0")
const PEACH := Color("#FFB88C")
const PEACH_LIGHT := Color("#FFDCC4")
const PEACH_DEEP := Color("#E8875E")
const GOLD := Color("#FFD56B")
const GOLD_DEEP := Color("#E0A43C")
const LEAF := Color("#7FC79B")
const LEAF_LIGHT := Color("#B4E3A6")
const LEAF_DEEP := Color("#4E9C6C")
const STEM := Color("#5FA36F")
const SOIL_TOP := Color("#A57D5B")
const SOIL_DARK := Color("#7A5A43")
const SOIL_HOLE := Color("#5B4232")
const SEED_COL := Color("#B07A52")
const SEED_HI := Color("#DDB088")
const MOSS := Color("#8CC98E")
const MOSS_LIGHT := Color("#B7E2A9")
const MOSS_DARK := Color("#5E9E6A")
const DUST_COL := Color("#EFE3CF")
## Kamenovi: [osnova, sjena, odsjaj, tamne pjege, svijetle pjege] — pijesak, taupe, sivo-smeđe.
const STONE_PAL := [
	[Color("#D9C4A2"), Color("#B09676"), Color("#F5EAD6"), Color("#937B5F"), Color("#F7EFE1")],
	[Color("#C9B6A1"), Color("#A08C79"), Color("#EFE6DA"), Color("#83705E"), Color("#F1E9DE")],
	[Color("#BFB6A7"), Color("#958C7F"), Color("#EAE5DC"), Color("#7B7367"), Color("#F2EEE7")],
]

## Atlas (bazne jedinice; u px × ART). Kamen i: 5 u redu; oznake; sitni sprajtovi; 7 sličica cvijeta.
const ART := 1.25
const ATLAS_PX := Vector2i(1088, 512)
const CELL_STONE := Vector2(112.0, 88.0)
const ORG_STONE := Vector2(56.0, 46.0)
const CELL_MARK := Vector2(40.0, 36.0)
const ORG_MARK := Vector2(20.0, 24.0)
const MARK_AT := Vector2(560.0, 0.0)
const MARKS := 3
const CELL_FLOWER := Vector2(124.0, 214.0)
const ORG_FLOWER := Vector2(70.0, 182.0)
const FLOWER_AT := Vector2(0.0, 192.0)
const SPR_DUST := Rect2(560, 40, 26, 26)
const SPR_PETAL := Rect2(590, 40, 32, 22)
const SPR_SPARK := Rect2(626, 40, 32, 32)
const SPR_SHADOW := Rect2(560, 76, 76, 24)
const SPR_GLOW := Rect2(560, 104, 128, 84)

## Atlas sprajtovi: atlas je render target (premultiplied alpha) → premul blend.
const ATLAS_CODE := """
shader_type canvas_item;
render_mode blend_premul_alpha;
varying vec4 tint;
void vertex() {
	tint = COLOR;
}
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	COLOR = vec4(t.rgb * tint.rgb * tint.a, t.a * tint.a);
}
"""
## Sjaj ispod trenutnog kamena: puls (skala + jačina).
const PULSE_CODE := """
shader_type canvas_item;
render_mode blend_premul_alpha;
uniform float motion = 1.0;
varying vec4 tint;
varying float pulse;
void vertex() {
	tint = COLOR;
	pulse = motion * (0.5 + 0.5 * sin(TIME * 6.2831853 / 1.6));
	VERTEX *= 1.0 + 0.12 * pulse;
}
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float a = tint.a * (motion > 0.5 ? 0.62 + 0.38 * pulse : 0.85);
	COLOR = vec4(t.rgb * tint.rgb * a, t.a * a);
}
"""
## Cvijet se lagano njiše (vrh više, humka ne).
const SWAY_CODE := """
shader_type canvas_item;
render_mode blend_premul_alpha;
uniform float motion = 1.0;
varying vec4 tint;
void vertex() {
	tint = COLOR;
	float h = max(-VERTEX.y, 0.0);
	VERTEX.x += motion * sin(TIME * 6.2831853 / 2.6) * 0.035 * h;
}
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	COLOR = vec4(t.rgb * tint.rgb * tint.a, t.a * tint.a);
}
"""
## Mochi (crtež): disanje (vertex, ishodište = stopala). Pip je rig (UiPip) i sam diše / trepće.
## t_override ≥ 0 zamrzne vrijeme (slike); motion 0 = Reduce motion (stoji).
const PIP_CODE := """
shader_type canvas_item;
uniform float motion = 1.0;
uniform float t_override = -1.0;
void vertex() {
	float tm = t_override >= 0.0 ? t_override : TIME;
	float s = motion * (0.5 + 0.5 * sin(tm * 6.2831853 / 1.8));
	VERTEX.y *= 1.0 + 0.035 * s;
	VERTEX.x *= 1.0 - 0.02 * s;
}
"""

static var _atlas_shader: Shader
static var _pulse_shader: Shader
static var _sway_shader: Shader
static var _pip_shader: Shader

var hopper: Node2D
var finish_ring: Panel
## Build 24 (H6): kap znoja uz „Close!" — napravi se pri prvoj brizi, inače sakrivena.
var _sweat: Sprite2D
var _sweat_tw: Tween
## Koliko puta se Pip na traci zabrinuo u ovom runu (testovi).
var worried_count: int = 0
var goal: Node2D

var _art_vp: SubViewport
var _atlas: Texture2D
var _atlas_mat: ShaderMaterial
var _pulse_mat: ShaderMaterial
var _sway_mat: ShaderMaterial
var _pip_mat: ShaderMaterial
var _glow: _Sprite
var _shadow: _Sprite
var _stones: Array[_Stone] = []
var _dust: Array[_Sprite] = []
var _petals: Array[_Sprite] = []
var _sparks: Array[_Sprite] = []
var _progress: float = -1.0
var _stone: int = 0
var _low: bool = false
var _finished: bool = false
var _phase: int = SEED
var _hop: Tween
var _goal_tween: Tween
var _hops: int = 0
var _hop_from: Vector2
var _hop_to: Vector2
## Kamen doskoka (-1 = humka u finalu) i kamen s kojeg Pip skače (na njemu nikne oznaka).
var _hop_stone: int = 0
var _hop_lift: int = -1
var _hop_arc: float = HOP_ARC
var _twinkle_from: Vector2


func _init() -> void:
	name = "ProgressRail"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = UiRun.RAIL_RECT.position
	size = UiRun.RAIL_RECT.size
	_ensure_shaders()
	_build()


static func _ensure_shaders() -> void:
	if _atlas_shader != null:
		return
	_atlas_shader = Shader.new()
	_atlas_shader.code = ATLAS_CODE
	_pulse_shader = Shader.new()
	_pulse_shader.code = PULSE_CODE
	_sway_shader = Shader.new()
	_sway_shader.code = SWAY_CODE
	_pip_shader = Shader.new()
	_pip_shader.code = PIP_CODE


func _build() -> void:
	# Atlas: nacrta se jednom (prvi frejm), poslije se samo čita.
	_art_vp = SubViewport.new()
	_art_vp.name = "RailArt"
	_art_vp.size = ATLAS_PX
	_art_vp.transparent_bg = true
	_art_vp.disable_3d = true
	_art_vp.gui_disable_input = true
	_art_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	_art_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_art_vp.add_child(_ArtPainter.new())
	add_child(_art_vp)
	_atlas = _art_vp.get_texture()
	_atlas_mat = _material(_atlas_shader)
	_pulse_mat = _material(_pulse_shader)
	_sway_mat = _material(_sway_shader)
	_pip_mat = _material(_pip_shader)

	var band := _Band.new()
	band.name = "RailBand"
	add_child(band)

	_glow = _sprite("StonePulse", SPR_GLOW, _pulse_mat)

	for i in STONES:
		var st := _Stone.new()
		st.name = "Stone%d" % i
		st.setup(_atlas, stone_cell(i), ORG_STONE)
		st.material = _atlas_mat
		st.rx = stone_rx(i)
		st.position = stone_center(i)
		st.base_y = st.position.y
		var m := _Sprite.new()
		m.name = "Mark"
		m.setup(_atlas, mark_cell(i % MARKS), ORG_MARK)
		m.use_parent_material = true
		var inward := 1.0 if i % 2 == 0 else -1.0
		m.position = Vector2(inward * st.rx * 0.42, -st.rx * STONE_RY * 0.62)
		m.visible = false
		st.add_child(m)
		st.mark = m
		_stones.append(st)
		add_child(st)

	var g := _Goal.new()
	g.name = "Goal"
	g.setup(_atlas, flower_cell(SEED), ORG_FLOWER)
	g.material = _sway_mat
	g.position = flower_base()
	goal = g
	add_child(g)

	finish_ring = Panel.new()
	finish_ring.name = "FinishRing"
	finish_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring_side := (GOAL_R + 14.0) * 2.0
	finish_ring.size = Vector2.ONE * ring_side
	finish_ring.position = goal_center() - finish_ring.size * 0.5
	var rs := StyleBoxFlat.new()
	rs.draw_center = false
	rs.border_color = Color(GOLD, 0.9)
	rs.set_border_width_all(5)
	rs.set_corner_radius_all(int(ring_side * 0.5))
	rs.corner_detail = 16
	rs.anti_aliasing = true
	finish_ring.add_theme_stylebox_override("panel", rs)
	finish_ring.visible = false
	add_child(finish_ring)

	_shadow = _sprite("PipShadow", SPR_SHADOW, _atlas_mat)
	for i in DUST:
		var d := _sprite("Dust%d" % i, SPR_DUST, _atlas_mat)
		d.visible = false
		_dust.append(d)

	var h := _Hopper.new()
	h.name = "ProgressPip"
	h.companion_id = GameState.get_active_companion_id()
	h.material = _pip_mat
	h.configure(_pip_mat)
	hopper = h
	add_child(h)

	for i in BURST_PETALS:
		var p := _sprite("Petal%d" % i, SPR_PETAL, _atlas_mat)
		p.visible = false
		_petals.append(p)
	for i in SPARKS:
		var s := _sprite("Spark%d" % i, SPR_SPARK, _atlas_mat)
		s.visible = false
		_sparks.append(s)


func _material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	return m


func _sprite(node_name: String, cell: Rect2, mat: Material) -> _Sprite:
	var s := _Sprite.new()
	s.name = node_name
	s.setup(_atlas, cell, cell.size * 0.5)
	s.material = mat
	add_child(s)
	return s


## Centar kamena i (lokalno u traci).
static func stone_center(i: int) -> Vector2:
	var zig := -STONE_ZIG if i % 2 == 0 else STONE_ZIG
	return Vector2(STONE_X + zig, STONE_Y0 - STONE_GAP * float(i)) - UiRun.RAIL_RECT.position


static func stone_rx(i: int) -> float:
	return STONE_RX_BIG if i == STONES - 1 or i == MID_STONE else STONE_RX


## Gdje stoje stopala na kamenu i.
static func feet_on(i: int) -> Vector2:
	return stone_center(i) - Vector2(0.0, stone_rx(i) * STONE_RY * FEET_ON_STONE)


## Podnožje stabljike (lokalno).
static func flower_base() -> Vector2:
	return FLOWER_BASE - UiRun.RAIL_RECT.position


## Glava cvijeta (lokalno) — odatle prsten „Time!".
static func goal_center() -> Vector2:
	return flower_base() + FLOWER_HEAD


## Gdje Pip stoji poslije finala (lokalno).
static func finale_feet() -> Vector2:
	return FINALE_FEET - UiRun.RAIL_RECT.position


## Kamen na kojem Pip stoji za dati napredak (0 … 8).
static func stone_for(progress: float) -> int:
	return clampi(int(floor(clampf(progress, 0.0, 1.0) * float(JUMPS) + 0.0001)), 0, JUMPS)


## Faza cvijeta: kamenovi 0–1 sjeme, 2–3 klica, 4–5 listići, 6–7 pupoljak; pred kraj se otvara;
## pun cvijet tek na finish().
static func phase_for(stone: int, low: bool, finished: bool) -> int:
	if finished:
		return FULL
	if low:
		return OPEN
	if stone >= 6:
		return BUD
	if stone >= 4:
		return LEAVES
	if stone >= 2:
		return SPROUT
	return SEED


## Ćelije atlasa (bazne jedinice).
static func stone_cell(i: int) -> Rect2:
	return Rect2(Vector2(float(i % 5) * CELL_STONE.x, float(i / 5) * CELL_STONE.y), CELL_STONE)


static func mark_cell(m: int) -> Rect2:
	return Rect2(MARK_AT + Vector2(float(m) * CELL_MARK.x, 0.0), CELL_MARK)


static func flower_cell(f: int) -> Rect2:
	return Rect2(FLOWER_AT + Vector2(float(f) * CELL_FLOWER.x, 0.0), CELL_FLOWER)


## Novi run: Pip na prvom kamenu, kamenovi ispočetka, sjeme u humci.
func reset() -> void:
	_finished = false
	worried_count = 0
	if _sweat_tw != null and _sweat_tw.is_valid():
		_sweat_tw.kill()
	if _sweat != null:
		_sweat.visible = false
	_kill(_hop)
	_stop_goal_fx()
	finish_ring.visible = false
	finish_ring.modulate.a = 1.0
	_low = false
	_phase = SEED
	(goal as _Goal).set_frame(SEED)
	goal.scale = Vector2.ONE
	_hide_fx()
	_progress = -1.0
	_place(0)
	_hops = 0
	_apply_motion()
	_sync_glow()
	set_progress(0.0)


func set_progress(p: float) -> void:
	var v := clampf(p, 0.0, 1.0)
	if is_equal_approx(v, _progress):
		return
	_progress = v
	if _finished:
		return
	var k := stone_for(v)
	var hopped := false
	if k != _stone:
		_apply_motion()
		if k == _stone + 1 and is_visible_in_tree():
			_jump_to(k)
			hopped = not UiMotion.on()
		else:
			_place(k)
	var low := 1.0 - v < LOW_REMAINING
	if low != _low:
		_low = low
		_sync_glow()
	_sync_phase(hopped)


## Reduce motion se promijenio (pauza → Settings): disanje, uši, sjaj i njihanje stanu / krenu.
func sync_motion() -> void:
	_apply_motion()


func get_progress() -> float:
	return maxf(_progress, 0.0)


func is_low() -> bool:
	return _low


func current_stone() -> int:
	return _stone


## Logička faza cvijeta (SEED … FULL) i sličica koja se sad crta (testovi, slike).
func flower_phase() -> int:
	return _phase


func flower_frame() -> int:
	return (goal as _Goal).frame


## Broj skokova od zadnjeg reset() (testovi).
func hop_count() -> int:
	return _hops


func is_hopping() -> bool:
	return _hop != null and _hop.is_valid() and _hop.is_running()


func is_finished() -> bool:
	return _finished


## Atlas umjetnosti (testovi).
func art_viewport() -> SubViewport:
	return _art_vp


## 100 %: Pip skoči s kamena do cvijeta, cvijet procvjeta (pop), latice i iskrice, zlatni prsten.
## Reduce motion: Pip se fadeom premjesti pored cvijeta, cvijet je odmah pun, bez čestica.
func finish() -> void:
	if _finished:
		return
	var was := _stone
	set_progress(1.0)
	var lift := was if is_hopping() else _stone
	_finished = true
	_kill(_hop)
	_stop_goal_fx()
	var from := hopper.position
	_stone = JUMPS
	for st in _stones:
		st.position.y = st.base_y
		st.rotation = 0.0
	_refresh_stones()
	_set_dust(-1.0)
	_sync_glow()
	_phase = FULL
	finish_ring.visible = true
	hopper.scale = Vector2.ONE
	hopper.rotation = 0.0
	if UiMotion.on() or not is_visible_in_tree():
		finish_ring.modulate.a = 1.0
		(goal as _Goal).set_frame(FULL)
		goal.scale = Vector2.ONE
		_glow_to_goal()
		if not is_visible_in_tree():
			hopper.modulate.a = 1.0
			_stand(finale_feet())
			return
		_hop = create_tween()
		_hop.tween_property(hopper, "modulate:a", 0.0, FADE_OUT)
		_hop.tween_callback(func() -> void: _stand(finale_feet()))
		_hop.tween_property(hopper, "modulate:a", 1.0, FADE_IN)
		return
	finish_ring.modulate.a = 0.0
	_hop_from = from
	_hop_to = finale_feet()
	_hop_stone = -1
	_hop_lift = lift
	_hop_arc = FINALE_ARC
	_hop = create_tween()
	_hop.tween_method(_hop_at, 0.0, 1.0, FINALE_SEC)
	_hop.tween_callback(func() -> void: _stand(finale_feet()))
	_goal_tween = create_tween()
	_goal_tween.tween_interval(maxf(FINALE_SEC * HOP_LAND - POP_UP, 0.0))
	_goal_tween.tween_property(goal, "scale", Vector2(0.9, 1.3), POP_UP) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_goal_tween.tween_callback(func() -> void:
		(goal as _Goal).set_frame(FULL)
		_glow_to_goal()
	)
	_goal_tween.tween_property(goal, "scale", Vector2.ONE, 0.36) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_goal_tween.parallel().tween_method(_bloom_at, 0.0, 1.0, BLOOM_SEC)


## Centar cvijeta (globalno) — odatle kreće prsten „Time!".
func flag_center() -> Vector2:
	return get_global_transform_with_canvas() * goal_center()


## Prikaz skoka u tački t (0 … 1) — tween ga zove; slike i testovi ga zovu direktno.
func hop_pose(from_stone: int, t: float) -> void:
	var to_stone := mini(from_stone + 1, JUMPS)
	_hop_from = feet_on(from_stone)
	_hop_to = feet_on(to_stone)
	_hop_stone = to_stone
	_hop_lift = from_stone
	_hop_arc = HOP_ARC
	_stones[from_stone].mark.visible = true
	_hop_at(t)


## Finale u tački t (skok sa zadnjeg kamena do cvijeta) i prasak u tački u — za slike.
func finale_pose(t: float) -> void:
	_hop_from = feet_on(JUMPS)
	_hop_to = finale_feet()
	_hop_stone = -1
	_hop_lift = JUMPS
	_hop_arc = FINALE_ARC
	_stones[JUMPS].mark.visible = true
	_hop_at(t)


func bloom_pose(u: float) -> void:
	(goal as _Goal).set_frame(FULL)
	goal.scale = Vector2.ONE * (1.0 + 0.12 * sin(clampf(u * 2.0, 0.0, 1.0) * PI))
	_glow_to_goal()
	finish_ring.visible = true
	_bloom_at(u)


## Sličica cvijeta direktno (traka svih faza na slikama).
func show_frame(f: int) -> void:
	(goal as _Goal).set_frame(f)
	goal.scale = Vector2.ONE


## Pip u zamrznutom trenutku (slike): rig stane na t sekundi svoje petlje, Mochi shader isto;
## -1 = pravo vrijeme.
func freeze_pip_time(t: float) -> void:
	_pip_mat.set_shader_parameter("t_override", t)
	var a := pip_actor()
	if a == null or a.body == null or str(a.body.assigned_animation).is_empty():
		return
	if t >= 0.0:
		var anim := a.body.get_animation(a.body.assigned_animation)
		a.body.pause()
		a.body.seek(fmod(t, maxf(0.01, anim.length)), true)
	elif not a.body.is_playing() and not UiPip.reduce_motion():
		a.body.play()


## H6 (build 24): mali Pip na traci se zabrine — `hud_worried` (obrve, mrštenje, mali odskok); `drop`
## = i kap znoja koja sklizne niz glavu (SWEAT_SEC). Reduce motion: UiPip „expr" — samo lice, bez kapi.
## Mochi nema lice za to — ništa.
func worry(drop: bool) -> void:
	var a := pip_actor()
	if a == null:
		return
	worried_count += 1
	a.play("hud_worried")
	if not drop or not UiMotion.fx():
		return
	if _sweat == null:
		_sweat = Sprite2D.new()
		_sweat.name = "Sweat"
		_sweat.texture = BonusFxScript.fx_texture("sweat")
		_sweat.visible = false
		hopper.add_child(_sweat)
	if _sweat.texture == null:
		return
	var k := SWEAT_PX / float(_sweat.texture.get_height())
	_sweat.scale = Vector2.ONE * k
	_sweat.position = SWEAT_AT
	_sweat.modulate.a = 1.0
	_sweat.visible = true
	if _sweat_tw != null and _sweat_tw.is_valid():
		_sweat_tw.kill()
	_sweat_tw = create_tween().set_parallel(true)
	_sweat_tw.tween_property(_sweat, "position:y", SWEAT_AT.y + SWEAT_FALL, SWEAT_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_sweat_tw.tween_property(_sweat, "modulate:a", 0.0, SWEAT_SEC * 0.4).set_delay(SWEAT_SEC * 0.6)
	_sweat_tw.chain().tween_callback(_sweat.hide)


## B8: mali Pip nosi korpu sa sličicom izabranog sjemena (null = bez korpe).
func set_basket(seed_tex: Texture2D) -> void:
	var h := hopper as _Hopper
	if h == null:
		return
	h.basket = seed_tex
	if h.actor != null:
		h.actor.set_basket(seed_tex)


func is_sweat_visible() -> bool:
	return _sweat != null and _sweat.visible


## Rig Pipa na traci (null dok se atlas skina pravi, ili kad trči Mochi).
func pip_actor() -> UiPip:
	var h := hopper as _Hopper
	if h == null or h.actor == null or not h.actor.visible:
		return null
	return h.actor


func _jump_to(k: int) -> void:
	_kill(_hop)
	# Prekinut doskok ne smije ostaviti kamen spušten / nakrivljen ni prašinu u zraku.
	for st in _stones:
		st.position.y = st.base_y
		st.rotation = 0.0
	_set_dust(-1.0)
	var from := _stone
	_stone = k
	_hops += 1
	_refresh_stones()
	if UiMotion.on():
		_glow_on(k)
		_hop = create_tween()
		_hop.tween_property(hopper, "modulate:a", 0.0, FADE_OUT)
		_hop.tween_callback(func() -> void: _stand(feet_on(k)))
		_hop.tween_property(hopper, "modulate:a", 1.0, FADE_IN)
		return
	_hop_from = feet_on(from)
	_hop_to = feet_on(k)
	_hop_stone = k
	_hop_lift = from
	_hop_arc = HOP_ARC
	_hop = create_tween()
	_hop.tween_method(_hop_at, 0.0, 1.0, HOP_SEC)
	_hop.tween_callback(_end_hop)


## t < HOP_CROUCH: čučanj (kamen ispod malo popusti); do HOP_LAND: luk sa stretchom i nagibom,
## sjena ostaje na tlu i smanji se; poslije: doskok (squash pa mali odskok), kamen propadne i
## zanjiše se, prašina. Oznaka na kamenu s kojeg je skočio nikne (pop) dok je Pip u zraku.
func _hop_at(t: float) -> void:
	var land: _Stone = _stones[_hop_stone] if _hop_stone >= 0 else null
	var lift: _Stone = _stones[_hop_lift] if _hop_lift >= 0 else null
	var dir := signf(_hop_to.x - _hop_from.x)
	hopper.modulate.a = 1.0
	_mark_pop(lift, t)
	if land != null and land != lift:
		land.position.y = land.base_y
		land.rotation = 0.0
	if t < HOP_CROUCH:
		var c := sin(t / HOP_CROUCH * PI * 0.5)
		hopper.position = _hop_from
		hopper.rotation = -dir * 0.06 * c
		hopper.scale = Vector2(1.0 + 0.14 * c, 1.0 - 0.18 * c)
		if lift != null:
			lift.position.y = lift.base_y + 2.5 * c
		_put_shadow(_hop_from, 0.0)
		_set_dust(-1.0)
		return
	if lift != null and lift != land:
		lift.position.y = lift.base_y
	if t < HOP_LAND:
		var u := (t - HOP_CROUCH) / (HOP_LAND - HOP_CROUCH)
		var e := u * u * (3.0 - 2.0 * u)
		var ground := _hop_from.lerp(_hop_to, e)
		hopper.position = ground - Vector2(0.0, _hop_arc * sin(u * PI))
		var st := absf(cos(u * PI)) * (1.0 if u < 0.5 else 0.55)
		hopper.scale = Vector2(1.0 - 0.10 * st, 1.0 + 0.16 * st)
		hopper.rotation = dir * HOP_LEAN * sin(u * PI)
		_put_shadow(ground, sin(u * PI))
		_set_dust(-1.0)
		return
	var w := (t - HOP_LAND) / (1.0 - HOP_LAND)
	var sq := sin(clampf(w * 1.5, 0.0, 1.0) * PI)
	var settle := sin(clampf((w - 0.6) / 0.4, 0.0, 1.0) * PI)
	var dip := sin(clampf(w, 0.0, 1.0) * PI) * DIP_PX if land != null else 0.0
	if land != null:
		land.position.y = land.base_y + dip
		land.rotation = -dir * WOBBLE * sin(w * PI * 3.0) * (1.0 - w)
		_glow_on(_hop_stone)
	hopper.position = _hop_to + Vector2(0.0, dip)
	hopper.rotation = 0.0
	hopper.scale = Vector2(1.0 + 0.18 * sq - 0.04 * settle, 1.0 - 0.2 * sq + 0.06 * settle)
	_put_shadow(_hop_to + Vector2(0.0, dip), 0.0)
	_set_dust(w)


## Oznaka (mahovina + cvjetić) na kamenu s kojeg Pip skače: 0 u čučnju, pa pop 0 → 1,25 → 1.
func _mark_pop(lift: _Stone, t: float) -> void:
	if lift == null or not lift.mark.visible:
		return
	var u := clampf((t - HOP_CROUCH) / 0.36, 0.0, 1.0)
	var s := 0.0
	if u < 0.55:
		var a := u / 0.55
		s = 1.25 * (1.0 - (1.0 - a) * (1.0 - a))
	else:
		s = lerpf(1.25, 1.0, (u - 0.55) / 0.45)
	lift.mark.scale = Vector2.ONE * s


func _end_hop() -> void:
	_place(_stone)


## Prašina pri doskoku: w < 0 = sakrivena; 0 … 1 = širi se, diže i nestaje.
func _set_dust(w: float) -> void:
	if w < 0.0 or not UiMotion.fx():
		for d in _dust:
			d.visible = false
		return
	for i in DUST:
		var d := _dust[i]
		var side := -1.0 if i % 2 == 0 else 1.0
		var k := float(i / 2)
		d.visible = true
		d.position = _hop_to + Vector2(side * (22.0 + 12.0 * k + 34.0 * w * (0.7 + 0.3 * k)),
			4.0 - (8.0 + 6.0 * k) * w)
		d.scale = Vector2.ONE * (0.8 + 0.6 * w) * (1.0 - 0.16 * k)
		d.modulate.a = 0.9 * (1.0 - w)


func _put_shadow(feet: Vector2, height: float) -> void:
	_shadow.position = feet + Vector2(0.0, 2.0)
	_shadow.scale = Vector2.ONE * (1.0 - 0.45 * height)
	_shadow.modulate.a = 1.0 - 0.5 * height


## Pip miruje na tački (bez animacije).
func _stand(feet: Vector2) -> void:
	hopper.position = feet
	hopper.scale = Vector2.ONE
	hopper.rotation = 0.0
	_put_shadow(feet, 0.0)
	_set_dust(-1.0)


## Bez animacije: Pip na kamenu k.
func _place(k: int) -> void:
	_kill(_hop)
	_stone = k
	_stand(feet_on(k))
	hopper.modulate.a = 1.0
	for st in _stones:
		st.position.y = st.base_y
		st.rotation = 0.0
	_glow_on(k)
	_refresh_stones()


func _refresh_stones() -> void:
	for i in STONES:
		var state := _Stone.AHEAD
		if i <= _stone:
			state = _Stone.DONE
		elif i == _stone + 1:
			state = _Stone.NEXT
		_stones[i].set_state(state)
		_stones[i].mark.visible = i < _stone or (_finished and i == JUMPS)
		_stones[i].mark.scale = Vector2.ONE


func _glow_on(k: int) -> void:
	_glow.position = Vector2(_stones[k].position.x, _stones[k].base_y + 3.0)
	_glow.scale = Vector2.ONE * stone_rx(k) / STONE_RX


func _glow_to_goal() -> void:
	_glow.position = flower_base() + MOUND
	_glow.scale = Vector2.ONE * 1.45


func _sync_glow() -> void:
	_glow.modulate = Color(PEACH, 1.0) if _low or _finished else Color(GOLD, 1.0)


## Nova faza cvijeta: pop (stretch → zamjena sličice → nazad s mekim odskokom) + iskrice na vrhu.
## Kad je faza došla sa skokom, pop čeka doskok. Pred kraj: pupoljak → međukorak → otvoren.
## Reduce motion, skriven HUD ili preskok više faza: samo zamjena.
func _sync_phase(after_hop: bool) -> void:
	var want := phase_for(_stone, _low, _finished)
	if want == _phase:
		return
	var from := _phase
	_phase = want
	var g := goal as _Goal
	_stop_goal_fx()
	if UiMotion.on() or not is_visible_in_tree() or want != from + 1:
		g.set_frame(want)
		goal.scale = Vector2.ONE
		return
	_goal_tween = create_tween()
	if after_hop:
		_goal_tween.tween_interval(HOP_SEC * HOP_LAND)
	_pop(_goal_tween, FRAME_OPENING if want == OPEN else want, 1.0)
	if want == OPEN:
		_pop(_goal_tween, OPEN, 0.7)


## Prekida pop / prasak cvijeta; iskrice i latice iz prekinutog tweena ne smiju ostati vidljive.
func _stop_goal_fx() -> void:
	_kill(_goal_tween)
	for s in _sparks:
		s.visible = false
	for p in _petals:
		p.visible = false


func _pop(tw: Tween, frame: int, strength: float) -> void:
	tw.tween_property(goal, "scale", Vector2(1.0 - 0.06 * strength, 1.0 + 0.2 * strength), POP_UP) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		(goal as _Goal).set_frame(frame)
		_twinkle_from = goal.position + (FRAME_TIP[frame] as Vector2)
	)
	tw.tween_property(goal, "scale", Vector2.ONE, POP_DOWN).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(_twinkle_at, 0.0, 1.0, TWINKLE_SEC)


## Tri iskrice oko vrha biljke pri popu faze.
func _twinkle_at(u: float) -> void:
	if not UiMotion.fx():
		return
	for j in 3:
		var s := _sparks[j]
		var a := -PI * 0.5 + (float(j) - 1.0) * 1.05
		var w := clampf((u - 0.1 * float(j)) / 0.7, 0.0, 1.0)
		s.visible = w > 0.0 and w < 1.0
		s.position = _twinkle_from + Vector2(cos(a), sin(a)) * (12.0 + 22.0 * w)
		s.scale = Vector2.ONE * sin(w * PI) * 0.75
		s.rotation = w * 1.2
		s.modulate.a = 1.0


## Prasak na kraju: latice lete od glave cvijeta i padaju, iskrice zatitraju, prsten se pojavi.
func _bloom_at(u: float) -> void:
	finish_ring.modulate.a = clampf(u * 3.0, 0.0, 1.0)
	if not UiMotion.fx():
		for p in _petals:
			p.visible = false
		return
	var head := goal_center()
	var e := 1.0 - pow(1.0 - u, 2.2)
	# Lepeza od gore-lijevo preko vrha i desno do dole: dole-lijevo je Pipovo lice, tamo ne leti
	# ništa. Vodoravno uže (0,72), da latice ne odu u lijevu stazu.
	for i in BURST_PETALS:
		var p := _petals[i]
		var a := -PI * 0.95 + PI * 1.55 * float(i) / float(BURST_PETALS - 1)
		p.visible = u < 1.0
		p.position = head + Vector2(cos(a) * 0.72, sin(a)) * (16.0 + 52.0 * e) + Vector2(0.0, 40.0 * u * u)
		p.rotation = a + u * 3.2 * (1.0 if i % 2 == 0 else -1.0)
		p.scale = Vector2.ONE * (1.05 - 0.75 * u * u)
		p.modulate.a = 1.0 - smoothstep(0.55, 1.0, u)
	for j in SPARKS:
		var s := _sparks[j]
		var a2 := -PI * 0.5 + TAU * float(j) / float(SPARKS)
		var w := clampf((u - 0.08 * float(j)) / 0.55, 0.0, 1.0)
		s.visible = w > 0.0 and w < 1.0
		s.position = head + Vector2(cos(a2), sin(a2)) * (34.0 + 22.0 * w)
		s.scale = Vector2.ONE * sin(w * PI) * 0.95
		s.rotation = w * 1.6
		s.modulate.a = 1.0


func _hide_fx() -> void:
	for d in _dust:
		d.visible = false
	for p in _petals:
		p.visible = false
	for s in _sparks:
		s.visible = false


func _apply_motion() -> void:
	var m := 0.0 if UiMotion.on() else 1.0
	_pip_mat.set_shader_parameter("motion", m)
	_pulse_mat.set_shader_parameter("motion", m)
	_sway_mat.set_shader_parameter("motion", m)
	var a := pip_actor()
	if a != null:
		a.on_reduce_motion_changed()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_VISIBILITY_CHANGED:
			if is_visible_in_tree():
				_apply_motion()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			# Ako je GL kontekst izgubljen u pozadini, atlas se nacrta ponovo (jedan frejm).
			if _art_vp != null:
				_art_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


static func _kill(t: Tween) -> void:
	if t != null and t.is_valid():
		t.kill()


# --- crtanje atlasa (jednom) ----------------------------------------------------------------

static func _ellipse(c: Vector2, rx: float, ry: float, rot: float = 0.0, n: int = 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var cs := cos(rot)
	var sn := sin(rot)
	for k in n:
		var a := TAU * float(k) / float(n)
		var p := Vector2(cos(a) * rx, sin(a) * ry)
		pts.append(c + Vector2(p.x * cs - p.y * sn, p.x * sn + p.y * cs))
	return pts


static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	out.append(pts[0])
	return out


static func _moved(pts: PackedVector2Array, scale_v: Vector2, offset: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p * scale_v + offset)
	return out


static func _shape(ci: CanvasItem, pts: PackedVector2Array, fill: Color, line_w: float,
		line_col: Color = INK) -> void:
	ci.draw_colored_polygon(pts, fill)
	if line_w > 0.0:
		ci.draw_polyline(_closed(pts), line_col, line_w, true)


## Meki radijalni gradijent (centar → 55 % → rub) kao trouglovi s bojama vrhova.
static func _radial(ci: CanvasItem, c: Vector2, rx: float, ry: float, inner: Color, mid: Color, outer: Color) -> void:
	var n := 36
	var pts := PackedVector2Array([c])
	var cols := PackedColorArray([inner])
	for k in n:
		var a := TAU * float(k) / float(n)
		pts.append(c + Vector2(cos(a) * rx * 0.55, sin(a) * ry * 0.55))
		cols.append(mid)
	for k in n:
		var a := TAU * float(k) / float(n)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		cols.append(outer)
	var idx := PackedInt32Array()
	for k in n:
		var a1 := 1 + k
		var b1 := 1 + (k + 1) % n
		idx.append_array([0, a1, b1])
		idx.append_array([a1, n + a1, b1])
		idx.append_array([b1, n + a1, n + b1])
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols)


static func _leaf_pts(at: Vector2, angle: float, length: float, width: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var cs := cos(angle)
	var sn := sin(angle)
	for i in 13:
		var t := float(i) / 12.0 * PI
		var p := Vector2(length * 0.5 - cos(t) * length * 0.5, sin(t) * width * 0.5)
		pts.append(at + Vector2(p.x * cs - p.y * sn, p.x * sn + p.y * cs))
	for i in range(11, 0, -1):
		var t := float(i) / 12.0 * PI
		var p := Vector2(length * 0.5 - cos(t) * length * 0.5, -sin(t) * width * 0.5)
		pts.append(at + Vector2(p.x * cs - p.y * sn, p.x * sn + p.y * cs))
	return pts


static func _leaf(ci: CanvasItem, at: Vector2, angle: float, length: float, width: float, col: Color) -> void:
	_shape(ci, _leaf_pts(at, angle, length, width), col, 2.2)
	var tip := at + Vector2(cos(angle), sin(angle)) * length * 0.78
	ci.draw_line(at + Vector2(cos(angle), sin(angle)) * 3.0, tip, LEAF_DEEP, 1.6, true)


static func _bezier(a: Vector2, b: Vector2, c: Vector2, n: int = 16) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / float(n)
		pts.append(a.lerp(b, t).lerp(b.lerp(c, t), t))
	return pts


static func _stem(ci: CanvasItem, pts: PackedVector2Array, w: float) -> void:
	ci.draw_polyline(pts, INK, w + 3.2, true)
	ci.draw_polyline(pts, STEM, w, true)


## Busen trave: vlati kao uski trouglovi s obrubom; side = -1 lijevo / 1 desno.
## Svaka vlat: [udaljenost od centra, dužina, nagib, boja 0 / 1].
static func _blades(ci: CanvasItem, base: Vector2, side: float, blades: Array) -> void:
	for b in blades:
		var bp := base + Vector2(side * float(b[0]), 0.0)
		var tip := bp + Vector2(side * float(b[1]) * float(b[2]), -float(b[1]))
		var pts := PackedVector2Array([bp - Vector2(3.2, 0.0), tip, bp + Vector2(3.2, 0.0)])
		ci.draw_colored_polygon(pts, LEAF if int(b[3]) == 0 else LEAF_DEEP)
		ci.draw_polyline(_closed(pts), INK, 1.6, true)


static func stone_shape(i: int, rx: float, ry: float) -> PackedVector2Array:
	var p1 := float((i * 37) % 17) / 17.0 * TAU
	var p2 := float((i * 53) % 13) / 13.0 * TAU
	var pts := PackedVector2Array()
	for k in 40:
		var a := TAU * float(k) / 40.0
		var r := 1.0 + 0.055 * sin(2.0 * a + p1) + 0.035 * sin(3.0 * a + p2)
		var y := sin(a) * ry * r
		if y > 0.0:
			y *= 0.92
		pts.append(Vector2(cos(a) * rx * r, y))
	return pts


## Riječni kamen i: sjena, tamnija donja strana, svjetliji vrh, odsjaj, pjege, ponekad pukotina,
## obrub, busen trave na vanjskoj strani (parni kamenovi su lijevo → trava lijevo).
static func paint_stone(ci: CanvasItem, i: int) -> void:
	var rx := stone_rx(i)
	var ry := rx * STONE_RY
	var pal: Array = STONE_PAL[i % STONE_PAL.size()]
	var pts := stone_shape(i, rx, ry)
	var side := -1.0 if i % 2 == 0 else 1.0
	_blades(ci, Vector2(0.0, ry * 0.35), side, [[rx * 0.86, 17.0, 0.55, 1], [rx * 0.98, 12.0, 0.8, 0]])
	ci.draw_colored_polygon(_moved(pts, Vector2.ONE, Vector2(1.0, 6.0)), Color(INK, 0.55))
	ci.draw_colored_polygon(pts, pal[1])
	ci.draw_colored_polygon(_moved(pts, Vector2(0.92, 0.8), Vector2(-1.0, -ry * 0.16)), pal[0])
	ci.draw_colored_polygon(_ellipse(Vector2(-rx * 0.3, -ry * 0.46), rx * 0.38, ry * 0.24, -0.18), Color(pal[2], 0.9))
	ci.draw_circle(Vector2(rx * 0.16, -ry * 0.62), rx * 0.07, Color(pal[2], 0.8))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (i + 3)
	for k in 6:
		var p := Vector2(rng.randf_range(-0.62, 0.62) * rx, rng.randf_range(-0.3, 0.55) * ry)
		var col: Color = Color(pal[3], 0.7) if k % 2 == 0 else Color(pal[4], 0.9)
		ci.draw_circle(p, rng.randf_range(1.2, 2.3), col)
	if i % 3 == 1:
		ci.draw_polyline(PackedVector2Array([Vector2(rx * 0.12, -ry * 0.12), Vector2(rx * 0.3, ry * 0.1),
			Vector2(rx * 0.26, ry * 0.34)]), Color(pal[3], 0.75), 1.5, true)
	ci.draw_polyline(_closed(pts), INK, 3.0, true)
	_blades(ci, Vector2(0.0, ry * 0.55), side, [[rx * 0.7, 14.0, 0.3, 0], [rx * 0.82, 20.0, 0.45, 1],
		[rx * 0.95, 13.0, 0.75, 0]])


static func _tiny_flower(ci: CanvasItem, c: Vector2, col: Color, r: float) -> void:
	for k in 5:
		var a := TAU * float(k) / 5.0 - PI * 0.5
		ci.draw_circle(c + Vector2(cos(a), sin(a)) * r * 1.05, r + 1.3, INK)
	for k in 5:
		var a := TAU * float(k) / 5.0 - PI * 0.5
		ci.draw_circle(c + Vector2(cos(a), sin(a)) * r * 1.05, r, col)
	ci.draw_circle(c, r * 0.62 + 1.1, INK)
	ci.draw_circle(c, r * 0.62, GOLD)


## Oznaka pređenog kamena: jastučić mahovine s cvjetićem (krem / breskva / oba).
static func paint_mark(ci: CanvasItem, m: int) -> void:
	_shape(ci, _ellipse(Vector2(0.0, 3.0), 15.0, 7.0, -0.08), MOSS, 1.8)
	ci.draw_colored_polygon(_ellipse(Vector2(-2.0, 1.0), 10.0, 3.6, -0.08), MOSS_LIGHT)
	for p in [Vector2(-8.0, 5.0), Vector2(5.0, 6.0), Vector2(9.0, 2.0)]:
		ci.draw_circle(p, 1.4, MOSS_DARK)
	if m == 2:
		ci.draw_line(Vector2(-6.0, 1.0), Vector2(-6.0, -4.0), LEAF_DEEP, 1.6, true)
		ci.draw_line(Vector2(7.0, 1.0), Vector2(7.0, -6.0), LEAF_DEEP, 1.6, true)
		_tiny_flower(ci, Vector2(-6.0, -6.0), CREAM, 3.0)
		_tiny_flower(ci, Vector2(7.0, -8.0), PEACH, 3.4)
	else:
		ci.draw_line(Vector2(1.0, 1.0), Vector2(2.0, -5.0), LEAF_DEEP, 1.8, true)
		_tiny_flower(ci, Vector2(2.0, -8.0), CREAM if m == 0 else PEACH, 4.0)


## Humka (ishodište = podnožje stabljike; centar humke = MOUND).
static func paint_mound(ci: CanvasItem) -> void:
	var c := MOUND
	_blades(ci, c + Vector2(0.0, -2.0), -1.0, [[30.0, 16.0, 0.4, 1], [38.0, 12.0, 0.7, 0]])
	_blades(ci, c + Vector2(0.0, -2.0), 1.0, [[30.0, 14.0, 0.5, 0], [38.0, 11.0, 0.8, 1]])
	var body := _ellipse(c, 46.0, 17.0, 0.0, 36)
	ci.draw_colored_polygon(_moved(body, Vector2.ONE, Vector2(1.0, 5.0)), Color(INK, 0.55))
	ci.draw_colored_polygon(body, SOIL_DARK)
	ci.draw_colored_polygon(_moved(_ellipse(Vector2.ZERO, 46.0, 17.0, 0.0, 36), Vector2(0.94, 0.7), c + Vector2(0.0, -4.0)), SOIL_TOP)
	for p in [Vector2(-22.0, 2.0), Vector2(6.0, 5.0), Vector2(-34.0, 7.0), Vector2(18.0, -2.0)]:
		ci.draw_circle(c + p, 1.6, Color(SOIL_DARK, 0.9))
	ci.draw_polyline(_closed(body), INK, 2.8, true)
	var pal: Array = STONE_PAL[1]
	_shape(ci, _ellipse(c + Vector2(-27.0, 6.0), 5.5, 3.6, 0.2), pal[0], 1.5)
	_shape(ci, _ellipse(c + Vector2(22.0, 9.0), 4.2, 3.0, -0.3), (STONE_PAL[2] as Array)[0], 1.4)
	_blades(ci, c + Vector2(0.0, 10.0), -1.0, [[36.0, 13.0, 0.5, 0], [24.0, 9.0, 0.3, 1]])
	_blades(ci, c + Vector2(0.0, 12.0), 1.0, [[33.0, 12.0, 0.6, 1]])


## Prednji rub rupice (prekrije dno sjemena / stabljike).
static func _lip(ci: CanvasItem) -> void:
	var lip := PackedVector2Array()
	for k in 13:
		var a := PI * float(k) / 12.0
		lip.append(Vector2(cos(a) * 15.0, -1.0 + sin(a) * 6.0))
	ci.draw_colored_polygon(lip, SOIL_TOP)
	var arc := PackedVector2Array()
	for k in 11:
		var a := PI * (0.12 + 0.76 * float(k) / 10.0)
		arc.append(Vector2(cos(a) * 15.0, -1.0 + sin(a) * 6.0))
	ci.draw_polyline(arc, Color(INK, 0.7), 1.8, true)


static func _hole(ci: CanvasItem) -> void:
	ci.draw_colored_polygon(_ellipse(Vector2(0.0, -1.0), 13.0, 5.0), SOIL_HOLE)


static func _stem_leaves(ci: CanvasItem) -> void:
	_stem(ci, _bezier(Vector2.ZERO, Vector2(9.0, -62.0), Vector2(0.0, -116.0)), 4.4)
	_leaf(ci, Vector2(3.0, -24.0), PI + 0.45, 40.0, 15.0, LEAF)
	_leaf(ci, Vector2(5.0, -46.0), -0.4, 36.0, 14.0, LEAF)
	_leaf(ci, Vector2(5.0, -78.0), PI + 0.6, 26.0, 10.0, LEAF_LIGHT)


static func _petal(ci: CanvasItem, c: Vector2, rx: float, ry: float, rot: float, inner: bool) -> void:
	_shape(ci, _ellipse(c, rx, ry, rot, 24), PEACH, 2.2)
	if inner:
		ci.draw_colored_polygon(_ellipse(c + Vector2(0.0, 2.0).rotated(rot), rx * 0.5, ry * 0.55, rot, 18), PEACH_LIGHT)


## Sličica cvijeta f (SEED … FULL, FRAME_OPENING) na humci.
static func paint_flower_frame(ci: CanvasItem, f: int) -> void:
	paint_mound(ci)
	match f:
		SEED:
			_hole(ci)
			_shape(ci, _ellipse(Vector2(0.0, -7.0), 7.5, 10.5, 0.45), SEED_COL, 2.2)
			ci.draw_colored_polygon(_ellipse(Vector2(-2.6, -11.0), 2.4, 4.0, 0.45), SEED_HI)
			_lip(ci)
			ci.draw_circle(Vector2(-19.0, -3.0), 2.0, SOIL_DARK)
			ci.draw_circle(Vector2(18.0, -2.0), 1.6, SOIL_DARK)
		SPROUT:
			_hole(ci)
			_shape(ci, _ellipse(Vector2(-7.0, -4.0), 5.0, 3.2, 0.5, 16), SEED_COL, 1.6)
			_shape(ci, _ellipse(Vector2(7.0, -4.0), 5.0, 3.2, -0.5, 16), SEED_COL, 1.6)
			_stem(ci, _bezier(Vector2.ZERO, Vector2(-5.0, -18.0), Vector2(2.0, -34.0)), 3.6)
			_leaf(ci, Vector2(1.0, -34.0), PI + 0.35, 19.0, 12.0, LEAF_LIGHT)
			_leaf(ci, Vector2(2.0, -35.0), -0.3, 18.0, 11.0, LEAF_LIGHT)
			_lip(ci)
		LEAVES:
			_stem(ci, _bezier(Vector2.ZERO, Vector2(7.0, -38.0), Vector2(-2.0, -74.0)), 4.2)
			_leaf(ci, Vector2(2.0, -22.0), PI + 0.5, 34.0, 14.0, LEAF)
			_leaf(ci, Vector2(3.0, -40.0), -0.45, 30.0, 12.0, LEAF)
			_leaf(ci, Vector2(-2.0, -74.0), PI + 0.9, 17.0, 9.0, LEAF_LIGHT)
			_leaf(ci, Vector2(-2.0, -74.0), -0.8, 15.0, 8.0, LEAF_LIGHT)
			_lip(ci)
		BUD:
			_stem_leaves(ci)
			_lip(ci)
			_shape(ci, _ellipse(Vector2(0.0, -141.0), 6.0, 7.0), PEACH, 2.0)
			_shape(ci, _ellipse(Vector2(0.0, -127.0), 11.5, 17.0), LEAF, 2.4)
			ci.draw_polyline(_bezier(Vector2(0.0, -112.0), Vector2(-7.0, -124.0), Vector2(-4.0, -139.0), 10), LEAF_DEEP, 1.8, true)
			ci.draw_polyline(_bezier(Vector2(0.0, -112.0), Vector2(7.0, -124.0), Vector2(4.0, -139.0), 10), LEAF_DEEP, 1.8, true)
			ci.draw_circle(Vector2(-4.0, -132.0), 2.4, Color(1, 1, 1, 0.4))
		FRAME_OPENING:
			_stem_leaves(ci)
			_lip(ci)
			_petal(ci, Vector2(-6.0, -134.0), 7.5, 13.0, -0.35, false)
			_petal(ci, Vector2(6.0, -134.0), 7.5, 13.0, 0.35, false)
			_petal(ci, Vector2(0.0, -138.0), 7.5, 14.0, 0.0, true)
			_leaf(ci, Vector2(0.0, -117.0), -PI * 0.5 - 0.95, 17.0, 8.0, LEAF)
			_leaf(ci, Vector2(0.0, -117.0), -PI * 0.5 + 0.95, 17.0, 8.0, LEAF)
			_shape(ci, _ellipse(Vector2(0.0, -116.0), 8.0, 5.0), LEAF_DEEP, 2.0)
		OPEN:
			_stem_leaves(ci)
			_lip(ci)
			_leaf(ci, Vector2(0.0, -114.0), -PI * 0.5 - 1.6, 18.0, 8.0, LEAF)
			_leaf(ci, Vector2(0.0, -114.0), -PI * 0.5 + 1.6, 18.0, 8.0, LEAF)
			_petal(ci, Vector2(-13.0, -136.0), 10.0, 17.0, -0.6, true)
			_petal(ci, Vector2(13.0, -136.0), 10.0, 17.0, 0.6, true)
			_petal(ci, Vector2(0.0, -144.0), 10.0, 16.0, 0.0, true)
			ci.draw_circle(Vector2(0.0, -128.0), 9.8, INK)
			ci.draw_circle(Vector2(0.0, -128.0), 8.0, GOLD)
			_petal(ci, Vector2(-7.0, -121.0), 10.0, 13.0, -0.3, false)
			_petal(ci, Vector2(7.0, -121.0), 10.0, 13.0, 0.3, false)
		FULL:
			_stem_leaves(ci)
			_lip(ci)
			var head := FLOWER_HEAD
			# Latice jedna po jedna (obrub svake se vidi preko prethodne), redom od donje desne.
			for k in 6:
				var a := TAU * float(k) / 6.0 + PI * 0.5
				var pc := head + Vector2(cos(a), sin(a)) * 21.0
				_shape(ci, _ellipse(pc, 12.6, 19.0, a + PI * 0.5, 26), PEACH, 2.4)
				ci.draw_colored_polygon(_ellipse(head + Vector2(cos(a), sin(a)) * 18.0, 6.0, 10.0, a + PI * 0.5, 16), PEACH_LIGHT)
			ci.draw_circle(head, 15.4, INK)
			ci.draw_circle(head, 13.0, GOLD)
			for k in 6:
				var a := TAU * float(k) / 6.0
				ci.draw_circle(head + Vector2(cos(a), sin(a)) * 7.0, 1.8, GOLD_DEEP)
			ci.draw_circle(head + Vector2(-4.0, -4.0), 3.4, Color(1, 1, 1, 0.7))


static func paint_dust(ci: CanvasItem) -> void:
	ci.draw_circle(Vector2.ZERO, 10.0, DUST_COL)
	ci.draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 24, Color(INK, 0.35), 2.0, true)
	ci.draw_circle(Vector2(-3.0, -3.0), 3.0, Color(1, 1, 1, 0.6))


## Latica u obliku kapi (šiljak desno), topli tamnobreskvast obrub: dok blijedi ne posivi kao INK.
static func paint_petal(ci: CanvasItem) -> void:
	var pts := PackedVector2Array()
	for k in 24:
		var a := TAU * float(k) / 24.0
		var c := cos(a)
		var s := sin(a)
		var tip := pow(maxf(c, 0.0), 3.0)
		pts.append(Vector2(c * (11.0 + 4.0 * tip), s * 7.6 * (1.0 - 0.75 * tip)))
	_shape(ci, pts, PEACH, 1.8, PEACH_DEEP)
	ci.draw_colored_polygon(_ellipse(Vector2(-2.5, -1.4), 6.4, 3.2, 0.0, 16), PEACH_LIGHT)


static func paint_spark(ci: CanvasItem) -> void:
	var pts := PackedVector2Array()
	for k in 8:
		var a := float(k) * PI * 0.25 - PI * 0.5
		var r := 13.0 if k % 2 == 0 else 4.6
		pts.append(Vector2(cos(a), sin(a)) * r)
	_shape(ci, pts, GOLD, 1.6)
	ci.draw_circle(Vector2.ZERO, 2.6, Color(1, 1, 1, 0.95))


# --- čvorovi ----------------------------------------------------------------------------------

## Crta cijeli atlas jednom (unutar SubViewporta RailArt).
class _ArtPainter:
	extends Node2D

	func _draw() -> void:
		var art := RunProgressRail.ART
		var sc := Vector2(art, art)
		for i in RunProgressRail.STONES:
			var cell := RunProgressRail.stone_cell(i)
			draw_set_transform((cell.position + RunProgressRail.ORG_STONE) * art, 0.0, sc)
			RunProgressRail.paint_stone(self, i)
		for m in RunProgressRail.MARKS:
			var cell := RunProgressRail.mark_cell(m)
			draw_set_transform((cell.position + RunProgressRail.ORG_MARK) * art, 0.0, sc)
			RunProgressRail.paint_mark(self, m)
		for f in RunProgressRail.FLOWER_FRAMES:
			var cell := RunProgressRail.flower_cell(f)
			draw_set_transform((cell.position + RunProgressRail.ORG_FLOWER) * art, 0.0, sc)
			RunProgressRail.paint_flower_frame(self, f)
		draw_set_transform(RunProgressRail.SPR_DUST.get_center() * art, 0.0, sc)
		RunProgressRail.paint_dust(self)
		draw_set_transform(RunProgressRail.SPR_PETAL.get_center() * art, 0.0, sc)
		RunProgressRail.paint_petal(self)
		draw_set_transform(RunProgressRail.SPR_SPARK.get_center() * art, 0.0, sc)
		RunProgressRail.paint_spark(self)
		draw_set_transform(RunProgressRail.SPR_SHADOW.get_center() * art, 0.0, sc)
		RunProgressRail._radial(self, Vector2.ZERO, 34.0, 10.0, Color(RunProgressRail.INK, 0.5),
			Color(RunProgressRail.INK, 0.3), Color(RunProgressRail.INK, 0.0))
		draw_set_transform(RunProgressRail.SPR_GLOW.get_center() * art, 0.0, sc)
		RunProgressRail._radial(self, Vector2.ZERO, 60.0, 38.0, Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.45),
			Color(1, 1, 1, 0.0))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Jedan sprajt iz atlasa; crta se jednom (animacija mijenja samo transform i prozirnost).
class _Sprite:
	extends Node2D

	var tex: Texture2D
	var src := Rect2()
	var org := Vector2.ZERO

	func setup(t: Texture2D, cell: Rect2, origin: Vector2) -> void:
		tex = t
		src = cell
		org = origin
		queue_redraw()

	func _draw() -> void:
		if tex == null:
			return
		var a := RunProgressRail.ART
		draw_texture_rect_region(tex, Rect2(-org, src.size), Rect2(src.position * a, src.size * a))


## Kamen: stanje mijenja samo self_modulate (budući prigušeni); oznaka je dijete (Mark).
class _Stone:
	extends _Sprite

	const AHEAD := 0
	const NEXT := 1
	const DONE := 2

	var rx: float = 32.0
	var base_y: float = 0.0
	var state: int = -1
	var mark: Node2D

	func set_state(s: int) -> void:
		if s == state:
			return
		state = s
		match s:
			DONE:
				self_modulate = Color.WHITE
			NEXT:
				self_modulate = Color(0.93, 0.91, 0.89, 1.0)
			_:
				self_modulate = Color(0.76, 0.74, 0.72, 0.8)


## Cilj: humka + sličica faze cvijeta.
class _Goal:
	extends _Sprite

	var frame: int = -1

	func set_frame(f: int) -> void:
		if f == frame:
			return
		frame = f
		src = RunProgressRail.flower_cell(f)
		queue_redraw()


## Tamni pojas iza trake: mala tekstura (32 × 128) s profilom alfe, razvučena (linearni filter →
## bez ivica). Tekstura živi s čvorom (statička bi ostala neoslobođena na izlazu).
class _Band:
	extends Node2D

	var _tex: ImageTexture

	func _ready() -> void:
		queue_redraw()

	func _draw() -> void:
		if _tex == null:
			var w := 32
			var h := 128
			var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
			for y in h:
				var v := float(y) / float(h - 1)
				var fy := smoothstep(0.0, 0.08, v) * (1.0 - smoothstep(0.86, 1.0, v))
				for x in w:
					var u := float(x) / float(w - 1)
					var fx := 1.0 - smoothstep(0.55, 1.0, u)
					img.set_pixel(x, y, Color(RunProgressRail.BAND_COLOR, RunProgressRail.BAND_ALPHA * fx * fy))
			_tex = ImageTexture.create_from_image(img)
		var o := UiRun.RAIL_RECT.position
		draw_texture_rect(_tex, Rect2(-o.x, RunProgressRail.BAND_TOP - o.y,
			RunProgressRail.BAND_RIGHT, RunProgressRail.BAND_BOTTOM - RunProgressRail.BAND_TOP), false)


## Pip (novi rig UiPip, pogled spreda, nošeni skin) ili Mochi (crtež) cijelim tijelom;
## ishodište = stopala. Rig sam diše, trepće i mrda ušima. Sjena je PipShadow trake (ostaje na
## kamenu dok Pip leti), pa rig svoju ne crta. Build 22 P13 (ranije: pip_idle.svg + shader).
class _Hopper:
	extends Node2D

	var companion_id: String = ""
	var actor: UiPip
	var _spawning: bool = false
	## B8: sličica sjemena u korpi na leđima (null = bez korpe); rig se pravi asinhrono.
	var basket: Texture2D = null

	func is_pip() -> bool:
		return companion_id.is_empty() or companion_id == CompanionConfig.ID_PIP

	func configure(_mat: ShaderMaterial) -> void:
		if is_pip():
			_ensure_actor()
		elif actor != null:
			actor.visible = false
		queue_redraw()

	func _ready() -> void:
		if is_pip():
			_ensure_actor()

	func _ensure_actor() -> void:
		if actor != null:
			actor.visible = true
			return
		var key := UiPip.equipped_skin_key()
		if UiPip.atlas_ready(key):
			_spawn(key)
			return
		UiPip.request_atlas(key)
		if not _spawning and is_inside_tree():
			_spawning = true
			_await_atlas.call_deferred(key)

	func _await_atlas(key: String) -> void:
		while is_inside_tree() and not UiPip.atlas_ready(key):
			await get_tree().process_frame
			UiPip.request_atlas(key)
		_spawning = false
		if is_inside_tree() and actor == null and is_pip():
			_spawn(key)

	func _spawn(key: String) -> void:
		actor = UiPip.new()
		actor.name = "Actor"
		actor.view = "front"
		actor.box_px = RunProgressRail.PIP_FRAME
		actor.show_shadow = false
		actor.follow_equipped = true
		actor.skin = key
		actor.set_basket(basket)
		add_child(actor)
		actor.position = Vector2.ZERO
		actor.set_loop("idle")
		queue_redraw()

	func _draw() -> void:
		if companion_id == CompanionConfig.ID_MOCHI:
			var s := RunProgressRail.MOCHI_SCALE
			MochiDraw.draw_mochi(self, Vector2(0.0, -26.0 * s), s)
			return
		# Rezerva samo ako atlas riga nema nijedan dio (raster pao): glava novog dizajna.
		if actor == null or UiPip.atlas_has_regions(actor.skin):
			return
		var tex := UiPip.hud_texture(UiPip.equipped_skin_key())
		if tex != null:
			var f := RunProgressRail.PIP_FRAME * 0.8
			draw_texture_rect(tex, Rect2(-f * 0.5, -f, f, f), false)

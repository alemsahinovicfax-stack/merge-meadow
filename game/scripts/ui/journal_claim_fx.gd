class_name JournalClaimFx
extends Control

## Build 22 (izmjena 16): ★3 cvijet u Journalu čija nagrada čeka tap. Leži preko trećeg kruga
## (kristal) u redu Journala:
##   · čeka tap — zlatni sjaj koji diše, prsten, 4 iskrice na uglovima (sve u JEDNOM
##     `canvas_item` shaderu s TIME — nula GDScripta po frejmu, greske-katalog #92), oznaka
##     „Tap!" ispod kruga (nacrtana jednom), a crtež cvijeta svakih 2,4 s kratko zatitra (tween
##     samo tih 0,5 s, i samo dok je red na ekranu);
##   · Reduce motion — mirna zlatna ivica i oznaka „Tap!" (shader `motion = 0`, bez titranja);
##   · poslije tapa — prsten se širi i 8 iskri leti van (0,45 s, _process samo tada);
##     s Reduce motion ništa.
## P6 bench (greske-katalog #96): prva verzija je crtala ispočetka svaki frejm, druga mijenjala
## scale / modulate dijelova u _process — obje +8–12 ms po frejmu za 6 redova na laptopu.

const GOLD := Color("#FFD56B")
const GOLD_DEEP := Color("#D6A82F")
const INK := Color("#2D3436")
const GLOW_PERIOD := 1.2
const SPARK_PERIOD := 1.6
const WOBBLE_EVERY := 2.4
const WOBBLE_SEC := 0.5
const WOBBLE_DEG := 5.0
const BURST_SEC := 0.45
const BURST_SPARKS := 8
const RING_W := 6.0
const GLOW_W := 14.0
const GLOW_GROW := 10.0
const SPARK := 22.0
## Shader pokriva krug + ovoliko sa svake strane: sjaj viri GLOW_GROW + GLOW_W/2 = 17 px,
## iskrica na uglu ~ SPARK + 4 + 3 = 29 px. Manja margina = manje piksela za GPU.
const MARGIN := 36.0
const PILL_FONT := 28
const PILL_H := 40.0
const PILL_PAD_X := 16.0
const S_TAP := "Tap!"
## Leteći coini do brojača u headeru.
const FLY_COUNT := 5
const FLY_SEC := 0.55
const FLY_STAGGER := 0.07
const FLYER := 84.0

const SHADER_CODE := """
shader_type canvas_item;
uniform vec2 node_size;
uniform vec2 box_size;
uniform float margin;
uniform float radius;
uniform float ring_w;
uniform float glow_w;
uniform float glow_grow;
uniform float spark;
uniform vec4 gold : source_color;
uniform vec4 gold_deep : source_color;
uniform float motion = 1.0;
uniform float phase = 0.0;
uniform float glow_period = 1.2;
uniform float spark_period = 1.6;
uniform float time_override = -1.0;

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Četverokraka iskra = dva romba (pola dužine s, pola širine w); < 0 unutra, ~px.
float sd_star(vec2 q, float s, float w) {
	vec2 a = abs(q);
	return (min(a.x / w + a.y / s, a.x / s + a.y / w) - 1.0) * w;
}

vec4 over(vec4 dst, vec4 src) {
	float a = src.a + dst.a * (1.0 - src.a);
	vec3 c = (src.rgb * src.a + dst.rgb * dst.a * (1.0 - src.a)) / max(a, 0.0001);
	return vec4(c, a);
}

void fragment() {
	vec2 p = UV * node_size - vec2(margin);
	float now = (time_override >= 0.0 ? time_override : TIME) + phase;
	bool live = motion > 0.5;
	float pulse = live ? 0.5 + 0.5 * sin(now * 6.2831853 / glow_period) : 1.0;
	float d = sd_round_box(p - box_size * 0.5, box_size * 0.5, radius);
	// Rani izlaz: piksel daleko od prstena, sjaja i uglova (većina površine) je prazan.
	vec2 e = min(p, box_size - p);
	bool near_corner = live && max(e.x, e.y) < spark + 8.0;
	if (!near_corner && abs(d - (live ? glow_grow * 0.5 : 0.0)) > glow_grow + glow_w * 0.5 + 2.0) {
		COLOR = vec4(0.0);
	} else {
	vec4 col = vec4(gold.rgb, 0.0);
	if (live) {
		float g = 1.0 - smoothstep(glow_w * 0.5 - 1.5, glow_w * 0.5 + 1.5, abs(d - glow_grow));
		col = over(col, vec4(gold.rgb, g * (0.35 + 0.4 * pulse)));
	}
	float r = 1.0 - smoothstep(ring_w * 0.5 - 1.0, ring_w * 0.5 + 1.0, abs(d + ring_w * 0.5));
	col = over(col, vec4(gold_deep.rgb, r * (live ? 0.8 + 0.2 * pulse : 1.0)));
	if (live) {
		for (int i = 0; i < 4; i++) {
			vec2 corner = vec2(float(i % 2) * box_size.x, float(i / 2) * box_size.y);
			vec2 at = corner + normalize(corner - box_size * 0.5) * 4.0;
			vec2 q = p - at;
			float s = max(0.0, sin((now / spark_period + float(i) * 0.27) * 6.2831853)) * spark;
			if (s > 1.0) {
				float ao = 1.0 - smoothstep(-1.0, 0.5, sd_star(q, s + 4.0, (s + 4.0) * 0.36));
				float ai = 1.0 - smoothstep(-1.0, 0.5, sd_star(q, s, s * 0.3));
				float wc = 1.0 - smoothstep(s * 0.16 - 1.0, s * 0.16, length(q));
				col = over(col, vec4(gold_deep.rgb, ao));
				col = over(col, vec4(gold.rgb, ai));
				col = over(col, vec4(1.0, 1.0, 1.0, wc));
			}
		}
	}
	COLOR = col;
	}
}
"""

static var _shader: Shader = null

## Crtež cvijeta u krugu (TierIcon3, sestra ovog čvora): titra on, ne krug ni ovaj čvor.
var slot: Control
var radius: float = 36.0
## Pomak faze (s) — redovi ne trepću u istom taktu.
var phase: float = 0.0
## Oznaka „Tap!" ispod kruga. Kartica Albuma (U4) ima svoju pilulu „+N", pa je gasi.
var show_label: bool = true

var _waiting: bool = false
var _calm: bool = false
var _burst_t: float = -1.0
var _glow: ColorRect
var _mat: ShaderMaterial
var _pill: _Pill
var _wobble: Tween
var _burst_ring: _Piece
var _burst_sparks: Array[_Piece] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 3
	set_process(false)
	visible = false
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	_glow = ColorRect.new()
	_glow.name = "ClaimGlow"
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.color = Color.WHITE
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mat.set_shader_parameter("margin", MARGIN)
	_mat.set_shader_parameter("ring_w", RING_W)
	_mat.set_shader_parameter("glow_w", GLOW_W)
	_mat.set_shader_parameter("glow_grow", GLOW_GROW)
	_mat.set_shader_parameter("spark", SPARK)
	_mat.set_shader_parameter("gold", GOLD)
	_mat.set_shader_parameter("gold_deep", GOLD_DEEP)
	_mat.set_shader_parameter("glow_period", GLOW_PERIOD)
	_mat.set_shader_parameter("spark_period", SPARK_PERIOD)
	_glow.material = _mat
	add_child(_glow)
	_burst_ring = _add_piece("burst_ring")
	for i in BURST_SPARKS:
		_burst_sparks.append(_add_piece("spark"))
	_pill = _Pill.new()
	_pill.visible = false
	add_child(_pill)
	resized.connect(_layout)


func _add_piece(kind: String) -> _Piece:
	var p := _Piece.new()
	p.kind = kind
	p.fx = self
	p.visible = false
	add_child(p)
	return p


## Nagrada čeka tap (true) ili ne (false). Burst koji već ide se završi.
func set_waiting(on: bool) -> void:
	_waiting = on
	_calm = UiMotion.on()
	if on:
		visible = true
	elif _burst_t < 0.0:
		visible = false
	_glow.visible = on
	_pill.visible = on and show_label
	_mat.set_shader_parameter("motion", 0.0 if _calm else 1.0)
	_mat.set_shader_parameter("radius", radius)
	_mat.set_shader_parameter("phase", phase)
	_set_wobble(on and not _calm)


func is_waiting() -> bool:
	return _waiting


## Sjaj / iskrice / titranje rade (false: ne čeka, ili Reduce motion).
func is_animating() -> bool:
	return _waiting and not _calm


func is_wobbling() -> bool:
	return _wobble != null and _wobble.is_valid()


## Reduce motion se promijenio dok je red bio izgrađen (Settings preko huba): uskladi.
func sync_motion() -> void:
	if _waiting and _calm != UiMotion.on():
		set_waiting(true)


## Tap je primljen: oznaka nestaje, a (bez Reduce motiona) prsten i iskre odlete.
func play_burst() -> void:
	_waiting = false
	_set_wobble(false)
	_glow.visible = false
	_pill.visible = false
	if UiMotion.fx():
		_burst_t = 0.0
		visible = true
		_burst_ring.visible = true
		for p in _burst_sparks:
			p.visible = true
		_step_burst()
		set_process(true)
	else:
		_burst_t = -1.0
		visible = false


## Slike / testovi: zamrzni shader na trenutku `t` (s); t < 0 = živi TIME.
func freeze_at(t: float) -> void:
	_mat.set_shader_parameter("time_override", t)


func _layout() -> void:
	_glow.position = -Vector2.ONE * MARGIN
	_glow.size = size + Vector2.ONE * MARGIN * 2.0
	_mat.set_shader_parameter("node_size", _glow.size)
	_mat.set_shader_parameter("box_size", size)
	_mat.set_shader_parameter("radius", radius)
	_burst_ring.place(Rect2(Vector2.ZERO, size).grow(8.0))
	var s2 := Vector2.ONE * (SPARK + 4.0) * 2.0
	for p in _burst_sparks:
		p.place(Rect2(size * 0.5 - s2 * 0.5, s2))
	var font := UiStage.font(900, PILL_FONT)
	var pw := font.get_string_size(S_TAP, HORIZONTAL_ALIGNMENT_LEFT, -1, PILL_FONT).x + PILL_PAD_X * 2.0
	_pill.position = Vector2((size.x - pw) * 0.5, size.y - PILL_H * 0.5 + 4.0)
	_pill.size = Vector2(pw, PILL_H)


## Titranje crteža: tween koji čeka 1,9 s pa 0,5 s zatitra — bez posla između.
func _set_wobble(on: bool) -> void:
	if _wobble != null and _wobble.is_valid():
		_wobble.kill()
	_wobble = null
	if slot != null and slot.rotation != 0.0:
		slot.rotation = 0.0
	if not on or slot == null:
		return
	_wobble = create_tween().set_loops()
	_wobble.tween_interval(WOBBLE_EVERY - WOBBLE_SEC - fposmod(phase, WOBBLE_EVERY - WOBBLE_SEC) * 0.5)
	_wobble.tween_method(_wobble_at, 0.0, 1.0, WOBBLE_SEC)
	_wobble.tween_interval(fposmod(phase, WOBBLE_EVERY - WOBBLE_SEC) * 0.5)


func _wobble_at(k: float) -> void:
	if slot == null:
		return
	if k >= 1.0 or not _on_screen():
		if slot.rotation != 0.0:
			slot.rotation = 0.0
		return
	var pivot := slot.size * 0.5
	if slot.pivot_offset != pivot:
		slot.pivot_offset = pivot
	slot.rotation = deg_to_rad(WOBBLE_DEG) * sin(k * TAU * 2.0) * (1.0 - k)


func _process(delta: float) -> void:
	if _burst_t < 0.0:
		set_process(false)
		return
	_burst_t += delta
	if _burst_t >= BURST_SEC:
		_burst_t = -1.0
		_burst_ring.visible = false
		for p in _burst_sparks:
			p.visible = false
		visible = _waiting
		set_process(false)
		return
	_step_burst()


func _step_burst() -> void:
	var k := clampf(_burst_t / BURST_SEC, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - k, 3.0)
	var grow := 46.0 * e
	_burst_ring.scale = Vector2.ONE * (1.0 + 2.0 * grow / maxf(1.0, _burst_ring.box.x))
	_burst_ring.modulate.a = 1.0 - k
	var c := size * 0.5
	for i in BURST_SPARKS:
		var a := TAU * float(i) / float(BURST_SPARKS) + 0.3
		var p := _burst_sparks[i]
		p.position = c + Vector2(cos(a), sin(a)) * (size.x * 0.5 + 80.0 * e)
		p.scale = Vector2.ONE * (1.0 - 0.6 * k)
		p.modulate.a = 1.0 - k * 0.5


func _on_screen() -> bool:
	if not is_visible_in_tree():
		return false
	return get_global_rect().grow(40.0).intersects(get_viewport_rect())


## Coini od kruga do brojača coina u headeru huba. Brojač raste po dolasku; na kraju
## `refresh_top_bar` (i brojač Journala na tabu). Reduce motion: jedan coin, kraći let.
static func fly_coins(host: CanvasItem, from_canvas: Vector2, coins: int) -> void:
	if host == null or not host.is_inside_tree() or coins <= 0:
		return
	var tree := host.get_tree()
	var hub := tree.get_first_node_in_group("meta_hub")
	var inv := host.get_canvas_transform().affine_inverse()
	var to := inv * Vector2(host.get_viewport_rect().size.x * 0.5, 80.0)
	if hub != null and hub.has_method("top_chip_center"):
		var g: Variant = hub.call("top_chip_center", "coin")
		if g is Vector2:
			to = inv * (g as Vector2)
	var from := inv * from_canvas
	var n := UiMotion.count(FLY_COUNT)
	var sec := UiMotion.dur(FLY_SEC)
	# /root/GameState, ne ime autoloada: fx kompajliraju i -s testovi prije nego što autoloadi postoje
	# kao imena (plant_frame_fit_smoke, katalog #100).
	var gs := tree.root.get_node_or_null("GameState")
	var wallet := int(gs.get("wallet_coins")) if gs != null else coins
	var state := {"shown": wallet - coins, "left": n}
	var flowers := int(gs.call("get_garden_crystal_total")) if gs != null else 0
	for i in n:
		var part := coins / n + (coins - (coins / n) * n if i == n - 1 else 0)
		var f := _Coin.new()
		f.top_level = true
		f.z_index = 50
		f.size = Vector2.ONE * FLYER
		f.pivot_offset = f.size * 0.5
		f.position = from - f.size * 0.5
		f.visible = false
		host.add_child(f)
		var ctrl := (from + to) * 0.5 + Vector2(-120.0, -160.0)
		var t := f.create_tween()
		t.tween_interval(FLY_STAGGER * float(i))
		t.tween_callback(f.show)
		t.tween_method(func(u: float) -> void:
			var e := u * u * (3.0 - 2.0 * u)
			var p := from.lerp(ctrl, e).lerp(ctrl.lerp(to, e), e)
			f.position = p - f.size * 0.5
			f.scale = Vector2.ONE * lerpf(1.0, 0.75, e)
		, 0.0, 1.0, sec)
		t.tween_callback(func() -> void:
			f.queue_free()
			state["shown"] = int(state["shown"]) + part
			state["left"] = int(state["left"]) - 1
			# /root/AudioManager, ne ime autoloada (vidi gore; Sfx je samo statički omotač, /root/Sfx ne postoji).
			var sfx := gs.get_node_or_null("/root/AudioManager") if gs != null else null
			if sfx != null:
				sfx.call("play", "coin")
			if hub != null and is_instance_valid(hub):
				if hub.has_method("preview_top_counts"):
					hub.call("preview_top_counts", int(state["shown"]), flowers)
				if hub.has_method("bump_top_chip"):
					hub.call("bump_top_chip", "coin")
				if int(state["left"]) <= 0 and hub.has_method("refresh_top_bar"):
					hub.call("refresh_top_bar")
		)


## Oznaka „Tap!": nacrtana jednom, ne mijenja se.
class _Pill extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = GOLD
		sb.border_color = INK
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(int(size.y * 0.5))
		sb.anti_aliasing = true
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var font := UiStage.font(900, PILL_FONT)
		var asc := font.get_ascent(PILL_FONT)
		var desc := font.get_descent(PILL_FONT)
		var base := (size.y - (asc + desc)) * 0.5 + asc
		draw_string(font, Vector2(0.0, base), S_TAP, HORIZONTAL_ALIGNMENT_CENTER, size.x, PILL_FONT, INK)


## Dio prstena poslije tapa: nacrta se jednom, 0,45 s se mijenja samo transform / modulate.
## Node2D (ne Control): scale / position ne zovu queue_redraw. Ishodište = centar dijela.
class _Piece extends Node2D:
	var kind: String = ""
	var fx: Control
	var box: Vector2 = Vector2.ZERO

	func place(r: Rect2) -> void:
		position = r.get_center()
		if box != r.size:
			box = r.size
			queue_redraw()

	func _draw() -> void:
		var rect := Rect2(-box * 0.5, box)
		match kind:
			"burst_ring":
				var sb := StyleBoxFlat.new()
				sb.draw_center = false
				sb.anti_aliasing = true
				sb.border_color = GOLD_DEEP
				sb.set_border_width_all(int(RING_W))
				sb.set_corner_radius_all(int(float(fx.get("radius")) + (box.x - float(fx.size.x)) * 0.5))
				draw_style_box(sb, rect)
			"spark":
				var s := SPARK
				_star(Vector2.ZERO, s + 4.0, (s + 4.0) * 0.36, GOLD_DEEP)
				_star(Vector2.ZERO, s, s * 0.3, GOLD)
				draw_circle(Vector2.ZERO, s * 0.16, Color.WHITE)

	func _star(at: Vector2, s: float, w: float, col: Color) -> void:
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -s), at + Vector2(w, 0), at + Vector2(0, s), at + Vector2(-w, 0)]), col)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-s, 0), at + Vector2(0, -w), at + Vector2(s, 0), at + Vector2(0, w)]), col)


class _Coin extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		UiPopups.draw_icon(self, UiPopups.icon("icon_coin"), size * 0.5, size.x * 0.9)

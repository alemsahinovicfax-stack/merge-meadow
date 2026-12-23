class_name NotifyDot
extends ColorRect

## Build 22 P7 (izmjena 12): JEDNA tačka „novo / čeka te" za cijelu igru — vlasnik: „sve iste
## (veličina, boja, shimmer, Reduce motion)". Pravilo (tabela: docs/06-production/build-22/P07-home-tacke.md):
##   · crvena #E8504A, Ø 36, rub 4 tinte #2D3436;
##   · gore desno: desni rub tačke = desni rub elementa + 10, gornji = gornji − 10;
##   · „diše" 1 → 1,12 → 1 svakih 1,6 s; peach pojas pređe preko elementa za 0,6 s svake 3 s
##     (kao tab Flowers iz builda 21);
##   · Reduce motion: tačka stoji, bez pojasa.
## Jedan čvor, jedan `canvas_item` shader s TIME (greske-katalog #92 / #96: idle animacija u shaderu,
## nula CPU-a po frejmu). Čvor pokrije element + MARGIN (pojas je odrezan na zaobljen rub
## elementa). Na velikom elementu (kartica sezone) pojas se isključi (`shimmer = false`) i čvor
## pokrije samo tačku — pojas preko cijele kartice bi bio i preglasan i skup (fill cijele kartice).
## Prekidač Reduce motion iz Settingsa djeluje odmah: UiSettings zove grupu GROUP.

const SIZE := 36
const RING_W := 4
const OVERHANG := 10
const MARGIN := 16.0
const RED := Color("#E8504A")
const INK := Color("#2D3436")
const BREATH := 0.12                   # 1 → 1,12 → 1
const BREATH_SEC := 1.6
## Pojas preko elementa (shader, TIME): pređe za SWEEP, ciklus PERIOD.
const SHIMMER_PERIOD := 3.0
const SHIMMER_SWEEP := 0.6
const SHIMMER_W := 0.22                # širina pojasa (dio elementa)
## Topli breskvasti odsjaj: bijeli se na kremastom nije vidio (build 21 P10) i izbjeljivao je tekst.
const SHIMMER_COLOR := Color("#FFB88C")  # UiPalette.PEACH
const SHIMMER_ALPHA := 0.55
const SHIMMER_SLOPE := 0.36            # ~20°
## Čvor bez pojasa: kvadrat oko tačke, dovoljan za disanje (r · 1,12) + AA.
const DOT_PAD := 6.0
const GROUP := "notify_dot"

const SHADER_CODE := """
shader_type canvas_item;
uniform vec2 node_size;
uniform vec2 origin;
uniform vec2 host_size;
uniform float radius;
uniform float shimmer = 1.0;
uniform float dot_on = 1.0;
uniform float dot_r;
uniform float ring_w;
uniform float overhang;
uniform vec4 dot_color : source_color;
uniform vec4 ring_color : source_color;
uniform vec4 band_color : source_color = vec4(1.0);
uniform float motion = 1.0;
uniform float period = 3.0;
uniform float sweep = 0.6;
uniform float band_w = 0.18;
uniform float band_a = 0.35;
uniform float slope = 0.36;
uniform float breath = 0.12;
uniform float breath_sec = 1.6;
uniform float time_override = -1.0;

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = UV * node_size + origin;
	float now = time_override >= 0.0 ? time_override : TIME;
	float band = 0.0;
	if (motion > 0.5 && shimmer > 0.5) {
		float t = mod(now, period) / sweep;
		if (t < 1.0) {
			float d = sd_round_box(p - host_size * 0.5, host_size * 0.5, radius);
			float inside = clamp(0.5 - d, 0.0, 1.0);
			float s = (p.x + p.y * slope) / (host_size.x + host_size.y * slope);
			float e = t * t * (3.0 - 2.0 * t);
			float c = mix(-band_w, 1.0 + band_w, e);
			float k = 1.0 - smoothstep(0.0, band_w * 0.5, abs(s - c));
			band = k * band_a * inside;
		}
	}
	float sc = 1.0 + breath * motion * (0.5 - 0.5 * cos(6.2831853 * now / breath_sec));
	vec2 center = vec2(host_size.x + overhang - dot_r, dot_r - overhang);
	float r = dot_r * sc;
	float rw = ring_w * sc;
	float dd = length(p - center);
	float outer = (1.0 - smoothstep(r - 1.0, r, dd)) * dot_on;
	float inner = 1.0 - smoothstep(r - rw - 1.0, r - rw, dd);
	vec3 dot_rgb = mix(ring_color.rgb, dot_color.rgb, inner);
	COLOR = vec4(mix(band_color.rgb, dot_rgb, outer), outer + band * (1.0 - outer));
}
"""

static var _shader: Shader = null

var _mat: ShaderMaterial
var _motion: bool = true
var _host_rect: Rect2 = Rect2(0, 0, -1, -1)
var _radius: float = -1.0
var _shimmer: bool = true
var _origin: Vector2 = Vector2.ZERO
var _band_only: bool = false


func _init() -> void:
	name = "NotifyDot"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	visible = false
	add_to_group(GROUP)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	material = _mat
	_mat.set_shader_parameter("dot_r", float(SIZE) * 0.5)
	_mat.set_shader_parameter("ring_w", float(RING_W))
	_mat.set_shader_parameter("overhang", float(OVERHANG))
	_mat.set_shader_parameter("dot_color", RED)
	_mat.set_shader_parameter("ring_color", INK)
	_mat.set_shader_parameter("period", SHIMMER_PERIOD)
	_mat.set_shader_parameter("sweep", SHIMMER_SWEEP)
	_mat.set_shader_parameter("band_w", SHIMMER_W)
	_mat.set_shader_parameter("band_a", SHIMMER_ALPHA)
	_mat.set_shader_parameter("band_color", SHIMMER_COLOR)
	_mat.set_shader_parameter("slope", SHIMMER_SLOPE)
	_mat.set_shader_parameter("breath", BREATH)
	_mat.set_shader_parameter("breath_sec", BREATH_SEC)


## Tačka na elementu `host` (dijete hosta, zadnje — crta se preko njega). Prati veličinu hosta.
## radius = zaobljenje elementa (pojas se reže po njemu).
static func attach(host: Control, radius: float, shimmer: bool = true) -> NotifyDot:
	var d := NotifyDot.new()
	host.add_child(d)
	var refit := func() -> void:
		d.fit(Rect2(Vector2.ZERO, host.size), radius, shimmer)
	refit.call()
	host.resized.connect(refit)
	if host is Container:
		# Container sabije djecu na svoj sadržaj — poslije toga vrati čvor na element + rub.
		(host as Container).sort_children.connect(refit)
	return d


## host_rect = element u koordinatama roditelja ovog čvora.
func fit(host_rect: Rect2, radius: float = 0.0, shimmer: bool = true) -> void:
	if host_rect == _host_rect and radius == _radius and shimmer == _shimmer and size.x > 0.0:
		if position == host_rect.position + _origin:
			return
	_host_rect = host_rect
	_radius = radius
	_shimmer = shimmer
	var hs := host_rect.size
	var node_size: Vector2
	if shimmer:
		_origin = Vector2(-MARGIN, -MARGIN)
		node_size = hs + Vector2(MARGIN, MARGIN) * 2.0
	else:
		var half := float(SIZE) * 0.5 * (1.0 + BREATH) + DOT_PAD
		_origin = dot_center(hs) - Vector2(half, half)
		node_size = Vector2(half, half) * 2.0
	position = host_rect.position + _origin
	size = node_size
	_mat.set_shader_parameter("node_size", node_size)
	_mat.set_shader_parameter("origin", _origin)
	_mat.set_shader_parameter("host_size", hs)
	_mat.set_shader_parameter("radius", minf(radius, minf(hs.x, hs.y) * 0.5))
	_mat.set_shader_parameter("shimmer", 1.0 if shimmer else 0.0)


## Tačka gori; pokret (disanje, pojas) po Reduce motionu.
func set_on(on: bool) -> void:
	visible = on
	sync_motion()


## Build 22 P12: samo pojas, bez tačke — element već ima svoj znak (Journal tab: brojač). Pojas
## i dalje staje uz Reduce motion (tada čvor ne crta ništa).
func set_band_only(on: bool) -> void:
	if on == _band_only:
		return
	_band_only = on
	_mat.set_shader_parameter("dot_on", 0.0 if on else 1.0)


func is_band_only() -> bool:
	return _band_only


## on = tačka gori; motion = pojas i disanje (false = Reduce motion, samo tačka).
func set_state(on: bool, motion: bool) -> void:
	visible = on
	_set_motion(motion)


func sync_motion() -> void:
	_set_motion(UiMotion.idle_loops())


## UiSettings: prekidač Reduce motion je promijenjen (grupa GROUP).
func on_reduce_motion_changed() -> void:
	sync_motion()


func _set_motion(motion: bool) -> void:
	if motion == _motion:
		return
	_motion = motion
	_mat.set_shader_parameter("motion", 1.0 if motion else 0.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and visible:
		sync_motion()


func is_on() -> bool:
	return visible


## Disanje / pojas rade (tačka gori i nema Reduce motiona).
func is_moving() -> bool:
	return visible and _motion


func has_shimmer() -> bool:
	return _shimmer


## Slike / testovi: zamrzni animaciju na trenutku `t` (s od početka ciklusa); t < 0 = živi TIME.
func freeze_at(t: float) -> void:
	_mat.set_shader_parameter("time_override", t)


## Centar tačke u koordinatama elementa veličine `host_size`.
static func dot_center(host_size: Vector2) -> Vector2:
	return Vector2(host_size.x + float(OVERHANG) - float(SIZE) * 0.5, float(SIZE) * 0.5 - float(OVERHANG))


## Tačka (bez disanja) u koordinatama elementa veličine `host_size`.
static func dot_rect_for(host_size: Vector2) -> Rect2:
	return Rect2(Vector2(host_size.x + float(OVERHANG) - float(SIZE), -float(OVERHANG)), Vector2(SIZE, SIZE))


## Tačka u koordinatama roditelja ovog čvora.
func dot_rect_in_parent() -> Rect2:
	var r := dot_rect_for(_host_rect.size)
	r.position += _host_rect.position
	return r


## Element u koordinatama roditelja (testovi: tačka viri van njega gore desno).
func host_rect() -> Rect2:
	return _host_rect


## Centar tačke na ekranu (canvas) — testovi rasporeda.
func dot_center_global() -> Vector2:
	return get_global_transform() * (dot_center(_host_rect.size) - _origin)

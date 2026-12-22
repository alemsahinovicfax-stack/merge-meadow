class_name CampTabNotify
extends ColorRect

## Build 21 (P10 / 10b): crvena tačka + svjetlucanje na tabu Flowers. Jedan čvor, jedan
## `canvas_item` shader s TIME (greske-katalog #92: idle animacija u shaderu, nula CPU-a po
## frejmu): dijagonalni svijetli pojas preko taba (odrezan na zaobljen rub taba) + tačka u
## gornjem desnom uglu koja „diše". Čvor je veći od taba za MARGIN, jer tačka viri van taba.
## Reduce motion: `motion = 0` — tačka stoji, bez pojasa. Skriven čvor = ništa se ne crta.

const MARGIN := 16.0

const SHADER_CODE := """
shader_type canvas_item;
uniform vec2 node_size;
uniform vec2 tab_size;
uniform float margin;
uniform float radius;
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
	vec2 p = UV * node_size - vec2(margin);
	vec4 col = vec4(band_color.rgb, 0.0);
	float now = time_override >= 0.0 ? time_override : TIME;
	if (motion > 0.5) {
		float t = mod(now, period) / sweep;
		if (t < 1.0) {
			float d = sd_round_box(p - tab_size * 0.5, tab_size * 0.5, radius);
			float inside = clamp(0.5 - d, 0.0, 1.0);
			float s = (p.x + p.y * slope) / (tab_size.x + tab_size.y * slope);
			float e = t * t * (3.0 - 2.0 * t);
			float c = mix(-band_w, 1.0 + band_w, e);
			float k = 1.0 - smoothstep(0.0, band_w * 0.5, abs(s - c));
			col.a = k * band_a * inside;
		}
	}
	float sc = 1.0 + breath * motion * (0.5 - 0.5 * cos(6.2831853 * now / breath_sec));
	vec2 center = vec2(tab_size.x + overhang - dot_r, dot_r - overhang);
	float r = dot_r * sc;
	float rw = ring_w * sc;
	float dd = length(p - center);
	float outer = 1.0 - smoothstep(r - 1.0, r, dd);
	float inner = 1.0 - smoothstep(r - rw - 1.0, r - rw, dd);
	vec3 dot_rgb = mix(ring_color.rgb, dot_color.rgb, inner);
	COLOR = vec4(mix(col.rgb, dot_rgb, outer), outer + col.a * (1.0 - outer));
}
"""

static var _shader: Shader = null

var _mat: ShaderMaterial
var _motion: bool = true


func _init() -> void:
	name = "TabNotify"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	visible = false
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	material = _mat
	_mat.set_shader_parameter("margin", MARGIN)
	_mat.set_shader_parameter("dot_r", UiCamp.TAB_DOT * 0.5)
	_mat.set_shader_parameter("ring_w", float(UiCamp.NOTIFY_RING_W))
	_mat.set_shader_parameter("overhang", float(UiCamp.TAB_DOT_OVERHANG))
	_mat.set_shader_parameter("dot_color", UiCamp.NOTIFY_RED)
	_mat.set_shader_parameter("ring_color", UiCamp.INK)
	_mat.set_shader_parameter("radius", float(UiPalette.CORNER_RADIUS_PANEL))
	_mat.set_shader_parameter("period", UiCamp.SHIMMER_PERIOD)
	_mat.set_shader_parameter("sweep", UiCamp.SHIMMER_SWEEP)
	_mat.set_shader_parameter("band_w", UiCamp.SHIMMER_W)
	_mat.set_shader_parameter("band_a", UiCamp.SHIMMER_ALPHA)
	_mat.set_shader_parameter("band_color", UiCamp.SHIMMER_COLOR)
	_mat.set_shader_parameter("slope", UiCamp.SHIMMER_SLOPE)
	_mat.set_shader_parameter("breath", UiCamp.DOT_BREATH)
	_mat.set_shader_parameter("breath_sec", UiCamp.DOT_BREATH_SEC)


## Roditelj (tab) zove na svaki raspored: čvor pokrije tab + MARGIN sa svih strana.
func fit_tab(tab_size: Vector2) -> void:
	position = Vector2(-MARGIN, -MARGIN)
	size = tab_size + Vector2(MARGIN, MARGIN) * 2.0
	_mat.set_shader_parameter("tab_size", tab_size)
	_mat.set_shader_parameter("node_size", size)


## on = tačka gori; motion = svjetlucanje i disanje (false = Reduce motion, samo tačka).
func set_state(on: bool, motion: bool) -> void:
	visible = on
	if motion != _motion:
		_motion = motion
		_mat.set_shader_parameter("motion", 1.0 if motion else 0.0)


func is_on() -> bool:
	return visible


## Slike / testovi: zamrzni animaciju na trenutku `t` (s od početka ciklusa); t < 0 = živi TIME.
func freeze_at(t: float) -> void:
	_mat.set_shader_parameter("time_override", t)


func is_moving() -> bool:
	return visible and _motion


## Pravougaonik tačke u koordinatama taba (testovi: viri van taba, ne preklapa brojač).
func dot_rect(tab_size: Vector2) -> Rect2:
	var d := float(UiCamp.TAB_DOT)
	var o := float(UiCamp.TAB_DOT_OVERHANG)
	return Rect2(Vector2(tab_size.x + o - d, -o), Vector2(d, d))

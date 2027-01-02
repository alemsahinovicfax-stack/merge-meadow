// Pokret dijelova arta redizajna (PartMotion, plan-ugradnje § 6.2; fps-budzet-godot § 9 pravila 1 i 13).
// Jedna statična mreža četvorouglova po sceni (kartica sezone, scena stranice Journala, hero). Po vrhu:
// VERTEX = centar dijela u pikselima, UV = (indeks dijela, ugao 0..3). Parametri su u RGBAF teksturi
// `params`, 4 texela po dijelu (red = dio):
//   [sec, a, b, sway] · [rot, i, n, cy] · [uv0.x, uv0.y, uv1.x, uv1.y] · [w, h, ph, vrsta]
// Jedinice su jedinice arta; `k` = piksela po jedinici. CPU po frejmu: ništa (samo TIME), 1 draw poziv.
// `still` = 1: Reduce motion ili kartica van fokusa — dijelovi stoje (mirna slika mjeseca / inja).
// Port `particle_shader()` iz redesign_bench_kit.gd (krug 3), isti model kao `anim_state()` u benchu.
// Vrste (PartMotion.Kind): 0 drift · 1 flutter · 2 fall · 3 float · 4 rise · 5 twinkle · 6 streak ·
// 7 cloud · 8 lantern · 9 breathe · 10 foam · 11 ripples · 12 pond · 13 smoke · 14 meteor · 15 moon · 16 rime
shader_type canvas_item;
render_mode blend_mix;

uniform sampler2D params : filter_nearest;
uniform float k = 1.0;
uniform float still = 0.0;
varying float v_alpha;

void vertex() {
	int pid = int(UV.x + 0.25);
	int corner = int(UV.y + 0.25);
	vec4 p0 = texelFetch(params, ivec2(0, pid), 0);
	vec4 p1 = texelFetch(params, ivec2(1, pid), 0);
	vec4 p2 = texelFetch(params, ivec2(2, pid), 0);
	vec4 p3 = texelFetch(params, ivec2(3, pid), 0);
	float sec = max(p0.x, 0.001); float A = p0.y; float B = p0.z; float sw = p0.w;
	float rt = p1.x; float fi = p1.y; float n = p1.z; float cy = p1.w;
	float w = p3.x; float h = p3.y; float ph = p3.z; int kind = int(p3.w + 0.25);
	float t = TIME;
	float dx = 0.0; float dy = 0.0; float r = 0.0; float sx = 1.0; float sy = 1.0; float al = 1.0; float piv = 0.0;
	float u = fract(t / sec + ph);
	if (still > 0.5) {
		if (kind == 15) { al = (int(fi + 0.25) == 4) ? 1.0 : 0.0; }
		else if (kind == 16) { sx = 0.95; sy = 0.95; al = 0.76; }
	} else if (kind == 0) {
		dx = A * (u - 0.5); dy = B * (u - 0.5) + sw * sin(TAU * 2.0 * u + fi); r = rt * u;
		al = min(1.0, min(u / 0.14, (1.0 - u) / 0.14));
	} else if (kind == 2) {
		float y = mod(cy + 760.0 * u, 800.0) - 40.0; dy = y - cy;
		dx = A * (u - 0.5) + sw * sin(TAU * 1.5 * u + fi); r = rt * u;
		al = clamp((y + 30.0) / 70.0, 0.0, 1.0) * clamp((750.0 - y) / 60.0, 0.0, 1.0);
	} else if (kind == 4) {
		dy = B * (u - 0.35); dx = sw * sin(TAU * 1.4 * u + fi);
		al = min(1.0, min(u / 0.18, (1.0 - u) / 0.2));
		if (A > 0.5) { al *= 0.65 + 0.35 * sin(TAU * t * 3.0 + fi); }
	} else if (kind == 3) {
		dx = A * sin(TAU * (t / sec + ph)); dy = B * 0.5 * sin(2.0 * TAU * (t / sec + ph));
		al = 0.35 + 0.65 * (0.5 + 0.5 * sin(TAU * (t / max(sw, 0.001) + ph * 3.0)));
	} else if (kind == 5) {
		float ww = 0.5 + 0.5 * sin(TAU * (t / sec + ph)); al = 0.25 + 0.75 * ww; sx = 0.8 + 0.3 * ww; sy = sx;
	} else if (kind == 6) {
		float v = fract(t / sec + 0.4);
		if (v > 0.18) { al = 0.0; } else { float q = v / 0.18; dx = -60.0 + 260.0 * q; dy = -30.0 + 140.0 * q; al = sin(PI * q); }
	} else if (kind == 1) {
		dx = 110.0 * sin(TAU * t / 9.0 + fi * 2.0); dy = 36.0 * sin(TAU * t / 4.5 + fi);
		sx = 0.35 + 0.65 * abs(cos(TAU * t * 2.6 + fi));
	} else if (kind == 7) {
		dx = 26.0 * sin(TAU * t / 40.0 + n * 1.7);
	} else if (kind == 8) {
		r = 4.0 * sin(TAU * (t / 3.4 + fi * 0.17)); al = 0.86 + 0.14 * sin(TAU * t / 2.1 + fi); piv = -h * 0.5;
	} else if (kind == 9) {
		al = A + B * sin(TAU * t / max(sw, 0.001) + rt);
	} else if (kind == 10) {
		dx = 14.0 * sin(TAU * t / 5.0); dy = 4.0 * sin(TAU * t / 5.0 + 1.2);
	} else if (kind == 11) {
		dx = 22.0 * sin(TAU * t / 7.0 + 0.6); al = 0.7 + 0.3 * sin(TAU * t / 3.5);
	} else if (kind == 12) {
		al = 0.55 + 0.45 * sin(TAU * t / 4.0); dx = 6.0 * sin(TAU * t / 6.0);
	} else if (kind == 13) {
		dx = 40.0 * sin(TAU * t / 18.0 + fi * 2.0); al = 0.7 + 0.3 * sin(TAU * t / 9.0 + fi);
	} else if (kind == 14) {
		float mu = fract((t + fi * 2.7) / 5.5);
		if (mu > 0.24) { al = 0.0; } else { float q = mu / 0.24; dx = -70.0 + 300.0 * q; dy = -40.0 + 170.0 * q; al = sin(PI * q); }
	} else if (kind == 15) {
		float f = 4.0 + t / 2.4; int k0 = int(floor(f)) % 8; int k1 = (k0 + 1) % 8;
		float bl = clamp((fract(f) - 0.75) / 0.25, 0.0, 1.0); int me = int(fi + 0.25);
		al = (me == k0) ? (1.0 - bl) : ((me == k1) ? bl : 0.0);
	} else if (kind == 16) {
		float w2 = 0.5 + 0.5 * sin(TAU * (t / 2.8 + fi * 0.37)); sx = 0.6 + 0.5 * w2; sy = sx; al = 0.2 + 0.8 * w2;
	}
	float ox = (corner == 1 || corner == 2) ? 0.5 : -0.5;
	float oy = (corner >= 2) ? 0.5 : -0.5;
	vec2 local = vec2(ox * w, oy * h - piv) * vec2(sx, sy);
	float ra = radians(r);
	local = vec2(local.x * cos(ra) - local.y * sin(ra), local.x * sin(ra) + local.y * cos(ra)) + vec2(0.0, piv);
	VERTEX = VERTEX + (local + vec2(dx, dy)) * k;
	UV = vec2((ox > 0.0) ? p2.z : p2.x, (oy > 0.0) ? p2.w : p2.y);
	v_alpha = clamp(al, 0.0, 1.0);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(c.rgb, c.a * v_alpha) * COLOR;
}

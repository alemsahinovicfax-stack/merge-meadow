#version 330
// Merge Meadow — 3D Pip app icon (SDF raymarch, rendered offscreen by pip_icon_3d.py).
// One jittered sample per pass; the driver sums passes, then tone maps and blooms in numpy.
// World: y up, +z toward the camera, head radius ~1.

uniform vec2 uRes;
uniform int uFrame;
uniform int uMode;      // 0 = full icon, 1 = character only (premultiplied), 2 = mono mask, 3 = background only
uniform int uVariant;   // background look
uniform float uZoom;    // > 1 zooms out (adaptive canvas)
uniform vec2 uShift;    // framing offset (world units at the focus plane)
uniform float uContour; // 0..1 thin warm contour around Pip on the background
out vec4 fragColor;

const float PI = 3.14159265;

// ---------------------------------------------------------------- helpers
vec3 srgb(vec3 c) { return pow(c, vec3(2.2)); }
vec3 hex(int h) { return srgb(vec3(float((h >> 16) & 255), float((h >> 8) & 255), float(h & 255)) / 255.0); }

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash13(i + vec3(0, 0, 0)), hash13(i + vec3(1, 0, 0)), f.x),
	               mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y),
	           mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x),
	               mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

vec2 rot(vec2 p, float a) { float c = cos(a), s = sin(a); return vec2(c * p.x - s * p.y, s * p.x + c * p.y); }

float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
float smax(float a, float b, float k) { return -smin(-a, -b, k); }

float sdEllipsoid(vec3 p, vec3 r) {
	float k0 = length(p / r);
	float k1 = length(p / (r * r));
	return k0 * (k0 - 1.0) / max(k1, 1e-6);
}

float sdCapsule(vec3 p, vec3 a, vec3 b, float r) {
	vec3 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

// Elongated octahedron (crystal petal), slightly rounded.
float sdGem(vec3 p, vec3 h) {
	p = abs(p);
	float m = dot(p, 1.0 / h) - 1.0;
	return m * min(h.x, min(h.y, h.z)) * 0.57735 - 0.004;
}

// Basis whose local +y points along dir.
mat3 basisY(vec3 dir, vec3 hint) {
	vec3 y = normalize(dir);
	vec3 x = normalize(cross(y, hint));
	vec3 z = cross(x, y);
	return mat3(x, y, z);
}

// ---------------------------------------------------------------- rig
const vec3 HEAD_C = vec3(0.0, 0.15, 0.0);
const float HEAD_TILT = -0.07;   // roll toward the flower (viewer's right)
const float HEAD_TURN = 0.10;    // yaw: face turns a little toward viewer's right

vec3 toHead(vec3 p) {
	vec3 q = p - HEAD_C;
	q.xz = rot(q.xz, -HEAD_TURN);
	q.xy = rot(q.xy, -HEAD_TILT);
	return q;
}

const vec3 FLOWER_C = vec3(1.00, -0.16, 1.00);
const vec3 FLOWER_N = vec3(-0.30, 0.22, 1.0);
const vec3 STEM_A = vec3(-0.10, -1.25, 0.90);
const float PAW_TA = 0.25;
const float PAW_TB = 0.48;

vec3 pawPos(float t) { return mix(STEM_A, FLOWER_C, t) + vec3(0.0, 0.0, 0.07); }

// head-space features
const vec3 MUZZLE_C = vec3(0.0, -0.25, 0.70);
const vec3 MUZZLE_R = vec3(0.41, 0.285, 0.27);
const vec3 EYE_C = vec3(0.365, 0.10, 0.80);
const vec3 EYE_R = vec3(0.208, 0.244, 0.14);
const vec3 NOSE_C = vec3(0.0, -0.075, 0.985);
const vec3 MOUTH_C = vec3(0.0, -0.272, 0.975);
const float LIP_Y = -0.205;

vec3 eyeLocal(vec3 ph, float side) {
	vec3 e = ph - vec3(EYE_C.x * side, EYE_C.y, EYE_C.z);
	e.xz = rot(e.xz, 0.32 * side);
	return e;
}

// ear frames (head space)
vec3 earL(vec3 ph) {
	vec3 e = ph - vec3(-0.47, 1.40, -0.12);
	e.xy = rot(e.xy, -0.17);
	e.xz = rot(e.xz, -0.30);
	return e;
}
vec3 earR1(vec3 ph) {
	vec3 e = ph - vec3(0.46, 1.20, -0.12);
	e.xy = rot(e.xy, 0.16);
	e.xz = rot(e.xz, 0.28);
	return e;
}
const vec3 EAR_TIP_DIR = vec3(0.86, -0.30, 0.42);
const vec3 EAR_HINGE = vec3(0.555, 1.66, -0.10);
vec3 earR2(vec3 ph) {
	// Floppy tip: hinges at the top of the right ear and falls outward and toward the camera.
	mat3 b = basisY(EAR_TIP_DIR, vec3(0.0, 0.25, 1.0));
	return transpose(b) * (ph - (EAR_HINGE + normalize(EAR_TIP_DIR) * 0.30));
}

const vec3 EAR_R = vec3(0.245, 0.75, 0.135);
const vec3 EAR_IN_R = vec3(0.150, 0.60, 0.120);
const vec3 EAR_IN_O = vec3(0.0, -0.06, 0.190);
const vec3 EAR_R1_R = vec3(0.235, 0.55, 0.130);
const vec3 EAR_R1_IN_R = vec3(0.142, 0.44, 0.115);
const vec3 EAR_R1_IN_O = vec3(0.0, -0.05, 0.182);

// flower frame
mat3 flowerBasis() {
	vec3 z = normalize(FLOWER_N);
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), z));
	vec3 y = cross(z, x);
	return mat3(x, y, z);
}

// Material ids
const float M_FUR = 1.0;
const float M_EYE = 2.0;
const float M_NOSE = 3.0;
const float M_MOUTH = 4.0;
const float M_TONGUE = 5.0;
const float M_STEM = 6.0;
const float M_PETAL = 7.0;
const float M_GEM = 8.0;
const float M_LEAF = 9.0;

vec2 opU(vec2 a, vec2 b) { return a.x < b.x ? a : b; }

float petalRing(vec3 q, float n, float R, vec3 h, float tilt, float zoff, float phase) {
	// Polar repetition, but the neighbouring sectors are checked too so the field stays continuous
	// (one sector alone gives sawtooth shadows where petals cross the sector border).
	float s = 2.0 * PI / n;
	float a0 = atan(q.y, q.x) + phase;
	float a = a0 - s * floor(a0 / s + 0.5);
	float r = length(q.xy);
	float d = 1e9;
	for (int k = -1; k <= 1; k++) {
		float aa = a - float(k) * s;
		vec3 l = vec3(r * cos(aa) - R, r * sin(aa), q.z - zoff);
		l.xz = rot(l.xz, tilt);
		d = min(d, sdGem(l, h));
	}
	return d;
}

vec2 flowerMap(vec3 p) {
	vec3 q = transpose(flowerBasis()) * (p - FLOWER_C);
	// Crystal peony: four layers of broad faceted petals, flat and pale outside, upright and deep inside.
	float outer = petalRing(q, 7.0, 0.305, vec3(0.170, 0.165, 0.058), 0.10, -0.10, 0.0);
	float outer2 = petalRing(q, 7.0, 0.235, vec3(0.160, 0.155, 0.060), -0.35, -0.03, PI / 7.0);
	float mid = petalRing(q, 6.0, 0.165, vec3(0.135, 0.125, 0.058), -0.80, 0.05, 0.25);
	float inner = petalRing(q, 5.0, 0.080, vec3(0.105, 0.095, 0.055), -1.20, 0.11, 0.9);
	vec3 g = q - vec3(0.0, 0.0, 0.135);
	g.xy = rot(g.xy, 0.4);
	float gem = sdGem(g, vec3(0.075, 0.075, 0.095));
	vec2 res = vec2(min(outer, outer2), M_PETAL);
	res = opU(res, vec2(min(mid, inner), M_PETAL));
	res = opU(res, vec2(gem, M_GEM));
	// leaf under the bloom
	vec3 lq = q - vec3(0.30, -0.33, -0.12);
	lq.xy = rot(lq.xy, -0.75);
	float leaf = sdEllipsoid(lq, vec3(0.20, 0.085, 0.022));
	res = opU(res, vec2(leaf, M_LEAF));
	return res;
}

bool gNoFlower = false;   // mono mask: Pip without the flower

vec2 map(vec3 p) {
	vec3 ph = toHead(p);
	vec3 phx = vec3(abs(ph.x), ph.yz);

	// head + cheeks + muzzle
	float d = sdEllipsoid(ph, vec3(1.06, 0.93, 0.96));
	d = smin(d, sdEllipsoid(phx - vec3(0.58, -0.22, 0.36), vec3(0.46, 0.38, 0.42)), 0.30);
	d = smin(d, sdEllipsoid(ph - MUZZLE_C, MUZZLE_R), 0.18);
	// mouth: D-shaped cavity under the lip line
	float mouth = max(sdEllipsoid(ph - MOUTH_C, vec3(0.165, 0.125, 0.15)), ph.y - LIP_Y);
	d = smax(d, -mouth, 0.03);

	// tuft
	vec3 t1 = ph - vec3(-0.08, 1.00, 0.20); t1.xy = rot(t1.xy, 0.38);
	vec3 t2 = ph - vec3(0.04, 1.05, 0.17); t2.xy = rot(t2.xy, -0.10);
	vec3 t3 = ph - vec3(0.14, 0.98, 0.21); t3.xy = rot(t3.xy, -0.62);
	float tuft = min(sdEllipsoid(t1, vec3(0.095, 0.175, 0.09)), min(sdEllipsoid(t2, vec3(0.085, 0.20, 0.085)), sdEllipsoid(t3, vec3(0.075, 0.145, 0.075))));
	d = smin(d, tuft, 0.09);

	// ears with a shallow inner bowl
	vec3 el = earL(ph);
	float earLd = smax(sdEllipsoid(el, EAR_R), -sdEllipsoid(el - EAR_IN_O, EAR_IN_R), 0.03);
	vec3 er = earR1(ph);
	float earR1d = smax(sdEllipsoid(er, EAR_R1_R), -sdEllipsoid(er - EAR_R1_IN_O, EAR_R1_IN_R), 0.03);
	float earR2d = sdEllipsoid(earR2(ph), vec3(0.200, 0.40, 0.105));
	float ears = min(earLd, smin(earR1d, earR2d, 0.16));
	d = smin(d, ears, 0.13);

	// body, arms, paws (world space)
	float body = sdEllipsoid(p - vec3(0.0, -1.42, -0.18), vec3(0.90, 0.86, 0.74));
	d = smin(d, body, 0.34);
	vec3 pawA = pawPos(PAW_TA);
	vec3 pawB = pawPos(PAW_TB);
	float arms = min(sdCapsule(p, vec3(-0.56, -1.05, 0.18), pawA, 0.15), sdCapsule(p, vec3(0.58, -0.98, 0.20), pawB, 0.145));
	d = smin(d, arms, 0.12);
	float paws = min(sdEllipsoid(p - pawA, vec3(0.205, 0.175, 0.19)), sdEllipsoid(p - pawB, vec3(0.195, 0.168, 0.182)));
	d = smin(d, paws, 0.06);

	vec2 res = vec2(d, M_FUR);

	// eyes, nose, tongue
	float eyes = min(sdEllipsoid(eyeLocal(ph, 1.0), EYE_R), sdEllipsoid(eyeLocal(ph, -1.0), EYE_R));
	res = opU(res, vec2(eyes, M_EYE));
	vec3 nq = ph - NOSE_C;
	float nose = sdEllipsoid(nq, vec3(0.088, 0.058, 0.055) * vec3(1.0 + 0.35 * clamp(nq.y / 0.058, -1.0, 1.0), 1.0, 1.0));
	res = opU(res, vec2(nose, M_NOSE));
	float tongue = sdEllipsoid(ph - vec3(0.0, -0.352, 0.905), vec3(0.098, 0.052, 0.075));
	res = opU(res, vec2(tongue, M_TONGUE));
	// mouth interior gets its own id where the cavity is (handled in shading by position)

	// stem + flower
	float stem = sdCapsule(p, STEM_A, FLOWER_C - normalize(FLOWER_N) * 0.05, 0.045);
	if (!gNoFlower) {
		res = opU(res, vec2(stem, M_STEM));
		res = opU(res, flowerMap(p));
	}
	return res;
}

vec3 calcNormal(vec3 p) {
	const vec2 k = vec2(1.0, -1.0);
	const float e = 0.0012;
	return normalize(k.xyy * map(p + k.xyy * e).x + k.yyx * map(p + k.yyx * e).x + k.yxy * map(p + k.yxy * e).x + k.xxx * map(p + k.xxx * e).x);
}

float softShadow(vec3 ro, vec3 rd, float mint, float maxt, float k) {
	float res = 1.0;
	float t = mint;
	float ph = 1e10;
	for (int i = 0; i < 64; i++) {
		float h = map(ro + rd * t).x;
		if (h < 0.0005) return 0.0;
		float y = h * h / (2.0 * ph);
		float d = sqrt(max(h * h - y * y, 0.0));
		res = min(res, k * d / max(0.0, t - y));
		ph = h;
		t += clamp(h, 0.01, 0.25);
		if (t > maxt) break;
	}
	return clamp(res, 0.0, 1.0);
}

float softShadowClassic(vec3 ro, vec3 rd, float mint, float maxt, float k) {
	float res = 1.0;
	float t = mint;
	for (int i = 0; i < 96; i++) {
		float h = map(ro + rd * t).x;
		if (h < 0.0004) return 0.0;
		res = min(res, k * h / t);
		t += clamp(h * 0.7, 0.004, 0.08);
		if (t > maxt) break;
	}
	return smoothstep(0.0, 1.0, clamp(res, 0.0, 1.0));
}

float calcAO(vec3 p, vec3 n) {
	float occ = 0.0;
	float sca = 1.0;
	for (int i = 0; i < 6; i++) {
		float h = 0.015 + 0.09 * float(i);
		float d = map(p + h * n).x;
		occ += (h - d) * sca;
		sca *= 0.82;
	}
	return clamp(1.0 - 1.2 * occ, 0.0, 1.0);
}

// ---------------------------------------------------------------- lighting rig
const vec3 KEY_DIR = vec3(-0.64, 0.58, 0.50);
const vec3 RIM_DIR = vec3(0.72, 0.42, -0.55);
const vec3 RIM2_DIR = vec3(-0.80, 0.30, -0.50);

vec3 keyCol() { return vec3(1.00, 0.90, 0.78) * 2.65; }
vec3 rimCol() { return vec3(1.00, 0.78, 0.48) * 2.4; }
vec3 rim2Col() { return vec3(1.00, 0.70, 0.62) * 0.75; }

vec3 skyAmb(vec3 n) {
	vec3 sky = vec3(0.70, 0.80, 0.95) * 0.34;
	vec3 ground = vec3(1.00, 0.74, 0.58) * 0.46;
	return mix(ground, sky, n.y * 0.5 + 0.5);
}

vec3 envMap(vec3 d) {
	vec3 c = mix(vec3(1.0, 0.72, 0.55) * 0.8, vec3(1.0, 0.95, 0.88) * 1.4, smoothstep(-0.4, 0.8, d.y));
	c += vec3(1.0, 0.85, 0.6) * 9.0 * pow(max(dot(d, normalize(KEY_DIR)), 0.0), 220.0);
	c += vec3(1.0, 0.8, 0.5) * 3.0 * pow(max(dot(d, normalize(RIM_DIR)), 0.0), 40.0);
	c += vec3(1.0, 0.9, 0.95) * 1.5 * pow(max(dot(d, normalize(vec3(0.3, 0.9, 0.3))), 0.0), 18.0);
	return c;
}

// ---------------------------------------------------------------- background
float star4(vec2 p, float s) {
	p = abs(p) / s;
	return sqrt(p.x) + sqrt(p.y) - 1.0;
}

vec3 background(vec2 uv) {
	// uv: 0..1, y up, in final icon space
	vec3 top, bot, glow;
	vec2 gc;
	if (uVariant == 1) {          // rose garden
		top = hex(0xFFC2B4); bot = hex(0xF59A9A); glow = hex(0xFFF1D6); gc = vec2(0.70, 0.62);
	} else if (uVariant == 2) {   // honey meadow
		top = hex(0xFFD98F); bot = hex(0xF7A26B); glow = hex(0xFFF6D2); gc = vec2(0.70, 0.64);
	} else {                      // golden hour (default)
		top = hex(0xFFAE72); bot = hex(0xE85A55); glow = hex(0xFFE9B0); gc = vec2(0.74, 0.66);
	}
	vec3 c = mix(bot, top, smoothstep(0.0, 1.0, uv.y * 0.85 + uv.x * 0.15));
	float r = length((uv - gc) * vec2(1.0, 1.05));
	c = mix(c, glow * 1.25, exp(-r * r * 9.0) * 0.95);
	c += glow * 0.25 * exp(-r * r * 2.2);
	// bokeh
	for (int i = 0; i < 9; i++) {
		float fi = float(i);
		vec2 bp = vec2(fract(sin(fi * 12.9898) * 43758.5453), fract(sin(fi * 78.233) * 12543.1234));
		bp = mix(vec2(0.05, 0.05), vec2(0.95, 0.95), bp);
		float br = mix(0.035, 0.085, fract(fi * 0.618));
		float dd = length(uv - bp) - br;
		float disc = 1.0 - smoothstep(-0.006, 0.006, dd);
		float edge = exp(-abs(dd) * 260.0) * 0.6;
		c = mix(c, c * 1.0 + glow * 0.22, (disc * 0.55 + edge * 0.35) * mix(0.35, 0.9, fract(fi * 0.37)));
	}
	// sparkles
	vec2 sp[3] = vec2[3](vec2(0.86, 0.86), vec2(0.13, 0.60), vec2(0.93, 0.47));
	float ss[3] = float[3](0.050, 0.030, 0.026);
	for (int i = 0; i < 3; i++) {
		float s = star4(uv - sp[i], ss[i]);
		c = mix(c, vec3(1.0, 0.98, 0.92) * 1.6, 1.0 - smoothstep(-0.02, 0.02, s));
		c += vec3(1.0, 0.92, 0.75) * 0.35 * exp(-length(uv - sp[i]) * 40.0 / (ss[i] * 20.0));
	}
	// soft vignette
	float v = length(uv - 0.5);
	c *= mix(1.0, 0.76, smoothstep(0.32, 0.76, v));
	return c;
}

// ---------------------------------------------------------------- shading
float stroke(float d, float w) { return 1.0 - smoothstep(w * 0.6, w, abs(d)); }

float arcDist(vec2 p, vec2 c, float r, float a0, float a1) {
	vec2 q = p - c;
	float a = atan(q.y, q.x);
	if (a >= a0 && a <= a1) return abs(length(q) - r);
	vec2 e0 = c + r * vec2(cos(a0), sin(a0));
	vec2 e1 = c + r * vec2(cos(a1), sin(a1));
	return min(length(p - e0), length(p - e1));
}

vec3 furAlbedo(vec3 p, vec3 ph, inout float rough, inout float isMouth) {
	vec3 mint = hex(0x7DD1AE);
	vec3 light = hex(0xDDF7EA);
	vec3 pink = hex(0xFFB3C8);
	vec3 c = mint;

	// muzzle
	float mz = 1.0 - smoothstep(-0.02, 0.05, sdEllipsoid(ph - MUZZLE_C, MUZZLE_R * 1.03));
	c = mix(c, light, mz * 0.85);
	// belly (body surface only, not the paws in front of it)
	vec3 bq = p - vec3(0.0, -1.55, 0.0);
	float onBody = 1.0 - smoothstep(0.0, 0.05, sdEllipsoid(p - vec3(0.0, -1.42, -0.18), vec3(0.90, 0.86, 0.74)));
	float belly = smoothstep(1.0, 0.75, length(bq.xy / vec2(0.55, 0.62))) * smoothstep(0.1, 0.4, p.z) * onBody;
	c = mix(c, light, belly * 0.9);
	// inner ears
	float inL = sdEllipsoid(earL(ph) - EAR_IN_O, EAR_IN_R * 1.06);
	float inR = sdEllipsoid(earR1(ph) - EAR_R1_IN_O, EAR_R1_IN_R * 1.06);
	float inner = 1.0 - smoothstep(-0.005, 0.02, min(inL, inR));
	c = mix(c, pink, inner);
	// cheeks blush
	vec3 phx = vec3(abs(ph.x), ph.yz);
	float blush = exp(-dot(phx - vec3(0.62, -0.19, 0.70), phx - vec3(0.62, -0.19, 0.70)) / 0.030);
	c = mix(c, hex(0xFF9C86), blush * 0.92);
	// brows
	if (ph.z > 0.4) {
		float bd = min(arcDist(ph.xy, vec2(-0.37, 0.30), 0.15, 0.95, 2.20), arcDist(ph.xy, vec2(0.37, 0.30), 0.15, 0.94, 2.19));
		c = mix(c, hex(0x2D3436), stroke(bd, 0.032));
		// philtrum
		float ph_d = (ph.y < -0.12 && ph.y > LIP_Y) ? abs(ph.x) : 1.0;
		c = mix(c, hex(0x3F3A3E), stroke(ph_d, 0.013));
	}
	// mouth interior
	float mouth = max(sdEllipsoid(ph - MOUTH_C, vec3(0.165, 0.125, 0.15)), ph.y - LIP_Y);
	if (mouth < 0.012 && ph.z > 0.7) {
		isMouth = 1.0;
		c = hex(0x8F4458);
		rough = 0.5;
	}
	// paw toe creases (two short lines on the front of each paw, near the bottom)
	for (int i = 0; i < 2; i++) {
		vec3 pq = p - pawPos(i == 0 ? PAW_TA : PAW_TB);
		if (pq.z > 0.06 && pq.y < -0.03 && pq.y > -0.17) {
			float tl = min(abs(pq.x - 0.055), abs(pq.x + 0.055));
			c = mix(c, hex(0x5E9C8A), stroke(tl, 0.016) * smoothstep(-0.03, -0.07, pq.y));
		}
	}
	return c;
}

vec3 shade(vec3 ro, vec3 rd, float t, float mat) {
	vec3 p = ro + rd * t;
	vec3 n = calcNormal(p);
	vec3 v = -rd;
	vec3 ph = toHead(p);
	float ndv = clamp(dot(n, v), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 5.0);

	vec3 L = normalize(KEY_DIR);
	vec3 R = normalize(RIM_DIR);
	vec3 R2 = normalize(RIM2_DIR);
	float ao = calcAO(p, n);

	if (mat == M_PETAL || mat == M_GEM) {
		vec3 q = transpose(flowerBasis()) * (p - FLOWER_C);
		float rr = clamp(length(q.xy) / 0.46, 0.0, 1.0);
		vec3 deep = hex(0xC8245C);
		vec3 mid = hex(0xEC5A8C);
		vec3 pale = hex(0xFFA8C2);
		vec3 base = mat == M_GEM ? hex(0xF0457A) : mix(mix(deep, mid, smoothstep(0.1, 0.45, rr)), pale, smoothstep(0.45, 0.95, rr));
		float dif = clamp(dot(n, L), 0.0, 1.0);
		float sh = softShadowClassic(p + n * 0.012, L, 0.03, 4.0, 14.0);
		vec3 col = base * (skyAmb(n) * 0.65 * ao + keyCol() * dif * sh * 0.40);
		// inner glow (light scattered inside the crystal), stronger toward the heart
		float glow = mat == M_GEM ? 1.5 : mix(0.95, 0.30, rr);
		col += base * glow * vec3(1.0, 0.82, 0.86);
		vec3 refl = envMap(reflect(rd, n));
		float f = mix(0.06, 1.0, fres);
		col += refl * f * 0.85 * (0.55 + 0.45 * sh);
		// bright facet edges (normal changes sharply across an edge)
		vec3 tA = normalize(cross(n, abs(n.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
		vec3 tB = cross(n, tA);
		float e1 = 1.0 - dot(n, calcNormal(p + tA * 0.0045));
		float e2 = 1.0 - dot(n, calcNormal(p + tB * 0.0045));
		float e3 = 1.0 - dot(n, calcNormal(p - tA * 0.0045));
		float e4 = 1.0 - dot(n, calcNormal(p - tB * 0.0045));
		float edgeF = smoothstep(0.02, 0.16, max(max(e1, e2), max(e3, e4)));
		col += vec3(1.0, 0.94, 0.97) * edgeF * (0.30 + 0.45 * fres) * (0.5 + 0.5 * sh);
		// facet glints
		vec3 h = normalize(L + v);
		col += vec3(1.0, 0.95, 0.9) * pow(clamp(dot(n, h), 0.0, 1.0), 160.0) * 6.0 * sh;
		col += vec3(1.0, 0.9, 0.8) * pow(clamp(dot(n, normalize(R + v)), 0.0, 1.0), 120.0) * 2.5;
		col += rimCol() * pow(1.0 - ndv, 2.0) * clamp(dot(n, R) + 0.2, 0.0, 1.0) * 0.6;
		return col;
	}

	if (mat == M_FUR) {
		// plush micro texture: tiny bumps in the normal (no geometry change)
		vec3 fp = p * 46.0;
		vec3 gn = vec3(vnoise(fp + 1.3) - 0.5, vnoise(fp + 7.1) - 0.5, vnoise(fp + 4.7) - 0.5);
		n = normalize(n + gn * 0.028);
		ndv = clamp(dot(n, v), 0.0, 1.0);
		fres = pow(1.0 - ndv, 5.0);
	}
	vec3 albedo;
	float rough = 0.75;
	float wrap = 0.0;
	float sheen = 0.0;
	float specAmt = 0.04;
	float isMouth = 0.0;
	if (mat == M_FUR) {
		albedo = furAlbedo(p, ph, rough, isMouth);
		wrap = isMouth > 0.5 ? 0.0 : 0.38;
		sheen = isMouth > 0.5 ? 0.0 : 0.30;
		specAmt = isMouth > 0.5 ? 0.06 : 0.025;
	} else if (mat == M_EYE) {
		vec3 e = eyeLocal(ph, sign(ph.x));
		float lower = smoothstep(0.00, -0.15, e.y);
		albedo = mix(hex(0x1F2B2B), hex(0x2E7564), lower * 0.85);
		rough = 0.08;
		specAmt = 0.06;
	} else if (mat == M_NOSE) {
		albedo = hex(0xF07AA0);
		rough = 0.25;
		specAmt = 0.05;
		wrap = 0.2;
	} else if (mat == M_TONGUE) {
		albedo = hex(0xFF8FA0);
		rough = 0.35;
		wrap = 0.3;
	} else if (mat == M_LEAF) {
		albedo = hex(0x7FCF9A);
		rough = 0.45;
		wrap = 0.3;
		sheen = 0.1;
	} else { // stem
		albedo = hex(0x6FA39C);
		rough = 0.4;
		wrap = 0.2;
	}

	float sh = softShadow(p + n * 0.008, L, 0.015, 5.0, mat == M_FUR ? 5.0 : 9.0);
	if (mat == M_FUR) { sh = mix(0.30, 1.0, sh); ao = mix(0.45, 1.0, ao); }
	float ndl = dot(n, L);
	float dif = clamp((ndl + wrap) / (1.0 + wrap), 0.0, 1.0);
	// warm light bleeding at the terminator (soft plush / subsurface look)
	float term = smoothstep(-0.35, 0.10, ndl) * (1.0 - smoothstep(0.10, 0.55, ndl));
	vec3 sss = vec3(1.0, 0.42, 0.30) * term * 0.22 * (mat == M_FUR ? 1.0 : 0.4);

	// shadows stay soft and a little rosy instead of grey
	vec3 shTint = mix(vec3(0.30, 0.52, 0.64), vec3(1.0), sh);
	vec3 col = albedo * keyCol() * dif * shTint;
	col += albedo * skyAmb(n) * ao;
	col += albedo * sss * keyCol() * mix(0.5, 1.0, sh);
	// bounce from the warm background below / behind
	col += albedo * vec3(1.0, 0.62, 0.45) * 0.45 * clamp(-n.y * 0.6 + 0.4, 0.0, 1.0) * ao;

	// rim lights (back light from the glowing sky)
	float rimT = pow(1.0 - ndv, 2.2);
	col += rimCol() * rimT * clamp(dot(n, R) + 0.35, 0.0, 1.0) * (isMouth > 0.5 ? 0.0 : 0.85) * mix(vec3(1.0), albedo * 1.6, 0.45);
	col += rim2Col() * rimT * clamp(dot(n, R2) + 0.2, 0.0, 1.0) * 0.6 * mix(vec3(1.0), albedo, 0.4) * (isMouth > 0.5 ? 0.0 : 1.0);
	// back light shining through the thin ears (pink glow)
	if (mat == M_FUR) {
		float earMask = smoothstep(0.80, 1.05, ph.y);
		float thru = pow(clamp(dot(v, -R) * 0.5 + 0.5, 0.0, 1.0), 2.0);
		col += vec3(1.0, 0.50, 0.50) * rimCol() * earMask * thru * 0.30 * (0.4 + 0.6 * pow(1.0 - ndv, 1.5));
	}
	// velvet sheen
	col += vec3(1.0, 0.95, 0.88) * sheen * pow(1.0 - ndv, 3.5) * (0.4 + 0.6 * sh);

	// specular
	vec3 h = normalize(L + v);
	float shin = mix(600.0, 18.0, rough);
	float spec = pow(clamp(dot(n, h), 0.0, 1.0), shin) * (shin + 8.0) / 25.0;
	vec3 F = vec3(specAmt) + (1.0 - specAmt) * fres;
	col += keyCol() * spec * F * sh * (mat == M_FUR ? 0.35 : 1.0);
	if (mat == M_EYE || mat == M_NOSE || mat == M_TONGUE) {
		col += envMap(reflect(rd, n)) * F * (mat == M_EYE ? 0.55 : 0.25);
	}

	// painted sparkle highlights in the eyes (Pip's star eyes)
	if (mat == M_EYE) {
		vec3 e = eyeLocal(ph, sign(ph.x));
		vec2 s2 = e.xy;
		float star = star4(s2 - vec2(-0.050, 0.070), 0.085);
		float dot1 = length(s2 - vec2(0.060, -0.055)) - 0.030;
		float dot2 = length(s2 - vec2(0.098, -0.010)) - 0.017;
		float m = 1.0 - smoothstep(-0.03, 0.03, star);
		m = max(m, 1.0 - smoothstep(-0.004, 0.004, dot1));
		m = max(m, (1.0 - smoothstep(-0.004, 0.004, dot2)) * 0.9);
		col = mix(col, vec3(1.0, 0.99, 0.96) * 2.2, m * step(0.02, e.z));
	}
	return col;
}

// Drop shadow offset in tan-space (store framing: 0.045 / 0.060 of the half frame).
const vec2 SHADOW_OFF = vec2(-0.045, 0.060) * 0.208 * 0.86;

// Sphere-bounded march. t < 0 on a miss; minH = closest distance to the character along the ray.
void march(vec3 ro, vec3 rd, out float t, out float mat, out float minH) {
	t = -1.0;
	mat = 0.0;
	minH = 1e9;
	vec3 bc = vec3(0.3, 0.35, 0.2);
	float br = 3.4;
	vec3 oc = ro - bc;
	float b = dot(oc, rd);
	float c = dot(oc, oc) - br * br;
	float disc = b * b - c;
	if (disc <= 0.0) return;
	float t0 = max(-b - sqrt(disc), 0.0);
	float t1 = -b + sqrt(disc);
	float tt = t0;
	for (int i = 0; i < 360; i++) {
		vec2 h = map(ro + rd * tt);
		minH = min(minH, h.x);
		if (h.x < 0.00025 * tt) { t = tt; mat = h.y; return; }
		tt += h.x * 0.62;
		if (tt > t1) return;
	}
}

// ---------------------------------------------------------------- camera / main
void main() {
	vec2 jitter = vec2(hash12(vec2(float(uFrame), 1.7)), hash12(vec2(float(uFrame), 9.3))) - 0.5;
	vec2 frag = gl_FragCoord.xy + jitter;
	vec2 uv = frag / uRes;              // 0..1, y up
	vec2 sp = (2.0 * frag - uRes) / uRes.y;

	vec3 target = vec3(0.28 + uShift.x, 0.47 + uShift.y, 0.15);
	vec3 ro = target + vec3(0.55, 0.65, 7.8);
	vec3 fw = normalize(target - ro);
	vec3 rt = normalize(cross(fw, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(rt, fw);
	float fov = 0.208 * uZoom;           // tan(half fov)
	vec3 rd = normalize(fw + fov * (sp.x * rt + sp.y * up));

	// icon-space uv for the background (independent of zoom so the adaptive bg matches)
	vec2 bgUv = (uv - 0.5) * uZoom + 0.5;

	if (uMode == 2) gNoFlower = true;
	if (uMode == 3) {
		// adaptive background layer: background + Pip's soft drop shadow, no Pip
		vec3 bg = background(bgUv);
		vec3 rd2 = normalize(fw + (fov * sp.x + SHADOW_OFF.x) * rt + (fov * sp.y + SHADOW_OFF.y) * up);
		float t2, m2, h2;
		march(ro, rd2, t2, m2, h2);
		float shadow = t2 > 0.0 ? 1.0 : exp(-max(h2, 0.0) * 9.0);
		bg = mix(bg, bg * vec3(0.80, 0.52, 0.48), 0.42 * shadow);
		fragColor = vec4(bg, 1.0);
		return;
	}

	float t = -1.0;
	float mat = 0.0;
	float minH = 1e9;
	march(ro, rd, t, mat, minH);

	if (uMode == 2) {
		// mono mask: silhouette with the face features cut out
		float a = 0.0;
		if (t > 0.0) {
			a = 1.0;
			vec3 p = ro + rd * t;
			vec3 ph = toHead(p);
			if (mat == M_EYE || mat == M_NOSE || mat == M_TONGUE) a = 0.0;
			if (mat == M_FUR) {
				float mouth = max(sdEllipsoid(ph - MOUTH_C, vec3(0.165, 0.125, 0.15)), ph.y - LIP_Y);
				if (mouth < 0.012 && ph.z > 0.7) a = 0.0;
			}
			if (mat == M_GEM) a = 0.0;
		}
		fragColor = vec4(vec3(a), a);
		return;
	}

	if (t < 0.0) {
		if (uMode == 1) { fragColor = vec4(0.0); return; }
		vec3 bg = background(bgUv);
		vec3 rd2 = normalize(fw + (fov * sp.x + SHADOW_OFF.x) * rt + (fov * sp.y + SHADOW_OFF.y) * up);
		float t2, m2, h2;
		march(ro, rd2, t2, m2, h2);
		float shadow = t2 > 0.0 ? 1.0 : exp(-max(h2, 0.0) * 9.0);
		bg = mix(bg, bg * vec3(0.80, 0.52, 0.48), 0.42 * shadow);
		// thin warm glow hugging the silhouette (back light spilling around the edges)
		bg += vec3(1.0, 0.86, 0.62) * 0.07 * exp(-max(minH, 0.0) * 40.0);
		float ring = 1.0 - smoothstep(0.018, 0.034, max(minH, 0.0));
		bg = mix(bg, hex(0x6E3A44), ring * uContour * 0.85);
		fragColor = vec4(bg, 1.0);
		return;
	}
	vec3 col = shade(ro, rd, t, mat);
	fragColor = vec4(col, 1.0);
}

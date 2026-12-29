// Njihanje cvijeta u shaderu (PartMotion.sway_material, fps-budzet-godot § 9 pravilo 2): umjesto
// `rotation` na TextureRect iz _process (greske-katalog #96, +0,5 ms main u Journalu).
// Isto kao polje (UiSeasons.SWAY_*): ±3°, period base_sec + (i % 5) · step_sec, sinus, pivot = dno-sredina.
// Sprite2D mora imati centered = false (vrh teksture u (0, 0)), bez regiona.
// Faza: `phase` ≥ 0 (dva cvijeta na istom x — PartMotion daje materijal po fazi), inače iz x položaja
// čvora (MODEL_MATRIX; vertikalni skrol ne mijenja fazu).
// `still` = 1: Reduce motion — cvijet stoji uspravno, petlje nema.
shader_type canvas_item;

uniform float deg = 3.0;
uniform float base_sec = 3.0;
uniform float step_sec = 0.5;
uniform float still = 0.0;
uniform float phase = -1.0;

void vertex() {
	float ph = phase >= 0.0 ? fract(phase) : fract(MODEL_MATRIX[3].x * 0.0137);
	float period = base_sec + floor(ph * 5.0) * step_sec;
	float a = still > 0.5 ? 0.0 : radians(deg) * sin(TAU * (TIME / period + ph));
	vec2 tex_size = vec2(1.0) / TEXTURE_PIXEL_SIZE;
	vec2 piv = vec2(tex_size.x * 0.5, tex_size.y);
	vec2 v = VERTEX - piv;
	VERTEX = piv + vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
}

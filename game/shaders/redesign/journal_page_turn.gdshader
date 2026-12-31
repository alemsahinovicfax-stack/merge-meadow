shader_type canvas_item;
// Okret stranice Journala (U4, spec § 3.5, FPS pravilo 8): BEZ SubViewporta. Stranica koja se okreće
// je pravi čvor sa scale.x oko hrpta; ovaj ColorRect preko knjige crta samo sjene:
//   · tamna traka uz desnu ivicu lista koji se okreće (18 px, najjača u sredini okreta),
//   · meka sjena desno od ivice (box-shadow 6 px 0 14 px),
//   · sjena na stranici ispod (gradijent 0,32 → 0,12, alpha `shade`).
// `fold` = desna ivica lista u UV.x (0…1). Jedan draw, samo dok traje okret (inače visible = false).

uniform float fold : hint_range(0.0, 1.0) = 1.0;
uniform float edge_alpha = 0.0;
uniform float shade = 0.0;
uniform float edge_w = 0.017;
uniform float drop_w = 0.035;
uniform vec4 ink : source_color = vec4(0.102, 0.102, 0.078, 1.0);

void fragment() {
	float x = UV.x;
	float a = 0.0;
	if (x < fold) {
		float t = clamp((x - (fold - edge_w)) / edge_w, 0.0, 1.0);
		a = t * t * 0.28 * edge_alpha;
	} else {
		a = mix(0.32, 0.12, x) * shade;
		float live = step(0.002, fold) * step(fold, 0.998);
		float d = clamp(1.0 - (x - fold) / drop_w, 0.0, 1.0);
		a = max(a, d * d * 0.18 * live);
	}
	COLOR = vec4(ink.rgb, a);
}

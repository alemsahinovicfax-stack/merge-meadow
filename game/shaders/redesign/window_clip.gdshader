shader_type canvas_item;

// U1 · Shop › Seasons pop-up: crtež se vidi samo u prozoru (zaobljen pravougaonik, lokalni px čvora).
// GL Compat na laptopu ne reže (katalog #24), pa pop-up koji raste iz kartice ne crta livadu
// ponovo u svakom frejmu: livada je nacrtana jednom u punoj veličini, a prozor raste (samo uniformi).
// `fade` = alfa sloja (pretapanje preko kartice na početku rasta).

uniform vec4 win = vec4(0.0, 0.0, 100000.0, 100000.0);
uniform float radius = 0.0;
uniform float fade = 1.0;

varying vec2 local_px;

void vertex() {
	local_px = VERTEX;
}

void fragment() {
	vec2 half_size = win.zw * 0.5;
	vec2 q = abs(local_px - (win.xy + half_size)) - half_size + vec2(radius);
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
	COLOR.a *= clamp(0.5 - d, 0.0, 1.0) * fade;
}

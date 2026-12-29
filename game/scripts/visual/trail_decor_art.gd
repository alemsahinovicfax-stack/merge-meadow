class_name TrailDecorArt
extends RefCounted

## Build 24 (kozmetika 3): crtanje ukrasa pored staze (slot Trail) — osnova + najviše JEDAN
## pokretni dio iz trail_decor.json (docs/06-production/build-23/kozmetika-paket-3.md § 5).
## Isto crtanje koriste run (RunTrailDecor) i pregled (ItemPreview, vrsta "trail").
## Pokretni dio ima isti viewBox kao osnova: crta se na isto mjesto, a okreće / skalira /
## naginje oko `part_pivot` (px viewBoxa). Mirna poza (Reduce motion) = poza u fajlu:
## ugao 0, bez nagiba, odsjaj ugašen.

const ANIMS: Array[String] = ["none", "sway", "spin", "flutter", "glint"]
## Najveći okvir ukrasa u bazi 1080 × 1920 (stopa dolje u sredini).
const MAX_SIZE := Vector2(150.0, 220.0)
## Tap na pregled pusti pokret jednom, najviše ovoliko (kao potpis skina).
const TAP_SEC := 1.5
## Odsjaj (glint) traje ovoliko od svakog perioda; ostatak perioda je ugašen.
const GLINT_SEC := 0.6


## [osnova, dio] — dio je null kad ukras nema pokretni dio. Prazno = ukras se ne crta
## (nepoznat ključ ili asset nije uvezen: load() bez .import vraća null).
static func load_textures(def: Dictionary) -> Array:
	if def.is_empty():
		return []
	var base := _load(str(def.get("base", "")))
	if base == null:
		return []
	return [base, _load(str(def.get("part", "")))]


static func _load(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func size_of(def: Dictionary) -> Vector2:
	var s: Array = def.get("size", [MAX_SIZE.x, MAX_SIZE.y])
	return Vector2(float(s[0]), float(s[1])) if s.size() >= 2 else MAX_SIZE


static func foot_of(def: Dictionary) -> Vector2:
	var sz := size_of(def)
	var f: Array = def.get("foot", [sz.x * 0.5, sz.y])
	return Vector2(float(f[0]), float(f[1])) if f.size() >= 2 else Vector2(sz.x * 0.5, sz.y)


static func anim_of(def: Dictionary) -> String:
	var a := str(def.get("anim", "none"))
	return a if ANIMS.has(a) else "none"


## Ukras se pomjera (i run ga crta iznova svaki frejm) samo kad ima pokretni dio.
static func is_animated(def: Dictionary) -> bool:
	return anim_of(def) != "none" and not str(def.get("part", "")).is_empty()


## Pokret dijela u px viewBoxa (oko part_pivot). `t` = vrijeme petlje u runu; `tap` = jedno
## puštanje na tap u pregledu (t od 0 do TAP_SEC, na kraju se vrati u mirnu pozu).
static func part_xform(def: Dictionary, t: float, still: bool, tap: bool = false) -> Transform2D:
	if still or not is_animated(def):
		return Transform2D.IDENTITY
	var period := maxf(0.2, float(def.get("period", 2.0)))
	var amp := deg_to_rad(float(def.get("amp", 0.0)))
	var fade := clampf(1.0 - t / TAP_SEC, 0.0, 1.0) if tap else 1.0
	var m := Transform2D.IDENTITY
	match anim_of(def):
		"sway":
			m = Transform2D(amp * sin(TAU * t / period) * fade, Vector2.ZERO)
		"spin":
			# Run: krug u `period`; tap: pola kruga s ublažavanjem (krila su simetrična).
			var a: float = TAU * fposmod(t, period) / period
			if tap:
				a = PI * smoothstep(0.0, 1.0, clampf(t / TAP_SEC, 0.0, 1.0))
			m = Transform2D(a, Vector2.ZERO)
		"flutter":
			# Zastavice vise s konopca: donji krajevi idu lijevo-desno (nagib oko visine pivota).
			var k := tan(amp * sin(TAU * t / period) * fade)
			m = Transform2D(Vector2(1.0, 0.0), Vector2(k, 1.0), Vector2.ZERO)
		"glint":
			var s := glint_scale(def, t, tap)
			m = Transform2D(0.0, Vector2(s, s), 0.0, Vector2.ZERO)
	var pv := pivot_of(def)
	return Transform2D(0.0, pv) * m * Transform2D(0.0, -pv)


## Odsjaj: 0 → 1 → 0 u GLINT_SEC na početku svakog perioda (tap: jednom).
static func glint_scale(def: Dictionary, t: float, tap: bool = false) -> float:
	var period := maxf(GLINT_SEC, float(def.get("period", 2.0)))
	var ph := t if tap else fposmod(t, period)
	var dur := float(def.get("glint_sec", GLINT_SEC))
	return sin(PI * ph / dur) if ph < dur else 0.0


static func pivot_of(def: Dictionary) -> Vector2:
	var pv: Array = def.get("part_pivot", [])
	if pv.size() >= 2:
		return Vector2(float(pv[0]), float(pv[1]))
	return foot_of(def)


## Je li pokretni dio vidljiv (odsjaj je ugašen u mirnoj pozi i između bljeskova).
static func part_visible(def: Dictionary, t: float, still: bool, tap: bool = false) -> bool:
	if anim_of(def) != "glint":
		return true
	return not still and glint_scale(def, t, tap) > 0.01


## Crta ukras u `box` (cijeli viewBox, već skaliran). `xf` = part_xform; transform crtanja
## se na kraju vraća na IDENTITY.
static func draw(ci: CanvasItem, def: Dictionary, tex: Array, box: Rect2, xf: Transform2D, part_on: bool) -> void:
	if tex.is_empty() or tex[0] == null:
		return
	ci.draw_texture_rect(tex[0] as Texture2D, box, false)
	var part := tex[1] as Texture2D if tex.size() > 1 else null
	if part == null or not part_on:
		return
	var sz := size_of(def)
	var k := box.size.x / maxf(1.0, sz.x)
	ci.draw_set_transform_matrix(Transform2D(0.0, Vector2(k, box.size.y / maxf(1.0, sz.y)), 0.0, box.position) * xf)
	ci.draw_texture_rect(part, Rect2(Vector2.ZERO, sz), false)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

class_name UiPalette
extends RefCounted

## Pastel UI paleta — docs/04-experience/art-direction.md

const MINT := Color("#A8E6CF")
const LAVENDER := Color("#D4A5FF")
const PEACH := Color("#FFB88C")
const GOLD := Color("#E8C44A")
const GOLD_INK := Color("#1A1A14")
const WARM_WHITE := Color("#FFF8F0")
const OUTLINE := Color("#2D3436")
const PRICE_BG := Color("#FFE8B8")
const UI_TEXT := Color("#4A4A4A")
const ICON_MODULATE := Color("#2D3436")

const PEACH_EDGE := Color("#E8A374")

const CORNER_RADIUS := 12
const CORNER_RADIUS_PANEL := 20
## "cta" — veliko akciono dugme (Arena Done, Back to Camp): radius 26, peach rub, tvrda sjena.
const CORNER_RADIUS_CTA := 26

## Pastel rarity chip/row backgrounds (Bug-030).
const RARITY_BG_1 := Color("#B8D4F0")
const RARITY_BG_2 := Color("#DCC2FB")
## FIX-TEL-8d: zlatna (bila je krem #FFE8B8 = PRICE_BG, pa se nije čitala kao „zlatna“).
const RARITY_BG_3 := Color("#FFDB80")
const RARITY_BG_LOCKED := Color("#E4E4E0")


## FIX-TEL-8d · raritet SAMO bojom (bez zvjezdica): plava 1, ljubičasta 2, zlatna 3. Ovo je
## jedini izvor — svaki okvir / podloga / prsten sjemena ili cvijeta pita UiPalette.
## Zlatna se NE koristi za tier (★3 / kristal / „Flowers“) niti za cijenu, samo za raritet 3.
## EDGE = rub podloge, DEEP = jača boja (prsten na tamnoj podlozi, tačka, tekst).
const RARITY_EDGE_1 := Color("#7FA8D4")
const RARITY_EDGE_2 := Color("#A983D8")
const RARITY_EDGE_3 := Color("#D9A73A")
const RARITY_DEEP_1 := Color("#3F86D1")
const RARITY_DEEP_2 := Color("#8A56D6")
const RARITY_DEEP_3 := Color("#E0A21C")
const RARITY_EDGE_LOCKED := Color("#B6B6B2")
## Engleski nazivi (tooltip / pristupačnost) — na ekranu boja nosi značenje.
const RARITY_NAMES := ["Common", "Rare", "Epic"]


static func rarity_edge_color(rarity: int, locked: bool = false) -> Color:
	if locked:
		return RARITY_EDGE_LOCKED
	match clampi(rarity, 1, 3):
		2:
			return RARITY_EDGE_2
		3:
			return RARITY_EDGE_3
		_:
			return RARITY_EDGE_1


static func rarity_deep_color(rarity: int) -> Color:
	match clampi(rarity, 1, 3):
		2:
			return RARITY_DEEP_2
		3:
			return RARITY_DEEP_3
		_:
			return RARITY_DEEP_1


## Neutralni okvir za TIER (kristal / ★3 / „Flowers“ / tier slotovi): tier se nikad ne boji.
const TIER_FRAME_BG := Color("#FFF8F0")
const TIER_FRAME_EDGE := Color("#CBC2B6")


## Okvir / disk iza ilustracije sjemena ili cvijeta: podloga = boja rariteta.
## `ink` → tamni rub #2D3436 (naljepnica), inače rub rariteta.
static func rarity_frame_style(rarity: int, radius: int, border: int = 4, ink: bool = false, locked: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = rarity_bg_color(rarity, locked)
	s.border_color = OUTLINE if ink else rarity_edge_color(rarity, locked)
	s.set_border_width_all(border)
	s.set_corner_radius_all(radius)
	s.corner_detail = 12
	s.anti_aliasing = true
	return s


static func rarity_name(rarity: int) -> String:
	return str(RARITY_NAMES[clampi(rarity, 1, 3) - 1])


static func rarity_bg_color(rarity: int, locked: bool = false) -> Color:
	if locked:
		return RARITY_BG_LOCKED
	match clampi(rarity, 1, 3):
		2:
			return RARITY_BG_2
		3:
			return RARITY_BG_3
		_:
			return RARITY_BG_1


static func rarity_bg_style(rarity: int, locked: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = rarity_bg_color(rarity, locked)
	style.set_corner_radius_all(26)
	style.set_border_width_all(3)
	style.border_color = Color(OUTLINE.r, OUTLINE.g, OUTLINE.b, 0.14)
	style.content_margin_left = 22.0
	style.content_margin_top = 20.0
	style.content_margin_right = 22.0
	style.content_margin_bottom = 20.0
	style.shadow_color = Color(OUTLINE.r, OUTLINE.g, OUTLINE.b, 0.10)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 4)
	return style


static func button_style(variant: String, state: String) -> StyleBoxFlat:
	var bg := MINT
	match variant:
		"primary":
			bg = PEACH if state == "normal" else PEACH.lightened(0.07) if state == "hover" else PEACH.darkened(0.07)
		"accent":
			bg = LAVENDER if state == "normal" else LAVENDER.lightened(0.05) if state == "hover" else LAVENDER.darkened(0.05)
		"subtle":
			bg = WARM_WHITE if state == "normal" else Color("#FFFDF9") if state == "hover" else Color("#F5EDE0")
		"gold":
			bg = GOLD if state == "normal" else GOLD.lightened(0.06) if state == "hover" else GOLD.darkened(0.07)
		"price":
			bg = PRICE_BG if state == "normal" else PRICE_BG.lightened(0.05) if state == "hover" else PRICE_BG.darkened(0.06)
		"cta":
			bg = PEACH if state == "normal" else PEACH.lightened(0.05) if state == "hover" else PEACH_EDGE
		_:
			bg = MINT if state == "normal" else MINT.lightened(0.05) if state == "hover" else MINT.darkened(0.06)

	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(CORNER_RADIUS)
	style.set_border_width_all(2)
	var border_a := 0.25 if variant == "gold" else 0.14
	style.border_color = Color(OUTLINE.r, OUTLINE.g, OUTLINE.b, border_a)
	if variant == "subtle":
		style.content_margin_left = 10.0
		style.content_margin_top = 10.0
		style.content_margin_right = 10.0
		style.content_margin_bottom = 10.0
	else:
		style.content_margin_left = 16.0
		style.content_margin_top = 12.0
		style.content_margin_right = 16.0
		style.content_margin_bottom = 12.0
	if variant == "cta":
		style.set_corner_radius_all(CORNER_RADIUS_CTA)
		style.set_border_width_all(3)
		style.border_color = PEACH_EDGE
		style.shadow_color = Color(0.059, 0.078, 0.071, 0.4)
		style.shadow_size = 1
		style.shadow_offset = Vector2(0, 6)
	return style


static func panel_style(tint: String = "warm") -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(CORNER_RADIUS_PANEL)
	style.set_border_width_all(2)
	style.border_color = Color(OUTLINE.r, OUTLINE.g, OUTLINE.b, 0.12)
	style.content_margin_left = 32.0
	style.content_margin_top = 32.0
	style.content_margin_right = 32.0
	style.content_margin_bottom = 32.0
	match tint:
		"mint":
			style.bg_color = Color(MINT.r, MINT.g, MINT.b, 0.9)
		_:
			style.bg_color = Color(WARM_WHITE.r, WARM_WHITE.g, WARM_WHITE.b, 0.95)
	return style


# --- Build 24 · K10: znak rijetkosti (oblik uz boju) ----------------------------------------------

## Settings → Gameplay „Rarity shapes“ (po defaultu uključeno). Statična varijabla, ne GameState:
## UiPalette koriste i `-s` skripte bez autoloada (greske-katalog #108). UiSettings.apply je postavlja.
static var rarity_shapes: bool = true
## Smoke / testovi: kad je true, svaki nacrtan znak se upiše u `rarity_marks_drawn` (id čvora → rijetkost).
static var rarity_mark_probe: bool = false
static var rarity_marks_drawn: Dictionary = {}
const RARITY_MARK_GROUP := "rarity_mark"
## Veličine (dizajn-sljedeci-talas § 8.10): čipovi, redovi i popupi 30, male pločice 24. (40 iz plana
## je otpao: disk čipa nagrade je 92 px, znak 40 bi pokrio crtež.)
const RARITY_MARK_SIZE := 30.0
const RARITY_MARK_SMALL := 24.0
## Gornji lijevi ugao okvira, uvučeno 10 px; obrub 3 px krem.
const RARITY_MARK_INSET := 10.0
const RARITY_MARK_BORDER := 3.0
const RARITY_MARK_EDGE := Color("#FFF8F0")
## Meka ivica (px): prelaz ispuna → krem i krem → providno, u istom meshu (bez posebnih AA linija).
const RARITY_MARK_AA := 1.2
## Gotovi meshevi znaka po (rijetkost, veličina): tačke oko (0, 0), boje vrhova, trouglovi.
static var _mark_meshes: Dictionary = {}


## Obris znaka, normalizovan: centar (0, 0), „prečnik“ 1 (stane u kvadrat 1 × 1).
## 1 Common = tačka (krug, 24 tačke), 2 Rare = romb (4), 3 Epic = kristal (šesterougao, 6).
static func rarity_mark_points(rarity: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match clampi(rarity, 1, 3):
		2:
			pts = PackedVector2Array([Vector2(0, -0.5), Vector2(0.5, 0), Vector2(0, 0.5), Vector2(-0.5, 0)])
		3:
			# Šiljak gore i dolje (kristal), širina 0,866 — ne liči na krug ni na romb.
			for i in 6:
				var a := -PI * 0.5 + TAU * float(i) / 6.0
				pts.append(Vector2(cos(a), sin(a)) * 0.5)
		_:
			for i in 24:
				var a := TAU * float(i) / 24.0
				pts.append(Vector2(cos(a), sin(a)) * 0.5)
	return pts


## Veličina obrisa kad se svaka ivica pravilnog poligona pomjeri za `d` px (d < 0 = unutra):
## apotema raste za d, pa „prečnik“ za 2d / cos(π / n).
static func _mark_side_at(rarity: int, side: float, d: float) -> float:
	var c := 0.9914449   # krug (24 tačke): cos(π / 24)
	match clampi(rarity, 1, 3):
		2:
			c = 0.7071068  # romb: cos 45°
		3:
			c = 0.8660254  # šesterougao: cos 30°
	return maxf(0.0, side + 2.0 * d / c)


## Mesh znaka oko (0, 0): [tačke, boje, trouglovi]. Prstenovi od centra: ispuna (DEEP) → 1,2 px prelaz
## u krem → krem obrub → 1,2 px u providno (meka ivica), pa faseta za Epic. Jedna komanda crtanja
## umjesto pet (2 poligona + 2 AA linije + faseta) — FPS A/B u rijetkost-oblik § 5.
static func rarity_mark_mesh(rarity: int, side: float) -> Array:
	var r := clampi(rarity, 1, 3)
	var key := "%d:%.2f" % [r, side]
	if _mark_meshes.has(key):
		return _mark_meshes[key]
	var unit := rarity_mark_points(r)
	var n := unit.size()
	var fill := rarity_deep_color(r)
	var clear := Color(RARITY_MARK_EDGE, 0.0)
	var half := RARITY_MARK_AA * 0.5
	var rings := [
		[_mark_side_at(r, side, -RARITY_MARK_BORDER - half), fill],
		[_mark_side_at(r, side, -RARITY_MARK_BORDER + half), RARITY_MARK_EDGE],
		[_mark_side_at(r, side, -half), RARITY_MARK_EDGE],
		[_mark_side_at(r, side, half), clear],
	]
	var pts := PackedVector2Array([Vector2.ZERO])
	var cols := PackedColorArray([fill])
	for ring in rings:
		for p in unit:
			pts.append(p * float(ring[0]))
			cols.append(ring[1])
	var idx := PackedInt32Array()
	for i in n:   # ispuna: lepeza iz centra
		idx.append_array([0, 1 + i, 1 + (i + 1) % n])
	for k in rings.size() - 1:   # trake između susjednih prstenova
		var a := 1 + k * n
		var b := a + n
		for i in n:
			var j := (i + 1) % n
			idx.append_array([a + i, b + i, b + j, a + i, b + j, a + j])
	if r == 3:
		# Faseta: svjetliji gornji lijevi klin (vrh, gornji lijevi ugao, centar) — kristal iz igre.
		var facet := fill.lerp(Color.WHITE, 0.45)
		var base := pts.size()
		pts.append_array(PackedVector2Array([pts[1], pts[6], Vector2.ZERO]))
		cols.append_array(PackedColorArray([facet, facet, facet]))
		idx.append_array([base, base + 1, base + 2])
	var mesh := [pts, cols, idx]
	_mark_meshes[key] = mesh
	return mesh


## JEDINA funkcija koja crta znak rijetkosti (CanvasItem `ci` u svom _draw). Vraća true kad je nacrtan;
## prekidač isključen → ništa (false). Bez tekstura: jedan mesh s bojama vrhova (rarity_mark_mesh).
static func draw_rarity_mark(ci: CanvasItem, center: Vector2, rarity: int, side: float = RARITY_MARK_SIZE) -> bool:
	if not rarity_shapes or ci == null or side <= 0.0:
		return false
	var r := clampi(rarity, 1, 3)
	var mesh := rarity_mark_mesh(r, side)
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), mesh[2], Transform2D(0.0, center) * (mesh[0] as PackedVector2Array), mesh[1])
	if rarity_mark_probe:
		rarity_marks_drawn[ci.get_instance_id()] = r
	return true


## Centar znaka za pravougaoni okvir `rect`: gornji lijevi ugao, uvučeno RARITY_MARK_INSET.
static func rarity_mark_center_in_rect(rect: Rect2, side: float = RARITY_MARK_SIZE) -> Vector2:
	return rect.position + Vector2.ONE * (RARITY_MARK_INSET + side * 0.5)


## Centar znaka za okrugli disk `rect` (kvadrat oko kruga): na rubu, gore lijevo (45°).
static func rarity_mark_center_on_disc(rect: Rect2) -> Vector2:
	var rad := minf(rect.size.x, rect.size.y) * 0.5
	return rect.get_center() + Vector2(-1.0, -1.0) * rad * 0.70710678

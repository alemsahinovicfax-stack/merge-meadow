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

class_name PopupButton
extends HubPressable

## Pop-up sistem · PopupButton / AdButton (design_handoff_popups § Sistem).
## kind: primary (peach) · secondary (bijelo) · ad (lavanda, video oznaka) · disabled · loading · done.
## h 132 (reklama uvijek 120), radius 36, rub 4, tvrda sjena 0 8 0; pritisak: y +6, sjena 2.
## Sadržaj centriran, gap 16: [video 64×48] [ikona 56 | crtež cvijeta] [✓] tekst 48 (reklama 44) [•••].
## Tri tačke „čeka" su jedini loop (0,9 s, pomak 0,15 s).

const GAP := 16.0
const ICON := 56.0
const BADGE := Vector2(64, 48)
const CHECK := 40.0
const GLYPH := 32.0
const DOT := 14.0
const DOT_GAP := 10.0
const DISC := 72.0
const DISC_ICON := 46.0
const PORTRAIT := 108.0
const PORTRAIT_ART := 96.0
const STACK_PX := 44
const STACK_COIN_PX := 36
const STACK_COIN := 34.0
## Ton → raritet (FIX-TEL-8d): "epic" = ljubičasta (2), "gold" = zlatna (3); boje daje UiPalette.
const TONE := {"epic": 2, "gold": 3}
## Koliko je blijedo dugme (ne može se kupiti) svjetlije od punog.
const TONE_PALE := 0.55

var kind: String = "secondary"
var label: String = ""
var ad: bool = false
var icon_tex: Texture2D = null
## Crtež sjemena/cvijeta umjesto ikone (dugme nadogradnje = cijena).
var art_type: String = ""
var art_tier: int = 3
var art_size: float = 81.0
var coin_text: String = ""
var flower_short: bool = false
var coin_short: bool = false
## FIX-TEL-4 (2026-11-14) · dugme Boosta: boja RARITETA cvijeta kojim se plaća ("epic" = ljubičasta,
## "gold" = zlatna; UiPalette od FIX-TEL-8d) i veliki portret cvijeta u krem disku, „×N" iznad coina.
var tone: String = ""
var stacked: bool = false
var check: bool = false
## Nacrtan znak umjesto ikone: "play" (pun ink trougao).
var glyph: String = ""
var dots: bool = false
## Disk iza ikone (72, rub 3, ikona 46) — „Quit to camp" u Endlessu nosi korpu u mint disku
## (design_handoff_leveli_endless · B7). Alfa 0 = bez diska.
var icon_disc := Color(0, 0, 0, 0):
	set(v):
		icon_disc = v
		queue_redraw()

var _dot_t: float = 0.0


func _ready() -> void:
	super()
	set_process(false)
	_sync()


## Postavi sve odjednom. `kind` disabled/loading/done gasi dodir.
func configure(p_kind: String, p_label: String, p_ad: bool = false, p_icon: Texture2D = null) -> PopupButton:
	kind = p_kind
	label = p_label
	ad = p_ad
	icon_tex = p_icon
	coin_text = ""
	flower_short = false
	coin_short = false
	tone = ""
	stacked = false
	dots = kind == "loading"
	check = kind == "done"
	_sync()
	return self


func set_art(type_id: String, tier: int = 3, side: float = 81.0) -> PopupButton:
	art_type = type_id
	art_tier = tier
	art_size = side
	queue_redraw()
	return self


func height() -> float:
	return float(UiPopups.button_height(ad))


func _sync() -> void:
	disabled = kind in ["disabled", "loading", "done"]
	custom_minimum_size.y = height()
	set_process(dots and is_visible_in_tree())
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		set_process(dots and is_visible_in_tree())


func _process(delta: float) -> void:
	_dot_t = fmod(_dot_t + delta, UiPopups.ANIM.dots)
	queue_redraw()


func _apply_state() -> void:
	queue_redraw()


## Boja rariteta: [puno dugme, blijedo (ne može se kupiti), rub blijedog]. Prazno = obično dugme.
func tone_colors() -> Array:
	if not TONE.has(tone) or not kind in ["primary", "disabled"]:
		return []
	var r := int(TONE[tone])
	var full := UiPalette.rarity_bg_color(r)
	return [full, full.lerp(Color.WHITE, TONE_PALE), UiPalette.rarity_edge_color(r)]


func _stack_widths() -> Vector2:
	var w1 := UiPopups.text_w(900, STACK_PX, label)
	var w2 := STACK_COIN + 6.0 + UiPopups.text_w(900, STACK_COIN_PX, coin_text) if not coin_text.is_empty() else 0.0
	return Vector2(w1, w2)


func _draw_stacked(rect: Rect2, ink: Color) -> void:
	var ws := _stack_widths()
	var col_w := maxf(ws.x, ws.y)
	var x := (size.x - (PORTRAIT + GAP + col_w)) * 0.5
	var cy := rect.get_center().y
	var disc := Rect2(x, cy - PORTRAIT * 0.5, PORTRAIT, PORTRAIT)
	var edge := UiPopups.OUTLINE if kind != "disabled" else UiPopups.DISABLED_EDGE
	draw_style_box(UiPopups._box(Color("#FFF8F0"), int(PORTRAIT * 0.5), 3, edge), disc)
	UiPopups.draw_flower(self, disc.get_center(), art_type, art_tier, PORTRAIT_ART)
	x += PORTRAIT + GAP
	var two := not coin_text.is_empty()
	var y1 := cy - (50.0 if two else STACK_PX * 0.5)
	if flower_short:
		_draw_short_pill(Rect2(x - 10.0, y1 - 3.0, ws.x + 20.0, STACK_PX + 8.0))
	UiPopups.draw_text(self, 900, STACK_PX, label, Vector2(x, y1), ink)
	if not two:
		return
	var y2 := cy + 8.0
	if coin_short:
		_draw_short_pill(Rect2(x - 10.0, y2 - 3.0, ws.y + 20.0, STACK_COIN_PX + 8.0))
	var coin := UiAssets.get_chrome_icon("icon_coin")
	if coin:
		draw_texture_rect(coin, Rect2(Vector2(x, y2 + (STACK_COIN_PX - STACK_COIN) * 0.5 + 2.0), Vector2(STACK_COIN, STACK_COIN)), false, Color.WHITE)
	UiPopups.draw_text(self, 900, STACK_COIN_PX, coin_text, Vector2(x + STACK_COIN + 6.0, y2), ink)


func content_width() -> float:
	if stacked and not art_type.is_empty():
		var ws := _stack_widths()
		return PORTRAIT + GAP + maxf(ws.x, ws.y)
	var px := UiPopups.AD_BUTTON_TEXT if ad else UiPopups.BUTTON_TEXT
	var parts: Array[float] = []
	if ad:
		parts.append(BADGE.x)
	if not glyph.is_empty():
		parts.append(GLYPH)
	elif icon_tex != null:
		parts.append(DISC if icon_disc.a > 0.0 else ICON)
	elif not art_type.is_empty():
		parts.append(art_size)
	if check:
		parts.append(CHECK)
	if not label.is_empty():
		parts.append(UiPopups.text_w(900, px, label))
	if not coin_text.is_empty():
		parts.append(40.0 + UiPopups.text_w(900, px, coin_text))
	if dots:
		parts.append(DOT * 3.0 + DOT_GAP * 2.0)
	var w := 0.0
	for p in parts:
		w += p
	return w + GAP * maxf(0.0, parts.size() - 1)


func _draw() -> void:
	var h := height()
	var press := is_pressing() and not disabled
	var dy := 6.0 if press else 0.0
	var sb := UiPopups.button(kind, ad)
	var tc := tone_colors()
	if not tc.is_empty():
		sb = sb.duplicate() as StyleBoxFlat
		sb.bg_color = tc[0] if kind == "primary" else tc[1]
		if kind == "disabled":
			sb.border_color = tc[2]
	if press:
		sb = UiPopups.button_pressed(sb)
	var rect := Rect2(0.0, dy, size.x, h)
	draw_style_box(sb, rect)
	var ink := UiPopups.button_ink(kind)
	if stacked and not art_type.is_empty():
		_draw_stacked(rect, ink)
		return
	var px := UiPopups.AD_BUTTON_TEXT if ad else UiPopups.BUTTON_TEXT
	var x := (size.x - content_width()) * 0.5
	var cy := rect.get_center().y
	if ad:
		var badge := UiPopups.icon("icon_video")
		if badge:
			var col := Color(1, 1, 1, 0.45) if kind == "disabled" else Color.WHITE
			draw_texture_rect(badge, Rect2(Vector2(x, cy - BADGE.y * 0.5), BADGE), false, col)
		x += BADGE.x + GAP
	if glyph == "play":
		draw_colored_polygon(PackedVector2Array([
			Vector2(x + 2.0, cy - 20.0), Vector2(x + GLYPH, cy), Vector2(x + 2.0, cy + 20.0)
		]), ink)
		x += GLYPH + GAP
	elif icon_tex != null and icon_disc.a > 0.0:
		var dr := Rect2(x, cy - DISC * 0.5, DISC, DISC)
		draw_style_box(UiPopups._box(icon_disc, int(DISC * 0.5), 3), dr)
		UiPopups.draw_icon(self, icon_tex, dr.get_center(), DISC_ICON)
		x += DISC + GAP
	elif icon_tex != null:
		var col := Color(1, 1, 1, 0.5) if kind == "disabled" else Color.WHITE
		draw_texture_rect(icon_tex, Rect2(Vector2(x, cy - ICON * 0.5), Vector2(ICON, ICON)), false, col)
		x += ICON + GAP
	elif not art_type.is_empty():
		var flower_w := art_size
		if flower_short and not label.is_empty():
			flower_w += GAP + UiPopups.text_w(900, px, label)
		if flower_short:
			_draw_short_pill(Rect2(x - 8.0, cy - 36.0, flower_w + 16.0, 72.0))
		UiPopups.draw_flower(self, Vector2(x + art_size * 0.5, cy), art_type, art_tier, art_size)
		x += art_size + GAP
	if check:
		UiPopups.draw_check(self, Vector2(x + CHECK * 0.5, cy), CHECK, ink, 6.0)
		x += CHECK + GAP
	if not label.is_empty():
		var lw := UiPopups.text_w(900, px, label)
		if flower_short and art_type.is_empty():
			_draw_short_pill(Rect2(x - 10.0, cy - 36.0, lw + 20.0, 72.0))
		UiPopups.draw_text(self, 900, px, label, Vector2(x, cy - px * 0.5), ink)
		x += lw + GAP
	if not coin_text.is_empty():
		var cw := 40.0 + UiPopups.text_w(900, px, coin_text)
		if coin_short:
			_draw_short_pill(Rect2(x - 8.0, cy - 36.0, cw + 16.0, 72.0))
		var coin := UiAssets.get_chrome_icon("icon_coin")
		if coin:
			draw_texture_rect(coin, Rect2(Vector2(x, cy - 20.0), Vector2(40, 40)), false, Color.WHITE)
		UiPopups.draw_text(self, 900, px, coin_text, Vector2(x + 44.0, cy - px * 0.5), ink)
		x += cw + GAP
	if dots:
		for i in 3:
			var phase := fmod(_dot_t - i * 0.15 + UiPopups.ANIM.dots, UiPopups.ANIM.dots) / UiPopups.ANIM.dots
			var a := 0.25 + 0.75 * clampf(1.0 - absf(phase - 0.4) / 0.4, 0.0, 1.0)
			draw_circle(Vector2(x + DOT * 0.5 + i * (DOT + DOT_GAP), cy), DOT * 0.5, Color(ink, a))


func _draw_short_pill(rect: Rect2) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#FFCCD5")
	s.set_corner_radius_all(24)
	draw_style_box(s, rect)

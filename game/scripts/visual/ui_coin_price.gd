class_name UiCoinPrice
extends RefCounted

## Jedno dugme cijene za Shop, Home i Camp (design_handoff_ads_only · godot/coin_price.json).
## Tri veličine, širina fiksna u svim stanjima (potvrda +0 px). Broj uvijek kroz
## UiChrome.format_count („10,000"). Stanja:
##   buy · short · confirm · buying · owned · play · eur (samo kad su kupovine pravim novcem uključene)
## Ravne boje, rub 4 ink, jedna tvrda sjena 0 8 0; short / buying / owned su spušteni 8 px bez sjene.
## Jedina prozirnost: prsten kupovine (1 krug, 0,42 s) blijedi 1 → 0.

const S := "S"
const M := "M"
const L := "L"

## w, h, font, icon, gap — S: Camp i Shop sezona · M: Shop Looks i Boosters · L: Home kartica teme.
const SIZES := {
	"S": {"w": 300.0, "h": 120.0, "font": 44.0, "icon": 48.0, "gap": 12.0},
	"M": {"w": 320.0, "h": 120.0, "font": 52.0, "icon": 56.0, "gap": 12.0},
	"L": {"w": 360.0, "h": 132.0, "font": 56.0, "icon": 64.0, "gap": 14.0},
	# Shop › Looks v3 (U2-a, spec shop-looks § 2–3): kartica mreže, pop-up Wear / Wearing / Take off.
	"LC": {"w": 456.0, "h": 128.0, "font": 46.0, "icon": 52.0, "gap": 12.0},
	"LW": {"w": 1016.0, "h": 140.0, "font": 52.0, "icon": 60.0, "gap": 14.0},
	"LH": {"w": 720.0, "h": 140.0, "font": 52.0, "icon": 60.0, "gap": 14.0},
	"LT": {"w": 272.0, "h": 140.0, "font": 44.0, "icon": 48.0, "gap": 12.0},
}

const BUY := "buy"
const SHORT := "short"
const CONFIRM := "confirm"
const BUYING := "buying"
const OWNED := "owned"
const PLAY := "play"
const EUR := "eur"
## Lica redizajna (U0a, 4 speca Shopa). Stara lica iznad se ne mijenjaju (Home, Camp, Shop danas).
const BUY_FLOWERS := "buy_flowers"     # zlatno: cvijet + broj │ coin + cijena (`extra.flower_tex`, `extra.flowers`)
const CONFIRM_MINT := "confirm_mint"   # mint, ink kvačica + cijena, zlatna traka (Looks / Boosters, kit v1)
const HOME := "home"                   # breskva, kućica + „Open on Home"
const WEAR := "wear"                   # breskva „Wear"
const WEARING := "wearing"             # breskva blijeda, „✓ Wearing", bez sjene
const TAKE_OFF := "take_off"           # krem, rub tinte 0,3, „Take off"
## Trail v2: prekidač On / Off u dugmetu (slot s više uključenih). `extra.knob` 0..1 = položaj kružića
## (animacija prelaza); bez njega kružić stoji na kraju stanja. Oba sa sjenom — oba se tapkaju.
const SWITCH_OFF := "switch_off"       # breskva, „Wear" + prekidač isključen (siva staza, kružić lijevo)
const SWITCH_ON := "switch_on"         # breskva blijeda, „Wearing" + prekidač uključen (mint, kružić desno)
const YOURS := "yours"                 # svijetla mint, tekst OK_INK, „✓ Yours" / „✓ Max", bez sjene
const NA := "na"                       # „Not available" #EFE7DC, bez sjene
const UNLOCK := "unlock"               # mint „Unlock"
const LOCKED := "locked"               # ravno, katanac + „Unlock"
const PROGRESS := "progress"           # tačke: `extra.done` / `extra.total` (Free coins danas)
const DONE := "done"                   # ravno sivo, samo tekst

const INK := Color("#2D3436")
const INK_SUB := Color("#555C5E")
const GOLD := Color("#FFD56B")
const SHORT_BG := Color("#F1EAE0")
const MINT := Color("#A8E6CF")
const PEACH := Color("#FFB88C")
const MONEY := Color("#D4A5FF")
const RING := Color("#FFF5D1")
const SHADOW := Color(0.102, 0.102, 0.078, 0.28)
const MINT_SOFT := Color("#DCF5EC")
const OK_INK := Color("#2E7A5E")
const PEACH_SOFT := Color("#FFE3CF")
const WEAR_INK := Color("#7A3E1C")
const CREAM := Color("#FFF8F0")
const NA_BG := Color("#EFE7DC")
## Staza prekidača: iste boje kao prekidač u Settings (UiSettings.ON / OFF), kružić bijel.
const SWITCH_TRACK_OFF := Color("#E3DCD3")
const SWITCH_KNOB := Color("#FFFFFF")
## Staza = pola visine dugmeta; širina 1,75 × visina staze; kružić odmaknut 6 px od ruba staze.
const SWITCH_TRACK_K := 0.5
const SWITCH_W_K := 1.75
const SWITCH_INSET := 6.0
const DOT_OFF := Color(0.176, 0.204, 0.212, 0.22)
const S_HOME := "Open on Home"
const S_WEAR := "Wear"
const S_WEARING := "Wearing"
const S_TAKE_OFF := "Take off"
const S_NA := "Not available"
const S_UNLOCK := "Unlock"

const BORDER := 4.0
const SHADOW_Y := 8.0
const DOWN_Y := 8.0
## „Yours" / „Wearing" najviše 48 px, „Play" najviše 52 px (S: oba 44).
const OWNED_FONT_MAX := 48.0
const PLAY_FONT_MAX := 52.0
const BAR_H := 8.0
const BAR_BOTTOM := 12.0
const RING_BORDER := 12.0
const RING_FROM := 0.3
const RING_TO := 1.6

const T_POP := 0.22
const T_RING := 0.42
## Kupovina: pop + prsten paralelno, pa kupljeno.
const T_BUYING := 0.6
const T_SHAKE := 0.32


static func spec(size_key: String) -> Dictionary:
	return SIZES.get(size_key, SIZES[M]) as Dictionary


static func button_size(size_key: String) -> Vector2:
	var d := spec(size_key)
	return Vector2(float(d["w"]), float(d["h"]))


## Prostor koji dugme zauzima (lice + sjena / spuštanje 8 px).
static func footprint(size_key: String) -> Vector2:
	return button_size(size_key) + Vector2(0.0, SHADOW_Y)


## Cijena u coinima kao u headeru: 10000 → „10,000".
static func price_text(coins: int) -> String:
	return UiChrome.format_count(coins)


static func fill(state: String) -> Color:
	match state:
		BUY, BUY_FLOWERS:
			return GOLD
		SHORT, LOCKED:
			return SHORT_BG
		CONFIRM:
			return INK
		BUYING, OWNED, CONFIRM_MINT, UNLOCK:
			return MINT
		PLAY, HOME, WEAR, SWITCH_OFF:
			return PEACH
		EUR:
			return MONEY
		WEARING, SWITCH_ON:
			return PEACH_SOFT
		TAKE_OFF:
			return CREAM
		YOURS, PROGRESS:
			return MINT_SOFT
		NA, DONE:
			return NA_BG
	return GOLD


static func ink(state: String) -> Color:
	match state:
		CONFIRM:
			return GOLD
		SHORT, LOCKED, NA, DONE, TAKE_OFF:
			return INK_SUB
		YOURS, PROGRESS:
			return OK_INK
		WEARING, SWITCH_ON:
			return WEAR_INK
	return INK


## Stanje bez sjene leži 8 px niže (kao pritisnuto).
static func is_flat(state: String) -> bool:
	return state in [SHORT, BUYING, OWNED, WEARING, YOURS, NA, LOCKED, PROGRESS, DONE]


## Crta dugme u `origin` (gornji lijevi ugao zone; zona = footprint). `press` 0..1 spušta lice
## do 4 px; `bar_k` 1 → 0 je traka potvrde (confirm / confirm_mint); `ring_k` 0..1 prsten kupovine
## (< 0 = nema). `label` je cijena („10,000"), „Yours" / „Wearing" ili € string; lica redizajna
## bez labele pišu svoj tekst (S_HOME, S_WEAR…). `extra` (samo lica redizajna): `flower_tex`,
## `flowers` (BUY_FLOWERS), `done` / `total` (PROGRESS).
static func draw(
	ci: CanvasItem, origin: Vector2, size_key: String, state: String, label: String,
	press: float = 0.0, bar_k: float = 0.0, ring_k: float = -1.0, extra: Dictionary = {}
) -> void:
	var d := spec(size_key)
	var sz := button_size(size_key)
	var radius := roundi(sz.y * 0.5)
	var flat := is_flat(state)
	var face := Rect2(origin + Vector2(0.0, DOWN_Y if flat else press * 4.0), sz)
	if not flat:
		ci.draw_style_box(UiStage.box(SHADOW, radius), Rect2(origin + Vector2(0.0, SHADOW_Y), sz))
	var edge := Color(INK, 0.35) if state in [SHORT, LOCKED, NA, DONE] else INK
	if state == TAKE_OFF:
		edge = Color(INK, 0.30)
	ci.draw_style_box(UiStage.box(fill(state), radius, roundi(BORDER), edge), face)
	var col := ink(state)
	var font := float(d["font"])
	var icon := float(d["icon"])
	var gap := float(d["gap"])
	var cy := face.get_center().y
	match state:
		BUY, SHORT, CONFIRM:
			var tw := UiHomeV3.text_w(900, font, label, 0.0, true)
			var x := face.get_center().x - (icon + gap + tw) * 0.5
			var tex := UiAssets.get_chrome_icon("check_confirm" if state == CONFIRM else "icon_coin")
			_icon(ci, tex, Vector2(x, cy - icon * 0.5), icon)
			UiHomeV3.draw_text(ci, 900, font, label, Vector2(x + icon + gap, cy - font * 0.5), col, 0.0, true)
			if state == CONFIRM and bar_k > 0.0:
				var bar_w := (sz.x - sz.y) * clampf(bar_k, 0.0, 1.0)
				var bar := Rect2(face.position.x + sz.y * 0.5, face.end.y - BAR_BOTTOM - BAR_H, bar_w, BAR_H)
				ci.draw_style_box(UiStage.box(GOLD, roundi(BAR_H * 0.5)), bar)
		BUYING, OWNED:
			var px := minf(font, OWNED_FONT_MAX)
			var ic := icon * 0.8
			var tw := UiHomeV3.text_w(900, px, label)
			var x := face.get_center().x - (ic + gap + tw) * 0.5
			_icon(ci, UiAssets.get_chrome_icon("check_ink"), Vector2(x, cy - ic * 0.5), ic)
			UiHomeV3.draw_text(ci, 900, px, label, Vector2(x + ic + gap, cy - px * 0.5), col)
		PLAY:
			var px := minf(font, PLAY_FONT_MAX)
			var tri := px * 0.75
			var tw := UiHomeV3.text_w(900, px, UiShopV2.S_PLAY)
			var x := face.get_center().x - (tri + gap + tw) * 0.5
			ci.draw_colored_polygon(PackedVector2Array([
				Vector2(x, cy - tri * 0.58), Vector2(x + tri, cy), Vector2(x, cy + tri * 0.58)
			]), col)
			UiHomeV3.draw_text(ci, 900, px, UiShopV2.S_PLAY, Vector2(x + tri + gap, cy - px * 0.5), col)
		BUY_FLOWERS:
			_draw_flowers(ci, face, d, label, col, extra)
		CONFIRM_MINT:
			var tw := UiHomeV3.text_w(900, font, label, 0.0, true)
			var x := face.get_center().x - (icon + gap + tw) * 0.5
			_icon(ci, UiAssets.get_chrome_icon("check_ink"), Vector2(x, cy - icon * 0.5), icon)
			UiHomeV3.draw_text(ci, 900, font, label, Vector2(x + icon + gap, cy - font * 0.5), col, 0.0, true)
			if bar_k > 0.0:
				var bar_w := (sz.x - sz.y) * clampf(bar_k, 0.0, 1.0)
				var bar := Rect2(face.position.x + sz.y * 0.5, face.end.y - BAR_BOTTOM - BAR_H, bar_w, BAR_H)
				ci.draw_style_box(UiStage.box(GOLD, roundi(BAR_H * 0.5)), bar)
		HOME:
			_draw_icon_label(ci, face, d, UiAssets.get_chrome_icon("tab_home"), _or(label, S_HOME), col)
		WEARING, YOURS:
			_draw_icon_label(ci, face, d, UiAssets.get_chrome_icon("check_ink"), _or(label, S_WEARING if state == WEARING else UiShopV2.S_YOURS), col, 0.8)
		LOCKED:
			_draw_icon_label(ci, face, d, UiAssets.get_chrome_icon("icon_lock_ink"), _or(label, S_UNLOCK), col, 0.8)
		WEAR, TAKE_OFF, NA, UNLOCK, DONE:
			var fallback := {WEAR: S_WEAR, TAKE_OFF: S_TAKE_OFF, NA: S_NA, UNLOCK: S_UNLOCK, DONE: ""}
			_draw_icon_label(ci, face, d, null, _or(label, str(fallback[state])), col)
		PROGRESS:
			_draw_dots(ci, face, int(extra.get("done", 0)), int(extra.get("total", 3)), col)
		SWITCH_OFF, SWITCH_ON:
			var on := state == SWITCH_ON
			var knob := clampf(float(extra.get("knob", 1.0 if on else 0.0)), 0.0, 1.0)
			_draw_switch_label(ci, face, d, _or(label, S_WEARING if on else S_WEAR), col, knob)
		_:
			var tw := UiHomeV3.text_w(900, font, label, 0.0, true)
			UiHomeV3.draw_text(ci, 900, font, label, Vector2(face.get_center().x - tw * 0.5, cy - font * 0.5), col, 0.0, true)
	if ring_k >= 0.0 and ring_k < 1.0:
		var r := sz.y * lerpf(RING_FROM, RING_TO, ring_k)
		ci.draw_arc(face.get_center(), maxf(1.0, r - RING_BORDER * 0.5), 0.0, TAU, 48, Color(RING, 1.0 - ring_k), RING_BORDER, true)


## Prekidač desno u dugmetu (koncentričan s njegovim zaobljenim krajem), tekst centriran lijevo od njega.
static func switch_rect(face: Rect2) -> Rect2:
	var th := roundf(face.size.y * SWITCH_TRACK_K)
	var tw := roundf(th * SWITCH_W_K)
	var inset := (face.size.y - th) * 0.5
	return Rect2(Vector2(face.end.x - inset - tw, face.position.y + inset), Vector2(tw, th))


static func _draw_switch_label(ci: CanvasItem, face: Rect2, d: Dictionary, label: String, col: Color, knob: float) -> void:
	var track := switch_rect(face)
	var left := face.position.x + face.size.y * 0.3
	var right := track.position.x - float(d["gap"])
	var px := fit_px(label, minf(float(d["font"]), OWNED_FONT_MAX), right - left)
	var tw := UiHomeV3.text_w(900, px, label)
	var cy := face.get_center().y
	UiHomeV3.draw_text(ci, 900, px, label, Vector2((left + right - tw) * 0.5, cy - px * 0.5), col)
	var r := roundi(track.size.y * 0.5)
	ci.draw_style_box(UiStage.box(SWITCH_TRACK_OFF.lerp(MINT, knob), r, roundi(BORDER), INK), track)
	var kd := track.size.y - SWITCH_INSET * 2.0
	var travel := track.size.x - SWITCH_INSET * 2.0 - kd
	var kc := Vector2(track.position.x + SWITCH_INSET + kd * 0.5 + travel * knob, track.get_center().y)
	ci.draw_circle(kc, kd * 0.5, SWITCH_KNOB)
	ci.draw_arc(kc, kd * 0.5 - 1.5, 0.0, TAU, 32, INK, 3.0, true)


static func _or(label: String, fallback: String) -> String:
	return fallback if label.is_empty() else label


## Najveći font ≤ `px` (korak 2, najmanje 28) da tekst stane u `max_w` (lica redizajna).
static func fit_px(label: String, px: float, max_w: float, digits: bool = false) -> float:
	var out := px
	while out > 28.0 and UiHomeV3.text_w(900, out, label, 0.0, digits) > max_w:
		out -= 2.0
	return out


## Ikona (opciono) + tekst, centrirano; tekst se smanji da stane (dugme je fiksne širine).
static func _draw_icon_label(
	ci: CanvasItem, face: Rect2, d: Dictionary, tex: Texture2D, label: String, col: Color, icon_k: float = 1.0
) -> void:
	var icon := float(d["icon"]) * icon_k if tex != null else 0.0
	var gap := float(d["gap"]) if tex != null else 0.0
	var px := fit_px(label, minf(float(d["font"]), OWNED_FONT_MAX), face.size.x - face.size.y * 0.5 - icon - gap)
	var tw := UiHomeV3.text_w(900, px, label)
	var x := face.get_center().x - (icon + gap + tw) * 0.5
	var cy := face.get_center().y
	if tex != null:
		_icon(ci, tex, Vector2(x, cy - icon * 0.5), icon)
	UiHomeV3.draw_text(ci, 900, px, label, Vector2(x + icon + gap, cy - px * 0.5), col)


## `🌻 10 │ 🪙 250`: cvijet + broj, tanka crta tinte, coin + cijena (`label`).
static func _draw_flowers(ci: CanvasItem, face: Rect2, d: Dictionary, label: String, col: Color, extra: Dictionary) -> void:
	var flowers := str(extra.get("flowers", ""))
	var tex: Texture2D = extra.get("flower_tex") as Texture2D
	var icon := float(d["icon"]) * 0.9
	var gap := float(d["gap"]) * 0.75
	var sep := 3.0
	var avail := face.size.x - face.size.y * 0.5 - icon * 2.0 - gap * 4.0 - sep
	var px := fit_px(flowers + label, float(d["font"]), avail, true)
	var w_f := UiHomeV3.text_w(900, px, flowers, 0.0, true)
	var w_c := UiHomeV3.text_w(900, px, label, 0.0, true)
	var total := icon + gap + w_f + gap + sep + gap + icon + gap + w_c
	var x := face.get_center().x - total * 0.5
	var cy := face.get_center().y
	if tex != null:
		ci.draw_texture_rect(tex, Rect2(x, cy - icon * 0.5, icon, icon), false)
	x += icon + gap
	UiHomeV3.draw_text(ci, 900, px, flowers, Vector2(x, cy - px * 0.5), col, 0.0, true)
	x += w_f + gap
	ci.draw_rect(Rect2(x, cy - icon * 0.4, sep, icon * 0.8), Color(INK, 0.45))
	x += sep + gap
	_icon(ci, UiAssets.get_chrome_icon("icon_coin"), Vector2(x, cy - icon * 0.5), icon)
	x += icon + gap
	UiHomeV3.draw_text(ci, 900, px, label, Vector2(x, cy - px * 0.5), col, 0.0, true)


## Tačke napretka (Free coins: koliko je ostalo danas) — pune = iskorištene, bez odbrojavanja.
static func _draw_dots(ci: CanvasItem, face: Rect2, done: int, total: int, col: Color) -> void:
	var n := maxi(1, total)
	var r := face.size.y * 0.09
	var step := r * 3.2
	var x0 := face.get_center().x - step * float(n - 1) * 0.5
	for i in n:
		var c := Vector2(x0 + step * float(i), face.get_center().y)
		ci.draw_circle(c, r, col if i < done else DOT_OFF)


static func _icon(ci: CanvasItem, tex: Texture2D, pos: Vector2, side: float) -> void:
	if tex == null:
		ci.draw_circle(pos + Vector2(side, side) * 0.5, side * 0.5, GOLD)
		return
	ci.draw_texture_rect(tex, Rect2(pos, Vector2(side, side)), false)

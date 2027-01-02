class_name BoostBuyButton
extends ShopBuyButton

## U3b · dugme kupovine nivoa traka (Shop kartica i sheet pregleda) — ShopBuyButton (U0a) s licem
## „cvijeće + coini" u SVIM stanjima (spec § 1 Stanja dugmeta; kit `setBuy` u js/shop.js):
##   · kupi (coins.buy_flowers): zlatno, disk cvijeta 64 (krem ★3 / ljubičast ★2, rub 4) + broj │ coin + cijena;
##   · potvrda (coins.confirm, mint): ✓ + disk + broj + coin + cijena, zlatna traka 3 s;
##   · fali (coins.short): ravno #F1EAE0, ikone blijede (.55), broj cvijeća tinte kad ga ima dosta;
##   · kupljeno (0,6 s): „✓ Lv 2" + prsten; max: svijetla mint „✓ Max".
## UiCoinPrice crta cvijet samo u BUY_FLOWERS, pa ovo dugme crta svoja lica (isti tokeni i mjere).
## Širina: `face_w` > 0 = fiksna (sheet: puna širina), inače po sadržaju (kartica, min 280).

const FLOWER_D := 64.0
const FLOWER_ART := 48.0
const COIN_D := 60.0
const SEP := Vector2(4, 52)
const GAP_IN := 14.0
const PAD_X := 40.0
const CHECK_D := 52.0
const FADE := 0.55
const DISC_STAR3 := Color("#FFDB80")
const DISC_STAR2 := Color("#DCC2FB")

## Visina lica (kartica 128, sheet 140).
var face_h: float = 128.0
## Fiksna širina lica; 0 = po sadržaju.
var face_w: float = 0.0
var font_px: float = 52.0
## Cijena nivoa (postavlja set_price).
var flower_type: String = ""
var flower_n: int = 0
var flower_have: int = 0
var coin_n: int = 0
## „Lv 2" za lice kupljeno (owned_label ShopBuyButtona).
var bought_label: String = ""


func _ready() -> void:
	super()
	size_key = UiCoinPrice.M
	confirm_mint = true
	add_to_group(UiPalette.RARITY_MARK_GROUP)
	tap_sfx = "ui_tap"
	_fit()


func set_price(p_flower: String, p_n: int, p_have: int, p_coins: int) -> void:
	flower_type = p_flower
	flower_n = p_n
	flower_have = p_have
	coin_n = p_coins
	_fit()
	queue_redraw()


## Potvrda ističe (ShopBuyButton traka) — ovo dugme samo crta; stanje vraća vlasnik (sheet / kartica).
func _content_w() -> float:
	return content_w(state, flower_n, coin_n, owned_label, font_px)


## Širina sadržaja lica (bez paddinga): kupi / fali / potvrda / max.
static func content_w(p_state: String, p_n: int, p_coins: int, p_label: String, px: float) -> float:
	var w_n := UiHomeV3.text_w(900, px, str(p_n), 0.0, true)
	var w_c := UiHomeV3.text_w(900, px, UiCoinPrice.price_text(p_coins), 0.0, true)
	var flowers := FLOWER_D + GAP_IN + w_n
	var coins := COIN_D + GAP_IN + w_c
	match p_state:
		UiShopV2.COINS_CONFIRM:
			return CHECK_D + GAP_IN + flowers + GAP_IN + coins
		UiShopV2.MAX_STATE:
			return CHECK_D + GAP_IN + UiHomeV3.text_w(900, 48, p_label)
	return flowers + GAP_IN + SEP.x + GAP_IN + coins


func _fit() -> void:
	var w := face_w
	if w <= 0.0:
		w = maxf(float(UiShopV2.BUTTON_MIN_W), ceilf(_content_w() + PAD_X * 2.0))
	custom_minimum_size = Vector2(w, face_h + UiCoinPrice.SHADOW_Y)
	update_minimum_size()


func _pop() -> void:
	super()
	pivot_offset = Vector2(size.x * 0.5, face_h * 0.5)


func face_rect() -> Rect2:
	var flat := state in [UiShopV2.COINS_SHORT_STATE, UiShopV2.MAX_STATE] and not is_buying()
	var down := UiCoinPrice.DOWN_Y if flat else _press_k * 4.0
	return Rect2(Vector2(_shake_x, down), Vector2(size.x, face_h))


func _draw() -> void:
	var buying := is_buying()
	var face := face_rect()
	var mode := FACE_BUY
	if buying:
		mode = FACE_BOUGHT
	elif state == UiShopV2.COINS_CONFIRM:
		mode = FACE_CONFIRM
	elif state == UiShopV2.COINS_SHORT_STATE:
		mode = FACE_SHORT
	elif state == UiShopV2.MAX_STATE:
		mode = FACE_MAX
	draw_face(self, face, mode, flower_type, flower_n, flower_have, coin_n,
		bought_label if buying else owned_label, font_px, Vector2(_shake_x, UiCoinPrice.SHADOW_Y), _bar_k)
	if buying or mode == FACE_MAX:
		_draw_ring(face)


const FACE_BUY := "buy"
const FACE_SHORT := "short"
const FACE_CONFIRM := "confirm"
const FACE_MAX := "max"
const FACE_BOUGHT := "bought"


## Lice „cvijeće + coini" — JEDNO crtanje za Shop karticu, sheet pregleda i Home karticu (krug 8):
## kupi = zlatno + sjena · fali = ravno, ikone blijede · potvrda = mint ✓ · max = svijetla mint „✓ Max"
## · kupljeno = mint „✓ Lv N". `shadow_at` = gornji lijevi ugao sjene (x tresa, y spuštanja).
static func draw_face(c: CanvasItem, face: Rect2, mode: String, p_flower: String, p_n: int, p_have: int,
		p_coins: int, p_label: String, px: float, shadow_at: Vector2, bar_k: float = 0.0) -> void:
	var radius := roundi(face.size.y * 0.5)
	var short := mode == FACE_SHORT
	var maxed := mode == FACE_MAX
	var fill := UiShopV2.COINS
	var edge := UiShopV2.INK
	var ink := UiShopV2.INK
	if mode == FACE_BOUGHT or mode == FACE_CONFIRM:
		fill = UiCoinPrice.MINT
	elif short:
		fill = UiCoinPrice.SHORT_BG
		edge = Color(UiShopV2.INK, 0.35)
		ink = UiShopV2.INK_SUB
	elif maxed:
		fill = UiCoinPrice.MINT_SOFT
		edge = Color(UiShopV2.INK, 0.35)
		ink = UiCoinPrice.OK_INK
	if not short and not maxed:
		c.draw_style_box(UiStage.box(UiCoinPrice.SHADOW, radius), Rect2(shadow_at, face.size))
	c.draw_style_box(UiStage.box(fill, radius, 6 if face.size.y >= 128.0 else 4, edge), face)
	var cy := face.get_center().y
	if mode == FACE_BOUGHT or maxed:
		var tw := CHECK_D + GAP_IN + UiHomeV3.text_w(900, 48, p_label)
		var x := face.get_center().x - tw * 0.5
		UiCoinPrice._icon(c, UiAssets.get_chrome_icon("check_ink"), Vector2(x, cy - CHECK_D * 0.5), CHECK_D)
		UiHomeV3.draw_text(c, 900, 48, p_label, Vector2(x + CHECK_D + GAP_IN, cy - 24.0), ink)
		return
	var confirm := mode == FACE_CONFIRM
	var x := face.get_center().x - content_w(UiShopV2.COINS_CONFIRM if confirm else UiShopV2.COINS_BUY_FLOWERS, p_n, p_coins, p_label, px) * 0.5
	if confirm:
		UiCoinPrice._icon(c, UiAssets.get_chrome_icon("check_ink"), Vector2(x, cy - CHECK_D * 0.5), CHECK_D)
		x += CHECK_D + GAP_IN
	var miss_f := short and p_have < p_n
	draw_flower_disc(c, Vector2(x + FLOWER_D * 0.5, cy), p_flower, FADE if short else 1.0)
	x += FLOWER_D + GAP_IN
	var n_text := str(p_n)
	var n_ink := UiShopV2.INK if short and not miss_f else ink
	UiHomeV3.draw_text(c, 900, px, n_text, Vector2(x, cy - px * 0.5), n_ink, 0.0, true)
	x += UiHomeV3.text_w(900, px, n_text, 0.0, true) + GAP_IN
	if not confirm:
		c.draw_rect(Rect2(x, cy - SEP.y * 0.5, SEP.x, SEP.y), Color(UiShopV2.INK, 0.25))
		x += SEP.x + GAP_IN
	var coin := UiAssets.get_chrome_icon("icon_coin")
	if coin != null:
		c.draw_texture_rect(coin, Rect2(x, cy - COIN_D * 0.5, COIN_D, COIN_D), false, Color(1, 1, 1, FADE if short else 1.0))
	x += COIN_D + GAP_IN
	UiHomeV3.draw_text(c, 900, px, UiCoinPrice.price_text(p_coins), Vector2(x, cy - px * 0.5), ink, 0.0, true)
	if confirm and bar_k > 0.0:
		var bar_w := (face.size.x - face.size.y) * clampf(bar_k, 0.0, 1.0)
		var bar := Rect2(face.position.x + face.size.y * 0.5, face.end.y - UiCoinPrice.BAR_BOTTOM - UiCoinPrice.BAR_H, bar_w, UiCoinPrice.BAR_H)
		c.draw_style_box(UiStage.box(UiCoinPrice.GOLD, roundi(UiCoinPrice.BAR_H * 0.5)), bar)


## Centar diska cvijeta i coina na licu (let cvjetića #17 polijeće odatle).
static func face_points(face: Rect2, p_n: int, p_coins: int, px: float) -> Array[Vector2]:
	var cy := face.get_center().y
	var x := face.get_center().x - content_w(UiShopV2.COINS_BUY_FLOWERS, p_n, p_coins, "", px) * 0.5
	var disc := Vector2(x + FLOWER_D * 0.5, cy)
	x += FLOWER_D + GAP_IN + UiHomeV3.text_w(900, px, str(p_n), 0.0, true) + GAP_IN + SEP.x + GAP_IN
	return [disc, Vector2(x + COIN_D * 0.5, cy)]


## Disk cvijeta (★3 krem / ★2 ljubičast, rub 4 tinte) + cvijet T3, kao kit `.buy img.fl`.
static func draw_flower_disc(c: CanvasItem, center: Vector2, p_flower: String, alpha: float) -> void:
	var rarity := GameState.get_seed_rarity(p_flower) if not p_flower.is_empty() else 2
	var bg := DISC_STAR3 if rarity >= 3 else DISC_STAR2
	c.draw_circle(center, FLOWER_D * 0.5, Color(bg, alpha))
	c.draw_arc(center, FLOWER_D * 0.5 - 2.0, 0.0, TAU, 40, Color(UiShopV2.INK, alpha), 4.0, true)
	if p_flower.is_empty():
		return
	UiPopups.draw_flower(c, center, p_flower, 3, FLOWER_ART)
	if alpha < 1.0:
		# „fali": cvijet blijedi kao kit (img .55) — veo boje dugmeta preko diska.
		c.draw_circle(center, FLOWER_D * 0.5 - 4.0, Color(UiCoinPrice.SHORT_BG, 1.0 - alpha))
	# Build 24 · K10 (Settings „Rarity shapes"): znak rijetkosti na rubu diska, kao stara Home cijena.
	var disc := Rect2(center - Vector2(FLOWER_D, FLOWER_D) * 0.5, Vector2(FLOWER_D, FLOWER_D))
	UiPalette.draw_rarity_mark(c, UiPalette.rarity_mark_center_on_disc(disc), rarity, UiPalette.RARITY_MARK_SMALL)


func _draw_ring(face: Rect2) -> void:
	if _ring_k >= 0.0 and _ring_k < 1.0:
		var r := face.size.y * lerpf(UiCoinPrice.RING_FROM, UiCoinPrice.RING_TO, _ring_k)
		draw_arc(face.get_center(), maxf(1.0, r - UiCoinPrice.RING_BORDER * 0.5), 0.0, TAU, 48,
			Color(UiCoinPrice.RING, 1.0 - _ring_k), UiCoinPrice.RING_BORDER, true)


## Kupljeno iz potvrde (0,6 s): lice „✓ Lv N" + prsten — stanje poslije bira vlasnik.
func play_bought(level: int) -> void:
	bought_label = "Lv %d" % level
	_play_buying()
	queue_redraw()


# --- review N-49: „✓ Lv N" ne prima tap ---
# Stanje ispod „✓" je već sljedeća cijena (dodirljivo), a lice još crta „✓ Lv N". Tap tada bi naoružao
# nevidljivu potvrdu, a sljedeći kupio nivo čiju cijenu igrač nije vidio. Zato dok traje „✓" (i za
# pritisak koji je tada POČEO) dugme je kao isključeno: bez pritiska, bez zvuka, bez signala — ni
# potvrda, ni Camp. Isto kao Home cijena (UpgradePriceButton je `disabled` tokom bljeska).


var _press_blocked: bool = false
var _was_pressing: bool = false


## Tap trenutno ne radi ništa („✓ Lv N", ili pritisak koji je počeo tokom njega).
func is_tap_blocked() -> bool:
	return is_buying() or _press_blocked


func _apply_state() -> void:
	var pressing := is_pressing()
	if pressing and not _was_pressing:
		_press_blocked = is_buying()
	_was_pressing = pressing
	if _press_blocked:
		_press_k = 0.0
		queue_redraw()
		return
	super()


func _tap_sound() -> String:
	if is_tap_blocked():
		return ""
	return super()


func _emit_clicked() -> void:
	var blocked := is_tap_blocked()
	_press_blocked = false
	if blocked:
		_sound_done = false
		return
	super()

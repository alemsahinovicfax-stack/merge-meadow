class_name ShopFreeCoinsRow
extends HubPressable

## Build 24 (J2) · red „Free coins" na vrhu taba Looks (cd-brief-ui-paket § 3.1 A1; pod-plan
## docs/06-production/build-24/rewarded-mjesta.md). Mirniji od kartica: krem ploča, tanja sjena,
## bez tačke obavijesti i bez animacije koja privlači pažnju. Cijeli red je dugme (okida na
## puštanje u skrol listi — HubPressable). Lijevo video oznaka, sredina naslov i podnaslov, desno
## pilula „+40" s novčićem i ispod nje „N / 3 today" (koliko je ostalo danas).
## Stanja: ready (tap = reklama) · loading (tri tačke u piluli, tap ne radi) · none (reklama nije
## stigla: podnaslov „No ad · Retry", tap traži ponovo) · done (sivo, „Come back tomorrow", bez
## odbrojavanja). Nagrada: pilula kratko mint (Reduce motion: isto, bez skoka).

const H := 140.0
const SHADOW_Y := 6.0
const PAD := 28.0
const VIDEO := Vector2(64, 48)
const TEXT_GAP := 24.0
const TITLE_PX := 46
const SUB_PX := 34
const PILL_H := 64.0
const PILL_PX := 40
const PILL_PAD := 20.0
const COIN := 40.0
const COUNT_PX := 28
const DOT := 12.0
const DOT_GAP := 9.0
const T_MINT := 0.6
const FILL_DONE := Color("#EDE6DA")

var state: String = "ready"
var amount: int = 40
var left: int = 3
var daily: int = 3

var _coin_tex: Texture2D
var _video_tex: Texture2D
var _dot_t: float = 0.0
var _mint: bool = false
var _mint_tween: Tween


func _ready() -> void:
	super()
	name = "FreeCoinsRow"
	custom_minimum_size = Vector2(UiShopV2.CARD_W, H + SHADOW_Y)
	size = custom_minimum_size
	_coin_tex = UiAssets.get_chrome_icon("icon_coin")
	_video_tex = UiPopups.icon("icon_video")
	set_process(false)
	_sync()


func configure(p_state: String, p_amount: int, p_left: int, p_daily: int) -> void:
	state = p_state
	amount = p_amount
	left = p_left
	daily = p_daily
	_sync()


func is_tappable() -> bool:
	return state == "ready" or state == "none"


func _sync() -> void:
	disabled = not is_tappable()
	if is_inside_tree():
		set_process(state == "loading" and is_visible_in_tree())
	queue_redraw()


func _apply_state() -> void:
	queue_redraw()


func _process(delta: float) -> void:
	_dot_t += delta
	queue_redraw()


func title_text() -> String:
	return UiShopV2.S_FREE_COINS


func sub_text() -> String:
	match state:
		"none":
			return UiPopups.S_AD_RETRY
		"done":
			return UiShopV2.S_FREE_COINS_DONE
	return UiShopV2.S_FREE_COINS_SUB


func pill_text() -> String:
	return "+%d" % amount


func count_text() -> String:
	return UiShopV2.S_FREE_COINS_LEFT % [left, daily]


## Nagrada stigla: pilula mint T_MINT s (samo promjena boje — isto i s Reduce motion).
func flash_reward() -> void:
	_mint = true
	queue_redraw()
	if _mint_tween != null and _mint_tween.is_valid():
		_mint_tween.kill()
	if not is_inside_tree():
		return
	_mint_tween = create_tween()
	_mint_tween.tween_interval(T_MINT)
	_mint_tween.tween_callback(func() -> void:
		_mint = false
		queue_redraw()
	)


func is_flashing() -> bool:
	return _mint


func pill_width() -> float:
	return PILL_PAD * 2.0 + COIN + 8.0 + UiHomeV3.text_w(900, PILL_PX, pill_text())


## Širina koju trebaju tekstovi (za smoke: sve mora stati u red).
func needed_width() -> float:
	var text_w := maxf(UiHomeV3.text_w(900, TITLE_PX, title_text()), UiHomeV3.text_w(800, SUB_PX, sub_text()))
	var right_w := maxf(pill_width(), UiHomeV3.text_w(800, COUNT_PX, count_text()))
	return 4.0 + PAD + VIDEO.x + TEXT_GAP + text_w + TEXT_GAP + right_w + PAD + 4.0


func _draw() -> void:
	var press := is_pressing() and not disabled
	var dy := 4.0 if press else 0.0
	var w := UiShopV2.CARD_W
	var done := state == "done"
	var fill := FILL_DONE if done else UiShopV2.CARD_YOURS
	UiHomeV3.draw_panel(self, Rect2(0.0, dy, w, H), fill, UiShopV2.RADIUS_CARD, UiShopV2.BORDER,
		UiShopV2.INK, SHADOW_Y - dy, UiShopV2.SHADOW_CARD)
	var cy := dy + H * 0.5
	var faded := Color(1, 1, 1, 0.45) if done else Color.WHITE
	var x := 4.0 + PAD
	if _video_tex != null:
		draw_texture_rect(_video_tex, Rect2(Vector2(x, cy - VIDEO.y * 0.5), VIDEO), false, faded)
	x += VIDEO.x + TEXT_GAP
	var ink := UiShopV2.INK_SUB if done else UiShopV2.INK
	var block := TITLE_PX * 1.05 + 6.0 + SUB_PX * 1.1
	var y := cy - block * 0.5
	UiHomeV3.draw_text(self, 900, TITLE_PX, title_text(), Vector2(x, y), ink)
	UiHomeV3.draw_text(self, 800, SUB_PX, sub_text(), Vector2(x, y + TITLE_PX * 1.05 + 6.0), UiShopV2.INK_SUB)
	# Desno: pilula +N s novčićem, ispod „N / 3 today".
	var pw := pill_width()
	var right := w - 4.0 - PAD
	var stack := PILL_H + 6.0 + COUNT_PX * 1.1
	var pill := Rect2(Vector2(right - pw, cy - stack * 0.5), Vector2(pw, PILL_H))
	var pill_fill := UiShopV2.COIN_TILE
	if done:
		pill_fill = UiShopV2.COINS_SHORT
	elif _mint:
		pill_fill = UiShopV2.OWNED
	draw_style_box(UiShopV2.box(pill_fill, int(PILL_H * 0.5), 3), pill)
	if state == "loading":
		var dx := pill.get_center().x - (DOT * 3.0 + DOT_GAP * 2.0) * 0.5 + DOT * 0.5
		for i in 3:
			var phase := fmod(_dot_t - i * 0.15 + UiShopV2.T_BUSY_DOT, UiShopV2.T_BUSY_DOT) / UiShopV2.T_BUSY_DOT
			var a := 0.25 + 0.75 * clampf(1.0 - absf(phase - 0.4) / 0.4, 0.0, 1.0)
			draw_circle(Vector2(dx + i * (DOT + DOT_GAP), pill.get_center().y), DOT * 0.5, Color(UiShopV2.INK, a))
	else:
		var px := pill.position.x + PILL_PAD
		if _coin_tex != null:
			draw_texture_rect(_coin_tex, Rect2(Vector2(px, pill.get_center().y - COIN * 0.5), Vector2(COIN, COIN)), false, faded)
		UiHomeV3.draw_text(self, 900, PILL_PX, pill_text(), Vector2(px + COIN + 8.0, pill.get_center().y - PILL_PX * 0.5), ink)
	var ct := count_text()
	var cw := UiHomeV3.text_w(800, COUNT_PX, ct)
	UiHomeV3.draw_text(self, 800, COUNT_PX, ct, Vector2(pill.get_center().x - cw * 0.5, pill.end.y + 6.0), UiShopV2.INK_SUB)

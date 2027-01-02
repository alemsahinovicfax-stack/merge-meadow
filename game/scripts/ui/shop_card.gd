class_name ShopCard
extends Control

## Shop v2 · zajednička kartica: bijela (ili `#FFF6D6` kad je tvoje), rub 4 ink, radius 36,
## tvrda sjena 0 10 0. Kartica crta pozadinu, ime i mali PurchaseStatus ispod imena; dugme
## (ShopBuyButton) je dijete koje kartica postavlja u red od 120 px.
## Bez kupovina pravim novcem (v1) sezona / booster / Sir Pip prodaju za coine istim dugmetom kao
## kozmetika: coins.buy → potvrda → kupi; coins.short drhti (ShopBuyButton) i javlja coin_short.

signal coin_buy_requested(sku: String)
signal coin_buy_confirmed(sku: String)
signal coin_short(sku: String)
## Tap na karticu van dugmeta (samo uz `tappable`; npr. otvara sheet — U2, U3a).
signal card_tapped

const DRAG_SCROLL := preload("res://scripts/ui/drag_scroll.gd")
const PAD := 20.0
const NAME_PX := 52
const SUB_PX := 36
const STATUS_H := 56.0

var card_h: float = 200.0
var yours: bool = false
var status_text: String = ""
var status_bg: Color = UiShopV2.STATUS_FAIL_BG
var buy: ShopBuyButton
## Opt-in (U0a za U2 / U3a): kartica se tapka van dugmeta. Pritisak 0,08 s na skalu 0,97 oko
## centra (O7, K5 — kao kartica Ormara), radnja na puštanje (O2); u listi pomak > TAP_SLOP ili
## TouchScroller.cancel_press poništi tap. Dodir na dugme (`buy`) kartica ne vidi kao svoj.
## Stare kartice ga ne uključuju (ponašanje kao prije: kartica ne hvata dodir).
var tappable: bool = false:
	set(v):
		tappable = v
		mouse_filter = Control.MOUSE_FILTER_PASS if v else Control.MOUSE_FILTER_IGNORE
		if not v:
			cancel_press()

var _card_down: bool = false
var _card_travel: float = 0.0
var _press_tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _gui_input(event: InputEvent) -> void:
	if not tappable:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		# Telefon: emulirani miš stiže uz touch — tap ide samo kroz touch (kao HubPressable).
		if mb.device == InputEvent.DEVICE_ID_EMULATION or mb.button_index != MOUSE_BUTTON_LEFT:
			return
		_card_input(mb.pressed, mb.position)
	elif event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		_card_input(t.pressed, t.position)
	elif event is InputEventScreenDrag and _card_down:
		_card_moved((event as InputEventScreenDrag).relative.length())
	elif event is InputEventMouseMotion and _card_down and (event as InputEventMouseMotion).device != InputEvent.DEVICE_ID_EMULATION:
		_card_moved((event as InputEventMouseMotion).relative.length())


func _card_input(pressed: bool, at: Vector2) -> void:
	if pressed:
		# Dugme koje samo prima dodir je svoje; ugašeno s pass_when_idle (Looks „✓ Wearing") pušta karticu.
		if buy != null and buy.visible and buy.mouse_filter != Control.MOUSE_FILTER_IGNORE and buy.get_rect().has_point(at):
			return
		_card_down = true
		_card_travel = 0.0
		_set_card_press(true)
	elif _card_down:
		_card_down = false
		_set_card_press(false)
		card_tapped.emit()


func _card_moved(d: float) -> void:
	_card_travel += d
	if _card_travel > DRAG_SCROLL.TAP_SLOP:
		cancel_press()


## TouchScroller (propagate_call): gesta je postala skrol — kartica ne okida.
func cancel_press() -> void:
	if not _card_down and is_equal_approx(scale.x, 1.0):
		return
	_card_down = false
	_set_card_press(false)


func is_card_pressed() -> bool:
	return _card_down


func _set_card_press(on: bool) -> void:
	if _press_tween != null and _press_tween.is_valid():
		_press_tween.kill()
	pivot_offset = Vector2(UiShopV2.CARD_W, card_h) * 0.5
	var goal := Vector2.ONE * (UiShopV2.PRESS_SCALE if on else 1.0)
	if not is_inside_tree():
		scale = goal
		return
	_press_tween = create_tween()
	_press_tween.tween_property(self, "scale", goal, UiMotion.dur(UiShopV2.T_PRESS)) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Kupljeno (premium / kozmetika: izlog skoči); kartice koje nemaju taj trenutak ne rade ništa.
func show_bought() -> void:
	pass


## `size_key` = UiCoinPrice veličina (S sezona, M Looks / Boosters); prazno = širina po sadržaju.
func _make_buy(size_key: String = "") -> ShopBuyButton:
	buy = ShopBuyButton.new()
	buy.name = "BuyButton"
	add_child(buy)
	buy.size_key = size_key
	buy.resized.connect(_place_buy)
	return buy


func set_card_height(h: float) -> void:
	card_h = h
	custom_minimum_size = Vector2(UiShopV2.CARD_W, h + UiShopV2.SHADOW_CARD_Y)
	size = custom_minimum_size
	_place_buy()
	queue_redraw()


## Red s dugmetom: počinje na `row_top` (unutar kartice), dugme desno, 20 od ruba.
func row_top() -> float:
	return card_h - 4.0 - PAD - float(UiShopV2.BUTTON_H)


func _place_buy() -> void:
	if buy == null:
		return
	buy.size = buy.custom_minimum_size
	buy.position = Vector2(UiShopV2.CARD_W - 4.0 - PAD - buy.size.x, row_top())


func show_status(text: String, bg: Color) -> void:
	status_text = text
	status_bg = bg
	queue_redraw()


func clear_status() -> void:
	if status_text.is_empty():
		return
	status_text = ""
	queue_redraw()


func get_status_text() -> String:
	return status_text


## Stanje dugmeta (UiShopV2.*); kartice ga nadjačaju.
func get_state() -> String:
	return ""


## Tap na dugme u coin stanju → signal; false = nije coin stanje (pozivalac radi svoje).
func _coin_tap(state: String, sku: String) -> bool:
	match state:
		UiShopV2.COINS_BUY:
			coin_buy_requested.emit(sku)
		UiShopV2.COINS_CONFIRM:
			coin_buy_confirmed.emit(sku)
		_:
			return false
	return true


## Cijena na dugmetu: € iz prodavnice dok su kupovine pravim novcem uključene, inače coini
## („10,000", kao header).
static func offer_price_text(sku: String) -> String:
	if MonetizationConfig.iap_enabled():
		return IAPManager.get_price_label(sku)
	return UiCoinPrice.price_text(IAPManager.get_coin_price(sku))


func _draw_card_bg(fill: Color) -> void:
	var r := Rect2(Vector2.ZERO, Vector2(UiShopV2.CARD_W, card_h))
	UiHomeV3.draw_panel(self, r, fill, UiShopV2.RADIUS_CARD, UiShopV2.BORDER, UiShopV2.INK, UiShopV2.SHADOW_CARD_Y, UiShopV2.SHADOW_CARD)


## Ime (52) + opcioni status ili podnaslov u redu dugmeta, vertikalno centrirano.
func _draw_name_block(name_text: String, sub: String = "", x: float = 4.0 + PAD, ink: Color = UiShopV2.INK) -> void:
	var top := row_top()
	var lines := NAME_PX * 1.05
	var second := ""
	var second_h := 0.0
	if not status_text.is_empty():
		second_h = STATUS_H
	elif not sub.is_empty():
		second = sub
		second_h = SUB_PX * 1.1
	var gap := 10.0 if second_h > 0.0 else 0.0
	var y := top + (float(UiShopV2.BUTTON_H) - (lines + gap + second_h)) * 0.5
	UiHomeV3.draw_text(self, 900, NAME_PX, name_text, Vector2(x, y + (lines - NAME_PX) * 0.5), ink)
	y += lines + gap
	if not status_text.is_empty():
		_draw_status(Vector2(x, y))
	elif not second.is_empty():
		UiHomeV3.draw_text(self, 800, SUB_PX, second, Vector2(x, y + (second_h - SUB_PX) * 0.5), UiShopV2.INK_SUB)


func _draw_status(pos: Vector2) -> void:
	var w := 22.0 * 2.0 + UiHomeV3.text_w(900, UiShopV2.FONT_STATUS, status_text)
	draw_style_box(UiShopV2.box(status_bg, 28, 3), Rect2(pos, Vector2(w, STATUS_H)))
	UiHomeV3.draw_text(self, 900, UiShopV2.FONT_STATUS, status_text, pos + Vector2(22.0, (STATUS_H - UiShopV2.FONT_STATUS) * 0.5), UiShopV2.INK)


## Ink krug s krem rubom i kvačicom (EquippedBadge iz Ormara).
func _draw_badge(center: Vector2, d: float) -> void:
	draw_circle(center, d * 0.5, UiShopV2.DISC)
	draw_circle(center, d * 0.5 - 4.0, UiShopV2.INK)
	var k := d / 64.0
	var pts := PackedVector2Array([
		center + Vector2(-9, 1) * k, center + Vector2(-3, 7) * k, center + Vector2(9, -5) * k
	])
	draw_polyline(pts, UiShopV2.DISC, 5.0 * k, true)


## Okvir pregleda (rub 4, radius 24) preko djece koja se ne režu po uglovima: uglovi van
## zaobljenja se prekriju bojom kartice (`bg`), pa nema clip maske ni shadera.
static func draw_frame_masked(canvas: CanvasItem, rect: Rect2, radius: float, border: float, bg: Color) -> void:
	for k in 4:
		var corner := rect.position + Vector2(rect.size.x if k in [1, 2] else 0.0, rect.size.y if k >= 2 else 0.0)
		var sx := -1.0 if k in [1, 2] else 1.0
		var sy := -1.0 if k >= 2 else 1.0
		var c := corner + Vector2(sx * radius, sy * radius)
		var pts := PackedVector2Array([corner])
		var a0 := atan2(-sy, 0.0)
		var a1 := atan2(0.0, -sx)
		for i in 9:
			var t := float(i) / 8.0
			var a := lerp_angle(a1, a0, t)
			pts.append(c + Vector2(cos(a), sin(a)) * radius)
		canvas.draw_colored_polygon(pts, bg)
	var edge := UiShopV2.box(Color.TRANSPARENT, int(radius), int(border))
	edge.draw_center = false
	canvas.draw_style_box(edge, rect)

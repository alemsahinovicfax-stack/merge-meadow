class_name LookSheetButtons
extends ShopCard

## Shop › Looks · red dugmadi pop-upa (U2-a, spec § 5.4). ShopCard bez crteža kartice: ShopPurchaseFlow
## mu pokaže oblačić „Need N more coins" iznad dugmeta, status (iznad reda) i show_bought (bina skoči).
##   ne pripada ti: jedno dugme pune širine (UiCoinPrice „LW"), isto stanje kao kartica u mreži;
##   pripada, ne nosi se: „Wear" pune širine;
##   nosi se: „✓ Wearing" (LH, ne tapa se) + „Take off" (LT) — skida na default slota (Classic Pip,
##            boje sezone, bez ukrasa).
##   Trail v2 (slot s više uključenih), pripada: jedan prekidač pune širine „Wear ○" / „Wearing ●".

signal buy_requested(item_id: String)
signal buy_confirmed(item_id: String)
signal short_tapped(item_id: String)
signal wear_pressed(item_id: String)
signal take_off_pressed(item_id: String)
signal money_pressed(sku: String)
signal bought

const STATUS_ROOM := 72.0
const GAP := 24.0

var item_id: String = ""
var sku: String = ""
var take_off: ShopBuyButton

var _state: String = ""
var _worn: bool = false


func _init() -> void:
	super()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_make_buy(UiShopLooks.SHEET_BUTTON_KEY)
	buy.confirm_mint = true
	buy.clicked.connect(_on_buy)
	buy.short_tapped.connect(_on_short)
	take_off = ShopBuyButton.new()
	take_off.name = "TakeOffButton"
	add_child(take_off)
	take_off.size_key = UiShopLooks.SHEET_TAKE_OFF_KEY
	take_off.visible = false
	take_off.clicked.connect(func() -> void: take_off_pressed.emit(item_id))
	take_off.resized.connect(layout_buttons)


func configure(p_item_id: String, confirm_id: String = "", busy_sku: String = "", pending: bool = false,
		restoring: bool = false) -> void:
	var other_item := p_item_id != item_id
	item_id = p_item_id
	sku = CosmeticCatalog.get_sku(item_id) if CosmeticCatalog.is_iap_item(item_id) else ""
	_state = UiShopLooks.item_state(item_id, confirm_id, busy_sku, pending, restoring)
	_worn = UiShopLooks.is_wearing_state(_state)
	yours = UiShopLooks.is_yours(item_id)
	var two := _state == UiShopV2.WEARING_STATE
	buy.size_key = UiShopLooks.SHEET_WEARING_KEY if two else UiShopLooks.SHEET_BUTTON_KEY
	var label := UiShopV2.S_WEARING if _worn else UiShopV2.S_YOURS
	if _state == UiShopV2.LOCKED_STATE:
		# N-70: pop-up ima mjesta za cijeli razlog („Unlock Frost Orchard first.").
		label = UiShopLooks.locked_label(item_id, true)
	buy.configure(_state, UiShopLooks.price_text(item_id), label)
	if other_item:
		# N-65: druga stvar (‹ ›) — bez „✓ Yours" prošle kupovine; ni prelaz potvrda → kupljeno tuđe
		# stvari ne pušta animaciju kupovine.
		buy.reset_buying()
	take_off.visible = two
	if two:
		take_off.configure(UiShopV2.TAKE_OFF_STATE, "", "", false)
	layout_buttons()
	queue_redraw()


func get_state() -> String:
	return _state


func is_worn() -> bool:
	return _worn


func get_buy_button() -> ShopBuyButton:
	return buy


func get_take_off_button() -> ShopBuyButton:
	return take_off


func show_bought() -> void:
	bought.emit()


func set_card_height(h: float) -> void:
	card_h = h


func row_top() -> float:
	return STATUS_ROOM


func _place_buy() -> void:
	layout_buttons()


func layout_buttons() -> void:
	if buy == null:
		return
	var bw := UiCoinPrice.button_size(buy.size_key).x
	buy.size = buy.custom_minimum_size
	var total := bw
	if take_off != null and take_off.visible:
		total += GAP + UiCoinPrice.button_size(take_off.size_key).x
	var x := (size.x - total) * 0.5
	buy.position = Vector2(x, STATUS_ROOM)
	if take_off != null:
		take_off.size = take_off.custom_minimum_size
		take_off.position = Vector2(x + bw + GAP, STATUS_ROOM)


func _on_buy() -> void:
	clear_status()
	match _state:
		UiShopV2.WEAR_STATE, UiShopV2.SWITCH_OFF_STATE:
			wear_pressed.emit(item_id)
		UiShopV2.SWITCH_ON_STATE:
			take_off_pressed.emit(item_id)
		UiShopV2.MONEY_BUY:
			money_pressed.emit(sku)
		UiShopV2.COINS_BUY:
			if sku.is_empty():
				buy_requested.emit(item_id)
			else:
				_coin_tap(_state, sku)
		UiShopV2.COINS_CONFIRM:
			if sku.is_empty():
				buy_confirmed.emit(item_id)
			else:
				_coin_tap(_state, sku)


func _on_short() -> void:
	if sku.is_empty():
		short_tapped.emit(item_id)
	else:
		coin_short.emit(sku)


func _draw() -> void:
	if not status_text.is_empty():
		var w := 22.0 * 2.0 + UiHomeV3.text_w(900, UiShopV2.FONT_STATUS, status_text)
		_draw_status(Vector2((size.x - w) * 0.5, 0.0))

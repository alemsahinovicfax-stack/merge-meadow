class_name ShopLookCard
extends ShopCard

## Shop › Looks v3 · kartica stavke u mreži 2 kolone (U2-a, spec § 2, § 3). Zamjenjuje ShopCosmeticCard
## i ShopPremiumLookCard: izlog (ShopLookWindow) u luku, daska u boji slota, ime 16/900, opis do 2 reda,
## dugme pune širine. Oznake: NEW (roza pilula) i Special (Sir Pip) gore u sredini luka; značka nošenja
## (breskva, kvačica) gore desno.
## Dodir (spec § 2.6): tap na karticu van dugmeta → `open_requested` (pop-up stavke), na puštanje; skala
## 0,97 tamo i nazad 0,08 s linear (O7, kao kartica Ormara; ne kroz UiMotion, isto uz RM). Pomak > TAP_SLOP
## ili skrol poništi tap. Tap na dugme kupuje direktno:
##   coins.buy → potvrda (mint, traka 3 s) → kupljeno → „Wear" (breskva) → „✓ Wearing" (nošeno).
## Trail v2 (slot s više uključenih): kupljena stvar ima prekidač „Wear ○" / „Wearing ●" — tap ga prebaci.
## Sir Pip (IAP SKU) bez kupovina pravim novcem ide za coine istim dugmetom (ShopCard.coin_*, flow).

signal open_requested(item_id: String)
## Prst je sjeo na karticu: pop-up može početi pripremu bine prije puštanja (pravilo 6).
signal press_started(item_id: String)
signal buy_requested(item_id: String)
signal buy_confirmed(item_id: String)
signal short_tapped(item_id: String)
signal wear_pressed(item_id: String)
## Trail v2: uključen prekidač → isključi (slot s više uključenih; ostali slotovi skidaju u pop-upu).
signal take_off_pressed(item_id: String)
## Sir Pip uz uključene kupovine pravim novcem.
signal buy_pressed(sku: String)

const TAG_Z := UiPip.HOST_LIFT + 14
const T_CARD_PRESS := 0.08

var item_id: String = ""
var sku: String = ""
var slot: String = ""
var window: ShopLookWindow
## Stari ključ (mješoviti smokeovi, ui_redesign_capture): izlog kartice.
var preview: ShopLookWindow:
	get:
		return window

var _state: String = ""
var _worn: bool = false
var _new: bool = false
var _desc: Array[String] = []
var _tags: Control
var _special: SpecialTag


func _init() -> void:
	super()
	tappable = true


func _ready() -> void:
	_ensure()


func _ensure() -> void:
	if window != null:
		return
	set_card_height(UiShopLooks.CARD_H)
	window = ShopLookWindow.new()
	window.name = "LookWindow"
	window.position = Vector2(UiShopLooks.CARD_PAD, UiShopLooks.CARD_PAD)
	window.size = Vector2(UiShopLooks.CARD_W - UiShopLooks.CARD_PAD * 2.0, UiShopLooks.WINDOW_H)
	add_child(window)
	_tags = Control.new()
	_tags.name = "CardTags"
	_tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tags.z_index = TAG_Z
	_tags.position = window.position
	_tags.size = window.size
	_tags.draw.connect(_draw_tags)
	add_child(_tags)
	_make_buy(UiShopLooks.BUTTON_KEY)
	buy.confirm_mint = true
	# „✓ Wearing" (i drugo stanje bez radnje) ne guta tap: kartica otvori pop-up (Take off je tamo).
	buy.pass_when_idle = true
	buy.tap_sfx = "ui_tap"
	buy.clicked.connect(_on_buy)
	buy.short_tapped.connect(_on_short)
	card_tapped.connect(_emit_open)


func configure(p_item_id: String, confirm_id: String = "", busy_sku: String = "", pending: bool = false,
		restoring: bool = false) -> void:
	_ensure()
	item_id = p_item_id
	slot = CosmeticCatalog.get_slot(item_id)
	sku = CosmeticCatalog.get_sku(item_id) if CosmeticCatalog.is_iap_item(item_id) else ""
	_state = UiShopLooks.item_state(item_id, confirm_id, busy_sku, pending, restoring)
	_worn = UiShopLooks.is_wearing_state(_state)
	yours = UiShopLooks.is_yours(item_id)
	var fill := UiShopV2.CARD_YOURS if yours else UiShopV2.CREAM
	window.configure(item_id, fill)
	_sync_special()
	var label := UiShopV2.S_WEARING if _worn else UiShopV2.S_YOURS
	if _state == UiShopV2.LOCKED_STATE:
		# N-70: zaključan sezonski ukras — katanac + ime sezone umjesto cijene (tap kaže razlog).
		label = UiShopLooks.locked_label(item_id, false)
	buy.configure(_state, UiShopLooks.price_text(item_id), label)
	_desc = UiShopLooks.wrap(CosmeticCatalog.get_description(item_id), 700, UiShopLooks.DESC_PX,
		UiShopLooks.CARD_W - UiShopLooks.CARD_PAD * 2.0 - 8.0, 2)
	queue_redraw()
	_tags.queue_redraw()


## Build 24: oznaka NEW (stranica je pali za nove nekupljene stvari u ovoj posjeti).
func set_new(on: bool) -> void:
	_ensure()
	if _new == on:
		return
	_new = on
	_tags.queue_redraw()


func is_new_shown() -> bool:
	return _new


## Upravo kupljeno / obučeno: izlog skoči (Pip skin `stage_hop`; Meadow i Trail kao ItemPreview).
func show_bought() -> void:
	if window != null:
		window.hop()


func get_state() -> String:
	return _state


func is_worn() -> bool:
	return _worn


func get_buy_button() -> ShopBuyButton:
	return buy


func _sync_special() -> void:
	var want := CosmeticCatalog.is_iap_item(item_id)
	if not want:
		if _special != null:
			_special.visible = false
		return
	if _special == null:
		# Ime i veličina kao stara premium kartica (ads_only_design_smoke: „PremiumTag", L).
		_special = SpecialTag.new()
		_special.name = "PremiumTag"
		_special.size_key = "L"
		_special.z_index = TAG_Z
		add_child(_special)
	_special.visible = true
	var sz := SpecialTag.tag_size("L")
	_special.position = window.position + Vector2((window.size.x - sz.x) * 0.5, 14.0)


func _on_buy() -> void:
	clear_status()
	match _state:
		UiShopV2.WEAR_STATE, UiShopV2.SWITCH_OFF_STATE:
			wear_pressed.emit(item_id)
		UiShopV2.SWITCH_ON_STATE:
			take_off_pressed.emit(item_id)
		UiShopV2.MONEY_BUY:
			buy_pressed.emit(sku)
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


# ── Dodir kartice (O7: 0,08 s linear, kao Ormar; ShopCard vodi tap, ovdje samo skala i širina) ──


func _card_input(pressed: bool, at: Vector2) -> void:
	var was := is_card_pressed()
	super(pressed, at)
	if pressed and not was and is_card_pressed():
		press_started.emit(item_id)


func _set_card_press(on: bool) -> void:
	if _press_tween != null and _press_tween.is_valid():
		_press_tween.kill()
	pivot_offset = Vector2(UiShopLooks.CARD_W, card_h) * 0.5
	var goal := Vector2.ONE * (UiShopV2.PRESS_SCALE if on else 1.0)
	if not is_inside_tree():
		scale = goal
		return
	_press_tween = create_tween()
	_press_tween.tween_property(self, "scale", goal, T_CARD_PRESS).set_trans(Tween.TRANS_LINEAR)


func set_card_height(h: float) -> void:
	card_h = h
	custom_minimum_size = Vector2(UiShopLooks.CARD_W, h + UiShopV2.SHADOW_CARD_Y)
	size = custom_minimum_size
	_place_buy()
	queue_redraw()


## Dugme pune širine, pri dnu kartice.
func row_top() -> float:
	return card_h - UiShopLooks.CARD_PAD - 128.0


func _place_buy() -> void:
	if buy == null:
		return
	buy.size = buy.custom_minimum_size
	buy.position = Vector2((UiShopLooks.CARD_W - buy.size.x) * 0.5, row_top())


func _emit_open() -> void:
	open_requested.emit(item_id)


# ── Crtanje ──────────────────────────────────────────────────────────────────


func _draw() -> void:
	var w := UiShopLooks.CARD_W
	var fill := UiShopV2.CARD_YOURS if yours else UiShopV2.CREAM
	UiHomeV3.draw_panel(self, Rect2(Vector2.ZERO, Vector2(w, card_h)), fill, UiShopLooks.CARD_RADIUS,
		UiShopLooks.CARD_BORDER, UiShopV2.INK, UiShopV2.SHADOW_CARD_Y, UiShopV2.SHADOW_CARD)
	var wr := Rect2(window.position, window.size) if window != null else Rect2()
	# Daska ispod izloga u boji slota.
	var plank := Rect2(wr.position.x + 10.0, wr.end.y, wr.size.x - 20.0, UiShopLooks.PLANK_H)
	draw_style_box(UiShopV2.box(UiShopLooks.slot_color(slot), 8, 3), plank)
	var x := UiShopLooks.CARD_PAD + 4.0
	var y := plank.end.y + UiShopLooks.ROW_GAP
	var name_w := w - x * 2.0
	var title := UiShopLooks.ellipsize(CosmeticCatalog.get_title(item_id), 900, UiShopLooks.NAME_PX, name_w)
	UiHomeV3.draw_text(self, 900, UiShopLooks.NAME_PX, title, Vector2(x, y), UiShopV2.INK)
	y += 52.0 + 4.0
	for line in _desc:
		UiHomeV3.draw_text(self, 700, UiShopLooks.DESC_PX, line, Vector2(x, y), UiShopV2.INK_SUB)
		y += UiShopLooks.DESC_LINE
	if not status_text.is_empty():
		_draw_status(Vector2(x, row_top() - ShopCard.STATUS_H - 6.0))


func _draw_tags() -> void:
	var c := Vector2(_tags.size.x * 0.5, 40.0)
	if _new:
		var shift := 0.0
		if _special != null and _special.visible:
			shift = SpecialTag.tag_size("L").y + 14.0
		UiShopLooks.draw_new_pill(_tags, c + Vector2(0.0, shift))
	if _worn:
		UiShopLooks.draw_worn_badge(_tags, Vector2(_tags.size.x - 58.0, 58.0))

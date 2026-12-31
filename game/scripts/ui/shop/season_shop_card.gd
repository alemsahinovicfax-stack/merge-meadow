class_name SeasonShopCard
extends ShopCard

## Shop › Seasons (U1, plan-ugradnje § 6.4): kartica jedne sezone u listi (spec § 3).
## Visina iz liste (3 kartice pune tab, stranica Seasons), širina CARD_W. Umjetnost (SeasonCardArt)
## u rectu unutar ruba; preko nje ime, tagline, oznaka, info naljepnica i dugme (ShopBuyButton S).
## Medaljon plaćene teme (#16) ostaje na Home kartici, u Campu, Journalu i na ekranu plijena — Shop
## kartica ga nema (odluka koordinatora 2026-12-29: scena kartice je već sama tema). Ime čvora
## „SeasonCard_<id>" (sonde).
## Tap na karticu van dugmeta (puštanje, ShopCard.tappable) → pop-up sezone; dugme radi isto što i
## veliko dugme pop-upa (kupi / otključaj / Open on Home). Kartica ne kupuje sama: signali idu stranici,
## a ona toku kupovine (ShopPurchaseFlow).

signal open_requested(season_id: String)
signal home_requested(season_id: String)
signal free_confirm_requested(season_id: String)
signal free_unlock_requested(season_id: String)
signal free_short(season_id: String)
signal money_buy_requested(sku: String)

var season_id: String = ""
## SKU plaćene sezone; "" za besplatnu (sonde: offered_skus čita ovo polje).
var sku: String = ""
var def: SeasonDef
var art: SeasonCardArt
var card_state: String = ""
var _overlay: _Overlay
var _btn_state: String = ""
var _info_rect: Rect2
var _build_step: int = 0


class _Overlay:
	extends Control
	var card: SeasonShopCard

	func _draw() -> void:
		card._draw_overlay(self)


func _init() -> void:
	super()
	art = SeasonCardArt.new()
	art.position = Vector2(float(UiShopV2.BORDER), float(UiShopV2.BORDER))
	add_child(art)
	_overlay = _Overlay.new()
	_overlay.card = self
	_overlay.name = "Overlay"
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	_make_buy(UiCoinPrice.S)
	buy.clicked.connect(_on_buy)
	buy.short_tapped.connect(_on_short)
	tappable = true
	card_tapped.connect(_on_card_tapped)


## Sezona kartice (bez gradnje umjetnosti — ona ide kroz build_step).
func bind(p_def: SeasonDef) -> void:
	def = p_def
	season_id = def.id if def != null else ""
	sku = def.iap_product_id if def != null and def.is_paid() else ""
	name = "SeasonCard_%s" % season_id


## Korak gradnje (≤ 2,5 ms): umjetnost u 3 koraka. true = kartica gotova.
func build_step() -> bool:
	if def == null:
		return true
	return art.setup_step(season_id)


func is_built() -> bool:
	return art.is_ready()


func set_card_height(h: float) -> void:
	super(h)
	art.size = Vector2(float(UiShopV2.CARD_W) - 2.0 * float(UiShopV2.BORDER), h - 2.0 * float(UiShopV2.BORDER))
	_overlay.size = Vector2(float(UiShopV2.CARD_W), h)


## Stanje iz GameState / toka kupovine; `pop` = dugme skoči kad se stanje promijeni.
func apply(confirm_id: String, busy_sku: String = "", restoring: bool = false, pop: bool = true) -> void:
	if def == null:
		return
	card_state = UiSeasonShop.state_for(def, confirm_id, busy_sku, restoring)
	_btn_state = UiSeasonShop.button_state(card_state, def, busy_sku, restoring)
	buy.visible = not _btn_state.is_empty()
	if buy.visible:
		buy.configure(_btn_state, UiSeasonShop.button_price(def), UiShopV2.S_YOURS, pop)
	art.dim = "chain" if card_state == UiSeasonShop.CHAIN else ("soon" if card_state == UiSeasonShop.SOON else "")
	yours = card_state in [UiSeasonShop.OWNED, UiSeasonShop.ACTIVE]
	queue_redraw()
	_overlay.queue_redraw()


## Stanje dugmeta (UiShopV2.*) — sonde i smokeovi; lanac / uskoro: stanje kartice. Ugovor stare
## kartice ostaje: tvoja sezona je „play" (dugme crta „Open on Home", UiShopV2.HOME_STATE).
func get_state() -> String:
	if _btn_state == UiShopV2.HOME_STATE:
		return UiShopV2.PLAY_STATE
	return _btn_state if not _btn_state.is_empty() else card_state


## Stanje lica dugmeta kakvo se crta (home, unlock, locked…).
func get_button_state() -> String:
	return _btn_state


func flower_count() -> int:
	return art.flower_count()


func get_card_state() -> String:
	return card_state


func get_buy_button() -> ShopBuyButton:
	return buy


func get_name_text() -> String:
	return def.display_name if def != null else ""


func get_price_text() -> String:
	return buy.price if buy != null and buy.visible else ""


func get_info_rect() -> Rect2:
	return _info_rect


## Fokus liste: samo kartica u fokusu se miče.
func set_focus(on: bool) -> void:
	art.set_focus(on)


## Pravougaonik umjetnosti u globalnim koordinatama (pop-up raste iz njega).
func art_global_rect() -> Rect2:
	return art.get_global_rect()


# --- tapovi ---


func _on_card_tapped() -> void:
	Sfx.play("ui_tap")
	open_requested.emit(season_id)


func _on_buy() -> void:
	clear_status()
	tap_button()


## Dugme kartice i veliko dugme pop-upa rade isto (stanje kartice).
func tap_button() -> void:
	match card_state:
		UiSeasonShop.OWNED, UiSeasonShop.ACTIVE:
			home_requested.emit(season_id)
		UiSeasonShop.BUY, UiSeasonShop.SHORT:
			_coin_tap(_btn_state, sku)
		UiSeasonShop.CONFIRM:
			if def.is_paid():
				_coin_tap(UiShopV2.COINS_CONFIRM, sku)
			else:
				free_unlock_requested.emit(season_id)
		UiSeasonShop.READY:
			free_confirm_requested.emit(season_id)
		UiSeasonShop.MONEY:
			if _btn_state == UiShopV2.MONEY_BUY:
				money_buy_requested.emit(sku)


func _on_short() -> void:
	if card_state == UiSeasonShop.SHORT:
		coin_short.emit(sku)
	elif card_state == UiSeasonShop.PROGRESS:
		free_short.emit(season_id)


# --- crtanje ---


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, Vector2(float(UiShopV2.CARD_W), card_h))
	if card_state == UiSeasonShop.ACTIVE:
		var g := UiSeasonShop.ACTIVE_RING
		draw_style_box(UiShopV2.box(UiSeasonShop.ACTIVE_RING_COLOR, UiShopV2.RADIUS_CARD + int(g)), r.grow(g))
	_draw_card_bg(UiShopV2.CARD)


func _draw_overlay(ci: CanvasItem) -> void:
	if def == null:
		return
	var dark := art.is_dark()
	var ink := UiSeasonShop.INK_DARK_CARD if dark else UiSeasonShop.INK_LIGHT_CARD
	var glow := UiSeasonShop.GLOW_DARK if dark else UiSeasonShop.GLOW_LIGHT
	var w := float(UiShopV2.CARD_W)
	# Oznaka gore desno.
	var chip: Array = UiSeasonShop.chip_for(def, card_state)
	var chip_left := w - UiSeasonShop.CHIP_RIGHT
	if not str(chip[0]).is_empty():
		var cr := UiSeasonShop.draw_chip(ci, str(chip[0]), str(chip[1]), w - UiSeasonShop.CHIP_RIGHT, UiSeasonShop.CHIP_TOP)
		chip_left = cr.position.x
	# Ime + tagline.
	var name_max := chip_left - UiSeasonShop.NAME_POS.x - 24.0
	UiSeasonShop.draw_glow_text(ci, 900, UiSeasonShop.NAME_PX, def.display_name, UiSeasonShop.NAME_POS, ink, glow, name_max)
	if not def.tagline.is_empty():
		var tag_ink := Color(ink, 0.9)
		UiSeasonShop.draw_glow_text(ci, 800, UiSeasonShop.TAG_PX, def.tagline, Vector2(UiSeasonShop.NAME_POS.x, UiSeasonShop.TAG_TOP), tag_ink, glow, w - UiSeasonShop.NAME_POS.x * 2.0)
	# Info naljepnica dolje lijevo, dno poravnato s licem dugmeta.
	var rows := UiSeasonShop.info_rows(def, card_state)
	var bottom := row_top() + float(UiShopV2.BUTTON_H)
	_info_rect = UiSeasonShop.draw_info(ci, rows, 4.0 + PAD, bottom)
	if not status_text.is_empty():
		_draw_status_on(ci, Vector2(4.0 + PAD, bottom - UiSeasonShop.INFO_MIN_H - STATUS_H - 12.0))


func _draw_status_on(ci: CanvasItem, pos: Vector2) -> void:
	var tw := 22.0 * 2.0 + UiHomeV3.text_w(900, UiShopV2.FONT_STATUS, status_text)
	ci.draw_style_box(UiShopV2.box(status_bg, 28, 3), Rect2(pos, Vector2(tw, STATUS_H)))
	UiHomeV3.draw_text(ci, 900, UiShopV2.FONT_STATUS, status_text, pos + Vector2(22.0, (STATUS_H - UiShopV2.FONT_STATUS) * 0.5), UiShopV2.INK)


func show_status(text: String, bg: Color) -> void:
	super(text, bg)
	_overlay.queue_redraw()


func clear_status() -> void:
	super()
	_overlay.queue_redraw()

class_name SeasonSheetBuy
extends ShopCard

## Shop › Seasons pop-up (U1): red kupovine u ladici — napomena (ili dva reda uslova besplatne
## sezone) lijevo, veliko dugme (UiCoinPrice L) desno. Ogledalo kartice iz liste: isto stanje,
## isti tapovi (kartica.tap_button), pa tok kupovine (ShopPurchaseFlow) ne zna za pop-up osim što
## stranica, dok je pop-up otvoren, za tu sezonu vraća OVAJ red (card_for_sku): oblačić „Need N
## more coins" i status stoje iznad dugmeta pop-upa, ne iznad kartice ispod.
## Odstupanje od mockupa: dugme nije cijele širine (UiCoinPrice nema takvu veličinu; L = 360 × 132).
## Review (N-58): dugme okida na puštanje (O2), kao X, čipovi i tierovi pop-upa — potez s dugmeta
## prema ručki ladice ne naoruža ni ne kupi. N-60: status kupovine (Cancelled / Pending / Didn't go
## through) stoji na mjestu napomene dok ga sljedeći tap ne skloni.

const NOTE_PX := 35.0
const ROW_GAP := 13.0
const REQ_ICON := 48.0
const REQ_LABEL_W := 341.0
const REQ_VALUE_W := 197.0
const BAR_H := 21.0
const S_RUNS := "Runs & Arena"
const S_COINS := "Coins"

var card: SeasonShopCard
var row_w: float = 1000.0
var _rows: Array = []
var _note_bold: String = ""
var _note_text: String = ""
var _short: bool = false
## Testovi (N-60): status koji je zadnji _draw stvarno nacrtao ("" = nijedan) i gdje.
var _drawn_status: String = ""
var _drawn_status_rect: Rect2 = Rect2()


func _init() -> void:
	super()
	name = "SeasonSheetBuy"
	_make_buy(UiCoinPrice.L)
	buy.action_on_release = true
	buy.clicked.connect(_on_clicked)
	buy.short_tapped.connect(_on_short)


func set_row_width(w: float) -> void:
	row_w = w
	card_h = UiCoinPrice.footprint(UiCoinPrice.L).y
	custom_minimum_size = Vector2(w, card_h)
	size = custom_minimum_size
	_place_buy()
	queue_redraw()


func _place_buy() -> void:
	if buy == null:
		return
	buy.size = buy.custom_minimum_size
	buy.position = Vector2(row_w - buy.size.x, 0.0)


## Stanje iz kartice liste (stranica zove poslije svakog refresh-a).
func sync_from(p_card: SeasonShopCard, pop: bool = true) -> void:
	if p_card != card:
		clear_status()
	card = p_card
	if card == null or card.def == null:
		buy.visible = false
		return
	var st := card.get_card_state()
	var btn := card.get_button_state() if card.buy.visible else ""
	buy.visible = not btn.is_empty() and st not in [UiSeasonShop.CHAIN, UiSeasonShop.SOON]
	if buy.visible:
		buy.configure(btn, UiSeasonShop.button_price(card.def), UiShopV2.S_YOURS, pop)
	_build_note(card.def, st)
	queue_redraw()


func get_state() -> String:
	if not buy.visible:
		return card.get_card_state() if card != null else ""
	return UiShopV2.PLAY_STATE if buy.state == UiShopV2.HOME_STATE else buy.state


func get_buy_button() -> ShopBuyButton:
	return buy


func get_note_text() -> String:
	if not _rows.is_empty():
		return "%s %s" % [str(_rows[0]["bold"]), str(_rows[0]["text"])]
	return (_note_bold + " " + _note_text).strip_edges()


func _on_clicked() -> void:
	clear_status()
	if card != null:
		card.tap_button()


func drawn_status() -> String:
	return _drawn_status


func drawn_status_rect() -> Rect2:
	return _drawn_status_rect


func _on_short() -> void:
	if card != null:
		card._on_short()


func _build_note(def: SeasonDef, st: String) -> void:
	_rows = []
	_note_bold = ""
	_note_text = ""
	_short = false
	match st:
		UiSeasonShop.BUY, UiSeasonShop.MONEY:
			_note_bold = ShopCard.offer_price_text(def.iap_product_id)
			if not MonetizationConfig.iap_enabled():
				_note_bold += " coins"
			_note_text = " · one-time, yours to keep"
		UiSeasonShop.CONFIRM:
			if def.is_paid():
				var have := int(GameState.wallet_coins)
				var price := IAPManager.get_coin_price(def.iap_product_id)
				_note_bold = UiSeasonShop.S_TAP_AGAIN
				_note_text = " · %s → %s" % [UiChrome.format_count(have), UiChrome.format_count(maxi(0, have - price))]
			else:
				_note_bold = UiSeasonShop.S_TAP_AGAIN_FREE
				_note_text = " · " + UiSeasonShop.S_FREE_KEEP.to_lower()
		UiSeasonShop.SHORT:
			var price := IAPManager.get_coin_price(def.iap_product_id)
			_note_bold = UiChrome.format_count(maxi(1, price - int(GameState.wallet_coins)))
			_note_text = UiSeasonShop.S_MORE_COINS + " · " + S_RUNS
			_short = true
		UiSeasonShop.OWNED:
			_note_bold = UiShopV2.S_YOURS
			_note_text = " · switch to it on Home any time"
		UiSeasonShop.ACTIVE:
			_note_bold = "Playing on Home now"
		UiSeasonShop.PROGRESS, UiSeasonShop.READY:
			_rows = _req_rows(def)
		UiSeasonShop.CHAIN:
			var prev := SeasonCatalog.get_def(SeasonCatalog.previous_free_id(def))
			_note_bold = "Unlock %s first" % (prev.display_name if prev != null else "")
			_note_text = " · free with progress"
		UiSeasonShop.SOON:
			_note_bold = UiSeasonShop.S_FREE
			_note_text = " · " + UiSeasonShop.S_LATER


func _req_rows(def: SeasonDef) -> Array:
	var have := int(GameState.wallet_coins)
	var fid := UiSeasonShop.unlock_flower_id(def)
	var got := GameState.star3_flower_count_for_unlock(def.id)
	var need := def.t3_flowers_required
	return [
		{
			"icon": UiAssets.get_chrome_icon("icon_coin"), "crop": false, "label": S_COINS,
			"k": float(have) / maxf(1.0, float(def.coins_cost)), "ok": have >= def.coins_cost,
			"bold": UiChrome.format_count(mini(have, def.coins_cost)), "text": "/" + UiChrome.format_count(def.coins_cost),
		},
		{
			"icon": FlowerAssets.get_texture(fid, 3) if not fid.is_empty() else null, "crop": true,
			"label": (GameState.get_seed_display_name(fid) + " T3") if not fid.is_empty() else "",
			"k": float(got) / maxf(1.0, float(need)), "ok": got >= need,
			"bold": str(mini(got, need)), "text": "/" + str(need),
		},
	]


func _draw() -> void:
	var right := (buy.position.x - 24.0) if buy.visible else row_w
	var mid := UiCoinPrice.button_size(UiCoinPrice.L).y * 0.5
	_drawn_status = ""
	_drawn_status_rect = Rect2()
	if not status_text.is_empty():
		# Pilula kao na kartici liste (ShopCard._draw_status), na mjestu napomene, lijevo od dugmeta
		# (smoke provjeri da stane i najduža, „Didn't go through").
		var pos := Vector2(0.0, mid - STATUS_H * 0.5)
		_draw_status(pos)
		_drawn_status = status_text
		_drawn_status_rect = Rect2(pos, Vector2(44.0 + UiHomeV3.text_w(900, UiShopV2.FONT_STATUS, status_text), STATUS_H))
		return
	if not _rows.is_empty():
		var line_h := NOTE_PX * 1.2
		var total := line_h * 2.0 + ROW_GAP
		var y := mid - total * 0.5
		for r in _rows:
			_draw_req(r, y, line_h, right)
			y += line_h + ROW_GAP
		return
	if _note_bold.is_empty() and _note_text.is_empty():
		return
	var x := 0.0
	var ty := mid - NOTE_PX * 0.5
	if not _note_bold.is_empty():
		UiHomeV3.draw_text(self, 900, NOTE_PX, _note_bold, Vector2(x, ty), UiShopV2.INK, 0.0, true)
		x += UiHomeV3.text_w(900, NOTE_PX, _note_bold, 0.0, true)
	if _short:
		# „N more coins" + traka do cijene.
		var tail := UiSeasonShop.S_MORE_COINS
		UiHomeV3.draw_text(self, 800, NOTE_PX, tail, Vector2(x, ty), UiShopV2.INK_SUB)
		x += UiHomeV3.text_w(800, NOTE_PX, tail) + 16.0
		var price := IAPManager.get_coin_price(card.def.iap_product_id) if card != null and card.def != null else 1
		var k := clampf(float(GameState.wallet_coins) / maxf(1.0, float(price)), 0.0, 1.0)
		var bw := maxf(80.0, right - x)
		_bar(Rect2(Vector2(x, mid - BAR_H * 0.5), Vector2(bw, BAR_H)), k, false)
		return
	if not _note_text.is_empty():
		var max_w := right - x
		var t := _note_text
		while t.length() > 1 and UiHomeV3.text_w(800, NOTE_PX, t) > max_w:
			t = t.substr(0, t.length() - 2) + "…"
		UiHomeV3.draw_text(self, 800, NOTE_PX, t, Vector2(x, ty), UiShopV2.INK_SUB)


func _draw_req(r: Dictionary, y: float, line_h: float, right: float) -> void:
	var mid := y + line_h * 0.5
	var x := 0.0
	var icon: Texture2D = r.get("icon")
	if icon != null:
		var src := CampPlantDraw._crop_rect(icon) if bool(r["crop"]) else Rect2(Vector2.ZERO, icon.get_size())
		var k := REQ_ICON / maxf(1.0, maxf(src.size.x, src.size.y))
		var d := src.size * k
		draw_texture_rect_region(icon, Rect2(Vector2(x + (REQ_ICON - d.x) * 0.5, mid - d.y * 0.5), d), src)
	x += REQ_ICON + 16.0
	var label := str(r["label"])
	var lw := minf(REQ_LABEL_W, right - x - REQ_VALUE_W - 120.0)
	while label.length() > 1 and UiHomeV3.text_w(900, NOTE_PX, label) > lw:
		label = label.substr(0, label.length() - 2) + "…"
	UiHomeV3.draw_text(self, 900, NOTE_PX, label, Vector2(x, mid - NOTE_PX * 0.5), UiShopV2.INK)
	x += lw + 16.0
	var ok_w := 40.0
	var bar_w := maxf(60.0, right - x - REQ_VALUE_W - ok_w - 16.0)
	_bar(Rect2(Vector2(x, mid - BAR_H * 0.5), Vector2(bar_w, BAR_H)), clampf(float(r["k"]), 0.0, 1.0), bool(r["ok"]))
	x += bar_w + 16.0
	var bold := str(r["bold"])
	var text := str(r["text"])
	var vw := UiHomeV3.text_w(900, NOTE_PX, bold, 0.0, true) + UiHomeV3.text_w(800, NOTE_PX, text, 0.0, true)
	var vx := x + REQ_VALUE_W - vw
	UiHomeV3.draw_text(self, 900, NOTE_PX, bold, Vector2(vx, mid - NOTE_PX * 0.5), UiShopV2.INK, 0.0, true)
	UiHomeV3.draw_text(self, 800, NOTE_PX, text, Vector2(vx + UiHomeV3.text_w(900, NOTE_PX, bold, 0.0, true), mid - NOTE_PX * 0.5), UiShopV2.INK_SUB, 0.0, true)
	if bool(r["ok"]):
		UiHomeV3.draw_text(self, 900, NOTE_PX, "✓", Vector2(right - 32.0, mid - NOTE_PX * 0.5), UiSeasonShop.OK_INK)


func _bar(r: Rect2, k: float, full: bool) -> void:
	draw_style_box(UiShopV2.box(UiSeasonShop.BAR_BG, int(r.size.y * 0.5)), r)
	if k > 0.0:
		var fw := maxf(r.size.y, r.size.x * k)
		draw_style_box(UiShopV2.box(UiSeasonShop.BAR_FULL if full else UiSeasonShop.BAR_FILL, int(r.size.y * 0.5)), Rect2(r.position, Vector2(fw, r.size.y)))

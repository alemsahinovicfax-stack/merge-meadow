class_name ShopSupportCard
extends ShopCard

## Shop v2 · Support kartice (U3a, spec shop-boosters § 3; „card flat": tap na karticu ne radi ništa).
##   remove_ads   — disk 140 (video ikona precrtana) · „Remove Ads" / „No ads between runs" · dugme
##                  (kupljeno → „✓ Ads off").
##   starter_pack — pločice sadržaja (coini · Pip Blossom iz riga · 5 sjemenki × 10), pa red „Starter
##                  Pack" / „Coins, a look for Pip and seeds" · dugme (kupljeno → „✓ Claimed").
##                  Bez „6d left" odbrojavanja i bez vela „Expired" (Pillar 2, spec § 3). Ponuda i dalje
##                  ističe poslije 7 dana (GameState / IAPManager, N-26 u izvještaju U3a): istekla se
##                  ne nudi — kartica se ne crta.
## Bez kupovina pravim novcem (MonetizationConfig.iap_enabled() == false, O1): dugme „Not available"
## (UiShopV2.NA_STATE, bez cijene u €), tap = drhtaj + `ui_denied` + `na_tapped` (stranica pokaže
## oblačić „Not available in your country yet"). Kupljeno ostaje „✓ …" i tada.

signal buy_pressed(sku: String)
signal na_tapped(sku: String)

const STARTER_TILES_H := 240.0
const COIN_TILE_W := 236.0
const SKIN_TILE_W := 296.0
const TILE_GAP := 16.0
const DISC_D := 140.0
const DISC_ART := 76.0
const DISC_EDGE := 6.0
const DISC_GAP := 26.0
const ROW_GAP := 20.0

var sku: String = ""
var _state: String = ""
var _starter_state: String = ""
var _offered: bool = true


func setup(p_sku: String) -> void:
	sku = p_sku
	if sku == MonetizationConfig.SKU_STARTER_PACK:
		set_card_height(4.0 + PAD + STARTER_TILES_H + ROW_GAP + float(UiShopV2.BUTTON_H) + PAD + 4.0)
		var tiles := _Tiles.new()
		tiles.name = "StarterContent"
		tiles.card = self
		tiles.position = Vector2(4.0 + PAD, 4.0 + PAD)
		tiles.size = Vector2(UiShopV2.CARD_W - 8.0 - PAD * 2.0, STARTER_TILES_H)
		add_child(tiles)
	else:
		set_card_height(4.0 + PAD + DISC_D + PAD + 4.0)
	_make_buy(UiCoinPrice.M)
	buy.clicked.connect(_on_buy)
	buy.short_tapped.connect(_on_denied)


func row_top() -> float:
	if sku == MonetizationConfig.SKU_REMOVE_ADS:
		return (card_h - float(UiShopV2.BUTTON_H)) * 0.5
	return super()


func apply(busy_sku: String, pending: bool, restoring: bool) -> void:
	var label := UiShopV2.S_ADS_OFF
	var starter := sku == MonetizationConfig.SKU_STARTER_PACK
	if starter:
		label = UiShopV2.S_CLAIMED
		_starter_state = UiShopV2.starter_state(busy_sku)
	if IAPManager.owns_product(sku):
		_state = UiShopV2.OWNED_STATE
	elif not MonetizationConfig.iap_enabled():
		_state = UiShopV2.NA_STATE
	else:
		_state = UiShopV2.money_state(sku, busy_sku, pending, restoring)
	_offered = not (starter and _starter_state == UiShopV2.STARTER_EXPIRED)
	visible = _offered
	yours = _state == UiShopV2.OWNED_STATE
	# Cijena u € samo kad kupovina radi; „Not available" je nosi u sebi (UiCoinPrice.NA).
	var price := IAPManager.get_price_label(sku) if _state.begins_with("money.") else ""
	# Lice „Not available" crta svoj tekst samo uz podrazumijevani owned_label (ShopBuyButton._draw).
	buy.configure(_state, price, label if _state == UiShopV2.OWNED_STATE else UiShopV2.S_YOURS)
	queue_redraw()
	for c in get_children():
		if c is _Tiles:
			c.queue_redraw()


func get_state() -> String:
	return _state


func get_starter_state() -> String:
	return _starter_state


## Ponuda se crta (istekli Starter Pack ne).
func is_offered() -> bool:
	return _offered


## Prodaje za pravi novac upravo sada: stanje `money.*` (cijena, tri tačke, prigušeno).
func sells_for_money() -> bool:
	return _offered and _state.begins_with("money.")


## Veo „Expired" je uklonjen (spec § 3); ostaje za stare testove.
func is_expired_veil_visible() -> bool:
	return false


func _on_buy() -> void:
	clear_status()
	if _state == UiShopV2.MONEY_BUY:
		buy_pressed.emit(sku)


func _on_denied() -> void:
	if _state == UiShopV2.NA_STATE:
		na_tapped.emit(sku)


func _draw() -> void:
	_draw_card_bg(UiShopV2.CARD_YOURS if yours else UiShopV2.CARD)
	if sku == MonetizationConfig.SKU_REMOVE_ADS:
		var c := Vector2(4.0 + PAD + DISC_D * 0.5, card_h * 0.5)
		draw_circle(c, DISC_D * 0.5, UiShopV2.INK)
		draw_circle(c, DISC_D * 0.5 - DISC_EDGE, UiShopV2.COIN_TILE)
		var tex := UiAssets.get_chrome_icon("icon_video")
		if tex != null:
			draw_texture_rect(tex, Rect2(c - Vector2(DISC_ART, DISC_ART) * 0.5, Vector2(DISC_ART, DISC_ART)), false)
		var d := Vector2(cos(deg_to_rad(-40.0)), sin(deg_to_rad(-40.0))) * 48.0
		draw_line(c - d, c + d, UiShopV2.INK, 8.0, true)
		_draw_name_block(UiShopV2.S_REMOVE_ADS, UiShopV2.S_REMOVE_ADS_SUB, 4.0 + PAD + DISC_D + DISC_GAP)
		return
	_draw_name_block(UiShopV2.S_STARTER_PACK, UiShopBoosters.S_STARTER_SUB)


## Pločice sadržaja Starter Packa.
class _Tiles:
	extends Control

	var card: ShopSupportCard
	var pip: UiPip

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		_add_pip()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED and pip != null:
			_place_pip()

	## Pip Blossom iz riga (settings_fixes · C): three_q, 164, mirna poza skina, stopala iznad
	## imena. Atlas skina se pravi u threadu (Shop se u hubu gradi u pozadini).
	func _add_pip() -> void:
		var key := UiPip.skin_key_from_cosmetic(MonetizationConfig.STARTER_PACK_COSMETIC)
		# D4 / N-19 (katalog #245): od U3a (O1) se Support gradi i bez kupovina, dok je igrač na Homeu —
		# uz LowRamMode atlas tuđeg skina tek kad je Shop trenutna ili susjedna stranica (kao ItemPreview).
		# Kartica se pravi prije rasporeda stranice: prva provjera tek kad se raspored slegne.
		while LowRamMode.on():
			for _i in ItemPreview.NEAR_CHECK_FRAMES:
				await get_tree().process_frame
				if not is_inside_tree():
					return
			if ItemPreview.near_hub_page(get_global_rect(), get_viewport_rect()):
				break
		while not UiPip.atlas_ready(key):
			UiPip.request_atlas(key)
			await get_tree().process_frame
			if not is_inside_tree():
				return
		pip = UiPip.new()
		pip.name = "StarterPip"
		pip.view = "three_q"
		pip.follow_equipped = false
		pip.skin = key
		pip.box_px = 164.0
		pip.z_index = UiPip.HOST_LIFT
		add_child(pip)
		pip.pose(UiPip.pose_for_skin(key))
		_place_pip()

	func _place_pip() -> void:
		var skin_x := ShopSupportCard.COIN_TILE_W + ShopSupportCard.TILE_GAP + ShopSupportCard.SKIN_TILE_W * 0.5
		var top := (size.y - 152.0 - 4.0 - 34.0) * 0.5
		pip.position = Vector2(skin_x, top + 152.0)

	func _draw() -> void:
		var h := size.y
		var coin := Rect2(0, 0, ShopSupportCard.COIN_TILE_W, h)
		var skin := Rect2(coin.end.x + ShopSupportCard.TILE_GAP, 0, ShopSupportCard.SKIN_TILE_W, h)
		var seeds := Rect2(skin.end.x + ShopSupportCard.TILE_GAP, 0, size.x - skin.end.x - ShopSupportCard.TILE_GAP, h)
		for t in [[coin, UiShopV2.COIN_TILE], [skin, UiShopV2.CARD_YOURS], [seeds, UiShopV2.SEED_TILE]]:
			draw_style_box(UiShopV2.box(t[1], 24, 4), t[0])
		# 100 coina
		var tex := UiAssets.get_chrome_icon("icon_coin")
		var coin_txt := UiChrome.format_count(MonetizationConfig.STARTER_PACK_COINS)
		var top := (h - 96.0 - 12.0 - 52.0) * 0.5
		if tex != null:
			draw_texture_rect(tex, Rect2(coin.get_center().x - 48.0, top, 96, 96), false)
		var cw := UiHomeV3.text_w(900, 52, coin_txt, 0.0, true)
		UiHomeV3.draw_text(self, 900, 52, coin_txt, Vector2(coin.get_center().x - cw * 0.5, top + 108.0), UiShopV2.INK, 0.0, true)
		# Pip Blossom: crta ga dijete UiPip (_add_pip), ovdje samo ime.
		var skin_name := CosmeticCatalog.get_title(MonetizationConfig.STARTER_PACK_COSMETIC)
		top = (h - 152.0 - 4.0 - 34.0) * 0.5
		var nw := UiHomeV3.text_w(900, 34, skin_name)
		UiHomeV3.draw_text(self, 900, 34, skin_name, Vector2(skin.get_center().x - nw * 0.5, top + 156.0), UiShopV2.INK)
		if GameState.owns_cosmetic(MonetizationConfig.STARTER_PACK_COSMETIC) and not GameState.starter_pack_owned:
			var bc := Vector2(skin.end.x - 12.0 - 30.0, 12.0 + 30.0)
			draw_circle(bc, 30.0, UiShopV2.DISC)
			draw_circle(bc, 26.0, UiShopV2.INK)
			draw_polyline(PackedVector2Array([bc + Vector2(-9, 1), bc + Vector2(-3, 7), bc + Vector2(9, -5)]), UiShopV2.DISC, 5.0, true)
		# 5 sjemenki × 10
		var types := MonetizationConfig.STARTER_PACK_SEED_TYPES
		var span := 68.0 * types.size() + 8.0 * (types.size() - 1)
		top = (h - 68.0 - 16.0 - 48.0) * 0.5
		var x0 := seeds.get_center().x - span * 0.5
		for i in types.size():
			var c := Vector2(x0 + 34.0 + float(i) * 76.0, top + 34.0)
			# FIX-TEL-8d: disk u boji rariteta sjemena (UiPalette), bez tamnog wella.
			draw_circle(c, 34.0, UiShopV2.INK)
			draw_circle(c, 31.0, UiPalette.rarity_bg_color(SeedCatalog.rarity(types[i])))
			CampPlantDraw.draw_cropped_plant(self, c, types[i], 1, 48.0)
		var times := "×%d" % MonetizationConfig.STARTER_PACK_SEEDS_EACH
		var tw := UiHomeV3.text_w(900, 48, times, 0.0, true)
		UiHomeV3.draw_text(self, 900, 48, times, Vector2(seeds.get_center().x - tw * 0.5, top + 84.0), UiShopV2.INK, 0.0, true)

class_name ShopPurchaseFlow
extends Node

## Shop · zajednički tok kupovine (U0a, plan-ugradnje § 6.1) — izvučen 1:1 iz shop_screen.gd.
## Jedan po Shopu (dijete školjke, „PurchaseFlow"). Stranice ga zovu, ne kupuju same:
##   · potvrda coin kupovine: prvi tap `request_confirm(id)` — isto dugme postaje ✓ potvrda s
##     trakom 3 s (P1); bez drugog tapa za T_CONFIRM_TIMEOUT → nazad (`cancel_confirm`). `confirm_id`
##     = item id kozmetike ili SKU ponude. Promjena taba / pravi novac / Wear poništavaju potvrdu.
##   · `buy_cosmetic` (GameState.buy_cosmetic_with_coins → analitika `look_buy`) i
##     `coin_buy_confirmed` (IAPManager.buy_with_coins → `season_unlock`, booster sink `shop`) — isti
##     putevi i redoslijed kao prije, zbog analitike (plan § 8.1).
##   · premalo coina: `short_feedback` — coin čip huba pulsira, oblačić „Need N more coins" s tačnim
##     iznosom iznad dugmeta (jedan po ekranu, NeedCoinsBubble); nestane čim coina ima (`sync_need`).
##   · `spend_pop(n)` — „−N" ispod coin čipa huba (`show_coin_spend_pop`).
##   · pravi novac: `money_buy`, `restore`, IAP signali (completed / failed / restore / catalog) →
##     toast (ShopToast, tih) i status na kartici.
## Promjena stanja → signal `changed` (školjka: refresh_shop; sinhrono, isto mjesto kao prije).

signal changed
## Lookup koji mora vidjeti svaku karticu (stari `_card_for` je prvo dovršio gradnju).
signal build_needed

const CONFIG := preload("res://scripts/monetization/monetization_config.gd")

## Školjka (Control preko cijele stranice): stablo, transformacija oblačića.
var host: Control
var pages: Array[ShopPage] = []
var toast: ShopToast
var need_bubble: NeedCoinsBubble
var hub_embedded: bool = false
var confirm_id: String = ""
var busy_sku: String = ""
var _confirm_timer: SceneTreeTimer
## Kartica kojoj oblačić „Need N more coins" trenutno pripada.
var _need_card: ShopCard


func _init() -> void:
	name = "PurchaseFlow"


func connect_iap() -> void:
	if IAPManager.purchase_completed.is_connected(_on_purchase_completed):
		return
	IAPManager.purchase_completed.connect(_on_purchase_completed)
	IAPManager.purchase_failed.connect(_on_purchase_failed)
	IAPManager.catalog_updated.connect(_on_catalog_updated)
	IAPManager.restore_completed.connect(_on_restore_completed)


## Coin ponuda na kartici (sezona, booster, Sir Pip): dva tapa na istom dugmetu.
func connect_coin_card(card: ShopCard) -> void:
	card.coin_buy_requested.connect(request_confirm)
	card.coin_buy_confirmed.connect(coin_buy_confirmed)
	card.coin_short.connect(coin_short)


# --- potvrda (P1: traka 3 s) ---


## Prvi tap coin kupovine: isto dugme postaje potvrda, 3 s bez tapa → nazad.
func request_confirm(id: String) -> void:
	confirm_id = id
	changed.emit()
	_confirm_timer = host.get_tree().create_timer(UiShopV2.T_CONFIRM_TIMEOUT)
	_confirm_timer.timeout.connect(_on_confirm_timeout.bind(id, _confirm_timer))


func _on_confirm_timeout(id: String, timer: SceneTreeTimer) -> void:
	if timer != _confirm_timer or confirm_id != id:
		return
	cancel_confirm()


func cancel_confirm() -> void:
	if confirm_id.is_empty():
		return
	confirm_id = ""
	_confirm_timer = null
	changed.emit()


func _end_confirm() -> void:
	confirm_id = ""
	_confirm_timer = null


# --- coini ---


## Drugi tap na kozmetiku. `card_of` daje karticu poslije osvježavanja (kao prije).
func buy_cosmetic(item_id: String, card_of: Callable) -> void:
	var cost := CosmeticCatalog.get_coin_cost(item_id)
	var result := GameState.buy_cosmetic_with_coins(item_id)
	_end_confirm()
	changed.emit()
	var card := card_of.call() as ShopCard
	if card == null:
		return
	if result.begins_with("Purchased"):
		Sfx.play("coins_spend")
		Sfx.haptic(25)
		card.show_bought()
		spend_pop(cost)
		GameState.cosmetics_changed.emit([CosmeticCatalog.get_slot(item_id)])
	elif result.begins_with("Need"):
		show_need(card, cost)
	elif not GameState.cosmetic_locked_reason(item_id).is_empty():
		# N-70: sezona nije otključana — isti tekst kao na dugmetu, ne „Didn't go through".
		show_note(card, GameState.cosmetic_locked_reason(item_id))
	else:
		card.show_status(UiShopV2.S_FAILED, UiShopV2.STATUS_FAIL_BG)


## Drugi tap coin ponude: IAPManager.buy_with_coins (isti grant kao Play). Refresh i toastovi
## stižu kroz _on_purchase_completed; pop „−N" ispod coin čipa kao u Looks.
func coin_buy_confirmed(sku: String) -> void:
	var price := IAPManager.get_coin_price(sku)
	_end_confirm()
	if IAPManager.buy_with_coins(sku).begins_with("Purchased"):
		spend_pop(price)
		return
	changed.emit()
	if int(GameState.wallet_coins) < price:
		show_need(card_for(sku), price)


func coin_short(sku: String) -> void:
	short_feedback(card_for(sku), IAPManager.get_coin_price(sku))


## coins.short: dugme već drhti (ShopBuyButton); coin čip pulsira, a oblačić iznad dugmeta kaže
## koliko fali (1,6 s).
func short_feedback(card: ShopCard, price: int) -> void:
	cancel_confirm()
	if host.is_inside_tree():
		host.get_tree().call_group("meta_hub", "pulse_coin_chip")
	show_need(card, price)


## Zaključana stvar (N-70, zaključan sezonski ukras): dugme već drhti; oblačić kaže zašto (isti kao „Need").
## `reason` "" = bez oblačića (dugme samo piše razlog, npr. u pop-upu).
func locked_feedback(card: ShopCard, reason: String) -> void:
	cancel_confirm()
	if reason.is_empty():
		clear_need()
		return
	show_note(card, reason)


func show_need(card: ShopCard, price: int) -> void:
	if price <= 0:
		return
	show_note(card, UiShopV2.need_coins_text(price))


## Oblačić iznad dugmeta kartice (tekst „Need N more coins" ili razlog zaključavanja).
func show_note(card: ShopCard, text: String) -> void:
	if card == null or text.is_empty() or card.buy == null or need_bubble == null:
		return
	_need_card = card
	var face := Rect2(card.buy.get_global_rect().position, UiCoinPrice.button_size(card.buy.size_key))
	if card.buy.size_key.is_empty():
		face.size = Vector2(card.buy.size.x, float(UiShopV2.BUTTON_H))
	need_bubble.show_need(text, host.get_global_transform().affine_inverse() * face)


## Oblačić pripada kartici dok je u coins.short; čim coina ima dovoljno, nestaje.
func sync_need(card: ShopCard) -> void:
	if card != _need_card or need_bubble == null or not need_bubble.visible:
		return
	if card.get_state() != UiShopV2.COINS_SHORT_STATE and card.get_state() != UiShopV2.LOCKED_STATE:
		clear_need()


func clear_need() -> void:
	_need_card = null
	if need_bubble != null:
		need_bubble.hide_now()


## Tekst oblačića „Need N more coins" dok se vidi (testovi).
func need_text() -> String:
	return need_bubble.get_text() if need_bubble != null else ""


func spend_pop(amount: int) -> void:
	if amount <= 0 or not host.is_inside_tree():
		return
	host.get_tree().call_group("meta_hub", "show_coin_spend_pop", amount)


# --- pravi novac ---


func money_buy(sku: String) -> void:
	if IAPManager.is_busy() or IAPManager.owns_product(sku):
		return
	var season_id := CONFIG.season_id_for_sku(sku)
	if not season_id.is_empty() and season_locked(season_id):
		return
	cancel_confirm()
	busy_sku = sku
	_clear_status_for(sku)
	IAPManager.purchase(sku)
	changed.emit()


## Sezona zaključana za test (Seasons.LOCK_UNRELEASED_SEASONS, danas false) — posebna funkcija da
## GUT može isprobati čuvar u money_buy podklasom (N-39), bez mijenjanja konstante.
func season_locked(season_id: String) -> bool:
	return GameState.is_test_locked_season(season_id)


func restore() -> void:
	if IAPManager.is_busy():
		return
	busy_sku = "restore"
	IAPManager.restore_purchases()
	changed.emit()


func restoring() -> bool:
	return busy_sku == "restore"


## Restore nije SKU: dok traje, sva IAP dugmad su prigušena (money.dim).
func iap_busy_sku() -> String:
	return "restore" if busy_sku == "restore" else busy_sku


func _on_catalog_updated() -> void:
	changed.emit()


func _on_purchase_completed(sku: String) -> void:
	busy_sku = ""
	changed.emit()
	match sku:
		CONFIG.SKU_REMOVE_ADS:
			toast.show_text(UiShopV2.S_TOAST_ADS)
		CONFIG.SKU_STARTER_PACK:
			toast.show_text(UiShopV2.S_TOAST_PACK)
		CONFIG.SKU_BOOSTER_LOOT_BURST:
			var flower := str(IAPManager.last_loot_burst.get("flower", ""))
			if not flower.is_empty():
				toast.show_text(UiShopV2.S_TOAST_LOOT % GameState.get_seed_display_name(flower))
		_:
			var cosmetic_id := CONFIG.cosmetic_for_sku(sku)
			if not cosmetic_id.is_empty():
				var card := _find_card(sku)
				if card != null:
					card.show_bought()
				toast.show_text(UiShopV2.S_TOAST_WEARS % CosmeticCatalog.get_title(cosmetic_id))


func _on_purchase_failed(sku: String, reason: String) -> void:
	if busy_sku == sku:
		busy_sku = ""
	changed.emit()
	var parts := UiShopV2.status_for(reason)
	if parts.is_empty():
		return
	var card := card_for(sku)
	if card != null:
		card.show_status(str(parts[0]), parts[1])


func _on_restore_completed() -> void:
	busy_sku = ""
	changed.emit()
	toast.show_text(UiShopV2.S_TOAST_RESTORED)


# --- kartice ---


## Kartica koja prodaje `sku` (sezona, Sir Pip, booster, Support) — poslije pune gradnje.
func card_for(sku: String) -> ShopCard:
	build_needed.emit()
	return _find_card(sku)


func _find_card(sku: String) -> ShopCard:
	for page in pages:
		var card := page.card_for_sku(sku)
		if card != null:
			return card
	return null


func _clear_status_for(sku: String) -> void:
	var card := card_for(sku)
	if card != null:
		card.clear_status()

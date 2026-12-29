extends ShopPage

## Shop · tab Support (U0a: premješteno 1:1 iz shop_screen.gd `_queue_support`; vlasnik poslije U3a).
## Remove Ads, Starter Pack (ShopSupportCard „SupportCard_<sku>") i Restore purchases (RestoreLink).
## Danas samo za pravi novac: bez kupovina (MonetizationConfig.IAP_ENABLED = false) tab se ne vidi i
## ništa se ne gradi. O1 (Support i bez IAP-a, „Not available") mijenja samo ovaj fajl (U3a):
## `tab_visible()` vrati true, a support_probe.gd svoju očekivanu vidljivost.

const CONFIG := preload("res://scripts/monetization/monetization_config.gd")

var _support_cards: Dictionary = {}
var _restore: _RestoreLink


func tab_id() -> String:
	return "support"


static func tab_visible() -> bool:
	return MonetizationConfig.iap_enabled()


func queue_build(steps: Array[Callable]) -> void:
	if not CONFIG.iap_enabled():
		return
	for sku in [CONFIG.SKU_REMOVE_ADS, CONFIG.SKU_STARTER_PACK]:
		steps.append(_add_support_card.bind(sku))
	steps.append(_add_support_end)


func _add_support_card(sku: String) -> void:
	var card := ShopSupportCard.new()
	card.name = "SupportCard_%s" % sku
	content.add_child(card)
	card.setup(sku)
	card.buy_pressed.connect(flow.money_buy)
	_support_cards[sku] = card


func _add_support_end() -> void:
	var end := add_end_row()
	_restore = _RestoreLink.new()
	_restore.name = "RestoreLink"
	end.add_child(_restore)
	_restore.clicked.connect(flow.restore)


func refresh() -> void:
	var restoring := flow.restoring()
	for sku in _support_cards:
		(_support_cards[sku] as ShopSupportCard).apply(flow.iap_busy_sku(), false, restoring)
	if _restore != null:
		_restore.visible = not IAPManager.is_stub_mode()
		_restore.set_busy(restoring)


func get_card(id: String) -> Control:
	return _support_cards.get(id) as Control


func card_for_sku(sku: String) -> ShopCard:
	return _support_cards.get(sku) as ShopCard


func support_card(sku: String) -> ShopSupportCard:
	return _support_cards.get(sku) as ShopSupportCard


func is_restore_visible() -> bool:
	return _restore != null and _restore.visible


## Restore purchases: podvučen link 38/800, h 120.
class _RestoreLink:
	extends HubPressable

	var _busy: bool = false

	func _ready() -> void:
		super()
		custom_minimum_size = Vector2(32.0 * 2.0 + UiHomeV3.text_w(800, 38, UiShopV2.S_RESTORE), 120)

	func set_busy(on: bool) -> void:
		_busy = on
		disabled = on or IAPManager.is_busy()
		queue_redraw()

	func _draw() -> void:
		var t := UiShopV2.S_RESTORING if _busy else UiShopV2.S_RESTORE
		var ink := UiShopV2.INK_SUB if _busy else UiShopV2.INK
		var w := UiHomeV3.text_w(800, 38, t)
		var x := (size.x - w) * 0.5
		UiHomeV3.draw_text(self, 800, 38, t, Vector2(x, 41.0), ink)
		draw_line(Vector2(x, 41.0 + 38.0 + 8.0), Vector2(x + w, 41.0 + 38.0 + 8.0), ink, 3.0)

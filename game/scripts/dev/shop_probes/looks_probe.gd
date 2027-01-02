extends RefCounted

## Sonda taba Looks (U0a; vlasnik poslije U2). Mješoviti smokeovi (coin_offers, iap_off) pitaju
## kartice Looksa samo kroz ovo. U2 mijenja kartice → mijenja SAMO ovu sondu.
## `id` je item id kozmetike; premium skin (Sir Pip, „pip_knight") ima isti SKU kao id.
## Bez autoloada i UI klasa (preload iz smokea prije autoloada).

const ShopProbe := preload("res://scripts/dev/shop_probes/shop_probe.gd")


## Premium skin (v1 za coine) po SKU-u.
static func premium_card(shop: Node, sku: String) -> Node:
	return shop.call("get_premium_card", sku) as Node


## Kozmetika za coine po item id-u.
static func cosmetic_card(shop: Node, item_id: String) -> Node:
	return shop.call("get_cosmetic_card", item_id) as Node


## Bilo koja kartica Looksa: prvo kozmetika, pa premium.
static func card(shop: Node, id: String) -> Node:
	var c := cosmetic_card(shop, id)
	return c if c != null else premium_card(shop, id)


static func has_coin_cosmetics(shop: Node) -> bool:
	return not shop.find_children("CosmeticCard_*", "", true, false).is_empty()


static func state(shop: Node, id: String) -> String:
	return ShopProbe.card_state(card(shop, id))


static func buy_control(shop: Node, id: String) -> Control:
	return ShopProbe.buy_control(card(shop, id))


static func price_text(shop: Node, id: String) -> String:
	return ShopProbe.price_text(card(shop, id))


static func tap_buy(shop: Node, id: String) -> void:
	ShopProbe.tap(card(shop, id))


static func tap_short(shop: Node, id: String) -> void:
	ShopProbe.tap_short(card(shop, id))


## Skin je na Pipu (kartica kaže „Wearing").
static func is_worn(shop: Node, id: String) -> bool:
	var c := card(shop, id)
	return c != null and c.has_method("is_worn") and bool(c.call("is_worn"))

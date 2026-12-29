extends RefCounted

## Sonda taba Seasons (U0a; vlasnik poslije U1). Mješoviti smokeovi (coin_offers, iap_off, ember_fen)
## pitaju karticu sezone samo kroz ovo. U1 mijenja kartice → mijenja SAMO ovu sondu.
## Bez autoloada i UI klasa (preload iz smokea prije autoloada).

const ShopProbe := preload("res://scripts/dev/shop_probes/shop_probe.gd")


## Kartica sezone po SKU-u (null = nije ponuđena).
static func card(shop: Node, sku: String) -> Node:
	return shop.call("get_season_card", sku) as Node


## Kartica po id-u sezone („ember_fen"); null = nema je u Shopu.
static func card_for_season(shop: Node, season_id: String) -> Node:
	return shop.find_child("SeasonCard_%s" % season_id, true, false)


static func has_season(shop: Node, season_id: String) -> bool:
	return card_for_season(shop, season_id) != null


## SKU-ovi svih ponuđenih sezona, redom na listi.
static func offered_skus(shop: Node) -> Array[String]:
	var out: Array[String] = []
	for c in shop.find_children("SeasonCard_*", "", true, false):
		out.append(str(c.get("sku")))
	return out


static func state(shop: Node, sku: String) -> String:
	return ShopProbe.card_state(card(shop, sku))


static func buy_control(shop: Node, sku: String) -> Control:
	return ShopProbe.buy_control(card(shop, sku))


static func price_text(shop: Node, sku: String) -> String:
	return ShopProbe.price_text(card(shop, sku))


static func tap_buy(shop: Node, sku: String) -> void:
	ShopProbe.tap(card(shop, sku))


static func tap_short(shop: Node, sku: String) -> void:
	ShopProbe.tap_short(card(shop, sku))

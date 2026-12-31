extends RefCounted

## Sonda taba Seasons (U0a; vlasnik U1). Mješoviti smokeovi (coin_offers, iap_off, ember_fen)
## pitaju karticu sezone samo kroz ovo. U1 mijenja kartice → mijenja SAMO ovu sondu.
## Bez autoloada i UI klasa (preload iz smokea prije autoloada).
## U1: lista ima i besplatne sezone (bez SKU-a) i, u budućnosti, „Coming soon" kartice — ponuda
## (offered_skus, has_season) su samo kartice sa SKU-om koje nisu „soon". Tvoja sezona je i dalje
## „play" (SeasonShopCard.get_state), iako dugme crta „Open on Home".

const ShopProbe := preload("res://scripts/dev/shop_probes/shop_probe.gd")


## Kartica sezone po SKU-u (null = nije ponuđena).
static func card(shop: Node, sku: String) -> Node:
	return shop.call("get_season_card", sku) as Node


## Kartica po id-u sezone („ember_fen"); null = nema je u Shopu.
static func card_for_season(shop: Node, season_id: String) -> Node:
	return shop.find_child("SeasonCard_%s" % season_id, true, false)


static func has_season(shop: Node, season_id: String) -> bool:
	return _offered(card_for_season(shop, season_id))


## SKU-ovi svih ponuđenih (plaćenih) sezona, redom na listi.
static func offered_skus(shop: Node) -> Array[String]:
	var out: Array[String] = []
	for c in shop.find_children("SeasonCard_*", "", true, false):
		if _offered(c) and not str(c.get("sku")).is_empty():
			out.append(str(c.get("sku")))
	return out


static func _offered(c: Node) -> bool:
	if c == null:
		return false
	return not c.has_method("get_card_state") or str(c.call("get_card_state")) != "soon"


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

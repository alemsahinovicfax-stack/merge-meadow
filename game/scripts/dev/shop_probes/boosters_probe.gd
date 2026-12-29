extends RefCounted

## Sonda taba Boosters (U0a; vlasnik poslije U3a). Mješoviti smokeovi (coin_offers, iap_off,
## fixes_1016) pitaju Boosters samo kroz ovo. U3a mijenja tab → mijenja SAMO ovu sondu.
## Bez autoloada i UI klasa (preload iz smokea prije autoloada).

const ShopProbe := preload("res://scripts/dev/shop_probes/shop_probe.gd")


## Kartica boostera po id-u („merge_hint", „loot_burst"); null = nije ponuđen.
static func card(shop: Node, booster_id: String) -> Node:
	return shop.call("get_booster_card", booster_id) as Node


## Kartica je ponuđena i vidi se (Loot Burst samo dok ima zaključane besplatne sezone).
static func is_shown(shop: Node, booster_id: String) -> bool:
	var c := card(shop, booster_id) as CanvasItem
	return c != null and c.visible


static func sku(shop: Node, booster_id: String) -> String:
	var c := card(shop, booster_id)
	return str(c.get("sku")) if c != null else ""


static func state(shop: Node, booster_id: String) -> String:
	return ShopProbe.card_state(card(shop, booster_id))


static func buy_control(shop: Node, booster_id: String) -> Control:
	return ShopProbe.buy_control(card(shop, booster_id))


static func price_text(shop: Node, booster_id: String) -> String:
	return ShopProbe.price_text(card(shop, booster_id))


static func tap_buy(shop: Node, booster_id: String) -> void:
	ShopProbe.tap(card(shop, booster_id))


## Kraj taba (Pip u nošenom skinu, „All set here") je napravljen — Pip se crta poslije atlasa.
static func end_pip_ready(shop: Node) -> bool:
	var p := ShopProbe.page(shop, "boosters")
	return p != null and p.find_child("AllSetPip", true, false) != null

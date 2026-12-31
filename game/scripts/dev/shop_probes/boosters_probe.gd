extends RefCounted

## Sonda taba Boosters (vlasnik U3a). Mješoviti smokeovi (coin_offers, iap_off, fixes_1016) pitaju
## Boosters samo kroz ovo. Bez autoloada i UI klasa (preload iz smokea prije autoloada).
## Kartice idu kroz stranicu (`booster_card` / `get_card`): Loot Burst je ShopLootCard, a trake U3b
## su kartice iz boost_track_card.gd — nisu ShopBoosterCard, pa ih getter školjke ne vraća.

const ShopProbe := preload("res://scripts/dev/shop_probes/shop_probe.gd")


## Kartica boostera po id-u („merge_hint", „loot_burst"; trake U3b po id-u reda: „auto_merge"…);
## null = nije ponuđen.
static func card(shop: Node, booster_id: String) -> Node:
	var p := boosters_page(shop)
	return p.call("booster_card", booster_id) as Node if p != null else null


## Skripta stranice Boosters (ShopPage; `ShopProbe.page` daje njen ScrollContainer).
static func boosters_page(shop: Node) -> Node:
	return shop.call("get_page", "boosters") as Node


## Redoslijed na stranici: „section:<id>", „card:<id>", „end" (spec § 1, ugovor U3a/U3b).
static func layout_order(shop: Node) -> Array:
	var p := boosters_page(shop)
	return p.call("layout_order") if p != null else []


static func section_visible(shop: Node, section_id: String) -> bool:
	var p := boosters_page(shop)
	return p != null and bool(p.call("section_visible", section_id))


## Sheet Merge Hinta (ShopBoosterSheet) — napravljen na ulazu u Shop (pravilo 15), null prije toga.
static func hint_sheet(shop: Node) -> Node:
	var p := boosters_page(shop)
	return p.call("hint_sheet") as Node if p != null else null


static func is_hint_sheet_ready(shop: Node) -> bool:
	var p := boosters_page(shop)
	return p != null and bool(p.call("is_sheet_ready"))


static func open_hint_sheet(shop: Node) -> void:
	var p := boosters_page(shop)
	if p != null:
		p.call("open_hint_sheet")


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

extends RefCounted

## Sonda taba Support (vlasnik U3a). iap_off_smoke, shop_shell_smoke i GUT test_support_guard pitaju
## Support samo kroz ovo. Bez autoloada i UI klasa (preload iz smokea prije autoloada).
## O1 (U3a, spec shop-boosters § 3): Support se vidi i bez kupovina pravim novcem, s „Not available".
## ČUVAR (Pillar 2): bez IAP-a Shop ne smije prodavati ništa za pravi novac — `sells_for_money`
## gleda STANJE, ne postojanje kartica: kartica Supporta u `money.*` stanju (cijena, tri tačke,
## prigušeno), dugme s „€" / „$" u cijeni, ili vidljiv Restore purchases.


## Support se vidi i bez kupovina (O1 = da).
static func tab_shown_without_iap() -> bool:
	return true


## Tabovi koje igrač treba da vidi, redom.
static func expected_tabs(iap_on: bool) -> Array[String]:
	var out: Array[String] = ["seasons", "looks", "boosters"]
	if iap_on or tab_shown_without_iap():
		out.append("support")
	return out


static func expected_labels(iap_on: bool) -> Array[String]:
	var out: Array[String] = []
	for t in expected_tabs(iap_on):
		out.append(t.capitalize())
	return out


## Shop nudi nešto za pravi novac u Supportu upravo sada (vidi zaglavlje). Istekla / skrivena
## ponuda (kartica se ne crta) ne prodaje.
static func sells_for_money(shop: Node) -> bool:
	return not money_offers(shop).is_empty() or restore_built_and_shown(shop)


## SKU-ovi kartica Supporta koje sada prodaju za pravi novac (za poruke testova).
static func money_offers(shop: Node) -> Array[String]:
	var out: Array[String] = []
	for c in shop.find_children("SupportCard_*", "", true, false):
		if not bool(c.get("visible")):
			continue
		var st := str(c.call("get_state")) if c.has_method("get_state") else ""
		var buy: Node = c.get("buy") as Node
		var price := str(buy.get("price")) if buy != null else ""
		if st.begins_with("money.") or price.contains("€") or price.contains("$"):
			out.append(str(c.get("sku")))
	return out


static func restore_built_and_shown(shop: Node) -> bool:
	var link := shop.find_child("RestoreLink", true, false)
	return link != null and bool(link.get("visible"))


static func card(shop: Node, sku: String) -> Node:
	return shop.call("get_support_card", sku) as Node


static func state(shop: Node, sku: String) -> String:
	var c := card(shop, sku)
	return str(c.call("get_state")) if c != null else ""


static func restore_visible(shop: Node) -> bool:
	return bool(shop.call("is_restore_visible"))


## Napomena „Store purchases aren't available…" (samo bez IAP-a).
static func note_visible(shop: Node) -> bool:
	var page: Node = shop.call("get_page", "support") as Node
	return page != null and page.has_method("is_note_visible") and bool(page.call("is_note_visible"))

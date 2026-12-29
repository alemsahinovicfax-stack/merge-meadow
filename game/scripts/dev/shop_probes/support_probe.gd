extends RefCounted

## Sonda taba Support (U0a; vlasnik poslije U3a). iap_off_smoke i fixes_1016_smoke pitaju Support
## samo kroz ovo. O1 (U3a): Support vidljiv i bez IAP-a („Not available") — U3a mijenja SAMO ovu
## sondu (`tab_shown_without_iap` → true, `sells_for_money` po novim karticama), smoke ostaje isti.
## Bez autoloada i UI klasa (preload iz smokea prije autoloada).


## Danas: bez kupovina pravim novcem nema taba Support (v1).
static func tab_shown_without_iap() -> bool:
	return false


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


## Shop nudi nešto za pravi novac u Supportu (Remove Ads / Starter Pack za €, Restore).
## Danas: bilo koja kartica Supporta ili Restore link = prodaje.
static func sells_for_money(shop: Node) -> bool:
	return not shop.find_children("SupportCard_*", "", true, false).is_empty() \
		or shop.find_child("RestoreLink", true, false) != null


static func card(shop: Node, sku: String) -> Node:
	return shop.call("get_support_card", sku) as Node


static func restore_visible(shop: Node) -> bool:
	return bool(shop.call("is_restore_visible"))

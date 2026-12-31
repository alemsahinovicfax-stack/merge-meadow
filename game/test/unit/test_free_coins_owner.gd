## Review N-52 (U3a): red „Free coins" (J2) ima tačno JEDNOG vlasnika — UiShopV2.FREE_COINS_PAGE.
## Test broji redove (ShopFreeCoinsRow) u PRAVOM Shopu (shop_screen.tscn gradi sve stranice iz
## UiShopV2.PAGE_SCRIPTS) i ne gleda imena funkcija stranica: kako god U2 nazove funkcije Looksa,
## u Shopu je uvijek tačno jedan red, na stranici vlasnika, a jedna reklama plati jednom.
## Drugi smjer: kad stranica koja nije vlasnik ipak gradi red (Support na `force`), isto brojanje
## nađe dva reda i dvostruku nagradu — test zna pasti.
## U2 prebaci vlasnika na "support" u istom commitu u kojem Looks prestane graditi red; ako to
## zaboravi (dva reda) ili izbaci red bez prebacivanja (nula redova), ovaj test pada.
extends "res://test/unit/game_state_test_base.gd"

const CONFIG := preload("res://scripts/monetization/monetization_config.gd")
const SHOP_SCENE := preload("res://scenes/ui/shop_screen.tscn")
const SUPPORT_PAGE := preload("res://scripts/ui/shop/shop_page_support.gd")

var _ads: Node
var _saved: Dictionary = {}


func before_each() -> void:
	super.before_each()
	_ads = get_node("/root/AdManager")
	var spots: RewardedSpots = _gs.rewarded_spots
	_saved = {
		"free_on": spots.free_coins_on,
		"chest_on": spots.chest_double_on,
		"free_day": spots.free_day,
		"free_count": spots.free_count,
		"tutorial_complete": _gs.tutorial_complete,
		"wallet_coins": _gs.wallet_coins,
	}
	_gs.tutorial_complete = true
	spots.free_day = ""
	spots.free_count = 0


func after_each() -> void:
	SUPPORT_PAGE.force_free_row_for_test(false)
	var spots: RewardedSpots = _gs.rewarded_spots
	spots.set_switches(bool(_saved["free_on"]), bool(_saved["chest_on"]))
	spots.free_day = str(_saved["free_day"])
	spots.free_count = int(_saved["free_count"])
	_gs.tutorial_complete = bool(_saved["tutorial_complete"])
	_gs.wallet_coins = int(_saved["wallet_coins"])
	super.after_each()


## Pravi Shop van huba: školjka gradi sve stranice odmah u _ready (kao ulaz u Shop).
func _open_shop() -> Node:
	var shop := SHOP_SCENE.instantiate()
	add_child_autofree(shop)
	await wait_process_frames(3)
	return shop


## Uredno gašenje: prvo van stabla, pa par frejmova (pregledi Looksa koji čekaju atlas u petlji
## `await process_frame` izađu sami — item_preview._wait_for_atlas), tek onda free. Inače se korutina
## nastavi na obrisanoj instanci (ERROR u ispisu GUT-a). Autofree ostaje rezerva ako test padne ranije.
func _close_shop(shop: Node) -> void:
	remove_child(shop)
	await wait_process_frames(3)
	shop.free()


func _rows(shop: Node) -> Array[Node]:
	var out: Array[Node] = []
	for n in shop.find_children("*", "", true, false):
		if n is ShopFreeCoinsRow:
			out.append(n)
	return out


## Tab stranice na kojoj je red (prazno = ni na jednoj).
func _row_tab(shop: Node, row: Node) -> String:
	for tab in UiShopV2.TABS:
		var page := shop.call("get_page", tab) as Node
		if page != null and page.is_ancestor_of(row):
			return tab
	return ""


func _reward_once() -> int:
	var before := int(_gs.wallet_coins)
	_ads.rewarded_completed.emit(CONFIG.PLACEMENT_FREE_COINS)
	return int(_gs.wallet_coins) - before


func test_owner_is_one_shop_tab() -> void:
	assert_true(UiShopV2.TABS.has(UiShopV2.FREE_COINS_PAGE), "owner must be a Shop tab")
	_gs.rewarded_spots.set_switches(true, false)
	var owners: Array[String] = []
	for tab in UiShopV2.TABS:
		if UiShopV2.builds_free_coins_row(tab):
			owners.append(tab)
	assert_eq(owners, [UiShopV2.FREE_COINS_PAGE] as Array[String], "switch on: exactly one page builds the row")
	# Support pita samo ugovor — ne skriptu Looksa (preimenovanje u U2 ništa ne mijenja).
	assert_eq(SUPPORT_PAGE.builds_free_coins_row(), UiShopV2.FREE_COINS_PAGE == "support")
	_gs.rewarded_spots.set_switches(false, false)
	for tab in UiShopV2.TABS:
		assert_false(UiShopV2.builds_free_coins_row(tab), "switch off: %s builds nothing" % tab)
	assert_false(SUPPORT_PAGE.builds_free_coins_row())


func test_switch_off_no_row_in_the_shop() -> void:
	_gs.rewarded_spots.set_switches(false, false)
	var shop: Node = await _open_shop()
	assert_eq(_rows(shop).size(), 0, "switch off: no Free coins row anywhere")
	assert_eq(_reward_once(), 0, "switch off: a reward pays nothing")
	await _close_shop(shop)


func test_switch_on_exactly_one_row_on_the_owner_page_and_one_payment() -> void:
	_gs.rewarded_spots.set_switches(true, false)
	var shop: Node = await _open_shop()
	var rows := _rows(shop)
	assert_eq(rows.size(), 1, "switch on: exactly one Free coins row in the whole Shop")
	if rows.size() == 1:
		assert_eq(_row_tab(shop, rows[0]), UiShopV2.FREE_COINS_PAGE, "the row lives on its owner page")
	var amount := int(_gs.free_coins_amount())
	assert_gt(amount, 0)
	assert_eq(_reward_once(), amount, "one ad pays once")
	await _close_shop(shop)


func test_a_page_outside_the_contract_is_caught() -> void:
	if UiShopV2.FREE_COINS_PAGE == "support":
		pass_test("Support is the owner (after U2): force cannot add a second builder")
		return
	_gs.rewarded_spots.set_switches(true, false)
	SUPPORT_PAGE.force_free_row_for_test(true)
	var shop: Node = await _open_shop()
	assert_eq(_rows(shop).size(), 2, "the same count sees the second row")
	assert_eq(_reward_once(), 2 * int(_gs.free_coins_amount()), "and the double payment")
	await _close_shop(shop)

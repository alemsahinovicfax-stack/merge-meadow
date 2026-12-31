## U3a · O1 (Support i bez kupovina pravim novcem) — ČUVAR (Pillar 2, review § 2c): dok
## MonetizationConfig.iap_enabled() == false, Support ne prodaje ništa za novac: kartice su
## „Not available" (bez cijene u €), Restore se ne gradi, a support_probe.sells_for_money to vidi.
## Provjera u OBA smjera na pravim karticama (ShopSupportCard): s kupovinama ista sonda kaže „prodaje".
extends "res://test/unit/game_state_test_base.gd"

const CONFIG := preload("res://scripts/monetization/monetization_config.gd")
const SupportProbe := preload("res://scripts/dev/shop_probes/support_probe.gd")
const SUPPORT_PAGE := preload("res://scripts/ui/shop/shop_page_support.gd")

var _saved: Dictionary = {}


func before_each() -> void:
	super.before_each()
	_saved = {
		"ads_removed": _gs.ads_removed,
		"starter_pack_owned": _gs.starter_pack_owned,
		"first_launch_unix": _gs.first_launch_unix,
	}
	_gs.ads_removed = false
	_gs.starter_pack_owned = false
	_gs.first_launch_unix = int(Time.get_unix_time_from_system())


func after_each() -> void:
	CONFIG.iap_override = -1
	for k in _saved:
		_gs.set(k, _saved[k])
	super.after_each()


## Kartice u roditelju kao u Shopu („SupportCard_<sku>"), primijenjene sa trenutnim prekidačem.
func _shop_like() -> Control:
	var host := Control.new()
	add_child_autofree(host)
	for sku in [CONFIG.SKU_REMOVE_ADS, CONFIG.SKU_STARTER_PACK]:
		var card := ShopSupportCard.new()
		card.name = "SupportCard_%s" % sku
		host.add_child(card)
		card.setup(sku)
		card.apply("", false, false)
	return host


func _card(host: Node, sku: String) -> ShopSupportCard:
	return host.get_node("SupportCard_%s" % sku) as ShopSupportCard


func test_tab_is_shown_without_iap() -> void:
	CONFIG.iap_override = 0
	assert_true(SUPPORT_PAGE.tab_visible())
	assert_true(SupportProbe.tab_shown_without_iap())
	assert_eq(",".join(SupportProbe.expected_tabs(false)), "seasons,looks,boosters,support")
	assert_eq(",".join(SupportProbe.expected_tabs(true)), "seasons,looks,boosters,support")


func test_without_iap_nothing_is_sold_for_money() -> void:
	CONFIG.iap_override = 0
	var host := _shop_like()
	for sku in [CONFIG.SKU_REMOVE_ADS, CONFIG.SKU_STARTER_PACK]:
		var card := _card(host, sku)
		assert_eq(card.get_state(), UiShopV2.NA_STATE, sku)
		assert_false(card.sells_for_money(), sku)
		assert_eq(card.buy.price, "", "%s must not carry a store price" % sku)
		assert_false(card.buy.price.contains("€"), sku)
	assert_false(SupportProbe.sells_for_money(host))
	assert_true(SupportProbe.money_offers(host).is_empty())


func test_with_iap_the_same_probe_sees_the_offers() -> void:
	CONFIG.iap_override = 1
	var host := _shop_like()
	for sku in [CONFIG.SKU_REMOVE_ADS, CONFIG.SKU_STARTER_PACK]:
		var card := _card(host, sku)
		assert_eq(card.get_state(), UiShopV2.MONEY_BUY, sku)
		assert_true(card.sells_for_money(), sku)
		assert_false(card.buy.price.is_empty(), "%s should show its store price" % sku)
	assert_true(SupportProbe.sells_for_money(host))
	assert_eq(SupportProbe.money_offers(host).size(), 2)


## Sonda ne vjeruje samo stanju: dugme koje bi nosilo „€" je prodaja i kad stanje kaže drugo.
func test_probe_catches_a_euro_price_on_any_state() -> void:
	CONFIG.iap_override = 0
	var host := _shop_like()
	var card := _card(host, CONFIG.SKU_REMOVE_ADS)
	card.buy.configure(UiShopV2.NA_STATE, "€3.99")
	assert_true(SupportProbe.sells_for_money(host))


func test_restore_counts_as_selling_only_when_shown() -> void:
	CONFIG.iap_override = 0
	var host := _shop_like()
	var link := Control.new()
	link.name = "RestoreLink"
	host.add_child(link)
	assert_true(SupportProbe.sells_for_money(host))
	link.visible = false
	assert_false(SupportProbe.sells_for_money(host))


func test_owned_stays_yours_without_iap() -> void:
	CONFIG.iap_override = 0
	_gs.ads_removed = true
	var host := _shop_like()
	var card := _card(host, CONFIG.SKU_REMOVE_ADS)
	assert_eq(card.get_state(), UiShopV2.OWNED_STATE)
	assert_false(card.sells_for_money())
	assert_false(SupportProbe.sells_for_money(host))


## Bez odbrojavanja i vela (spec § 3): istekao Starter Pack se ne crta i ne prodaje.
func test_expired_starter_pack_is_not_offered() -> void:
	CONFIG.iap_override = 1
	_gs.first_launch_unix = int(Time.get_unix_time_from_system()) - 8 * 86400
	var host := _shop_like()
	var card := _card(host, CONFIG.SKU_STARTER_PACK)
	assert_eq(card.get_starter_state(), UiShopV2.STARTER_EXPIRED)
	assert_false(card.is_offered())
	assert_false(card.visible)
	assert_false(card.is_expired_veil_visible())
	assert_eq(",".join(SupportProbe.money_offers(host)), CONFIG.SKU_REMOVE_ADS)


## Tap na „Not available": dugme javi odbijanje (drhtaj, ui_denied), kartica `na_tapped` (oblačić).
func test_na_tap_is_denied_and_reported() -> void:
	CONFIG.iap_override = 0
	var host := _shop_like()
	var card := _card(host, CONFIG.SKU_STARTER_PACK)
	watch_signals(card)
	watch_signals(card.buy)
	card.buy.emit_signal("short_tapped")
	assert_signal_emitted(card, "na_tapped")
	assert_signal_not_emitted(card, "buy_pressed")

## U1 · Shop › Seasons (2026-12-29): stanja kartice sezone (UiSeasonShop.state_for / button_state),
## tekstovi info naljepnice i oblačića, lista sezona po katalogu i N-25 (opis teme u prodavnici).
## Stanje se postavlja direktno u GameState (domen sezona), a poslije testa vraća iz snimka.
extends "res://test/unit/game_state_test_base.gd"

const CONFIG := preload("res://scripts/monetization/monetization_config.gd")
const PAGE := preload("res://scripts/ui/shop/shop_page_seasons.gd")
const SEASON_SKUS := [CONFIG.SKU_SEASON_MOONLIT, CONFIG.SKU_SEASON_CORAL, CONFIG.SKU_SEASON_STARFALL,
	CONFIG.SKU_SEASON_EMBER]

var _state_before: Variant


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	CONFIG.iap_override = 0


func after_each() -> void:
	CONFIG.iap_override = -1
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	super.after_each()
	_gs.load_player_save()


func _free(order: int) -> SeasonDef:
	for def in SeasonCatalog.free_defs_sorted():
		if def.order == order:
			return def
	return null


## Samo prva besplatna sezona otključana, bez plaćenih, bez coina i T3 cvijeća.
func _fresh() -> void:
	var first := _free(1)
	_gs.seasons_domain.unlocked.clear()
	_gs.seasons_domain.unlocked.append(first.id)
	_gs.clear_owned_paid_seasons()
	_gs.set_active_season(first.id)
	_gs.wallet_coins = 0
	_gs.garden_crystal_stash.clear()


# --- N-25 ---


func test_season_descriptions_promise_no_power() -> void:
	for sku in SEASON_SKUS:
		var text := CONFIG.get_product_description(sku)
		var title := CONFIG.get_product_title(sku)
		assert_false(text.contains("Cosmetic only"), "%s: no 'Cosmetic only' (N-25)" % sku)
		assert_false(text.contains("no extra loot"), "%s: no 'no extra loot' (N-25)" % sku)
		assert_eq(text, "Unlock %s: a full season with its own seeds, level path and rewards. No extra power in runs." % title,
			"%s: N-25 text" % sku)


# --- plaćene ---


func test_paid_states_follow_coins_and_confirm() -> void:
	_fresh()
	var moon := SeasonCatalog.get_def("moonlit_warren")
	var price := int(IAPManager.get_coin_price(moon.iap_product_id))
	assert_eq(UiSeasonShop.state_for(moon, ""), UiSeasonShop.SHORT, "no coins → short")
	assert_eq(UiSeasonShop.button_state(UiSeasonShop.SHORT, moon), UiShopV2.COINS_SHORT_STATE)
	_gs.wallet_coins = price
	assert_eq(UiSeasonShop.state_for(moon, ""), UiSeasonShop.BUY, "enough coins → buy")
	assert_eq(UiSeasonShop.state_for(moon, moon.iap_product_id), UiSeasonShop.CONFIRM, "first tap → confirm")
	assert_eq(UiSeasonShop.button_state(UiSeasonShop.CONFIRM, moon), UiShopV2.COINS_CONFIRM)
	assert_eq(UiSeasonShop.button_price(moon), UiCoinPrice.price_text(price), "coin price on the button")
	_gs.grant_paid_season("moonlit_warren")
	assert_eq(UiSeasonShop.state_for(moon, ""), UiSeasonShop.ACTIVE, "bought → active (grant switches Home)")
	assert_eq(UiSeasonShop.button_state(UiSeasonShop.ACTIVE, moon), UiShopV2.HOME_STATE, "Open on Home")
	_gs.set_active_season(_free(1).id)
	assert_eq(UiSeasonShop.state_for(moon, ""), UiSeasonShop.OWNED, "owned, not active")


func test_paid_with_real_money_uses_money_state() -> void:
	_fresh()
	CONFIG.iap_override = 1
	var coral := SeasonCatalog.get_def("coral_tide")
	assert_eq(UiSeasonShop.state_for(coral, ""), UiSeasonShop.MONEY)
	assert_eq(UiSeasonShop.button_state(UiSeasonShop.MONEY, coral), UiShopV2.season_state(coral, "", false, false))


func test_test_locked_season_is_soon_and_hidden() -> void:
	_fresh()
	if not _gs.is_test_locked_season("ember_fen"):
		pass_test("Ember Fen is released; nothing test-locked")
		return
	var ember := SeasonCatalog.get_def("ember_fen")
	assert_eq(UiSeasonShop.state_for(ember, ""), UiSeasonShop.SOON)
	assert_eq(UiSeasonShop.button_state(UiSeasonShop.SOON, ember), "", "soon has no button")
	for def in PAGE.list_defs():
		assert_ne(def.id, "ember_fen", "test-locked season stays off the list")


# --- besplatne ---


func test_free_chain_progress_ready_confirm() -> void:
	_fresh()
	var second := _free(2)
	var third := _free(3)
	assert_eq(UiSeasonShop.state_for(third, ""), UiSeasonShop.CHAIN, "previous free not unlocked → chain")
	assert_eq(UiSeasonShop.button_state(UiSeasonShop.CHAIN, third), "", "chain has no button")
	assert_eq(UiSeasonShop.state_for(second, ""), UiSeasonShop.PROGRESS, "nothing collected → progress")
	assert_eq(UiSeasonShop.button_state(UiSeasonShop.PROGRESS, second), UiShopV2.LOCKED_STATE, "🔒 Unlock")
	assert_false(UiSeasonShop.free_need_text(second).is_empty(), "the bubble says what is missing")
	_gs.wallet_coins = second.coins_cost
	var t3 := str(_gs.star3_type_id_for_season(_free(1).id))
	_gs.garden_crystal_stash[t3] = second.t3_flowers_required
	assert_eq(UiSeasonShop.state_for(second, ""), UiSeasonShop.READY, "coins + T3 flowers → ready")
	assert_eq(UiSeasonShop.button_state(UiSeasonShop.READY, second), UiShopV2.UNLOCK_STATE)
	assert_eq(UiSeasonShop.state_for(second, second.id), UiSeasonShop.CONFIRM, "first tap → confirm")
	assert_true(_gs.unlock_free(second.id), "second tap unlocks")
	assert_eq(UiSeasonShop.state_for(second, ""), UiSeasonShop.ACTIVE, "unlocked → active")
	assert_eq(UiSeasonShop.state_for(third, ""), UiSeasonShop.PROGRESS, "next in the chain opens up")


func test_info_rows_per_state() -> void:
	_fresh()
	var second := _free(2)
	var moon := SeasonCatalog.get_def("moonlit_warren")
	for pair in [[moon, UiSeasonShop.BUY], [moon, UiSeasonShop.SHORT], [moon, UiSeasonShop.OWNED],
			[moon, UiSeasonShop.ACTIVE], [second, UiSeasonShop.PROGRESS], [second, UiSeasonShop.READY],
			[_free(3), UiSeasonShop.CHAIN]]:
		var rows: Array = UiSeasonShop.info_rows(pair[0], pair[1])
		assert_gt(rows.size(), 0, "%s / %s has an info sticker" % [pair[0].id, pair[1]])
		var size := UiSeasonShop.info_size(rows)
		assert_lte(size.x, UiSeasonShop.INFO_MAX_W + 0.5, "%s / %s sticker fits" % [pair[0].id, pair[1]])


# --- lista ---


func test_list_is_catalog_order_free_then_paid() -> void:
	_fresh()
	var defs: Array[SeasonDef] = PAGE.list_defs()
	var free_n := 0
	for def in SeasonCatalog.free_defs_sorted():
		if not _gs.is_test_locked_season(def.id):
			free_n += 1
	assert_gt(defs.size(), free_n, "free seasons and coin offers")
	var last_order := 0
	for i in defs.size():
		if i < free_n:
			assert_true(defs[i].is_free(), "free seasons first (%s)" % defs[i].id)
			assert_gt(defs[i].order, last_order, "free seasons in catalog order")
			last_order = defs[i].order
		else:
			assert_true(defs[i].is_paid(), "paid seasons after the free ones (%s)" % defs[i].id)
			assert_false(defs[i].iap_product_id.is_empty())


# --- review U1 (2026-12-31) ---


## N-58: veliko dugme pop-upa okida na puštanje (O2), kao X, čipovi i tierovi pop-upa.
func test_sheet_buy_button_acts_on_release() -> void:
	var row := SeasonSheetBuy.new()
	assert_true(row.get_buy_button().action_on_release, "N-58: pop-up buy button acts on release")
	row.free()


## N-60: status kupovine u redu pop-upa skloni sljedeći tap ili druga sezona.
func test_sheet_buy_status_clears_on_tap_and_new_season() -> void:
	var row := SeasonSheetBuy.new()
	row.show_status("Cancelled", UiShopV2.STATUS_FAIL_BG)
	assert_eq(row.get_status_text(), "Cancelled")
	row._on_clicked()
	assert_eq(row.get_status_text(), "", "N-60: the next tap clears the status")
	row.show_status("Pending", UiShopV2.STATUS_PENDING_BG)
	var card := SeasonShopCard.new()
	row.sync_from(card, false)
	assert_eq(row.get_status_text(), "", "N-60: another season clears the status")
	card.free()
	row.free()

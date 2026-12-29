## U0a · Shop školjka (2026-12-29): ShopPurchaseFlow — zajednički tok kupovine svih tabova.
## Potvrda (P1: traka 3 s, istek, stari tajmer ne briše novu potvrdu), coin putevi istim redom i s
## istim analitičkim bilješkama kao prije podjele (`look_buy` + sink `look`, sezona sink `season`,
## booster sink `shop`), premalo coina, tekst oblačića, čuvari kupovine pravim novcem.
extends "res://test/unit/game_state_test_base.gd"

const CONFIG := preload("res://scripts/monetization/monetization_config.gd")
const MOONLIT := "season_pack_moonlit_warren"
const HINT := "booster_merge_hint"

var _iap: Variant
var _flow: ShopPurchaseFlow
var _host: Control
var _changed: int = 0
var _notes: Array = []
var _state_before: Variant


func before_each() -> void:
	super.before_each()
	_iap = get_node("/root/IAPManager")
	_state_before = JSON.parse_string(_gs._build_save_text())
	CONFIG.iap_override = 0
	_host = Control.new()
	add_child_autofree(_host)
	_flow = ShopPurchaseFlow.new()
	_flow.host = _host
	_flow.toast = ShopToast.new()
	_host.add_child(_flow.toast)
	_flow.need_bubble = NeedCoinsBubble.new()
	_host.add_child(_flow.need_bubble)
	_host.add_child(_flow)
	_changed = 0
	_flow.changed.connect(func() -> void: _changed += 1)
	_notes.clear()
	_gs.analytics_note.connect(_on_note)


func after_each() -> void:
	_gs.analytics_note.disconnect(_on_note)
	CONFIG.iap_override = -1
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	super.after_each()
	_gs.load_player_save()


func _on_note(kind: String, data: Dictionary) -> void:
	_notes.append([kind, data.duplicate()])


func _of(kind: String) -> Array:
	return _notes.filter(func(n: Array) -> bool: return n[0] == kind).map(func(n: Array) -> Dictionary: return n[1])


func _sinks() -> Array:
	return _of("coins").map(func(d: Dictionary) -> String: return "%s:%d" % [d.src, int(d.n)])


func _coin_look() -> String:
	for id in CosmeticCatalog.all_ids():
		if CosmeticCatalog.get_coin_cost(id) > 0 and not _gs.cosmetics.owns(id):
			return id
	return ""


func test_confirm_and_cancel() -> void:
	assert_eq(_flow.confirm_id, "")
	_flow.request_confirm("pip_blossom")
	assert_eq(_flow.confirm_id, "pip_blossom", "first tap arms the confirm on the same button")
	assert_eq(_changed, 1, "the shell refreshes once")
	_flow.cancel_confirm()
	assert_eq(_flow.confirm_id, "")
	assert_eq(_changed, 2)
	_flow.cancel_confirm()
	assert_eq(_changed, 2, "nothing to cancel = no refresh")


func test_confirm_times_out_and_old_timer_keeps_new_confirm() -> void:
	_flow.request_confirm("a")
	await wait_seconds(UiShopV2.T_CONFIRM_TIMEOUT * 0.5)
	_flow.request_confirm("b")
	await wait_seconds(UiShopV2.T_CONFIRM_TIMEOUT * 0.5 + 0.2)
	assert_eq(_flow.confirm_id, "b", "the first timer must not clear the second confirm")
	await wait_seconds(UiShopV2.T_CONFIRM_TIMEOUT * 0.5 + 0.2)
	assert_eq(_flow.confirm_id, "", "3 s without a second tap → back to the price")


func test_buy_cosmetic_same_path_and_notes() -> void:
	var look := _coin_look()
	if look.is_empty():
		pass_test("no unowned coin look in the catalog")
		return
	var cost := CosmeticCatalog.get_coin_cost(look)
	_gs.wallet_coins = cost + 5
	_flow.request_confirm(look)
	var asked := [0]
	_flow.buy_cosmetic(look, func() -> ShopCard:
		asked[0] += 1
		return null
	)
	assert_true(_gs.cosmetics.owns(look), "second tap buys the look")
	assert_eq(_gs.wallet_coins, 5, "exactly the coin price")
	assert_eq(_flow.confirm_id, "", "confirm ends with the purchase")
	assert_eq(asked[0], 1, "the card is looked up after the refresh")
	assert_eq(_sinks(), ["look:%d" % -cost], "coin sink stays `look`")
	assert_eq(_of("look_buy"), [{"it": look, "c": cost}], "look_buy note as before the split")


func test_buy_cosmetic_without_coins_gives_nothing() -> void:
	var look := _coin_look()
	if look.is_empty():
		pass_test("no unowned coin look in the catalog")
		return
	_gs.wallet_coins = 0
	_flow.buy_cosmetic(look, func() -> ShopCard: return null)
	assert_false(_gs.cosmetics.owns(look))
	assert_eq(_of("look_buy"), [])
	assert_eq(_sinks(), [])


func test_coin_offer_season_and_booster_sinks() -> void:
	_gs.clear_owned_paid_seasons()
	_gs.merge_hint_owned = false
	var season_price := int(_iap.get_coin_price(MOONLIT))
	var hint_price := int(_iap.get_coin_price(HINT))
	_gs.wallet_coins = season_price + hint_price + 2
	_flow.request_confirm(MOONLIT)
	_flow.coin_buy_confirmed(MOONLIT)
	assert_true(_gs.owned_paid_seasons.has("moonlit_warren"), "same grant as Play (IAPManager.buy_with_coins)")
	assert_eq(_flow.confirm_id, "")
	_flow.coin_buy_confirmed(HINT)
	assert_true(_gs.merge_hint_owned)
	assert_eq(_gs.wallet_coins, 2)
	assert_eq(_sinks(), ["season:%d" % -season_price, "shop:%d" % -hint_price],
		"season sink `season`, booster sink `shop`")


func test_coin_offer_without_coins_keeps_wallet() -> void:
	_gs.clear_owned_paid_seasons()
	_gs.wallet_coins = 10
	_flow.coin_buy_confirmed(MOONLIT)
	assert_false(_gs.owned_paid_seasons.has("moonlit_warren"))
	assert_eq(_gs.wallet_coins, 10)
	assert_gt(_changed, 0, "the card goes back to its coins state")
	assert_eq(_sinks(), [])


func test_need_text_shows_the_missing_amount() -> void:
	_gs.wallet_coins = 200
	assert_eq(UiShopV2.need_coins_text(5000), "Need 4,800 more coins")
	_gs.wallet_coins = 5000
	assert_eq(UiShopV2.need_coins_text(5000), "Need 1 more coins", "never 0 or negative")
	assert_eq(_flow.need_text(), "", "no bubble until a short tap")
	_flow.show_need(null, 5000)
	assert_eq(_flow.need_text(), "", "no card = no bubble")


func test_money_buy_guards_without_iap() -> void:
	# v1: kupovine pravim novcem su ugašene; tok ne smije pokrenuti kupovinu vlasniku ni test sezoni.
	_gs.merge_hint_owned = true
	_flow.money_buy(HINT)
	assert_eq(_flow.busy_sku, "", "owned product is never bought again")
	if _gs.is_test_locked_season("ember_fen"):
		_flow.money_buy("season_pack_ember_fen")
		assert_eq(_flow.busy_sku, "", "season not in the game cannot be bought")
	assert_false(_flow.restoring())

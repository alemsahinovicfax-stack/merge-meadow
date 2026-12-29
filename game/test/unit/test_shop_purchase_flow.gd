## U0a · Shop školjka (2026-12-29): ShopPurchaseFlow — zajednički tok kupovine svih tabova.
## Potvrda (P1: traka 3 s, istek, stari tajmer ne briše novu potvrdu), coin putevi istim redom i s
## istim analitičkim bilješkama kao prije podjele (`look_buy` + sink `look`, sezona sink `season`,
## booster sink `shop`), premalo coina, tekst oblačića, čuvari kupovine pravim novcem.
## Review N-39: uspješna kupovina ukrasa na probnoj kartici (show_bought, „−N", cosmetics_changed),
## oblačić na kartici, IAP povratni pozivi kroz connect_iap (lažni purchase_completed / _failed) i
## čuvar zaključane sezone kroz podklasu (konstanta je danas false).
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


## Kartica koja broji svoj „kupljeno" trenutak (ShopCard.show_bought je prazan u baznoj klasi).
class ProbeCard:
	extends ShopCard

	var bought: int = 0

	func show_bought() -> void:
		bought += 1


## Stranica s jednom karticom za jedan SKU (card_for / _find_card).
class FakePage:
	extends ShopPage

	var card: ShopCard
	var sku: String = ""

	func card_for_sku(p_sku: String) -> ShopCard:
		return card if p_sku == sku else null


## Hub (grupa meta_hub): „−N" ispod coin čipa i puls čipa.
class HubProbe:
	extends Node

	var pops: Array = []
	var pulses: int = 0

	func show_coin_spend_pop(amount: int) -> void:
		pops.append(amount)

	func pulse_coin_chip() -> void:
		pulses += 1


class LockedFlow:
	extends ShopPurchaseFlow

	func season_locked(_season_id: String) -> bool:
		return true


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
	var looks := _coin_looks(1)
	return str(looks[0]) if not looks.is_empty() else ""


func _coin_looks(n: int) -> Array:
	var out: Array = []
	for id in CosmeticCatalog.all_ids():
		if CosmeticCatalog.get_coin_cost(id) > 0 and not _gs.cosmetics.owns(id):
			out.append(id)
			if out.size() >= n:
				break
	return out


func _hub() -> HubProbe:
	var hub := HubProbe.new()
	hub.add_to_group("meta_hub")
	add_child_autofree(hub)
	return hub


func _card() -> ProbeCard:
	var card := ProbeCard.new()
	_host.add_child(card)
	card._make_buy("M")
	return card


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


# --- N-39 ---


func test_buy_cosmetic_success_on_the_card() -> void:
	var looks := _coin_looks(2)
	if looks.size() < 2:
		pass_test("needs two unowned coin looks in the catalog")
		return
	_gs.wallet_coins = 1000000
	var emitted := [0]
	var on_changed := func(_slots: Array) -> void: emitted[0] += 1
	_gs.cosmetics_changed.connect(on_changed)
	# Koliko signala da sama kupovina u GameStateu (opremanje) — tok dodaje svoj za slot.
	_gs.buy_cosmetic_with_coins(str(looks[0]))
	var domain: int = emitted[0]
	emitted[0] = 0
	var hub := _hub()
	var card := _card()
	var look := str(looks[1])
	var cost := CosmeticCatalog.get_coin_cost(look)
	var before: int = _gs.wallet_coins
	_flow.buy_cosmetic(look, func() -> ShopCard: return card)
	_gs.cosmetics_changed.disconnect(on_changed)
	assert_true(_gs.cosmetics.owns(look))
	assert_eq(_gs.wallet_coins, before - cost)
	assert_eq(card.bought, 1, "the card plays its bought moment once")
	assert_eq(hub.pops, [cost], "−N pop under the hub coin chip, exact price")
	assert_eq(emitted[0], domain + 1, "the flow sends cosmetics_changed for the slot (Wardrobe / Pip)")
	assert_eq(card.get_status_text(), "", "no failure status after a purchase")
	assert_eq(_flow.need_text(), "")


func test_buy_cosmetic_short_shows_the_bubble_on_the_card() -> void:
	var look := _coin_look()
	if look.is_empty():
		pass_test("no unowned coin look in the catalog")
		return
	var hub := _hub()
	var card := _card()
	_gs.wallet_coins = 0
	var cost := CosmeticCatalog.get_coin_cost(look)
	_flow.buy_cosmetic(look, func() -> ShopCard: return card)
	assert_eq(card.bought, 0)
	assert_eq(hub.pops, [], "no spend pop without a purchase")
	assert_eq(_flow.need_text(), UiShopV2.need_coins_text(cost), "bubble says how many coins are missing")
	_flow.short_feedback(card, cost)
	assert_eq(hub.pulses, 1, "a short tap pulses the hub coin chip")


func test_iap_callbacks_reach_the_toast_and_the_card() -> void:
	_flow.connect_iap()
	var page := FakePage.new()
	add_child_autofree(page)
	var card := _card()
	page.card = card
	page.sku = CONFIG.SKU_PIP_KNIGHT
	_flow.pages.append(page)
	# Kupljeno: busy se skida, školjka osvježi, toast kaže šta je.
	_flow.busy_sku = CONFIG.SKU_REMOVE_ADS
	_changed = 0
	_iap.purchase_completed.emit(CONFIG.SKU_REMOVE_ADS)
	assert_eq(_flow.busy_sku, "", "completed purchase ends the busy state")
	assert_gt(_changed, 0)
	assert_eq(_flow.toast.get_text(), UiShopV2.S_TOAST_ADS)
	# Ukras za pravi novac: kartica skoči, toast „wears".
	_iap.purchase_completed.emit(CONFIG.SKU_PIP_KNIGHT)
	assert_eq(card.bought, 1, "the cosmetic card plays its bought moment")
	var cosmetic := CONFIG.cosmetic_for_sku(CONFIG.SKU_PIP_KNIGHT)
	assert_eq(_flow.toast.get_text(), UiShopV2.S_TOAST_WEARS % CosmeticCatalog.get_title(cosmetic))
	# Neuspjeh: status na kartici; razlozi bez statusa ostave karticu na miru.
	_flow.busy_sku = CONFIG.SKU_PIP_KNIGHT
	_iap.purchase_failed.emit(CONFIG.SKU_PIP_KNIGHT, "purchase_cancelled")
	assert_eq(_flow.busy_sku, "", "failed purchase ends the busy state")
	assert_eq(card.get_status_text(), str(UiShopV2.status_for("purchase_cancelled")[0]))
	card.clear_status()
	_iap.purchase_failed.emit(CONFIG.SKU_PIP_KNIGHT, "already_owned")
	assert_eq(card.get_status_text(), "", "already_owned has no card status")
	# Drugi SKU ne dira tuđi busy.
	_flow.busy_sku = CONFIG.SKU_REMOVE_ADS
	_iap.purchase_failed.emit(HINT, "purchase_cancelled")
	assert_eq(_flow.busy_sku, CONFIG.SKU_REMOVE_ADS, "a failure for another SKU keeps the busy state")


func test_money_buy_stops_a_test_locked_season() -> void:
	_gs.clear_owned_paid_seasons()
	var failed: Array = []
	var on_failed := func(sku: String, reason: String) -> void: failed.append("%s:%s" % [sku, reason])
	_iap.purchase_failed.connect(on_failed)
	var locked := LockedFlow.new()
	locked.host = _host
	_host.add_child(locked)
	locked.money_buy(MOONLIT)
	assert_eq(locked.busy_sku, "", "a season not in the game cannot be bought")
	assert_eq(failed, [], "the purchase never reaches IAPManager")
	# Isti SKU bez zaključavanja ide do IAPManagera (v1: odbije ga „unavailable").
	_flow.money_buy(MOONLIT)
	_iap.purchase_failed.disconnect(on_failed)
	assert_eq(_flow.busy_sku, MOONLIT, "an unlocked season goes to the store")
	assert_eq(failed, ["%s:unavailable" % MOONLIT])

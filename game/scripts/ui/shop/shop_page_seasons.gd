extends ShopPage

## Shop · tab Seasons (U0a: premješteno 1:1 iz shop_screen.gd `_queue_seasons`; vlasnik poslije U1).
## Bez kupovina pravim novcem (MonetizationConfig.IAP_ENABLED = false) teme se prodaju za coine
## (IAPManager.is_coin_offer — Ember dok nije u igri ne) i ostaju one koje su tvoje.
## Kartica: SeasonPackCard „SeasonCard_<season_id>" (ime čvora čitaju testovi / sonde).

var _season_cards: Dictionary = {}


func tab_id() -> String:
	return "seasons"


func queue_build(steps: Array[Callable]) -> void:
	for def in SeasonCatalog.paid_defs():
		if def.iap_product_id.is_empty() or not offers(def.iap_product_id):
			continue
		steps.append(_add_season_card.bind(def.id, def.iap_product_id))


func _add_season_card(season_id: String, sku: String) -> void:
	var card := SeasonPackCard.new()
	card.name = "SeasonCard_%s" % season_id
	content.add_child(card)
	card.apply(sku)
	card.buy_pressed.connect(flow.money_buy)
	card.open_home_pressed.connect(open_on_home)
	flow.connect_coin_card(card)
	_season_cards[sku] = card


func refresh() -> void:
	var restoring := flow.restoring()
	for sku in _season_cards:
		var season := _season_cards[sku] as SeasonPackCard
		season.apply(str(sku), flow.iap_busy_sku(), false, restoring, flow.confirm_id)
		flow.sync_need(season)


## Play na kartici kupljene sezone = njeno polje na Homeu (aktivna sezona), kao u Campu.
## Ranije samo fokus kartice: otvoreno polje druge sezone je ostajalo, a Play ga je igrao.
func open_on_home(season_id: String) -> void:
	if season_id.is_empty():
		return
	GameState.set_paid_strip_focus(season_id)
	GameState.set_home_band("paid")
	GameState.open_home_season_field()
	if GameState.meta_hub_active:
		GameState.go_to_meta_page(MetaHubPages.MAIN)
	else:
		SceneRouter.change_to(GameState.SCENE_MAIN)


func get_card(id: String) -> Control:
	return _season_cards.get(id) as Control


func card_for_sku(sku: String) -> ShopCard:
	return _season_cards.get(sku) as ShopCard


## Kartica po id-u sezone (sonde, testovi).
func card_for_season(season_id: String) -> SeasonPackCard:
	for sku in _season_cards:
		if MonetizationConfig.season_id_for_sku(str(sku)) == season_id:
			return _season_cards[sku] as SeasonPackCard
	return null

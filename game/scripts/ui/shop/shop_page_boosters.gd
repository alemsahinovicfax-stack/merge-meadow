extends ShopPage

## Shop · tab Boosters (U0a: premješteno 1:1 iz shop_screen.gd `_queue_boosters`; vlasnik poslije U3a).
## Kartice ShopBoosterCard „BoosterCard_<id>" (Merge Hint, Loot Burst — Loot Burst se vidi samo
## dok ima zaključane besplatne sezone); kraj „All set here" s Pipom (AllSetPip) kad nema ponude.
## Mjesto za sekciju Boosts (U3b, § 6.6a): ako postoji BOOSTS_SECTION, stranica je učita po putanji,
## pozove `setup("shop")` (prije add_child) i stavi je prije kraja liste („BoostsSection"); `refresh()`
## sekcije zove uz svoj. Bez U3b tab radi isto kao prije (sekcija se samo ne pojavi).
## Skripta sekcije se traži u pozadinskom threadu čim se gradnja zakaže (BackgroundLoad), a uzme u
## svom koraku gradnje — load() na main threadu dok je igrač na Homeu je zastoj (katalog #302).

const CONFIG := preload("res://scripts/monetization/monetization_config.gd")
const BOOSTS_SECTION := "res://scripts/ui/boosts/boost_track_section.gd"

var _booster_cards: Dictionary = {}
var _boosters_end: Control
var _boosts_section: Control
var _section_threaded: bool = false


func tab_id() -> String:
	return "boosters"


func queue_build(steps: Array[Callable]) -> void:
	for booster_id in CONFIG.all_booster_ids():
		if offers(CONFIG.booster_sku(booster_id)):
			steps.append(_add_booster_card.bind(booster_id))
	if ResourceLoader.exists(BOOSTS_SECTION):
		_section_threaded = BackgroundLoad.request(BOOSTS_SECTION)
		steps.append(_add_boosts_section)
	steps.append(_add_boosters_end)


func _add_booster_card(booster_id: String) -> void:
	var card := ShopBoosterCard.new()
	card.name = "BoosterCard_%s" % booster_id
	content.add_child(card)
	card.setup(booster_id)
	card.buy_pressed.connect(flow.money_buy)
	flow.connect_coin_card(card)
	_booster_cards[booster_id] = card


## U3b: sekcija Boosts (4 traka) — samo ako je skripta u buildu; ugovor `setup(where)` + `refresh()`.
func _add_boosts_section() -> void:
	var script: Script = null
	if _section_threaded:
		script = ResourceLoader.load_threaded_get(BOOSTS_SECTION) as Script
	if script == null:
		script = load(BOOSTS_SECTION) as Script
	if script == null or not script.can_instantiate():
		return
	var section := script.new() as Control
	if section == null:
		return
	section.name = "BoostsSection"
	if section.has_method("setup"):
		section.call("setup", "shop")
	content.add_child(section)
	_boosts_section = section


func _add_boosters_end() -> void:
	_boosters_end = _AllSet.new()
	_boosters_end.name = "TabEnd"
	content.add_child(_boosters_end)


func refresh() -> void:
	var restoring := flow.restoring()
	var loot_on := GameState.can_buy_loot_burst()
	for booster_id in _booster_cards:
		var card := _booster_cards[booster_id] as ShopBoosterCard
		card.apply(flow.iap_busy_sku(), false, restoring, flow.confirm_id)
		flow.sync_need(card)
		if booster_id == CONFIG.BOOSTER_LOOT_BURST:
			card.visible = loot_on
	if _boosters_end != null:
		_boosters_end.visible = GameState.merge_hint_owned and not loot_on
	if _boosts_section != null and _boosts_section.has_method("refresh"):
		_boosts_section.call("refresh")


func get_card(id: String) -> Control:
	return _booster_cards.get(id) as Control


func card_for_sku(sku: String) -> ShopCard:
	return _booster_cards.get(CONFIG.sku_booster_id(sku)) as ShopCard


func booster_card(booster_id: String) -> ShopBoosterCard:
	return _booster_cards.get(booster_id) as ShopBoosterCard


func is_all_set_visible() -> bool:
	return _boosters_end != null and _boosters_end.visible


## Boosters bez ponude: Pip + „All set here". Pip je iz riga (settings_fixes · C): prednji
## pogled u nošenom skinu, nasmijan, miran — ranije stari crtež zeca.
class _AllSet:
	extends Control

	const PIP_BOX := 190.0
	var pip: UiPip
	var _syncing := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(UiShopV2.CARD_W, 24.0 + 180.0 + 8.0 + 40.0)
		GameState.cosmetics_changed.connect(_on_cosmetics)

	func _on_cosmetics(_slots: Array) -> void:
		_sync_pip()

	func _ready() -> void:
		_sync_pip()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED and pip != null:
			pip.position = Vector2(size.x * 0.5, 24.0 + 180.0)

	func _sync_pip() -> void:
		if not is_inside_tree() or _syncing:
			return
		_syncing = true
		var key := UiPip.equipped_skin_key()
		while not UiPip.atlas_ready(key):
			UiPip.request_atlas(key)
			await get_tree().process_frame
			if not is_inside_tree():
				_syncing = false
				return
		_syncing = false
		if pip == null:
			pip = UiPip.new()
			pip.name = "AllSetPip"
			pip.view = "front"
			pip.follow_equipped = false
			pip.still = true
			pip.box_px = PIP_BOX
			pip.skin = key
			pip.z_index = UiPip.HOST_LIFT
			add_child(pip)
		else:
			pip.set_skin(key)
		for eye in ["eye_L", "eye_R"]:
			pip.set_frame(eye, "happy")
		pip.set_frame("mouth", "smile")
		pip.position = Vector2(size.x * 0.5, 24.0 + 180.0)

	func _draw() -> void:
		var w := UiHomeV3.text_w(900, 40, UiShopV2.S_ALL_SET)
		UiHomeV3.draw_text(self, 900, 40, UiShopV2.S_ALL_SET, Vector2(size.x * 0.5 - w * 0.5, 24.0 + 180.0 + 8.0), UiShopV2.INK_SUB)

extends ShopPage

## Shop · tab Looks (U0a: premješteno 1:1 iz shop_screen.gd `_queue_looks`; vlasnik poslije U2).
## Slotovi (LooksSlot_<slot>: zaglavlje + kartice), kozmetika za coine (CosmeticCard_<id>), premium
## skinovi (PremiumCard_<id>; v1 za coine), link na Ormar na kraju (WardrobeLink).
## Build 24 (J2): red „Free coins" na vrhu (ShopFreeCoinsRow) — samo kad je prekidač free_coins
## uključen (data/ads/rewarded_spots.json); nagrada tek na AdManager.rewarded_completed.
## Build 24 (kozmetika 2): NEW na karticama i tačka na tabu dok u ovoj posjeti ima novih
## nekupljenih stvari (snimak pri ulasku u Shop; „viđeno" se upiše čim se Looks otvori).

const CONFIG := preload("res://scripts/monetization/monetization_config.gd")
const SLOT_FLASH_SEC := 1.2

var _cosmetic_cards: Dictionary = {}
## Premium Looks (pravi novac): sku → ShopPremiumLookCard.
var _premium_cards: Dictionary = {}
var _slot_headers: Dictionary = {}
## Red „Free coins" (null = prekidač isključen pri gradnji) i stanje zahtjeva:
## ready · loading · none (reklama nije stigla). „done" (danas iskorišteno) se računa iz GameState.
var _free_coins_row: ShopFreeCoinsRow
var _free_state: String = "ready"
## Ponuda je u ovom ulasku u Shop već upisana u analitiku (`o_free_coins`).
var _free_offer_noted: bool = false
## Stvari s oznakom NEW u ovoj posjeti (snimak pri ulasku u Shop).
var _new_looks: Dictionary = {}
## Igrač je stvarno u Shopu (hub gradi stranicu unaprijed — tada se ništa ne označava viđenim).
var _visit: bool = false


func tab_id() -> String:
	return "looks"


func content_separation() -> int:
	return UiShopV2.LOOKS_SLOT_GAP


func queue_build(steps: Array[Callable]) -> void:
	if GameState.rewarded_spots != null and GameState.rewarded_spots.free_coins_on:
		steps.append(_add_free_coins_row)
	for slot in CosmeticCatalog.slots():
		var slot_id := str(slot.get("id", ""))
		var items: Array[String] = []
		for it in CosmeticCatalog.items_in_slot(slot_id):
			var iid := str(it.get("id", ""))
			if CosmeticCatalog.is_shop_item(iid):
				items.append(iid)
			elif CosmeticCatalog.is_iap_item(iid) \
					and CONFIG.shows_paid_offer(GameState.owns_cosmetic(iid), CosmeticCatalog.get_sku(iid)):
				items.append(iid)
		if items.is_empty():
			continue
		steps.append(_add_slot_group.bind(slot))
		for iid in items:
			steps.append(_add_cosmetic_card.bind(slot_id, iid))
	steps.append(_add_looks_end)


# --- Free coins (Build 24, J2) ---


## Red „Free coins" kao prvi u Looks; signali AdManagera samo dok red postoji.
func _add_free_coins_row() -> void:
	_free_coins_row = ShopFreeCoinsRow.new()
	content.add_child(_free_coins_row)
	content.move_child(_free_coins_row, 0)
	_free_coins_row.clicked.connect(_on_free_coins_pressed)
	_connect_ad_signals()
	_sync_free_coins_row()


func _connect_ad_signals() -> void:
	if _free_coins_row == null or AdManager.rewarded_completed.is_connected(_on_rewarded_completed):
		return
	AdManager.rewarded_completed.connect(_on_rewarded_completed)
	AdManager.rewarded_failed.connect(_on_rewarded_failed)
	AdManager.rewarded_ready.connect(_on_rewarded_ready)


func _enter_tree() -> void:
	_connect_ad_signals()


func _exit_tree() -> void:
	if AdManager.rewarded_completed.is_connected(_on_rewarded_completed):
		AdManager.rewarded_completed.disconnect(_on_rewarded_completed)
		AdManager.rewarded_failed.disconnect(_on_rewarded_failed)
		AdManager.rewarded_ready.disconnect(_on_rewarded_ready)


## Stanje reda iz zahtjeva + GameState (danas iskorišteno → done; reklame ne rade → No ad · Retry).
func _sync_free_coins_row() -> void:
	if _free_coins_row == null:
		return
	_free_coins_row.visible = GameState.free_coins_shown()
	var left := GameState.free_coins_left()
	var st := _free_state
	if st != "loading":
		if left <= 0:
			st = "done"
		elif st == "ready" and not AdManager.can_request_rewarded():
			st = "none"
	_free_coins_row.configure(st, GameState.free_coins_amount(), left, GameState.free_coins_daily())


func get_free_coins_row() -> ShopFreeCoinsRow:
	return _free_coins_row


func _on_free_coins_pressed() -> void:
	if _free_coins_row == null or not _free_coins_row.is_tappable() or GameState.free_coins_left() <= 0:
		return
	_free_state = "loading"
	_sync_free_coins_row()
	AdManager.request_rewarded(CONFIG.PLACEMENT_FREE_COINS)


func _on_rewarded_completed(placement: String) -> void:
	if placement != CONFIG.PLACEMENT_FREE_COINS:
		return
	_free_state = "ready"
	var got := GameState.grant_free_coins()
	_sync_free_coins_row()
	if got <= 0 or _free_coins_row == null:
		return
	_free_coins_row.flash_reward()
	Sfx.play("coin")
	if flow.hub_embedded and is_inside_tree() and not get_tree().get_nodes_in_group("meta_hub").is_empty():
		# Postojeći let novčića do coin čipa (kao berba): s pilule „+N" na redu.
		var at := _free_coins_row.get_global_transform_with_canvas() * Vector2(
			UiShopV2.CARD_W - 4.0 - ShopFreeCoinsRow.PAD - _free_coins_row.pill_width() * 0.5,
			ShopFreeCoinsRow.H * 0.5)
		get_tree().call_group("meta_hub", "show_harvest_from", at, got)
	else:
		chrome_changed.emit()


func _on_rewarded_failed(placement: String, reason: String) -> void:
	if placement != CONFIG.PLACEMENT_FREE_COINS:
		return
	# Dupli tap: reklama ovog reda i dalje traje — ne pokazuj „No ad".
	if reason == "busy" and AdManager.busy_placement() == placement:
		return
	_free_state = "none"
	_sync_free_coins_row()


## Reklama stigla unaprijed: „No ad · Retry" se vrati u spreman red.
func _on_rewarded_ready() -> void:
	if _free_state == "none":
		_free_state = "ready"
		_sync_free_coins_row()


## Ponuda na ekranu (Looks, red se može tapnuti) — jednom po ulasku u Shop.
func _note_free_coins_offer() -> void:
	if _free_offer_noted or _free_coins_row == null:
		return
	_sync_free_coins_row()
	if not _free_coins_row.visible or not _free_coins_row.is_tappable():
		return
	_free_offer_noted = true
	GameState.note_ad_offer(CONFIG.PLACEMENT_FREE_COINS)


# --- slotovi i kartice ---


func _add_slot_group(slot: Dictionary) -> void:
	var slot_id := str(slot.get("id", ""))
	var group := VBoxContainer.new()
	group.name = "LooksSlot_%s" % slot_id
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_theme_constant_override("separation", 20)
	content.add_child(group)
	var head := _SlotHeader.new()
	head.name = "SlotHeader"
	head.title = str(slot.get("title", slot_id))
	head.icon = UiWardrobe.icon(str(slot.get("icon", "")))
	group.add_child(head)
	_slot_headers[slot_id] = head


func _add_cosmetic_card(slot_id: String, iid: String) -> void:
	var group := content.get_node("LooksSlot_%s" % slot_id)
	if CosmeticCatalog.is_iap_item(iid):
		var premium := ShopPremiumLookCard.new()
		premium.name = "PremiumCard_%s" % iid
		group.add_child(premium)
		premium.configure(iid)
		premium.buy_pressed.connect(flow.money_buy)
		premium.wear_pressed.connect(wear_premium)
		flow.connect_coin_card(premium)
		_premium_cards[CosmeticCatalog.get_sku(iid)] = premium
		return
	var card := ShopCosmeticCard.new()
	card.name = "CosmeticCard_%s" % iid
	group.add_child(card)
	card.configure(iid)
	card.set_new(_is_new_card(iid))
	card.buy_requested.connect(flow.request_confirm)
	card.buy_confirmed.connect(buy_confirmed)
	card.short_tapped.connect(_on_cosmetic_short)
	_cosmetic_cards[iid] = card


func _add_looks_end() -> void:
	var end := add_end_row()
	var link := _PillLink.new()
	link.name = "WardrobeLink"
	link.text = UiShopV2.S_WARDROBE
	link.icon = UiAssets.get_chrome_icon("icon_wardrobe")
	if link.icon == null:
		link.icon = UiWardrobe.icon("res://assets/ui/wardrobe/icon_wardrobe.svg")
	end.add_child(link)
	link.clicked.connect(_on_wardrobe_link)


func refresh() -> void:
	var restoring := flow.restoring()
	for iid in _cosmetic_cards:
		var look := _cosmetic_cards[iid] as ShopCosmeticCard
		look.configure(str(iid), flow.confirm_id)
		flow.sync_need(look)
	for sku in _premium_cards:
		var premium := _premium_cards[sku] as ShopPremiumLookCard
		premium.configure(premium.item_id, flow.iap_busy_sku(), false, restoring, flow.confirm_id)
		flow.sync_need(premium)
	_sync_free_coins_row()


# --- kupovina (kroz ShopPurchaseFlow) ---


## Drugi tap na kozmetiku: GameState.buy_cosmetic_with_coins (analitika `look_buy`).
func buy_confirmed(item_id: String) -> void:
	flow.buy_cosmetic(item_id, func() -> ShopCard: return _cosmetic_cards.get(item_id) as ShopCard)


func _on_cosmetic_short(item_id: String) -> void:
	flow.short_feedback(_cosmetic_cards.get(item_id) as ShopCard, CosmeticCatalog.get_coin_cost(item_id))


## Kupljen premium skin: tap na „✓ Yours" ga obuče (toast kao u Ormaru).
func wear_premium(item_id: String) -> void:
	if not GameState.owns_cosmetic(item_id):
		return
	flow.cancel_confirm()
	GameState.equip_cosmetic(item_id)
	Sfx.play("wear")
	flow.changed.emit()
	var card := _premium_cards.get(CosmeticCatalog.get_sku(item_id)) as ShopPremiumLookCard
	if card != null:
		card.show_bought()
	flow.toast.show_text(UiShopV2.S_TOAST_WEARS % CosmeticCatalog.get_title(item_id))


func _on_wardrobe_link() -> void:
	if not GameState.meta_hub_active:
		SceneRouter.change_to(GameState.SCENE_MAIN)
		return
	GameState.go_to_meta_page(MetaHubPages.MAIN)
	for menu in get_tree().get_nodes_in_group("main_menu"):
		if menu.has_method("open_wardrobe_from_shop"):
			menu.call("open_wardrobe_from_shop")
			return
	var hubs := get_tree().get_nodes_in_group("meta_hub")
	if hubs.is_empty():
		return
	var host: Node = hubs[0].get_node("RootVBox/SwipePager").call("get_pages_host")
	var home := host.get_node_or_null("Page_%d" % MetaHubPages.MAIN)
	if home != null and home.has_method("open_wardrobe_from_shop"):
		home.call("open_wardrobe_from_shop")


# --- posjeta, NEW, ulaz ---


## Build 24: početak posjete — koje su stvari iz Shopa nove (nekupljene, novije od zadnjeg Looksa).
func on_visit_begin() -> void:
	_visit = true
	_new_looks.clear()
	for iid in CosmeticCatalog.all_ids():
		if GameState.cosmetics.is_new_in_shop(iid):
			_new_looks[iid] = true


func _is_new_card(item_id: String) -> bool:
	return _new_looks.has(item_id) and not GameState.owns_cosmetic(item_id)


## NEW na karticama; tačka na tabu dok u ovoj posjeti ima nove nekupljene stvari.
func tab_dot() -> bool:
	var any := false
	for iid in _cosmetic_cards:
		var on := _is_new_card(str(iid))
		(_cosmetic_cards[iid] as ShopCosmeticCard).set_new(on)
		any = any or on
	return any


func on_enter() -> void:
	_free_offer_noted = false
	if _free_coins_row != null and GameState.free_coins_shown():
		# Reklame ne rade (pristanak, mreža) → pokušaj sad, kao plijen.
		AdManager.ensure_ready()


func on_shown() -> void:
	if _visit and GameState.cosmetics.mark_looks_seen():
		chrome_changed.emit()
	_note_free_coins_offer()


## Ormar · „More in Shop": skrol na zaglavlje slota, zaglavlje bljesne 1,2 s.
## Tap na nekupljen premium skin (Sir Pip) daje i `item_id`: skrol na njegovu karticu.
func scroll_to_slot(slot: String, item_id: String = "") -> void:
	var head := _slot_headers.get(slot) as _SlotHeader
	if head == null:
		return
	await get_tree().process_frame
	if not is_instance_valid(head):
		return
	var target: Control = head
	var premium: Control = null
	if not item_id.is_empty():
		premium = _premium_cards.get(CosmeticCatalog.get_sku(item_id)) as Control
		# Build 21 · g6: i skin za coine (Blossom, Sky) iz Ormara skrola na svoju karticu.
		if premium == null:
			premium = _cosmetic_cards.get(item_id) as Control
	if premium != null and is_instance_valid(premium):
		target = premium
	var y := target.get_global_rect().position.y - content.get_global_rect().position.y
	scroll_vertical = int(maxf(0.0, y))
	head.flash(SLOT_FLASH_SEC)


# --- getteri ---


func get_card(id: String) -> Control:
	if _cosmetic_cards.has(id):
		return _cosmetic_cards[id] as Control
	return _premium_cards.get(CosmeticCatalog.get_sku(id)) as Control


func card_for_sku(sku: String) -> ShopCard:
	return _premium_cards.get(sku) as ShopCard


func cosmetic_cards() -> Dictionary:
	return _cosmetic_cards


func cosmetic_card(item_id: String) -> ShopCosmeticCard:
	return _cosmetic_cards.get(item_id) as ShopCosmeticCard


func premium_card(sku: String) -> ShopPremiumLookCard:
	return _premium_cards.get(sku) as ShopPremiumLookCard


# --- male komponente ---


## Zaglavlje slota: ikona 64 + naslov 48; iz Ormara bljesne `#FFF6D6` s ink rubom.
class _SlotHeader:
	extends Control

	var title: String = ""
	var icon: Texture2D
	var _flash: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(UiShopV2.CARD_W, 96)

	func flash(sec: float) -> void:
		_flash = 1.0
		queue_redraw()
		var tw := create_tween()
		tw.tween_interval(sec)
		tw.tween_callback(func() -> void:
			_flash = 0.0
			queue_redraw()
		)

	func is_flashing() -> bool:
		return _flash > 0.0

	func _draw() -> void:
		if _flash > 0.0:
			draw_style_box(UiShopV2.box(UiShopV2.CARD_YOURS, 48, 4), Rect2(Vector2.ZERO, size))
		if icon != null:
			draw_texture_rect(icon, Rect2(20, 16, 64, 64), false)
		UiHomeV3.draw_text(self, 900, 48, title, Vector2(20.0 + 64.0 + 16.0, 24.0), UiShopV2.INK)


## Pilula s ikonom i tekstom (Looks → Wardrobe): bijela, rub 4, tvrda sjena 8.
class _PillLink:
	extends HubPressable

	var text: String = ""
	var icon: Texture2D

	func _ready() -> void:
		super()
		custom_minimum_size = Vector2(36.0 + 64.0 + 18.0 + UiHomeV3.text_w(900, 44, text) + 48.0, 120.0 + 8.0)

	func _apply_state() -> void:
		queue_redraw()

	func _draw() -> void:
		var down := 4.0 if is_pressing() else 0.0
		var r := Rect2(Vector2(0, down), Vector2(size.x, 120))
		draw_style_box(UiShopV2.box(UiShopV2.SHADOW_CARD, 60), Rect2(Vector2(0, 8), r.size))
		draw_style_box(UiShopV2.box(UiShopV2.CARD, 60, 4), r)
		if icon != null:
			draw_texture_rect(icon, Rect2(36, down + 28.0, 64, 64), false)
		UiHomeV3.draw_text(self, 900, 44, text, Vector2(36.0 + 64.0 + 18.0, down + 38.0), UiShopV2.INK)

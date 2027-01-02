extends ShopPage

## Shop · tab Support (U3a; spec shop-boosters § 3; O1 = da: tab se vidi i bez kupovina pravim novcem).
## Redoslijed: Free (Free coins, J2) → Store (napomena kad kupovine ne rade · Remove Ads · Starter Pack)
## → Restore purchases.
## Free coins (J2, prekidač u data/ads/rewarded_spots.json, u v1 isključen): red i njegova logika su
## ovdje (premješteno iz Looksa, odluka koordinatora 31. 12.). Dok je prekidač isključen, nema ni reda
## ni naslova „Free" (bez praznog mjesta). Ponuda se bilježi (`o_free_coins`) kad se Support prikaže.
## Vlasnik reda je jedan (UiShopV2.FREE_COINS_PAGE, review N-52): Support gradi red samo kad je on
## vlasnik — ne gleda imena funkcija Looksa. Do U2 vlasnik je stari Looks; U2 prebaci vlasnika na
## "support" u istom commitu u kojem red izbaci iz Looksa. U Shopu nikad nisu dva reda ni dvije
## nagrade za jednu reklamu (GUT test_free_coins_owner broji redove u pravom Shopu).
## ČUVAR (Pillar 2, review § 2c): dok kupovine pravim novcem ne rade (MonetizationConfig.iap_enabled()
## == false) ova stranica NE prodaje ništa za novac: dugmad su „Not available" (bez cijene u €), tap
## daje drhtaj + `ui_denied` + oblačić „Not available yet" 1,6 s, Restore se ne gradi. Tekst ne kaže
## „u tvojoj zemlji": kupovine su isključene svugdje (review N-51).
## Provjera: support_probe.gd `sells_for_money(shop)` (iap_off_smoke, shop_shell_smoke, GUT
## test_support_guard) — u oba smjera.

const CONFIG := preload("res://scripts/monetization/monetization_config.gd")
const STORE_ICON := "res://assets/ui/chrome/icon_special.svg"
const SKUS: Array[String] = ["remove_ads", "starter_pack"]
const TAB_ID := "support"

var _support_cards: Dictionary = {}
var _restore: _RestoreLink
var _store_head: UiShopBoosters.SectionHead
var _note: _Note
## Free coins (null = prekidač isključen pri gradnji ili vlasnik reda nije Support).
var _free_head: UiShopBoosters.SectionHead
var _free_coins_row: ShopFreeCoinsRow
## ready · loading · none (reklama nije stigla); „done" (danas iskorišteno) se računa iz GameState.
var _free_state: String = "ready"
## Ponuda je u ovom ulasku u Shop već upisana u analitiku (`o_free_coins`).
var _free_offer_noted: bool = false
## Samo testovi (shop_support_free_coins_smoke prije U2; GUT test_free_coins_owner, drugi smjer):
## gradi red ovdje i kad Support nije vlasnik.
static var _free_row_force: bool = false


func tab_id() -> String:
	return TAB_ID


## O1 (2026-12-2x, spec § 3): Support se vidi uvijek; bez kupovina pokazuje „Not available".
static func tab_visible() -> bool:
	return true


func queue_build(steps: Array[Callable]) -> void:
	if builds_free_coins_row():
		steps.append(_add_free_coins_row)
	steps.append(_add_store_head)
	for sku in SKUS:
		steps.append(_add_support_card.bind(sku))
	if CONFIG.iap_enabled():
		steps.append(_add_support_end)


# --- Free coins (Build 24 J2; iz Looksa) ---


## Red se gradi kad je prekidač uključen i Support je vlasnik reda (ugovor UiShopV2, N-52).
static func builds_free_coins_row() -> bool:
	if GameState.rewarded_spots == null or not GameState.rewarded_spots.free_coins_on:
		return false
	return _free_row_force or UiShopV2.builds_free_coins_row(TAB_ID)


## Testovi: red u Supportu i kad vlasnik nije Support (smoke prije U2 ukloni red iz Looksa sam).
static func force_free_row_for_test(on: bool) -> void:
	_free_row_force = on


func _add_free_coins_row() -> void:
	_free_head = UiShopBoosters.SectionHead.new()
	_free_head.name = "Section_free"
	_free_head.title = UiShopBoosters.S_FREE
	_free_head.icon = UiPopups.icon("icon_video")
	content.add_child(_free_head)
	_free_coins_row = ShopFreeCoinsRow.new()
	content.add_child(_free_coins_row)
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
## Red i naslov „Free" se vide zajedno; skriveni ne ostavljaju mjesto (Store je tada prvi).
func _sync_free_coins_row() -> void:
	if _free_coins_row == null:
		return
	var shown := GameState.free_coins_shown()
	_free_coins_row.visible = shown
	_free_head.visible = shown
	if _store_head != null:
		_store_head.top_gap = UiShopBoosters.SEC_LATER_GAP if shown else 0.0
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


func is_free_section_visible() -> bool:
	return _free_head != null and _free_head.visible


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


## Ponuda na ekranu (Support, red se može tapnuti) — jednom po ulasku u Shop.
func _note_free_coins_offer() -> void:
	if _free_offer_noted or _free_coins_row == null:
		return
	_sync_free_coins_row()
	if not _free_coins_row.visible or not _free_coins_row.is_tappable():
		return
	_free_offer_noted = true
	GameState.note_ad_offer(CONFIG.PLACEMENT_FREE_COINS)


func on_enter() -> void:
	_free_offer_noted = false
	if _free_coins_row != null and GameState.free_coins_shown():
		# Reklame ne rade (pristanak, mreža) → pokušaj sad, kao plijen.
		AdManager.ensure_ready()


func on_shown() -> void:
	_note_free_coins_offer()


# --- Store ---


func _add_store_head() -> void:
	_store_head = UiShopBoosters.SectionHead.new()
	_store_head.name = "Section_store"
	_store_head.title = UiShopBoosters.S_STORE
	_store_head.icon = UiShopBoosters.icon(STORE_ICON)
	if _free_coins_row != null and _free_coins_row.visible:
		_store_head.top_gap = UiShopBoosters.SEC_LATER_GAP
	content.add_child(_store_head)
	_note = _Note.new()
	_note.name = "StoreNote"
	content.add_child(_note)
	_note.visible = not CONFIG.iap_enabled()


func _add_support_card(sku: String) -> void:
	var card := ShopSupportCard.new()
	card.name = "SupportCard_%s" % sku
	content.add_child(card)
	card.setup(sku)
	card.buy_pressed.connect(flow.money_buy)
	card.na_tapped.connect(_on_na_tapped.bind(card))
	_support_cards[sku] = card


func _add_support_end() -> void:
	var end := add_end_row()
	_restore = _RestoreLink.new()
	_restore.name = "RestoreLink"
	end.add_child(_restore)
	_restore.clicked.connect(flow.restore)


func refresh() -> void:
	var iap := CONFIG.iap_enabled()
	var restoring := flow.restoring()
	for sku in _support_cards:
		(_support_cards[sku] as ShopSupportCard).apply(flow.iap_busy_sku(), false, restoring)
	if _note != null:
		_note.visible = not iap
	if _restore != null:
		_restore.visible = iap and not IAPManager.is_stub_mode()
		_restore.set_busy(restoring)
	_sync_free_coins_row()


## „Not available": drhtaj i `ui_denied` daje dugme (ShopBuyButton._DENIED); ovdje oblačić 1,6 s.
func _on_na_tapped(_sku: String, card: ShopSupportCard) -> void:
	if flow.need_bubble == null or card.buy == null:
		return
	flow.cancel_confirm()
	flow.clear_need()
	var face := Rect2(card.buy.get_global_rect().position, UiCoinPrice.button_size(card.buy.size_key))
	flow.need_bubble.show_need(UiShopBoosters.S_NA_BUBBLE, flow.host.get_global_transform().affine_inverse() * face)


func get_card(id: String) -> Control:
	return _support_cards.get(id) as Control


func card_for_sku(sku: String) -> ShopCard:
	return _support_cards.get(sku) as ShopCard


func support_card(sku: String) -> ShopSupportCard:
	return _support_cards.get(sku) as ShopSupportCard


func is_restore_visible() -> bool:
	return _restore != null and _restore.visible


func is_note_visible() -> bool:
	return _note != null and _note.visible


## Napomena (kad kupovine ne rade): krem ploča, ivica 4, radius 28, „i" disk 56, tekst 36/800.
class _Note:
	extends Control

	var _lines: Array[String] = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pad: Vector2 = UiShopBoosters.NOTE_PAD
		var text_w := UiShopV2.CARD_W - pad.x * 2.0 - UiShopBoosters.NOTE_I - 20.0
		_lines = _wrap(UiShopBoosters.S_STORE_NOTE, text_w, UiShopBoosters.NOTE_FONT)
		var lh := UiShopBoosters.NOTE_FONT * 1.25
		var h := maxf(UiShopBoosters.NOTE_I, lh * float(_lines.size())) + pad.y * 2.0
		custom_minimum_size = Vector2(UiShopV2.CARD_W, h)

	func text() -> String:
		return UiShopBoosters.S_STORE_NOTE

	func line_count() -> int:
		return _lines.size()

	func _draw() -> void:
		var pad: Vector2 = UiShopBoosters.NOTE_PAD
		draw_style_box(UiShopV2.box(UiShopV2.DISC, UiShopBoosters.NOTE_RADIUS, UiShopBoosters.NOTE_EDGE),
			Rect2(Vector2.ZERO, size))
		var d := UiShopBoosters.NOTE_I
		var c := pad + Vector2(d, d) * 0.5
		draw_circle(c, d * 0.5, UiShopV2.INK)
		var iw := UiHomeV3.text_w(900, 38, "i")
		UiHomeV3.draw_text(self, 900, 38, "i", c - Vector2(iw, 38.0) * 0.5, UiShopV2.DISC)
		var f := UiShopBoosters.NOTE_FONT
		var lh := f * 1.25
		var x := pad.x + d + 20.0
		var y := pad.y
		for line in _lines:
			UiHomeV3.draw_text(self, 800, f, line, Vector2(x, y + (lh - f) * 0.5), UiShopV2.INK)
			y += lh

	static func _wrap(t: String, max_w: float, px: int) -> Array[String]:
		var out: Array[String] = []
		var line := ""
		for word in t.split(" "):
			var next := word if line.is_empty() else line + " " + word
			if not line.is_empty() and UiHomeV3.text_w(800, px, next) > max_w:
				out.append(line)
				line = word
			else:
				line = next
		if not line.is_empty():
			out.append(line)
		return out


## Restore purchases: podvučen link 38/800, h 120 (samo kad kupovine rade).
class _RestoreLink:
	extends HubPressable

	var _busy: bool = false

	func _ready() -> void:
		super()
		custom_minimum_size = Vector2(32.0 * 2.0 + UiHomeV3.text_w(800, 38, UiShopV2.S_RESTORE), 120)

	func set_busy(on: bool) -> void:
		_busy = on
		disabled = on or IAPManager.is_busy()
		queue_redraw()

	func _draw() -> void:
		var t := UiShopV2.S_RESTORING if _busy else UiShopV2.S_RESTORE
		var ink := UiShopV2.INK_SUB if _busy else UiShopV2.INK
		var w := UiHomeV3.text_w(800, 38, t)
		var x := (size.x - w) * 0.5
		UiHomeV3.draw_text(self, 800, 38, t, Vector2(x, 41.0), ink)
		draw_line(Vector2(x, 41.0 + 38.0 + 8.0), Vector2(x + w, 41.0 + 38.0 + 8.0), ink, 3.0)

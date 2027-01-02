extends SceneTree

## Smoke (U1 · Shop › Seasons, 2026-12-29): lista sezona u Shopu.
##  1. Na 1080×1920 / 2340 / 2400: sve sezone s liste (besplatne pa plaćene, test-zaključana skrivena),
##     tri kartice pune tab (visina iz stranice, nikad konstanta), 6 cvijeća na kartici, jedno dugme ili
##     nijedno (lanac / uskoro), info naljepnica unutar kartice i ne ispod dugmeta; ime stane do oznake.
##  2. Fokus: samo kartica najbliža sredini se miče i nosi jedini ambijent (≤ 24 čestice); umjetnost
##     kartica van ekrana ±1 sakrivena.
##  3. Besplatna sezona: 🔒 Unlock → oblačić šta fali; s coinima i T3 cvijećem Unlock → potvrda →
##     otključano (zvuk unlock, toast „… unlocked", kartica Playing now).
##  4. Plaćena za coine: Buy → potvrda → kupljeno (stanje play), oblačić kad fali coina.
##  5. Reduce motion: dijelovi i ambijent stoje.
## UI klase samo kroz load() / call() (smoke se kompajlira prije autoloada).

const SeasonsProbe := preload("res://scripts/dev/shop_probes/seasons_probe.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const SHOP_SCENE := "res://scenes/ui/shop_screen.tscn"
const PAGE := "res://scripts/ui/shop/shop_page_seasons.gd"
const SHOP_V2 := "res://scripts/visual/ui_shop_v2.gd"
const SEASON_SHOP := "res://scripts/visual/ui_season_shop.gd"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2340), Vector2i(1080, 2400)]
const MOONLIT := "season_pack_moonlit_warren"

var _backup := ""
var _failed := false
var _gs: Node
var _am: Node
var _v2: Dictionary
var _ss: Dictionary


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("season_shop_list_smoke: %s" % msg)


func _quit(code: int) -> void:
	MonetizationConfig.iap_override = -1
	if _gs != null:
		_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	quit(code)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _sec(s: float) -> void:
	await create_timer(s).timeout


func _played(id: String) -> bool:
	return _am != null and (_am.get("_last_ms") as Dictionary).has(id)


func _clear_sounds() -> void:
	if _am != null:
		(_am.get("_last_ms") as Dictionary).clear()


func _free_def(order: int) -> Object:
	for def in SeasonCatalog.free_defs_sorted():
		if def.order == order:
			return def
	return null


## Prva besplatna otključana i aktivna, ništa plaćeno, bez coina i T3 cvijeća.
func _fresh() -> void:
	var first: Object = _free_def(1)
	var dom: Object = _gs.get("seasons_domain")
	(dom.get("unlocked") as Array).clear()
	(dom.get("unlocked") as Array).append(first.get("id"))
	_gs.call("clear_owned_paid_seasons")
	_gs.call("set_active_season", first.get("id"))
	_gs.set("wallet_coins", 0)
	(_gs.get("garden_crystal_stash") as Dictionary).clear()


func _new_shop() -> Control:
	var shop := (load(SHOP_SCENE) as PackedScene).instantiate() as Control
	root.add_child(shop)
	await _frames(6)
	shop.call("get_season_card", MOONLIT)
	shop.call("select_tab", "seasons", false)
	await _frames(8)
	return shop


func _run() -> void:
	_gs = root.get_node("GameState")
	_am = root.get_node_or_null("AudioManager")
	_v2 = (load(SHOP_V2) as Script).get_script_constant_map()
	_ss = (load(SEASON_SHOP) as Script).get_script_constant_map()
	MonetizationConfig.iap_override = 0
	_gs.set("reduce_motion", false)
	_fresh()

	for size in SIZES:
		root.size = size
		_gs.call("_apply_tall_screen")
		await _frames(4)
		var shop := await _new_shop()
		await _check_list(shop, "%dx%d" % [size.x, size.y])
		shop.queue_free()
		await _frames(3)

	root.size = SIZES[0]
	_gs.call("_apply_tall_screen")
	await _frames(4)
	var shop := await _new_shop()
	await _check_free_unlock(shop)
	await _check_paid_buy(shop)
	await _check_reduce_motion(shop)
	shop.queue_free()
	await _frames(3)

	if _failed:
		_quit(1)
		return
	print("season_shop_list_smoke OK")
	_quit(0)


func _page(shop: Node) -> ScrollContainer:
	return shop.call("page_node", "seasons") as ScrollContainer


func _check_list(shop: Control, label: String) -> void:
	var page := _page(shop)
	var defs: Array = (load(PAGE) as Script).call("list_defs")
	var cards: Array = page.call("cards")
	if cards.size() != defs.size():
		_fail("%s: %d cards for %d seasons" % [label, cards.size(), defs.size()])
		return
	for i in defs.size():
		if str(cards[i].get("season_id")) != str(defs[i].get("id")):
			_fail("%s: card %d is %s, expected %s" % [label, i, cards[i].get("season_id"), defs[i].get("id")])
	if _gs.call("is_test_locked_season", "ember_fen") and SeasonsProbe.has_season(shop, "ember_fen"):
		_fail("%s: test-locked Ember Fen must stay hidden" % label)
	# Tri kartice pune tab.
	var h := float(cards[0].get("card_h"))
	var gap := float(_ss["LIST_GAP"])
	var avail := page.size.y - float(_v2["CONTENT_TOP"]) - float(_ss["LIST_BOTTOM"])
	var used := 3.0 * (h + float(_v2["SHADOW_CARD_Y"])) + 2.0 * gap
	if h > float(_ss["CARD_MIN_H"]) + 0.5 and (used > avail + 0.5 or avail - used > 4.0):
		_fail("%s: 3 cards should fill the tab (card %.0f, used %.0f of %.0f)" % [label, h, used, avail])
	print("season_shop_list_smoke: %s page %.0f, card %.0f, %d cards" % [label, page.size.y, h, cards.size()])
	for c in cards:
		var card := c as Control
		var st := str(card.call("get_card_state"))
		if int(card.call("flower_count")) != 6:
			_fail("%s: %s should show 6 flowers, has %d" % [label, card.name, card.call("flower_count")])
		var buy := card.get("buy") as Control
		var wants_btn := st != str(_ss["CHAIN"]) and st != str(_ss["SOON"])
		if buy.visible != wants_btn:
			_fail("%s: %s (%s) button visible %s" % [label, card.name, st, buy.visible])
		var info: Rect2 = card.call("get_info_rect")
		var card_r := Rect2(Vector2.ZERO, Vector2(float(_v2["CARD_W"]), h))
		if info.size.x <= 0.0 or not card_r.encloses(info):
			_fail("%s: %s info sticker %s outside the card" % [label, card.name, info])
		if buy.visible and info.intersects(Rect2(buy.position, buy.size)):
			_fail("%s: %s info sticker under the button" % [label, card.name])
	await _check_focus(page, label)


func _check_focus(page: ScrollContainer, label: String) -> void:
	var cards: Array = page.call("cards")
	page.scroll_vertical = 0
	await SmokeWait.until(func() -> bool: return _focused_count(page) == 1 and not page.is_processing(), 10.0)
	var focused := 0
	var focus_card: Control = null
	for c in cards:
		var art := c.get("art") as Control
		if bool(art.call("is_focused")):
			focused += 1
			focus_card = c
	if focused != 1:
		_fail("%s: exactly one card should move, got %d" % [label, focused])
		return
	var amb := page.call("get_ambient") as Control
	if amb == null or amb.get_parent() != focus_card.get("art"):
		_fail("%s: the ambient should sit on the focused card" % label)
	elif int(amb.call("particle_count")) > 24:
		_fail("%s: ambient %d particles > 24" % [label, amb.call("particle_count")])
	# Skrol do dna: fokus prati sredinu, kartice daleko gore su sakrivene.
	var last_id := str((cards[cards.size() - 1] as Node).get("season_id"))
	page.scroll_vertical = int(page.get_v_scroll_bar().max_value)
	await SmokeWait.until(func() -> bool: return str(page.call("focused_season")) == last_id or not page.is_processing(), 10.0)
	await _frames(2)
	var last := cards[cards.size() - 1] as Control
	if cards.size() > 4 and (cards[0].get("art") as Control).visible:
		_fail("%s: first card art should hide when far off screen" % label)
	if not (last.get("art") as Control).visible:
		_fail("%s: last card art should show at the bottom" % label)
	var moving := 0
	for c in cards:
		if bool((c.get("art") as Control).call("is_focused")):
			moving += 1
	if moving != 1:
		_fail("%s: one moving card after scroll, got %d" % [label, moving])
	page.scroll_vertical = 0
	await _frames(2)


func _check_free_unlock(shop: Control) -> void:
	_fresh()
	shop.call("refresh_shop")
	await _frames(3)
	var second: Object = _free_def(2)
	var sid := str(second.get("id"))
	var card := _page(shop).call("card_for_season", sid) as Control
	if card == null:
		_fail("no card for the second free season")
		return
	if str(card.call("get_card_state")) != str(_ss["PROGRESS"]):
		_fail("second free season should show progress, got %s" % card.call("get_card_state"))
	var buy := card.get("buy") as Control
	buy.emit_signal("short_tapped")
	await _frames(3)
	var need := str(shop.call("get_need_text"))
	if need.is_empty():
		_fail("🔒 Unlock should explain what is missing")
	# Uslovi ispunjeni.
	_gs.set("wallet_coins", int(second.get("coins_cost")))
	var t3 := str(_gs.call("star3_type_id_for_season", _free_def(1).get("id")))
	(_gs.get("garden_crystal_stash") as Dictionary)[t3] = int(second.get("t3_flowers_required"))
	shop.call("refresh_shop")
	await _frames(3)
	if str(card.call("get_card_state")) != str(_ss["READY"]):
		_fail("coins + T3 flowers should make it ready, got %s" % card.call("get_card_state"))
	buy.emit_signal("clicked")
	await _frames(3)
	if str(card.call("get_card_state")) != str(_ss["CONFIRM"]):
		_fail("first tap should ask to confirm, got %s" % card.call("get_card_state"))
	_clear_sounds()
	buy.emit_signal("clicked")
	await _frames(4)
	if not bool(_gs.call("is_season_unlocked_free", sid)):
		_fail("second tap should unlock the free season")
	if str(card.call("get_card_state")) != str(_ss["ACTIVE"]):
		_fail("unlocked season should be playing, got %s" % card.call("get_card_state"))
	if not _played("unlock"):
		_fail("free unlock should play `unlock`")
	var toast := shop.call("get_toast") as Node
	if toast != null and "text" in toast and not str(toast.get("text")).contains("unlocked"):
		_fail("toast should say '… unlocked', got '%s'" % toast.get("text"))


func _check_paid_buy(shop: Control) -> void:
	_gs.set("wallet_coins", 0)
	shop.call("refresh_shop")
	await _frames(3)
	if SeasonsProbe.state(shop, MOONLIT) != str(_v2["COINS_SHORT_STATE"]):
		_fail("Moonlit without coins should be coins.short, got %s" % SeasonsProbe.state(shop, MOONLIT))
	SeasonsProbe.tap_short(shop, MOONLIT)
	await _frames(3)
	if not str(shop.call("get_need_text")).begins_with("Need "):
		_fail("short tap should show 'Need … more coins'")
	var price := int(root.get_node("IAPManager").call("get_coin_price", MOONLIT))
	_gs.set("wallet_coins", price + 7)
	shop.call("refresh_shop")
	await _frames(3)
	SeasonsProbe.tap_buy(shop, MOONLIT)
	await _frames(3)
	if SeasonsProbe.state(shop, MOONLIT) != str(_v2["COINS_CONFIRM"]):
		_fail("first tap should confirm, got %s" % SeasonsProbe.state(shop, MOONLIT))
	SeasonsProbe.tap_buy(shop, MOONLIT)
	await _frames(6)
	if SeasonsProbe.state(shop, MOONLIT) != "play":
		_fail("second tap should buy (play), got %s" % SeasonsProbe.state(shop, MOONLIT))
	if int(_gs.get("wallet_coins")) != 7:
		_fail("exactly the coin price should be spent")
	var card := SeasonsProbe.card(shop, MOONLIT)
	if card != null and str(card.call("get_button_state")) != str(_v2["HOME_STATE"]):
		_fail("bought season button should read Open on Home")


func _check_reduce_motion(shop: Control) -> void:
	var page := _page(shop)
	_gs.set("reduce_motion", true)
	call_group("reduce_motion_listeners", "on_reduce_motion_changed")
	await _frames(3)
	for c in page.call("cards"):
		var art := c.get("art") as Control
		if bool(art.call("is_moving")):
			_fail("Reduce motion: %s art should stand still" % c.name)
	var amb := page.call("get_ambient") as Control
	if amb != null and bool(amb.call("is_looping")):
		_fail("Reduce motion: card ambient should not loop")
	_gs.set("reduce_motion", false)
	call_group("reduce_motion_listeners", "on_reduce_motion_changed")
	await _frames(3)


func _focused_count(page: ScrollContainer) -> int:
	var n := 0
	for c in page.call("cards"):
		if bool((c.get("art") as Control).call("is_focused")):
			n += 1
	return n

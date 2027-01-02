extends SceneTree

## Review U2 (`review-bug-security.md` § 2i, N-63–N-68) — pravi hub, pravi InputEventScreenTouch:
##  N-63  filter „Not yours yet", 4 brza tapa na isto mjesto (dugme kartice A): kupljena je samo A.
##        A ostaje vidljiva do promjene filtera (sljedeća kartica ne upadne pod prst).
##  N-64  pop-up: tap na cijenu (potvrda), X zatvori → potvrda otkazana; jedan tap na karticu ne kupuje.
##  N-65  pop-up: kupi, pa odmah › → sljedeća stvar ne crta „✓ Yours" (dugme nije u „buying").
##  N-66  Back s otvorenim menijem filtera zatvori meni, hub ostaje na Shopu.
##  N-67  zalijepljeni meni kategorija i meni filtera crtaju se iznad slika kartica (z), ispod trake tabova i sheeta (#522).
##  N-68  brz prelaz kategorija pa izbor bez animacije (Ormar) → grupa potpuno vidljiva (alfa 1).
##  N-72  kupovina zadnje nove stvari iz mreže: Spotlight ostaje do sljedećeg izbora igrača, pa 2 brza tapa
##        poslije kupovine ne padnu na karticu ispod (ne otvore njen pop-up ni ne naoružaju potvrdu).
## Pokretanje: godot --headless --path game -s res://scripts/dev/looks_review_fixes_smoke.gd

const COINS := 20000

var _backup := ""
var _failed := false
var _gs: Node
var _hub: Control
var _shop: Node
var _looks: Node
var _page: ScrollContainer
var _flow: Object

## `-s` test se kompajlira prije autoloada (katalog, -s i autoload): učitava se u _run().
var _UCP: GDScript
var _Pages: GDScript


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("looks_review_fixes_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _tap(c: Control) -> void:
	await TouchDrive.tap(self, c.get_global_rect().get_center(), 3)


func _find_shop(n: Node) -> Node:
	if n.has_method("get_tab_bar") and n.has_method("page_node"):
		return n
	for ch in n.get_children():
		var f := _find_shop(ch)
		if f != null:
			return f
	return null


func _run() -> void:
	_UCP = load("res://scripts/visual/ui_coin_price.gd") as GDScript
	_Pages = load("res://scripts/meta/meta_hub_pages.gd") as GDScript
	_gs = root.get_node("GameState")
	await process_frame
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("wallet_coins", COINS)
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {})
	cos.set("equipped", {})
	cos.set("looks_seen", CosmeticCatalog.catalog_version())
	var page_script := load("res://scripts/ui/shop/shop_page_looks.gd") as Script
	page_script.call("reset_session_category")
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene"))) != OK:
		_fail("main scene did not load")
		return _finish()
	var t_hub := Time.get_ticks_msec()
	while _hub == null and Time.get_ticks_msec() - t_hub < 20000:
		await process_frame
		_hub = get_first_node_in_group("meta_hub") as Control
	if _hub == null:
		_fail("no hub")
		return _finish()
	await _wait(2.0)
	TouchDrive.reset()
	TouchDrive.phone = TouchDrive.phone_supported(self)
	var tab := _hub.find_child("Tab_Shop", true, false) as Control
	await _tap(tab)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 15000:
		_shop = _find_shop(_hub)
		if _shop != null:
			_looks = _shop.call("_page", "looks") as Node
			if _looks != null and _looks.call("get_sheet") != null and _looks.call("get_rail") != null:
				break
		await process_frame
	if _looks == null or _looks.call("get_sheet") == null:
		_fail("Shop › Looks did not build in 15 s")
		return _finish()
	await _wait(1.0)
	_page = _shop.call("page_node", "looks") as ScrollContainer
	_flow = _looks.get("flow")
	if not _page.is_visible_in_tree() or str(_looks.call("get_category")) != "pip_skin":
		_fail("Shop should open on Looks › Pip")
		return _finish()
	_check_z()
	await _check_fade()
	await _check_filter_fast_taps()
	await _check_close_cancels()
	await _check_step_after_buy()
	await _check_back_closes_filter()
	await _check_spotlight_hold()
	_finish()


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("looks_review_fixes_smoke OK")
	quit(0)


# --- pomoćne ---


func _pip_cards() -> Array[Control]:
	var out: Array[Control] = []
	var grid := (_looks.get("content") as Node).get_node_or_null("LooksSlot_pip_skin/Grid")
	if grid == null:
		return out
	for c in grid.get_children():
		var card := c as Control
		if card != null and card.visible and str(card.name).begins_with("CosmeticCard_"):
			out.append(card)
	return out


func _id(card: Control) -> String:
	return str(card.get("item_id"))


func _owns(iid: String) -> bool:
	return bool(_gs.call("owns_cosmetic", iid))


func _coins() -> int:
	return int(_gs.get("wallet_coins"))


## Kartica cijela u prozoru stranice, ispod zalijepljenog menija.
func _scroll_to(c: Control) -> void:
	var box := _page.get_child(0) as Control
	_page.scroll_vertical = int(maxf(0.0, c.get_global_rect().position.y - box.get_global_rect().position.y - 420.0))
	await _frames(4)


func _sheet() -> Node:
	return _looks.call("get_sheet") as Node


## Otvaranje: čeka da pop-up potpuno stane (ShopSheet.is_fully_open) — na sporom FPS-u klizanje traje duže
## od fiksnog čekanja, a X i dugmad dotle još putuju (tap na staro mjesto pogodi binu).
func _wait_sheet(open: bool) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4000:
		var s := _sheet()
		var now_open := bool(s.call("is_fully_open"))
		if now_open == open and (open or not bool(s.call("is_open"))):
			break
		await process_frame
	await _wait(0.3)


func _abs_z(ci: CanvasItem) -> int:
	var z := 0
	var n: Node = ci
	while n is CanvasItem:
		var c := n as CanvasItem
		z += c.z_index
		if not c.z_as_relative:
			break
		n = n.get_parent()
	return z


func _max_z(n: Node) -> int:
	var best := -4096
	if n is CanvasItem:
		if not (n as CanvasItem).visible:
			return best
		best = _abs_z(n as CanvasItem)
	for ch in n.get_children():
		best = maxi(best, _max_z(ch))
	return best


# --- N-67 ---


func _check_z() -> void:
	var rail := _looks.call("get_rail") as Control
	var menu := _looks.call("get_filter_menu") as Control
	var top := -4096
	for card in _pip_cards():
		top = maxi(top, _max_z(card))
	var spot := (_looks.get("content") as Node).get_node_or_null("LooksSpotlight")
	if spot != null:
		top = maxi(top, _max_z(spot))
	var rail_z := _abs_z(rail)
	var menu_z := _abs_z(menu.get_node("MenuPanel") as CanvasItem)
	var shop_consts: Dictionary = (_shop.get_script() as Script).get_script_constant_map()
	var sheet_z := int(shop_consts.get("SHEET_Z", 21))
	var tab_z := int(shop_consts.get("TAB_BAR_Z", 20))
	if rail_z <= top:
		_fail("N-67: category menu z %d must be above the cards (max z %d)" % [rail_z, top])
	if menu_z <= top:
		_fail("N-67: filter menu z %d must be above the cards (max z %d)" % [menu_z, top])
	if rail_z >= sheet_z or menu_z >= sheet_z:
		_fail("N-67: menus (z %d / %d) must stay under the pop-up sheet (z %d)" % [rail_z, menu_z, sheet_z])
	# #522 (fixes_1016): traka tabova Shopa strogo iznad svega na stranici, i menija.
	if rail_z >= tab_z or menu_z >= tab_z:
		_fail("N-67: menus (z %d / %d) must stay under the Shop tab bar (z %d)" % [rail_z, menu_z, tab_z])
	# Meni filtera iznad trake kategorija: veći z, ili isti z i crta se poslije (isti roditelj, kasnije dijete).
	var after := menu.get_parent() == rail.get_parent() and menu.get_index() > rail.get_index()
	if menu_z < rail_z or (menu_z == rail_z and not after):
		_fail("N-67: filter menu (z %d) must draw above the category menu (z %d)" % [menu_z, rail_z])
	print("looks_review_fixes_smoke: z cards %d, menu %d, filter %d, tab bar %d, sheet %d" % [top, rail_z, menu_z, tab_z, sheet_z])


# --- N-68 ---


func _check_fade() -> void:
	var rail := _looks.call("get_rail") as Control
	await _tap(rail.call("get_pill", "meadow_bg") as Control)
	await _tap(rail.call("get_pill", "trail") as Control)
	await _wait(0.5)
	if str(_looks.call("get_category")) != "trail":
		_fail("N-68: two quick pill taps should end on Trail, got %s" % _looks.call("get_category"))
	# Ormar · „More in Shop" bira kategoriju bez animacije.
	_looks.call("scroll_to_slot", "meadow_bg")
	await _frames(6)
	var g := (_looks.get("content") as Node).get_node("LooksSlot_meadow_bg") as CanvasItem
	if not g.visible or g.modulate.a < 0.99:
		_fail("N-68: Meadow after a quick switch should be fully shown, visible %s alpha %.2f" % [g.visible, g.modulate.a])
	await _tap(rail.call("get_pill", "pip_skin") as Control)
	await _wait(0.5)
	_page.scroll_vertical = 0
	await _frames(4)


# --- N-63 ---


func _check_filter_fast_taps() -> void:
	var rail := _looks.call("get_rail") as Control
	await _tap(rail.call("get_filter_button") as Control)
	await _wait(0.2)
	var menu := _looks.call("get_filter_menu") as Control
	if not bool(menu.call("is_open")):
		_fail("N-63: Filter button should open the menu")
		return
	await _tap(menu.call("get_option", 1) as Control)
	await _wait(0.3)
	if int(_looks.call("get_filter")) != 1:
		_fail("N-63: filter should be 'Not yours yet', got %d" % int(_looks.call("get_filter")))
		return
	var cards := _pip_cards()
	if cards.size() < 2:
		_fail("N-63: need two unowned Pip cards, got %d" % cards.size())
		return
	var a := cards[0]
	var b := cards[1]
	var a_id := _id(a)
	var b_id := _id(b)
	await _scroll_to(a)
	var pos := (a.get("buy") as Control).get_global_rect().get_center()
	var before := _coins()
	var price_a := CosmeticCatalog.get_coin_cost(a_id)
	# Četiri brza tapa prstom na isto mjesto (~0,1 s razmaka, sve unutar 0,6 s „✓ Yours").
	for i in 4:
		await TouchDrive.tap(self, pos, 2)
		await _wait(0.04)
	await _wait(0.9)
	if not _owns(a_id):
		_fail("N-63: two taps on %s should buy it" % a_id)
	if _owns(b_id):
		_fail("N-63: fast taps with the filter on bought %s too (never chosen, confirm hardly seen)" % b_id)
	if _coins() != before - price_a:
		_fail("N-63: coins %d → %d, expected only %s (−%d)" % [before, _coins(), a_id, price_a])
	if not a.visible:
		_fail("N-63: bought %s should stay on screen until the filter changes" % a_id)
	# Tap 3 i 4 pogode kupljenu A (ostala na mjestu): Wear, pa „✓ Wearing" pusti tap kartici → pop-up A.
	# Besplatno i povratno, kao bez filtera. Pop-up se zatvara prije sljedećeg koraka.
	var s := _sheet()
	if bool(s.call("is_open")):
		if str(s.get("item_id")) != a_id:
			_fail("N-63: the fast taps opened the pop-up of %s, not of the bought %s" % [s.get("item_id"), a_id])
		await _wait_sheet(true)
		await _tap(s.get("close_button") as Control)
		await _wait_sheet(false)
	_looks.call("set_filter", 0)
	_looks.call("set_filter", 1)
	await _frames(3)
	if a.visible:
		_fail("N-63: after a filter change the bought %s should be hidden by 'Not yours yet'" % a_id)
	_looks.call("set_filter", 0)
	await _frames(3)
	_flow.call("cancel_confirm")
	print("looks_review_fixes_smoke: N-63 bought %s only (%d → %d)" % [a_id, before, _coins()])


# --- N-64 ---


func _first_unowned() -> Control:
	for card in _pip_cards():
		if not _owns(_id(card)):
			return card
	return null


func _check_close_cancels() -> void:
	var c := _first_unowned()
	if c == null:
		_fail("N-64: no unowned Pip card left")
		return
	var c_id := _id(c)
	await _scroll_to(c)
	await _tap(c.get("window") as Control)
	await _wait_sheet(true)
	var s := _sheet()
	if str(s.get("item_id")) != c_id:
		_fail("N-64: window tap should open %s, got %s" % [c_id, s.get("item_id")])
		return
	var holder := s.get("holder") as Node
	await _tap(holder.call("get_buy_button") as Control)
	await _frames(3)
	if str(_flow.get("confirm_id")) != c_id:
		_fail("N-64: price tap in the pop-up should arm %s, confirm '%s'" % [c_id, _flow.get("confirm_id")])
	await _tap(s.get("close_button") as Control)
	await _wait_sheet(false)
	if not str(_flow.get("confirm_id")).is_empty():
		_fail("N-64: closing the pop-up should cancel the armed confirm '%s'" % _flow.get("confirm_id"))
	var before := _coins()
	await _scroll_to(c)
	await _tap(c.get("buy") as Control)
	await _frames(4)
	if _owns(c_id) or _coins() != before:
		_fail("N-64: one tap on the card after closing the pop-up bought %s" % c_id)
	_flow.call("cancel_confirm")
	await _frames(3)


# --- N-65 ---


func _check_step_after_buy() -> void:
	var d := _first_unowned()
	if d == null:
		_fail("N-65: no unowned Pip card left")
		return
	var d_id := _id(d)
	await _scroll_to(d)
	await _tap(d.get("window") as Control)
	await _wait_sheet(true)
	var s := _sheet()
	var holder := s.get("holder") as Node
	var buy := holder.call("get_buy_button") as Control
	await _tap(buy)
	await _frames(2)
	await _tap(buy)
	await _frames(2)
	if not _owns(d_id):
		_fail("N-65: two taps in the pop-up should buy %s" % d_id)
	await _tap(s.get("next_button") as Control)
	await _frames(3)
	if str(s.get("item_id")) == d_id:
		_fail("N-65: › should show the next look")
	elif bool(buy.call("is_buying")) or str(buy.call("coin_face")) == str(_UCP.get_script_constant_map().get("BUYING", "buying")):
		_fail("N-65: next look %s draws '✓ Yours' from the last purchase (state %s)" % [s.get("item_id"), holder.call("get_state")])
	await _tap(s.get("close_button") as Control)
	await _wait_sheet(false)
	_flow.call("cancel_confirm")


# --- N-66 ---


func _check_back_closes_filter() -> void:
	_page.scroll_vertical = 0
	await _frames(4)
	var rail := _looks.call("get_rail") as Control
	await _tap(rail.call("get_filter_button") as Control)
	await _wait(0.2)
	var menu := _looks.call("get_filter_menu") as Control
	if not bool(menu.call("is_open")):
		_fail("N-66: Filter button should open the menu")
		return
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	root.go_back_requested.emit()
	await _wait(0.6)
	if bool(menu.call("is_open")):
		_fail("N-66: Back should close the filter menu")
	var page := int(_hub.call("current_page_index"))
	if page != int(_Pages.get_script_constant_map().get("SHOP", 0)):
		_fail("N-66: Back with the filter menu open left the Shop (hub page %d)" % page)
	elif not _page.is_visible_in_tree():
		_fail("N-66: Back with the filter menu open left Looks")


# --- N-72 ---


## Nova stvar koja se smije kupiti (Trail v2 / N-70: sezonski ukras zaključane sezone ne smije).
func _buyable(iid: String) -> bool:
	if _gs.has_method("is_cosmetic_for_sale") and not bool(_gs.call("is_cosmetic_for_sale", iid)):
		return false
	return CosmeticCatalog.get_coin_cost(iid) > 0 and CosmeticCatalog.get_coin_cost(iid) <= _coins()


func _check_spotlight_hold() -> void:
	_looks.call("set_filter", 0)
	await _frames(3)
	var spot := _looks.call("get_spotlight") as Control
	var news: Array = (spot.get("items") as Array).duplicate() if spot != null else []
	if news.is_empty():
		_fail("N-72: no unowned newest looks for the Spotlight")
		return
	var slot := CosmeticCatalog.get_slot(str(news[0]))
	var grid := (_looks.get("content") as Node).get_node_or_null("LooksSlot_%s/Grid" % slot) as GridContainer
	if grid == null:
		_fail("N-72: no grid for %s" % slot)
		return
	# Zadnja nova stvar: prva u mreži koja se smije kupiti i ispod koje ima kartica (tu bi pao tap 3).
	var cols := grid.columns
	var order: Array[String] = []
	for c in grid.get_children():
		if (c as Control).visible and str(c.name).begins_with("CosmeticCard_"):
			order.append(_id(c as Control))
	var t_id := ""
	for i in order.size():
		if news.has(order[i]) and i + cols < order.size() and _buyable(order[i]):
			t_id = order[i]
			break
	if t_id.is_empty():
		_fail("N-72: no buyable newest look with a card under it in %s" % slot)
		return
	var cos: Object = _gs.get("cosmetics")
	var owned: Dictionary = (cos.get("owned") as Dictionary).duplicate()
	for iid in news:
		if str(iid) != t_id:
			owned[str(iid)] = true
	cos.set("owned", owned)
	_shop.call("refresh_shop")
	await _frames(3)
	# Izbor igrača: kategorija (Spotlight se „zapamti" tada).
	var rail := _looks.call("get_rail") as Control
	await _tap(rail.call("get_pill", slot) as Control)
	await _wait(0.6)
	if not spot.visible or (spot.get("items") as Array) != [t_id]:
		_fail("N-72: Spotlight should show the one new look left (%s), visible %s items %s" % [t_id, spot.visible, spot.get("items")])
		return
	var t := _looks.call("get_card", t_id) as Control
	var below := _looks.call("get_card", order[order.find(t_id) + cols]) as Control
	var below_id := _id(below)
	var below_owned := _owns(below_id)
	await _scroll_to(t)
	var pos := (t.get("buy") as Control).get_global_rect().get_center()
	var y0 := t.get_global_rect().position.y
	var before := _coins()
	for i in 4:
		await TouchDrive.tap(self, pos, 2)
		await _wait(0.04)
	await _wait(0.9)
	if not _owns(t_id) or _coins() != before - CosmeticCatalog.get_coin_cost(t_id):
		_fail("N-72: two taps should buy %s (owned %s, coins %d → %d)" % [t_id, _owns(t_id), before, _coins()])
	var moved := t.get_global_rect().position.y - y0
	if absf(moved) > 1.0:
		_fail("N-72: buying the last new look moved its card %.0f px under the finger" % moved)
	if not spot.visible:
		_fail("N-72: the Spotlight should stay until the next choice (it left and the grid jumped)")
	var s := _sheet()
	if bool(s.call("is_open")) and str(s.get("item_id")) != t_id:
		_fail("N-72: the fast taps after the purchase opened the pop-up of %s (card under the finger)" % s.get("item_id"))
	var armed := str(_flow.get("confirm_id"))
	if not armed.is_empty() and armed != t_id:
		_fail("N-72: the fast taps after the purchase armed the confirm of %s" % armed)
	if _owns(below_id) != below_owned:
		_fail("N-72: the fast taps changed %s under the bought card" % below_id)
	if bool(s.call("is_open")):
		await _wait_sheet(true)
		await _tap(s.get("close_button") as Control)
		await _wait_sheet(false)
	_flow.call("cancel_confirm")
	# Sljedeći izbor (ista kategorija): Spotlight bez novih stvari ode.
	await _tap(rail.call("get_pill", slot) as Control)
	await _wait(0.6)
	if spot.visible and CosmeticCatalog.get_slot(str((spot.get("items") as Array)[0])) == slot \
			and _owns(str((spot.get("items") as Array)[0])):
		_fail("N-72: after the next choice the Spotlight should not show bought looks")
	print("looks_review_fixes_smoke: N-72 bought the last new look %s, card moved %.0f px before the next choice" % [t_id, moved])

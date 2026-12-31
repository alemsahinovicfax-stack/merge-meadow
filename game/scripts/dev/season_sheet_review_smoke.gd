extends SceneTree

## Smoke (review U1, 2026-12-31): popravke nalaza N-53 i N-59 – N-62 u pop-upu sezone.
## N-58 (dugme kupovine na puštanje) testira pravi prst u touch_scroll_seasons_smoke.
##  1. N-59: potvrda naoružana u pop-upu se otkaže pri zatvaranju; jedan tap na dugme kartice u
##     listi poslije toga samo naoruža potvrdu, ne kupi.
##  2. N-60: poruke kupovine (Cancelled, Didn't go through) se crtaju u redu kupovine pop-upa, a ne
##     na kartici ispod; sljedeći tap ih skloni.
##  3. N-61: pregled polja u pop-upu ne uzme Pipov nalaz poslije runa (ostaje Homeu).
##  4. N-62: priprema pop-upa za sezonu A, skrol i tap prije nego što lista miruje, fokus se pomjeri
##     na C dok je pop-up otvoren. Poslije zatvaranja (hub priprema u isto vrijeme) pop-up je spreman
##     za C i _process stranice stane.
##  5. N-53: zahtjevi pozadina bine prekinute pripreme A su preuzeti i pušteni.
##  6. U hubu, Android Back na otvorenom pop-upu sezone (isti događaj kao back_button_smoke): zatvori
##     samo pop-up (Shop ostaje, N-44 u ShopSheet), otkaže naoružanu potvrdu (N-59) i ne kupi;
##     drugi Back → Home.
## UI klase samo kroz load() / call().

const SeasonsProbe := preload("res://scripts/dev/shop_probes/seasons_probe.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const SHOP_SCENE := "res://scenes/ui/shop_screen.tscn"
const SHOP_V2 := "res://scripts/visual/ui_shop_v2.gd"
const FLOWER_BG_DIR := "res://assets/ui/redesign/seasons/flower_bg/"
const MOONLIT := "season_pack_moonlit_warren"
const HUB := "res://scenes/meta/meta_hub.tscn"
const HubPages := preload("res://scripts/meta/meta_hub_pages.gd")
## Koliko frejmova (hub priprema svaki frejm) pop-up smije trebati za C poslije zatvaranja.
const N62_FRAMES := 240

var _backup := ""
var _failed := false
var _fails := 0
var _gs: Node
var _v2: Dictionary
var _confirm := ""


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	_fails += 1
	push_error("season_sheet_review_smoke: %s" % msg)


func _quit(code: int) -> void:
	MonetizationConfig.iap_override = -1
	CampSmokeUtil.restore_save(self, _backup)
	quit(code)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	_gs = root.get_node("GameState")
	_v2 = (load(SHOP_V2) as Script).get_script_constant_map()
	_confirm = str(_v2["COINS_CONFIRM"])
	MonetizationConfig.iap_override = 0
	_gs.set("reduce_motion", false)
	_gs.call("clear_owned_paid_seasons")
	_gs.set("wallet_coins", 0)
	_gs.set("pip_best_find", {})
	root.size = Vector2i(1080, 1920)
	_gs.call("_apply_tall_screen")
	await _frames(4)
	var shop := (load(SHOP_SCENE) as PackedScene).instantiate() as Control
	root.add_child(shop)
	await _frames(6)
	shop.call("get_season_card", MOONLIT)
	shop.call("select_tab", "seasons", false)
	await _frames(8)
	var page := shop.call("page_node", "seasons") as ScrollContainer
	var steps := 0
	while not bool(page.call("prewarm_step")) and steps < 400:
		steps += 1
		await process_frame
	var sheet := page.call("get_sheet") as Control
	if sheet == null:
		_fail("prewarm should create the season pop-up")
		_finish(shop)
		return
	await _check_close_cancels(shop, page, sheet)
	await _check_status(shop, page, sheet)
	await _check_pip_find(page, sheet)
	await _check_prep_race(page, sheet)
	shop.queue_free()
	await _frames(3)
	await _check_back_in_hub()
	_finish(null)


func _open(page: ScrollContainer, sheet: Control, season_id: String) -> bool:
	var card := page.call("card_for_season", season_id) as Control
	page.call("_on_open_requested", season_id, card)
	await SmokeWait.until(func() -> bool: return bool(sheet.call("is_fully_open")), 10.0)
	return bool(sheet.call("is_fully_open"))


func _close(sheet: Control) -> void:
	sheet.call("close", true)
	await SmokeWait.until(func() -> bool: return not sheet.visible, 10.0)


# --- 1. N-59 ---


func _ok(tag: String, f0: int, extra: String = "") -> void:
	if _fails == f0:
		print("season_sheet_review_smoke: %s OK%s" % [tag, extra])


func _check_close_cancels(shop: Control, page: ScrollContainer, sheet: Control) -> void:
	var f0 := _fails
	var price := int(root.get_node("IAPManager").call("get_coin_price", MOONLIT))
	_gs.set("wallet_coins", price)
	shop.call("refresh_shop")
	await _frames(3)
	if not await _open(page, sheet, "moonlit_warren"):
		_fail("N-59: pop-up should open")
		return
	var buy := (sheet.get("buy_row") as Node).get("buy") as Control
	buy.emit_signal("clicked")
	await _frames(3)
	if str(sheet.call("get_state")) != _confirm:
		_fail("N-59: first tap in the pop-up should arm the confirm, got %s" % sheet.call("get_state"))
	sheet.call("close", true)
	await _frames(1)
	var flow: Object = shop.get("_flow")
	if not str(flow.get("confirm_id")).is_empty():
		_fail("N-59: closing the pop-up should cancel the armed confirm")
	await SmokeWait.until(func() -> bool: return not sheet.visible, 10.0)
	if SeasonsProbe.state(shop, MOONLIT) == _confirm:
		_fail("N-59: the list card should not stay in confirm after closing")
	SeasonsProbe.tap_buy(shop, MOONLIT)
	await _frames(3)
	if int(_gs.get("wallet_coins")) != price or SeasonsProbe.state(shop, MOONLIT) == "play":
		_fail("N-59: one tap on the list card after closing must not buy")
	if SeasonsProbe.state(shop, MOONLIT) != _confirm:
		_fail("N-59: one tap on the list card should arm the confirm, got %s" % SeasonsProbe.state(shop, MOONLIT))
	flow.call("cancel_confirm")
	await _frames(2)
	_ok("N-59", f0)


# --- 2. N-60 ---


func _check_status(shop: Control, page: ScrollContainer, sheet: Control) -> void:
	var f0 := _fails
	if not await _open(page, sheet, "moonlit_warren"):
		_fail("N-60: pop-up should open")
		return
	var flow: Object = shop.get("_flow")
	var row := sheet.get("buy_row") as Control
	var list_card := SeasonsProbe.card(shop, MOONLIT)
	var v2 := load(SHOP_V2) as Script
	for reason in ["purchase_cancelled", "grant_failed"]:
		var want := str((v2.call("status_for", reason) as Array)[0])
		flow.call("_on_purchase_failed", MOONLIT, reason)
		await _frames(2)
		if str(row.call("get_status_text")) != want:
			_fail("N-60: %s should put '%s' on the pop-up buy row, got '%s'" % [reason, want, row.call("get_status_text")])
		if not row.has_method("drawn_status"):
			_fail("N-60: the pop-up buy row does not draw purchase messages")
		elif str(row.call("drawn_status")) != want:
			_fail("N-60: the pop-up should draw '%s', drew '%s'" % [want, row.call("drawn_status")])
		else:
			var pill: Rect2 = row.call("drawn_status_rect")
			var btn := row.get("buy") as Control
			if pill.end.x > btn.position.x:
				_fail("N-60: '%s' should fit left of the buy button (%.0f > %.0f)" % [want, pill.end.x, btn.position.x])
		if not str(list_card.call("get_status_text")).is_empty():
			_fail("N-60: the status belongs to the pop-up, not the card under it")
	var buy := row.get("buy") as Control
	buy.emit_signal("clicked")
	await _frames(2)
	if not str(row.call("get_status_text")).is_empty() or row.has_method("drawn_status") and not str(row.call("drawn_status")).is_empty():
		_fail("N-60: the next tap should clear the status")
	flow.call("cancel_confirm")
	await _close(sheet)
	_ok("N-60", f0)


# --- 3. N-61 ---


func _check_pip_find(page: ScrollContainer, sheet: Control) -> void:
	var f0 := _fails
	if str(_gs.call("get_active_companion_id")) != "pip":
		_gs.call("try_set_active_companion", "pip")
	var field := sheet.get("field") as Control
	field.set("pip_gift_check", func() -> bool: return false)
	var seed_id := str(SeasonCatalog.get_def("moonlit_warren").seed_type_ids[0])
	_gs.set("pip_best_find", {"type_id": seed_id, "count": 3, "rarity": 3})
	if not await _open(page, sheet, "moonlit_warren"):
		_fail("N-61: pop-up should open")
		return
	await create_timer(2.5).timeout
	if (_gs.get("pip_best_find") as Dictionary).is_empty():
		_fail("N-61: the pop-up preview took Pip's best find (Home should show it)")
	if not (field.call("pip_find") as Dictionary).is_empty():
		_fail("N-61: Pip in the preview should not hold the run's seed")
	await _close(sheet)
	field.set("pip_gift_check", Callable())
	_gs.set("pip_best_find", {})
	_ok("N-61", f0)


# --- 4. + 5. N-62 i N-53 ---


## Scroll koji stavi karticu na sredinu liste (fokus = kartica najbliža sredini).
func _scroll_for(page: ScrollContainer, card: Control) -> int:
	var view_hi := page.size.y
	var top := float(_v2["CONTENT_TOP"])
	var mid := (top + view_hi) * 0.5
	return int(top + card.position.y + float(card.get("card_h")) * 0.5 - mid)


func _bg_paths(season_id: String) -> Array[String]:
	var out: Array[String] = []
	var def: Object = SeasonCatalog.get_def(season_id)
	for r in def.get("roster"):
		for t in 3:
			out.append("%s%s/%s_t%d.png" % [FLOWER_BG_DIR, season_id, str(r.get("id", "")), t + 1])
	return out


## Hub priprema stranicu svaki miran frejm (meta_hub_controller._poll_page_prewarm); ovdje svaki frejm.
func _hub_frame(page: ScrollContainer) -> void:
	page.call("prewarm_step")
	await process_frame


func _check_prep_race(page: ScrollContainer, sheet: Control) -> void:
	var f0 := _fails
	var cards: Array = page.call("cards")
	if cards.size() < 6:
		_fail("N-62: need 6 season cards, got %d" % cards.size())
		return
	# Sezona A u sredini liste: lista stane, priprema krene (koraci 7–9 traže pozadine bine).
	var a_card := cards[2] as Control
	page.scroll_vertical = _scroll_for(page, a_card)
	var a_id := ""
	for _i in 120:
		await _hub_frame(page)
		a_id = str(page.call("focused_season"))
		var pi := int(sheet.get("_prep_i"))
		if a_id == str(a_card.get("season_id")) and str(sheet.get("_prep_id")) == a_id and pi >= 8 and pi <= 10:
			break
	var pi_a := int(sheet.get("_prep_i"))
	if a_id != str(a_card.get("season_id")) or str(sheet.get("_prep_id")) != a_id or pi_a < 8 or pi_a > 10:
		_fail("N-62: could not stop the preparation of %s between its requests and its takes (focus %s, prep %s step %d)" % [
			a_card.get("season_id"), a_id, sheet.get("_prep_id"), pi_a])
		return
	# Igrač opet skrola (C u sredini) i tapne B prije nego što lista miruje (0,25 s).
	var c_card := cards[5] as Control
	var b_card := cards[4] as Control
	var c_id := str(c_card.get("season_id"))
	var b_id := str(b_card.get("season_id"))
	page.scroll_vertical = _scroll_for(page, c_card)
	await process_frame
	page.call("_on_open_requested", b_id, b_card)
	await SmokeWait.until(func() -> bool: return bool(sheet.call("is_fully_open")), 10.0)
	if str(sheet.get("season_id")) != b_id:
		_fail("N-62: pop-up should show the tapped season %s, got %s" % [b_id, sheet.get("season_id")])
	await create_timer(0.6).timeout
	var focus := str(page.call("focused_season"))
	if focus != c_id:
		print("season_sheet_review_smoke: N-62 focus moved to %s (expected %s)" % [focus, c_id])
		c_id = focus
	if page.is_processing() and not bool(page.get("_art_pending")):
		_fail("N-62: the page should not run _process while the pop-up covers it")
	sheet.call("close", false)
	var n := 0
	while n < N62_FRAMES:
		await _hub_frame(page)
		n += 1
		if bool(sheet.call("is_prepared", c_id)) and not page.is_processing():
			break
	if not bool(sheet.call("is_prepared", c_id)):
		_fail("N-62: after %d frames the pop-up is still not prepared for the focused %s (prep %s step %d)" % [
			n, c_id, sheet.get("_prep_id"), sheet.get("_prep_i")])
	if page.is_processing():
		_fail("N-62: the page's _process should stop once the pop-up is ready")
	_ok("N-62", f0, " (%s ready %d frames after close)" % [c_id, n])
	# N-53: zahtjevi pripreme A koji nisu preuzeti su preuzeti i pušteni.
	f0 = _fails
	for _i in 60:
		if not sheet.has_method("has_orphans") or not bool(sheet.call("has_orphans")):
			break
		await process_frame
	var held: Array[String] = []
	for path in _bg_paths(a_id):
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			held.append(path.get_file())
	if not held.is_empty():
		_fail("N-53: %d stage backdrop requests of %s were never taken: %s" % [held.size(), a_id, ", ".join(held)])
	_ok("N-53", f0, " (%s: no stage backdrop request left untaken)" % a_id)


# --- 6. Back u hubu ---


func _back() -> void:
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	root.go_back_requested.emit()
	await _frames(4)


func _check_back_in_hub() -> void:
	var f0 := _fails
	var nav := root.get_node("SceneRouter").get("back_nav") as Node
	if change_scene_to_file(HUB) != OK:
		_fail("Back: hub load failed")
		return
	if await SmokeWait.hub_page(HubPages.MAIN) == null:
		_fail("Back: hub did not load")
		return
	var hub: Node = get_nodes_in_group("meta_hub")[0]
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	hub.call("go_to_page", HubPages.SHOP, false)
	await SmokeWait.until(func() -> bool: return host.get_node_or_null("Page_%d" % HubPages.SHOP) != null, 90.0)
	var shop := host.get_node_or_null("Page_%d" % HubPages.SHOP)
	if shop == null:
		_fail("Back: Shop page did not load")
		return
	shop.call("get_season_card", MOONLIT)
	shop.call("select_tab", "seasons", false)
	var page := shop.call("page_node", "seasons") as ScrollContainer
	await SmokeWait.until(func() -> bool:
		var sh := page.call("get_sheet") as Node
		return sh != null and bool(page.call("is_art_done")) and bool(sh.call("is_prepared", str(page.call("focused_season")))), 90.0)
	var sheet := page.call("get_sheet") as Control
	if sheet == null:
		_fail("Back: hub should build the season pop-up")
		return
	var price := int(root.get_node("IAPManager").call("get_coin_price", MOONLIT))
	_gs.call("clear_owned_paid_seasons")
	_gs.set("wallet_coins", price)
	shop.call("refresh_shop")
	await _frames(3)
	if not await _open(page, sheet, "moonlit_warren"):
		_fail("Back: pop-up should open in the hub")
		return
	((sheet.get("buy_row") as Node).get("buy") as Control).emit_signal("clicked")
	await _frames(3)
	if str(sheet.call("get_state")) != _confirm:
		_fail("Back: pop-up tap should arm the confirm, got %s" % sheet.call("get_state"))
	await create_timer(0.2).timeout
	await _back()
	await SmokeWait.until(func() -> bool: return not sheet.visible, 10.0)
	if nav != null and str(nav.get("last_action")) != "screen":
		_fail("Back on the season pop-up: action %s, expected screen" % nav.get("last_action"))
	if bool(sheet.call("is_open")) or sheet.visible:
		_fail("Back should close the season pop-up")
	if int(hub.call("current_page_index")) != HubPages.SHOP:
		_fail("Back on the season pop-up should stay on Shop, page %d" % hub.call("current_page_index"))
	if not str((shop.get("_flow") as Object).get("confirm_id")).is_empty():
		_fail("Back: closing the pop-up should cancel the armed confirm (N-59)")
	if int(_gs.get("wallet_coins")) != price or SeasonsProbe.state(shop, MOONLIT) == "play":
		_fail("Back must not buy the season")
	await _back()
	await create_timer(0.6).timeout
	if int(hub.call("current_page_index")) != HubPages.MAIN:
		_fail("second Back should go Home, page %d" % hub.call("current_page_index"))
	_ok("Back (hub, season pop-up)", f0)


func _finish(shop: Control) -> void:
	if shop != null:
		shop.queue_free()
	await _frames(3)
	if _failed:
		_quit(1)
		return
	print("season_sheet_review_smoke OK")
	_quit(0)

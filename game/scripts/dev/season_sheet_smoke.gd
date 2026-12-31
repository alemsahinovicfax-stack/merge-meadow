extends SceneTree

## Smoke (U1 · Shop › Seasons, 2026-12-29): pop-up sezone (SeasonSheet, spec § 5–7).
##  1. Priprema unaprijed: page.prewarm_step pravi pop-up i pripremi sezonu u fokusu (pravilo 14).
##  2. Tap na karticu → pop-up raste iz umjetnosti kartice (`field_open`), na kraju je cijeli; ekran
##     ispod sakriven (pravilo 5), grupa block_hub_swipe; polje i bina rastu T1 → T3, `bloom_step` za T2 i T3.
##  3. Šest čipova cvijeća (dodir ≥ 48 dp): tap bira cvijet; T1 / T2 / T3 dugmad mijenjaju binu.
##  4. Veliko dugme = dugme kartice: kupovina za coine u pop-upu (potvrda, kupljeno → play, S2 B
##     fanfara na čekanju), oblačić „Need …" iznad dugmeta pop-upa.
##  5. X (`ui_back`, `field_close`) i Esc zatvaraju; ekran ispod se vraća.
##  6. Visina ladice: kompaktna na 1080×1920, puna na 2400 (iz visine ekrana, ne konstanta).
##  7. Reduce motion: otvaranje i zatvaranje × 0,55 (spec § 7), odmah T3, bez `bloom_step`.
##  8. U hubu: pop-up kupljene sezone, „Open on Home" → Home s otvorenim poljem te sezone; hub
##     sam pripremi pop-up (hub_prewarm_step), a izlazak iz Shopa ga zatvori.
##  9. U hubu, igrač na Homeu: umjetnost kartica nastane bez ulaska u Shop (teksture u threadu,
##     prewarm_step, katalog #337): svih 8 kartica, 6 cvjetova svaka, pop-up spreman.
## UI klase samo kroz load() / call().

const SeasonsProbe := preload("res://scripts/dev/shop_probes/seasons_probe.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const SHOP_SCENE := "res://scenes/ui/shop_screen.tscn"
const SHOP_V2 := "res://scripts/visual/ui_shop_v2.gd"
const MOONLIT := "season_pack_moonlit_warren"

var _backup := ""
var _failed := false
var _gs: Node
var _am: Node
var _v2: Dictionary


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("season_sheet_smoke: %s" % msg)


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


func _new_shop() -> Control:
	var shop := (load(SHOP_SCENE) as PackedScene).instantiate() as Control
	root.add_child(shop)
	await _frames(6)
	shop.call("get_season_card", MOONLIT)
	shop.call("select_tab", "seasons", false)
	await _frames(8)
	return shop


func _page(shop: Node) -> ScrollContainer:
	return shop.call("page_node", "seasons") as ScrollContainer


func _run() -> void:
	_gs = root.get_node("GameState")
	_am = root.get_node_or_null("AudioManager")
	_v2 = (load(SHOP_V2) as Script).get_script_constant_map()
	MonetizationConfig.iap_override = 0
	_gs.set("reduce_motion", false)
	_gs.call("clear_owned_paid_seasons")
	_gs.set("wallet_coins", 0)

	root.size = Vector2i(1080, 1920)
	_gs.call("_apply_tall_screen")
	await _frames(4)
	var shop := await _new_shop()
	var page := _page(shop)
	var sheet: Control = await _check_prewarm(page)
	if sheet != null:
		await _check_open(shop, page, sheet)
		await _check_pick(sheet)
		await _check_buy(shop, page, sheet)
		await _check_close(page, sheet)
		await _check_reduce_motion(page, sheet)
		if not bool(sheet.call("is_compact")):
			_fail("1080x1920 should use the compact drawer")
	shop.queue_free()
	await _frames(3)

	root.size = Vector2i(1080, 2400)
	_gs.call("_apply_tall_screen")
	await _frames(4)
	shop = await _new_shop()
	page = _page(shop)
	var moon := page.call("card_for_season", "moonlit_warren") as Control
	page.call("_on_open_requested", "moonlit_warren", moon)
	await SmokeWait.until(func() -> bool:
		var sh := page.call("get_sheet") as Node
		return sh != null and bool(sh.call("is_fully_open")), 10.0)
	var tall := page.call("get_sheet") as Control
	if tall == null or bool(tall.call("is_compact")):
		_fail("1080x2400 should use the full drawer")
	elif not Rect2(Vector2.ZERO, tall.size).encloses(tall.call("drawer_rect")):
		_fail("drawer should fit the screen on 2400")
	shop.queue_free()
	await _frames(3)

	if not _failed:
		await _check_hub_home()

	if _failed:
		_quit(1)
		return
	print("season_sheet_smoke OK")
	_quit(0)


func _check_prewarm(page: ScrollContainer) -> Control:
	var steps := 0
	while not bool(page.call("prewarm_step")) and steps < 200:
		steps += 1
		await process_frame
	var sheet := page.call("get_sheet") as Control
	if sheet == null:
		_fail("prewarm should create the season pop-up")
		return null
	var focus := str(page.call("focused_season"))
	if not bool(sheet.call("is_prepared", focus)):
		_fail("prewarm should prepare the focused season (%s)" % focus)
	if sheet.visible:
		_fail("pop-up should stay hidden after its first draw under cover")
	print("season_sheet_smoke: prewarm %d steps, focused %s" % [steps, focus])
	return sheet


func _check_open(shop: Control, page: ScrollContainer, sheet: Control) -> void:
	var card := page.call("card_for_season", "moonlit_warren") as Control
	_clear_sounds()
	card.emit_signal("card_tapped")
	await _frames(2)
	if not _played("field_open"):
		_fail("opening should play field_open")
	var u0 := float(sheet.call("open_progress"))
	if u0 >= 1.0:
		_fail("pop-up should grow, not jump open")
	await SmokeWait.until(func() -> bool: return bool(sheet.call("is_fully_open")), 10.0)
	if not bool(sheet.call("is_fully_open")):
		_fail("pop-up should be fully open")
	if not bool(sheet.call("is_under_hidden")):
		_fail("the list under the pop-up should be hidden (rule 5)")
	var amb_open := page.call("get_ambient") as CanvasItem
	if amb_open != null and amb_open.visible:
		_fail("the list's card ambient should stop while the pop-up covers it")
	if not sheet.is_in_group("block_hub_swipe"):
		_fail("open pop-up should block the hub swipe")
	var win: Rect2 = sheet.call("window_rect")
	if not win.is_equal_approx(Rect2(Vector2.ZERO, sheet.size)):
		_fail("open window should fill the pop-up, got %s" % win)
	if int(sheet.call("chip_count")) != 6:
		_fail("pop-up should list 6 flowers, got %d" % sheet.call("chip_count"))
	if str(sheet.call("contents_text")).is_empty():
		_fail("drawer should say what the season holds")
	if str(sheet.call("get_state")) != SeasonsProbe.state(shop, MOONLIT):
		_fail("big button %s should match the card %s" % [sheet.call("get_state"), SeasonsProbe.state(shop, MOONLIT)])
	await SmokeWait.until(func() -> bool:
		return int(sheet.call("stage_tier")) == 3 and int(sheet.call("field_tier")) == 3 \
			and (sheet.call("bloom_log") as Array).size() >= 2, 10.0)
	if int(sheet.call("stage_tier")) != 3 or int(sheet.call("field_tier")) != 3:
		_fail("stage and field should reach T3, got %d / %d" % [sheet.call("stage_tier"), sheet.call("field_tier")])
	var log: Array = sheet.call("bloom_log")
	if log != [2, 3]:
		_fail("bloom_step should play for T2 and T3, got %s" % str(log))


func _check_pick(sheet: Control) -> void:
	var def: Object = sheet.get("def")
	var other := ""
	for r in def.get("roster"):
		if str(r.get("id", "")) != str(sheet.call("selected_flower")):
			other = str(r.get("id", ""))
			break
	var chip := sheet.call("get_chip", other) as Control
	if chip == null:
		_fail("no chip for %s" % other)
		return
	if chip.size.x < 48.0 or chip.size.y < 48.0:
		_fail("flower chip is under 48 dp: %s" % chip.size)
	chip.emit_signal("clicked")
	await SmokeWait.until(func() -> bool: return str(sheet.call("selected_flower")) == other, 5.0)
	if str(sheet.call("selected_flower")) != other:
		_fail("chip tap should select %s, got %s" % [other, sheet.call("selected_flower")])
	var t1 := sheet.call("get_tier_button", 1) as Control
	t1.emit_signal("clicked")
	await SmokeWait.until(func() -> bool: return int(sheet.call("stage_tier")) == 1, 5.0)
	if int(sheet.call("stage_tier")) != 1:
		_fail("T1 button should show T1, got %d" % sheet.call("stage_tier"))
	var close := sheet.call("get_close_button") as Control
	if close.size.x < 48.0 or close.size.y < 48.0:
		_fail("close button is under 48 dp")


func _check_buy(shop: Control, page: ScrollContainer, sheet: Control) -> void:
	var row := sheet.get("buy_row") as Control
	var buy := row.get("buy") as Control
	SeasonsProbe.tap_short(shop, MOONLIT)
	await _frames(3)
	if page.call("card_for_sku", MOONLIT) != row:
		_fail("while open, the purchase flow should talk to the pop-up buy row")
	if not str(shop.call("get_need_text")).begins_with("Need "):
		_fail("short tap in the pop-up should show 'Need … more coins'")
	var price := int(root.get_node("IAPManager").call("get_coin_price", MOONLIT))
	_gs.set("wallet_coins", price)
	shop.call("refresh_shop")
	await _frames(3)
	buy.emit_signal("clicked")
	await _frames(3)
	if str(sheet.call("get_state")) != str(_v2["COINS_CONFIRM"]):
		_fail("pop-up first tap should confirm, got %s" % sheet.call("get_state"))
	if SeasonsProbe.state(shop, MOONLIT) != str(_v2["COINS_CONFIRM"]):
		_fail("card should mirror the confirm")
	buy.emit_signal("clicked")
	await _frames(6)
	if SeasonsProbe.state(shop, MOONLIT) != "play" or str(sheet.call("get_state")) != "play":
		_fail("second tap should buy: card %s, pop-up %s" % [SeasonsProbe.state(shop, MOONLIT), sheet.call("get_state")])
	if _am != null and _am.has_method("is_season_unlock_pending") and not bool(_am.call("is_season_unlock_pending")) and not _played("unlock"):
		_fail("bought season should get the S2 B fanfare")
	if not str(row.call("get_note_text")).contains("Playing"):
		_fail("pop-up note should say the season is playing now, got '%s'" % row.call("get_note_text"))


func _check_close(page: ScrollContainer, sheet: Control) -> void:
	_clear_sounds()
	var close := sheet.call("get_close_button") as Control
	close.emit_signal("clicked")
	await SmokeWait.until(func() -> bool: return not sheet.visible, 10.0)
	if sheet.visible or bool(sheet.call("is_fully_open")):
		_fail("X should close the pop-up")
	if not _played("field_close"):
		_fail("closing should play field_close")
	if not page.visible or bool(sheet.call("is_under_hidden")):
		_fail("list should come back after closing")
	var amb_closed := page.call("get_ambient") as CanvasItem
	if amb_closed != null and not amb_closed.visible:
		_fail("the list's card ambient should come back after closing")
	if sheet.is_in_group("block_hub_swipe"):
		_fail("closed pop-up should not block the hub swipe")
	# Esc.
	var card := page.call("card_for_season", "coral_tide") as Control
	card.emit_signal("card_tapped")
	await SmokeWait.until(func() -> bool: return bool(sheet.call("is_fully_open")), 10.0)
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	root.push_input(esc)
	await SmokeWait.until(func() -> bool: return not sheet.visible, 10.0)
	if sheet.visible:
		_fail("Esc should close the pop-up")


func _check_reduce_motion(page: ScrollContainer, sheet: Control) -> void:
	_gs.set("reduce_motion", true)
	call_group("reduce_motion_listeners", "on_reduce_motion_changed")
	var card := page.call("card_for_season", "starfall_glade") as Control
	card.emit_signal("card_tapped")
	# Spec § 7: ulaz / izlaz isti put × 0,55 (UiMotion.dur), polje i bina odmah T3, tiho.
	var t0 := Time.get_ticks_msec()
	await SmokeWait.until(func() -> bool: return bool(sheet.call("is_fully_open")), 5.0)
	if not bool(sheet.call("is_fully_open")):
		_fail("Reduce motion: pop-up should open")
	if int(sheet.call("stage_tier")) != 3 or int(sheet.call("field_tier")) != 3:
		_fail("Reduce motion: straight to T3")
	var open_ms := Time.get_ticks_msec() - t0
	await _sec(1.0)
	if not (sheet.call("bloom_log") as Array).is_empty():
		_fail("Reduce motion: no bloom_step")
	sheet.call("close", true)
	await SmokeWait.until(func() -> bool: return not sheet.visible, 5.0)
	if sheet.visible:
		_fail("Reduce motion: pop-up should close")
	print("season_sheet_smoke: RM open %d ms" % open_ms)
	_gs.set("reduce_motion", false)
	call_group("reduce_motion_listeners", "on_reduce_motion_changed")
	await _frames(2)


func _check_hub_home() -> void:
	root.size = Vector2i(1080, 1920)
	_gs.call("_apply_tall_screen")
	_gs.call("grant_paid_season", "coral_tide")
	_gs.call("set_active_season", "moonlit_warren" if bool(_gs.call("is_season_playable", "moonlit_warren")) else str(_gs.get("active_season_id")))
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		return
	if await SmokeWait.hub_page(MetaHubPages.MAIN) == null:
		_fail("hub did not load")
		return
	var hub: Node = get_nodes_in_group("meta_hub")[0]
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	# 9. Na Homeu: hub sam složi umjetnost svih kartica (bez ulaska u Shop).
	await SmokeWait.until(func() -> bool:
		var sp := host.get_node_or_null("Page_%d" % MetaHubPages.SHOP)
		if sp == null:
			return false
		var pg := _page(sp)
		return pg != null and bool(pg.call("is_art_done")) and pg.call("get_sheet") != null \
			and bool((pg.call("get_sheet") as Node).call("is_prepared", str(pg.call("focused_season")))), 90.0)
	if int(hub.call("current_page_index")) != MetaHubPages.MAIN:
		_fail("hub should still be on Home while it prepares the Shop")
		return
	var home_shop := host.get_node_or_null("Page_%d" % MetaHubPages.SHOP)
	var home_page := _page(home_shop) if home_shop != null else null
	if home_page == null or not bool(home_page.call("is_art_done")):
		_fail("hub on Home should finish every season card's art without entering the Shop")
		return
	var home_cards := home_page.find_children("SeasonCard_*", "", true, false)
	if home_cards.is_empty():
		_fail("hub Shop should list season cards")
		return
	for c in home_cards:
		if int(c.call("flower_count")) != 6:
			_fail("hub (Home): %s should show 6 flowers, has %d" % [c.name, c.call("flower_count")])
			return
	print("season_sheet_smoke: hub Home art %d cards OK" % home_cards.size())
	hub.call("go_to_page", MetaHubPages.SHOP, false)
	await SmokeWait.until(func() -> bool: return host.get_node_or_null("Page_%d" % MetaHubPages.SHOP) != null, 90.0)
	var shop := host.get_node("Page_%d" % MetaHubPages.SHOP)
	shop.call("get_season_card", "season_pack_coral_tide")
	shop.call("select_tab", "seasons", false)
	var page := _page(shop)
	# Hub priprema Shop dok miruje: pop-up nastane i bude spreman prije tapa.
	await SmokeWait.until(func() -> bool:
		return page.call("get_sheet") != null and bool((page.call("get_sheet") as Node).call("is_prepared", str(page.call("focused_season")))), 30.0)
	var sheet := page.call("get_sheet") as Control
	if sheet == null:
		_fail("hub prewarm should build the season pop-up")
		return
	var coral := page.call("card_for_season", "coral_tide") as Control
	coral.emit_signal("card_tapped")
	await SmokeWait.until(func() -> bool: return bool(sheet.call("is_fully_open")), 10.0)
	if not bool(sheet.call("is_fully_open")):
		_fail("hub: pop-up should open")
		return
	if not sheet.is_in_group("block_hub_swipe"):
		_fail("hub: open pop-up must block the hub swipe")
	if str(sheet.call("get_state")) != "play":
		_fail("owned Coral Tide pop-up should offer Open on Home, got %s" % sheet.call("get_state"))
	var btn := (sheet.get("buy_row") as Node).get("buy") as Control
	btn.emit_signal("clicked")
	await SmokeWait.until(func() -> bool:
		return int(hub.call("current_page_index")) == MetaHubPages.MAIN and bool(_gs.get("home_season_field_open")), 15.0)
	if int(hub.call("current_page_index")) != MetaHubPages.MAIN:
		_fail("Open on Home should bring the player Home")
	if not bool(_gs.get("home_season_field_open")):
		_fail("Open on Home should open the season field")
	if str(_gs.get("active_season_id")) != "coral_tide":
		_fail("Open on Home should make Coral Tide active, got %s" % _gs.get("active_season_id"))
	if sheet.visible:
		_fail("leaving the Shop should close the pop-up")

extends SceneTree

## Smoke (U1 · Shop › Seasons, 2026-12-29): pravi prst (TouchDrive: InputEventScreenTouch / Drag) na
## listi sezona i pop-upu — isti put kao telefon (plan-ugradnje § 2 tačka 6).
##  1. Povlačenje po kartici skrola listu i ne otvara pop-up; bacanje nastavi inercijom.
##  2. Tap na umjetnost kartice (puštanje) otvara pop-up te sezone.
##  3. Povlačenje po ladici otvorenog pop-upa ne skrola listu ispod.
##  4. Tap na X zatvara pop-up; lista opet skrola.
##  5. Tap na dugme kartice: dugme reaguje (potvrda), kartica ne otvara pop-up.
##  6. Review N-58: veliko dugme pop-upa okida na PUŠTANJE — prst koji sklizne s dugmeta ne radi
##     ništa, pritisak sam ne naoruža; puštanje naoruža, drugi tap kupi.
## UI klase samo kroz load() / call().

const SeasonsProbe := preload("res://scripts/dev/shop_probes/seasons_probe.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const SHOP_SCENE := "res://scenes/ui/shop_screen.tscn"
const MOONLIT := "season_pack_moonlit_warren"

var _backup := ""
var _failed := false
var _gs: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("touch_scroll_seasons_smoke: %s" % msg)


func _quit(code: int) -> void:
	MonetizationConfig.iap_override = -1
	TouchDrive.reset()
	CampSmokeUtil.restore_save(self, _backup)
	quit(code)


func _run() -> void:
	_gs = root.get_node("GameState")
	MonetizationConfig.iap_override = 0
	_gs.set("reduce_motion", false)
	_gs.call("clear_owned_paid_seasons")
	_gs.set("wallet_coins", 0)
	root.size = Vector2i(1080, 1920)
	_gs.call("_apply_tall_screen")
	TouchDrive.reset()
	TouchDrive.phone = TouchDrive.phone_supported(self)
	var shop := (load(SHOP_SCENE) as PackedScene).instantiate() as Control
	root.add_child(shop)
	await TouchDrive.frames(self, 6)
	shop.call("get_season_card", MOONLIT)
	shop.call("select_tab", "seasons", false)
	await TouchDrive.frames(self, 10)
	var page := shop.call("page_node", "seasons") as ScrollContainer
	while not bool(page.call("prewarm_step")):
		await process_frame

	# 1) Povlačenje skrola, bez pop-upa.
	var cards: Array = page.call("cards")
	var first := cards[0] as Control
	var art := first.get("art") as Control
	var start := art.get_global_rect().get_center()
	var before := page.scroll_vertical
	await TouchDrive.drag(self, start, start + Vector2(0, -420), 10, 0.15)
	await TouchDrive.frames(self, 4)
	if page.scroll_vertical <= before + 200:
		_fail("drag should scroll the season list (%d → %d)" % [before, page.scroll_vertical])
	var sheet := page.call("get_sheet") as Control
	if sheet != null and sheet.visible:
		_fail("a drag must not open the pop-up")
	var after_drag := page.scroll_vertical
	await TouchDrive.fling(self, start, start + Vector2(0, -300))
	await TouchDrive.wait(self, TouchDrive.SETTLE_SEC)
	if page.scroll_vertical <= after_drag + 100:
		_fail("fling should carry on with inertia (%d → %d)" % [after_drag, page.scroll_vertical])
	page.scroll_vertical = 0
	await TouchDrive.wait(self, 0.4)

	# 2) Tap na umjetnost kartice otvara pop-up.
	var card := page.call("card_for_season", "moonlit_warren") as Control
	page.ensure_control_visible(card)
	await TouchDrive.wait(self, 0.4)
	var face := (card.get("art") as Control).get_global_rect()
	var tap_at := face.position + Vector2(face.size.x * 0.5, face.size.y * 0.35)
	await TouchDrive.tap(self, tap_at)
	await SmokeWait.until(func() -> bool:
		var sh := page.call("get_sheet") as Node
		return sh != null and bool(sh.call("is_fully_open")), 10.0)
	sheet = page.call("get_sheet") as Control
	if sheet == null or not bool(sheet.call("is_fully_open")):
		_fail("tap on the card art should open the pop-up")
		_finish(shop)
		return
	if str(sheet.get("season_id")) != "moonlit_warren":
		_fail("pop-up should show the tapped season, got %s" % sheet.get("season_id"))

	# 3) Povlačenje po ladici ne skrola listu.
	var scroll_open := page.scroll_vertical
	var drawer: Rect2 = sheet.call("drawer_rect")
	var d0 := sheet.get_global_transform() * (drawer.position + Vector2(drawer.size.x * 0.5, 60.0))
	await TouchDrive.drag(self, d0, d0 + Vector2(0, -300), 8, 0.15)
	await TouchDrive.frames(self, 4)
	if page.scroll_vertical != scroll_open:
		_fail("dragging the open pop-up must not scroll the list")

	# 4) X zatvara.
	var close := sheet.call("get_close_button") as Control
	await TouchDrive.tap(self, close.get_global_rect().get_center())
	await SmokeWait.until(func() -> bool: return not sheet.visible, 10.0)
	if sheet.visible:
		_fail("tap on X should close the pop-up")
	var s0 := page.scroll_vertical
	await TouchDrive.drag(self, start, start + Vector2(0, -300), 8, 0.15)
	if page.scroll_vertical <= s0:
		_fail("list should scroll again after the pop-up closes")
	page.scroll_vertical = 0
	await TouchDrive.wait(self, 0.4)

	# 5) Tap na dugme kartice: potvrda, bez pop-upa.
	var price := int(root.get_node("IAPManager").call("get_coin_price", MOONLIT))
	_gs.set("wallet_coins", price)
	shop.call("refresh_shop")
	await TouchDrive.frames(self, 3)
	page.ensure_control_visible(card)
	await TouchDrive.wait(self, 0.4)
	var btn := SeasonsProbe.buy_control(shop, MOONLIT)
	await TouchDrive.tap(self, btn.get_global_rect().get_center())
	await TouchDrive.frames(self, 3)
	if SeasonsProbe.state(shop, MOONLIT) != "coins.confirm":
		_fail("finger on the card button should arm the confirm, got %s" % SeasonsProbe.state(shop, MOONLIT))
	if sheet.visible:
		_fail("button tap must not open the pop-up")
	if TouchDrive.sent == 0:
		_fail("no touch events were sent")
	await _check_sheet_buy(shop, page, card, price)
	_finish(shop)


## 6. N-58: dugme kupovine u pop-upu, pravim prstom.
func _check_sheet_buy(shop: Control, page: ScrollContainer, card: Control, price: int) -> void:
	(shop.get("_flow") as Object).call("cancel_confirm")
	await TouchDrive.frames(self, 3)
	var face := (card.get("art") as Control).get_global_rect()
	await TouchDrive.tap(self, face.position + Vector2(face.size.x * 0.5, face.size.y * 0.35))
	await SmokeWait.until(func() -> bool:
		var sh := page.call("get_sheet") as Node
		return sh != null and bool(sh.call("is_fully_open")), 10.0)
	var sheet := page.call("get_sheet") as Control
	if sheet == null or not bool(sheet.call("is_fully_open")):
		_fail("N-58: pop-up should open for the buy button check")
		return
	var big := (sheet.get("buy_row") as Node).get("buy") as Control
	var c := big.get_global_rect().get_center()
	var confirm := "coins.confirm"
	# Prst na dugmetu, pa klizne lijevo (dalje od TAP_SLOP) i pusti: ni potvrda ni kupovina.
	await TouchDrive.drag(self, c, c + Vector2(-260.0, 0.0), 8, 0.05)
	await TouchDrive.frames(self, 3)
	if str(sheet.call("get_state")) == confirm:
		_fail("N-58: sliding off the big buy button must not arm the confirm")
	# Pritisak sam ne naoruža (radnja ide na puštanje).
	TouchDrive.press(self, c)
	await TouchDrive.frames(self, 3)
	if str(sheet.call("get_state")) == confirm:
		_fail("N-58: pressing the big buy button must not arm the confirm yet")
	TouchDrive.release(self, c)
	await TouchDrive.frames(self, 3)
	if str(sheet.call("get_state")) != confirm:
		_fail("N-58: release on the big buy button should arm the confirm, got %s" % sheet.call("get_state"))
	await TouchDrive.tap(self, c)
	await TouchDrive.frames(self, 6)
	if str(sheet.call("get_state")) != "play":
		_fail("N-58: second finger tap should buy, got %s" % sheet.call("get_state"))
	if int(_gs.get("wallet_coins")) != 0:
		_fail("N-58: the purchase should spend %d coins, wallet %d" % [price, _gs.get("wallet_coins")])
	sheet.call("close", false)
	await TouchDrive.frames(self, 2)


func _finish(shop: Control) -> void:
	shop.queue_free()
	await TouchDrive.frames(self, 3)
	if _failed:
		_quit(1)
		return
	print("touch_scroll_seasons_smoke OK (phone=%s, %d events)" % [TouchDrive.phone, TouchDrive.sent])
	_quit(0)

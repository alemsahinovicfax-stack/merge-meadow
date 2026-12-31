extends SceneTree

## U3a · Shop › Boosters pravim prstom (InputEventScreenTouch / ScreenDrag kroz viewport, TouchDrive):
##  1. Prevlačenje koje krene na vinjeti kartice Merge Hint skrola listu (kad je duža od ekrana) i NE
##     otvara sheet; dugme se ne klikne.
##  2. Prevlačenje koje krene na dugmetu kartice skrola bez klika (nema potvrde, nema kupovine).
##  3. Prevlačenje po kartici Loot Bursta: ni klik ni prelaz na Home.
##  4. Tap (bez pomaka) na vinjetu otvori sheet; tap na veo ga zatvori.
##  5. Dok je sheet otvoren, prevlačenje po njemu ne skrola listu ispod (N-37, ShopSheet).
##  6. Telefonski put (Input + emulirani miš, kao na telefonu): tap na veo zatvori sheet, tap na
##     vinjetu ga otvori tačno jednom. Veo ShopSheeta sluša miš — kroz sam viewport ga dodir ne zatvori.
## UI klase samo kroz load() / sonde (smoke se kompajlira prije autoloada).

const ShopProbe := preload("res://scripts/dev/shop_probes/shop_probe.gd")
const BoostersProbe := preload("res://scripts/dev/shop_probes/boosters_probe.gd")
const SHOP_SCENE := "res://scenes/ui/shop_screen.tscn"

var _backup := ""
var _failed := false
var _gs: Node
var _tapped: int = 0


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("touch_scroll_boosters_smoke: %s" % msg)
	print("touch_scroll_boosters_smoke FAIL: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _on_tapped() -> void:
	_tapped += 1


func _veil_fail(sheet: Control, veil: Vector2, closings: int) -> void:
	var mm := InputEventMouseMotion.new()
	mm.position = veil
	root.push_input(mm, true)
	await _frames(2)
	var hov := root.gui_get_hovered_control()
	_fail("a tap on the veil should close the sheet (at %s, under the finger: %s, closing signals %d, open %s)" % [
		str(veil), str(hov.get_path()) if hov != null else "nothing", closings, str(sheet.call("is_open"))])


func _run() -> void:
	_gs = root.get_node("GameState")
	_gs.set("reduce_motion", false)
	_gs.set("merge_hint_owned", false)
	_gs.set("wallet_coins", 50000)
	TouchDrive.reset()
	var shop := (load(SHOP_SCENE) as PackedScene).instantiate() as Control
	root.add_child(shop)
	await _frames(8)
	ShopProbe.finish_build(shop)
	ShopProbe.refresh(shop)
	ShopProbe.select_tab(shop, "boosters", false)
	await _frames(6)
	var page := ShopProbe.page(shop, "boosters")
	var card := BoostersProbe.card(shop, "merge_hint") as Control
	var sheet := BoostersProbe.hint_sheet(shop) as Control
	if card == null or sheet == null:
		_fail("setup: Merge Hint card / sheet missing")
		return _finish()
	card.connect("card_tapped", _on_tapped)
	var long_list := page.get_v_scroll_bar().max_value > page.size.y + 40.0
	# 1 · vinjeta: prevlačenje gore
	var vignette := card.get_global_rect().position + Vector2(300, 170)
	var y0 := page.scroll_vertical
	await TouchDrive.drag(self, vignette, vignette + Vector2(0, -260), 10, 0.12)
	await _wait(0.4)
	if _tapped != 0 or bool(sheet.call("is_open")):
		_fail("a drag that starts on the vignette must not open the sheet")
	if long_list and page.scroll_vertical <= y0:
		_fail("a drag on the vignette should scroll the list (%d → %d)" % [y0, page.scroll_vertical])
	page.scroll_vertical = 0
	await _frames(4)
	# 2 · dugme: prevlačenje gore
	var btn := ShopProbe.buy_control(card)
	var from := btn.get_global_rect().get_center()
	await TouchDrive.drag(self, from, from + Vector2(0, -260), 10, 0.12)
	await _wait(0.4)
	if ShopProbe.card_state(card) != "coins.buy" or not ShopProbe.confirm_id(shop).is_empty():
		_fail("a drag from the buy button must not click it (state %s)" % ShopProbe.card_state(card))
	page.scroll_vertical = 0
	await _frames(4)
	# 3 · Loot Burst
	var loot := BoostersProbe.card(shop, "loot_burst") as Control
	if loot != null and loot.visible:
		var lp := loot.get_global_rect().position + Vector2(200, 120)
		await TouchDrive.drag(self, lp, lp + Vector2(0, -200), 8, 0.12)
		await _wait(0.4)
		if ShopProbe.card_state(loot).begins_with("coins.confirm") or not ShopProbe.confirm_id(shop).is_empty():
			_fail("a drag on the Loot Burst card must not click it")
		page.scroll_vertical = 0
		await _frames(4)
	# 4 · tap otvori, veo zatvori
	vignette = card.get_global_rect().position + Vector2(300, 170)
	await TouchDrive.tap(self, vignette)
	await _wait(0.6)
	if _tapped != 1 or not bool(sheet.call("is_open")):
		_fail("a tap on the vignette should open the sheet (taps %d)" % _tapped)
	# 5 · prevlačenje po otvorenom sheetu ne skrola listu
	var sy := page.scroll_vertical
	var stage := sheet.get("stage") as Control
	var sp := stage.get_global_rect().get_center()
	await TouchDrive.drag(self, sp, sp + Vector2(0, -300), 10, 0.12)
	await _wait(0.4)
	if page.scroll_vertical != sy:
		_fail("a drag on the open sheet must not scroll the list under it")
	if not bool(sheet.call("is_open")):
		_fail("dragging the stage up should not close the sheet")
	# Veo = iznad panela (headless platno je niže od telefona: sheet se smanji, veo ostaje ≥ 100).
	var panel_top := (sheet.get("panel") as Control).get_global_rect().position.y
	if panel_top < 90.0:
		_fail("the open sheet must leave a veil above it (panel top %.0f)" % panel_top)
	var veil := Vector2(540, panel_top * 0.5)
	var closings := [0]
	sheet.connect("closing", func() -> void: closings[0] += 1)
	# 6 · veo: na telefonu ga zatvara emulirani miš koji Input doda uz dodir (ShopSheet veo sluša
	# MouseButton). Zato telefonski put (Input.parse_input_event), kao touch_rail_smoke § 9.
	if TouchDrive.phone_supported(self):
		TouchDrive.phone = true
		await TouchDrive.tap(self, veil)
		await _wait(0.6)
		if bool(sheet.call("is_open")) or closings[0] != 1:
			_veil_fail(sheet, veil, closings[0])
		# Telefonski tap na vinjetu: tačno jedno otvaranje (dodir + emulirani miš ne smiju dati dva).
		await TouchDrive.tap(self, vignette)
		await _wait(0.6)
		if _tapped != 2 or not bool(sheet.call("is_open")):
			_fail("phone tap on the vignette: taps %d (expected 2 in total), open %s" % [_tapped, str(sheet.call("is_open"))])
		await TouchDrive.tap(self, veil)
		await _wait(0.6)
		if bool(sheet.call("is_open")) or closings[0] != 2:
			_veil_fail(sheet, veil, closings[0])
		TouchDrive.phone = false
		print("touch_scroll_boosters_smoke: phone path checked (veil x2, vignette)")
	else:
		# Proces ne isporučuje Input događaje: veo dobije klik mišem kroz viewport (isti signal).
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.position = veil
		mb.pressed = true
		root.push_input(mb, true)
		var up := mb.duplicate() as InputEventMouseButton
		up.pressed = false
		root.push_input(up, true)
		await _wait(0.6)
		if bool(sheet.call("is_open")):
			_veil_fail(sheet, veil, closings[0])
		print("touch_scroll_boosters_smoke: phone path not delivered by this process (veil by mouse)")
	if TouchDrive.sent < 20:
		_fail("TouchDrive should have sent real touch events, sent %d" % TouchDrive.sent)
	shop.queue_free()
	await _frames(2)
	_finish()


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("touch_scroll_boosters_smoke FAILED")
		quit(1)
		return
	print("touch_scroll_boosters_smoke OK")
	quit(0)

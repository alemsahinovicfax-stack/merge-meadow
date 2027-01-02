extends SceneTree

## Vlasnikov bag 31. 12. (kopija bd2049a na laptopu, mišem): „kad kliknem da hoću da kupim ili kad
## kliknem na prozor nekog skina, ništa se ne dešava". Uzrok (u2-looks.md § Bag): stari Looks (v2, i
## na masteru) za kupljenu stvar ima ugašeno „✓ Yours" (nošenje samo u Ormaru), a tap na prozor nema
## radnju (samo potpis Pipa; okvir Albuma ni to). Vlasnik ima svih 6 Trail ukrasa i 3 okvira Albuma.
## Pravilo ovog smokea: NIJEDAN tap na karticu u Looksu nije mrtav — mišem i prstom, u pravom hubu:
##   · tap na prozor kartice → pop-up te stvari (X ga zatvori);
##   · tap na dugme → vidljiva reakcija: potvrda kupovine, Wear → nošeno, „✓ Wearing" → pop-up (Take off
##     je tamo), premalo coina → oblačić „Need N more coins".
## Sve kategorije menija (pilula = pravi tap), sve kartice. Save kao vlasnikov: 9 759 coina, svi Trail
## ukrasi i okviri Albuma kupljeni (nosi Windmill i Gold), nijedan Pip skin.
## Ulaz: miš = InputEventMouseMotion + MouseButton (device 0, laptop); prst = InputEventScreenTouch
## (TouchDrive.phone: Godot doda emulirani miš kao na telefonu). Kroz Input.parse_input_event kad ga
## DisplayServer isporučuje (prozor), inače kroz viewport (headless) — oba puta prolaze _input pa GUI.
## Na starom Looksu (bd2049a: bez menija i pop-upa — smoke tada ide kroz sve kartice redom) pada na
## tapu na prozor (nema pop-upa) i na „✓ Yours" (ugašeno dugme): izvještaj u2-looks.md § Bag.
## Pokretanje: godot --headless --path game -s res://scripts/dev/looks_no_dead_tap_smoke.gd

## Trail v2: Mushroom Rings i Bunting Flags su izbačeni iz kataloga (povrat coina) — nemaju karticu.
const OWNED := ["trail_flower_arch", "trail_paper_lanterns", "trail_windmill", "trail_crystal_post",
	"journal_gold", "journal_pressed", "journal_night"]
const COINS := 9759

var _backup := ""
var _failed := false
var _gs: Node
var _shop: Node
var _looks: Node
var _page: ScrollContainer
var _mode := "mouse"
var _parse_ok := false
var _taps := {"mouse": 0, "touch": 0}


## `-s` test se kompajlira prije autoloada: klase koje (i preko ovisnosti) zovu GameState / IAPManager
## učitavaju se tek u _run() (greske-katalog, -s i autoload).
var _UL: GDScript
var _V2: GDScript

func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("looks_no_dead_tap_smoke [%s]: %s" % [_mode, msg])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


# --- ulaz ---


func _send(ev: InputEvent) -> void:
	if _parse_ok:
		Input.parse_input_event(ev.xformed_by(root.get_final_transform()))
		Input.flush_buffered_events()
	else:
		root.push_input(ev, true)


func _mouse(pos: Vector2, pressed: bool) -> void:
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = pressed
	mb.position = pos
	mb.global_position = pos
	mb.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	_send(mb)


func _move(pos: Vector2) -> void:
	var mm := InputEventMouseMotion.new()
	mm.position = pos
	mm.global_position = pos
	mm.relative = Vector2(2, 1)
	_send(mm)


## Klik kao čovjek: miš dođe, pritisne, ~80 ms, pusti. Prst: TouchDrive.tap.
func _click(pos: Vector2) -> void:
	_taps[_mode] = int(_taps[_mode]) + 1
	if _mode == "touch":
		await TouchDrive.tap(self, pos, 4)
		return
	_move(pos)
	await _frames(2)
	_mouse(pos, true)
	await _wait(0.08)
	_mouse(pos, false)
	await _frames(3)


## Isporučuje li Input.parse_input_event miš do _input (prozor da, headless ne uvijek).
func _mouse_parse_supported() -> bool:
	var probe := _Probe.new()
	root.add_child(probe)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_XBUTTON2
	ev.pressed = true
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	var up := ev.duplicate() as InputEventMouseButton
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	var ok := probe.got > 0
	probe.queue_free()
	return ok


class _Probe extends Node:
	var got: int = 0

	func _input(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_XBUTTON2:
			got += 1


# --- hub i Shop ---


func _find_shop(n: Node) -> Node:
	if n.has_method("get_tab_bar") and n.has_method("page_node"):
		return n
	for ch in n.get_children():
		var f := _find_shop(ch)
		if f != null:
			return f
	return null


func _run() -> void:
	if ResourceLoader.exists("res://scripts/visual/ui_shop_looks.gd"):
		_UL = load("res://scripts/visual/ui_shop_looks.gd") as GDScript
	_V2 = load("res://scripts/visual/ui_shop_v2.gd") as GDScript
	_gs = root.get_node("GameState")
	await process_frame
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("wallet_coins", COINS)
	var owned := {}
	for iid: String in OWNED:
		owned[iid] = true
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", owned)
	cos.set("equipped", {"trail": "trail_windmill", "journal_frame": "journal_gold"})
	# Trail v2: uključeni ukrasi su posebna lista (equipped["trail"] je samo ogledalo zadnjeg).
	var trail_on: Array[String] = ["trail_windmill"]
	cos.set("trail_on", trail_on)
	cos.set("looks_seen", CosmeticCatalog.catalog_version())
	var page_script := load("res://scripts/ui/shop/shop_page_looks.gd") as Script
	for m in page_script.get_script_method_list():
		if str((m as Dictionary).get("name", "")) == "reset_session_category":
			page_script.call("reset_session_category")
	if change_scene_to_file(str(ProjectSettings.get_setting("application/run/main_scene"))) != OK:
		_fail("main scene did not load")
		return _finish()
	var hub: Control = null
	var t_hub := Time.get_ticks_msec()
	while hub == null and Time.get_ticks_msec() - t_hub < 20000:
		await process_frame
		hub = get_first_node_in_group("meta_hub") as Control
	await _wait(2.0)
	if hub == null:
		_fail("no hub")
		return _finish()
	_parse_ok = _mouse_parse_supported()
	TouchDrive.reset()
	TouchDrive.phone = TouchDrive.phone_supported(self)
	print("looks_no_dead_tap_smoke: input through %s" % ("Input.parse_input_event" if _parse_ok else "viewport.push_input"))
	# Shop kao igrač: tap na tab Shop (miš).
	var tab := hub.find_child("Tab_Shop", true, false) as Control
	if tab == null:
		_fail("no Shop tab in the hub")
		return _finish()
	await _click(tab.get_global_rect().get_center())
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 15000:
		_shop = _find_shop(hub)
		if _shop != null:
			_looks = _shop.call("_page", "looks") as Node
			if _looks != null and _looks.has_method("get_sheet") and _looks.call("get_rail") != null and _looks.call("get_sheet") != null:
				break
			if _looks != null and not _looks.has_method("get_sheet") and not (_looks.call("cosmetic_cards") as Dictionary).is_empty():
				print("looks_no_dead_tap_smoke: old Looks (no menu, no pop-up)")
				break
		await process_frame
	if _looks == null or (_looks.has_method("get_sheet") and _looks.call("get_sheet") == null):
		_fail("Shop › Looks did not build in 15 s")
		return _finish()
	await _wait(1.0)
	_page = _shop.call("page_node", "looks") as ScrollContainer
	if not _page.is_visible_in_tree():
		_fail("Shop should open on Looks")
		return _finish()
	_check_widths()
	for mode in ["mouse", "touch"]:
		_mode = mode
		await _sweep()
	print("looks_no_dead_tap_smoke: taps mouse %d, touch %d" % [int(_taps["mouse"]), int(_taps["touch"])])
	_finish()


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("looks_no_dead_tap_smoke OK")
	quit(0)


# --- provjere ---


## Stranice Shopa u hubu široke kao Shop, sadržaj Looksa ne izlazi iz ekrana. Hub gradi Shop dok je
## još uži od ekrana; pomak taba preko `position.x` je tu širinu „ispekao" u offsete (Looks 1 128 px,
## čip „0 / 8" / „All yours" zaglavlja van ekrana).
func _check_widths() -> void:
	var shop_w := (_shop as Control).size.x
	for tab_id in ["seasons", "looks", "boosters", "support"]:
		var p := _shop.call("page_node", tab_id) as Control
		if p != null and absf(p.size.x - shop_w) > 0.5:
			_fail("Shop page %s is %.0f wide, the Shop is %.0f" % [tab_id, p.size.x, shop_w])
	var screen_end := (_shop as Control).get_global_rect().end.x
	var box := _page.get_child(0) as Control
	var content := box.get_child(0) as Control if box.get_child_count() > 0 else null
	if content == null:
		return
	for group in content.get_children():
		var c := group as Control
		if c == null or not c.visible:
			continue
		if c.get_global_rect().end.x > screen_end - 20.0:
			_fail("Looks %s runs off screen (ends %.0f, screen %.0f)" % [c.name, c.get_global_rect().end.x, screen_end])


func _sheet() -> Node:
	return _looks.call("get_sheet") as Node if _looks.has_method("get_sheet") else null


func _sheet_open() -> bool:
	var s := _sheet()
	return s != null and bool(s.call("is_open")) and not bool(s.call("is_closing"))


## Pop-up potpuno otvoren (ShopSheet.is_fully_open). Na sporom FPS-u SheetSlide traje duže od fiksnog čekanja
## (MAX_STEP po frejmu), a X dotle još putuje nagore — klik na staro mjesto pogodi binu (integracija 2. 1.).
func _wait_fully_open(s: Node, limit: float = 4.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(limit * 1000.0):
		if bool(s.call("is_fully_open")):
			return true
		if not bool(s.call("is_open")) or bool(s.call("is_closing")):
			return false
		await process_frame
	return bool(s.call("is_fully_open"))


func _close_sheet() -> void:
	var s := _sheet()
	if s == null or not bool(s.call("is_open")):
		return
	if not await _wait_fully_open(s):
		_fail("pop-up %s did not settle in 4 s (open %s, closing %s)" % [
			s.get("item_id"), s.call("is_open"), s.call("is_closing")])
	var x := s.get("close_button") as Control
	await _click(x.get_global_rect().get_center())
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2000 and bool(s.call("is_open")):
		await process_frame
	if bool(s.call("is_open")):
		_fail("X did not close the pop-up")
		s.call("close", false)
	await _frames(3)


## Kartica cijela vidljiva ispod zalijepljenog menija.
func _show(card: Control) -> void:
	var rail := _looks.call("get_rail") as Control if _looks.has_method("get_rail") else null
	var box := _page.get_child(0) as Control
	var y := card.get_global_rect().position.y - box.get_global_rect().position.y
	var top_gap := float(_UL.RAIL_STICK_Y) + float(_UL.RAIL_ROW_H) + 40.0 if _UL != null else 300.0
	_page.scroll_vertical = int(maxf(0.0, y - top_gap))
	await _frames(4)
	var view := _page.get_global_rect()
	var under := rail.get_global_rect().end.y if rail != null else view.position.y
	var r := card.get_global_rect()
	if r.position.y < under - 2.0 or r.end.y > view.end.y + 2.0:
		_fail("%s not fully on screen after scroll (%s, view %s, menu ends %.0f)" % [card.name, r, view, under])


func _sweep() -> void:
	if not _looks.has_method("get_rail"):
		for card in (_looks.call("cosmetic_cards") as Dictionary).values():
			if (card as Control).is_visible_in_tree():
				await _check_card(card as Control)
		return
	var rail := _looks.call("get_rail") as Control
	for slot_def in CosmeticCatalog.slots():
		var slot := str(slot_def.get("id", ""))
		var pill := rail.call("get_pill", slot) as Control
		if pill == null:
			continue
		_page.scroll_vertical = 0
		await _frames(3)
		await _click(pill.get_global_rect().get_center())
		await _wait(_UL.T_CATEGORY + 0.1)
		if str(_looks.call("get_category")) != slot:
			_fail("pill %s did not switch the category (shows %s)" % [slot, str(_looks.call("get_category"))])
			continue
		var group := _looks.call("section", slot) as Control
		for card in group.find_children("*Card_*", "", true, false):
			if (card as Control).visible:
				await _check_card(card as Control)


func _check_card(card: Control) -> void:
	var item_id := str(card.get("item_id"))
	await _show(card)
	# 1 · prozor kartice → pop-up te stvari.
	var win := card.get("window") as Control if "window" in card else card.get("preview") as Control
	await _click(win.get_global_rect().get_center())
	await _wait(0.45)
	if not _sheet_open() or str(_sheet().get("item_id")) != item_id:
		_fail("tap on the %s window did nothing (pop-up open %s)" % [item_id, str(_sheet_open())])
	await _close_sheet()
	# 2 · dugme kartice → vidljiva reakcija.
	var buy := card.call("get_buy_button") as Control
	var before := str(card.call("get_state"))
	var slot := CosmeticCatalog.get_slot(item_id)
	var worn_before := str(_gs.call("get_equipped_cosmetic", slot))
	await _click(buy.get_global_rect().get_center())
	await _wait(0.45)
	var after := str(card.call("get_state"))
	var need := str(_shop.call("get_need_text"))
	var reaction := ""
	if _sheet_open():
		reaction = "pop-up"
	elif after != before:
		reaction = "%s → %s" % [before, after]
	elif str(_gs.call("get_equipped_cosmetic", slot)) != worn_before:
		reaction = "worn"
	elif before == _V2.COINS_SHORT_STATE and not need.is_empty():
		reaction = "need"
	elif before == _V2.LOCKED_STATE and not need.is_empty():
		# N-70: zaključan sezonski ukras — oblačić kaže razlog, nikad „Need N more coins".
		reaction = "locked"
		if need != str(_gs.call("cosmetic_locked_reason", item_id)):
			_fail("tap on the locked %s should say why ('%s'), shows '%s'" % [
				item_id, _gs.call("cosmetic_locked_reason", item_id), need])
	if reaction.is_empty():
		_fail("tap on the %s button (%s) did nothing" % [item_id, before])
	if before == str(_V2.WEAR_STATE):
		if str(_gs.call("get_equipped_cosmetic", slot)) != item_id:
			_fail("Wear on %s should put it on" % item_id)
	elif before == str(_V2.WEARING_STATE):
		if not _sheet_open() or str(_sheet().get("item_id")) != item_id:
			_fail("tap on ✓ Wearing (%s) should open its pop-up (Take off)" % item_id)
	elif before == str(_V2.SWITCH_OFF_STATE):
		if not bool(_gs.call("is_trail_enabled", item_id)):
			_fail("the off switch on %s should switch it on" % item_id)
	elif before == str(_V2.SWITCH_ON_STATE):
		if bool(_gs.call("is_trail_enabled", item_id)):
			_fail("the on switch on %s should switch it off" % item_id)
	elif before == str(_V2.COINS_BUY):
		if after != str(_V2.COINS_CONFIRM):
			_fail("first tap on %s should arm the confirm, got %s" % [item_id, after])
	await _close_sheet()
	# Potvrda se ne kupuje (drugi tap): vrati sve na mir za sljedeću karticu.
	var flow := _looks.get("flow") as Object
	if flow != null:
		flow.call("cancel_confirm")
	_shop.call("refresh_shop")
	await _frames(2)
	if int(_gs.get("wallet_coins")) != COINS:
		_fail("taps on %s spent coins (%d)" % [item_id, int(_gs.get("wallet_coins"))])
		_gs.set("wallet_coins", COINS)

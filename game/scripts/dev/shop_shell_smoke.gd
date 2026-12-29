extends SceneTree

## Smoke (U0a · Shop školjka, 2026-12-29): zajednički dijelovi Shopa za U1 / U2 / U3a / U3b.
##  0. Hub učitava Shop u pozadinskom threadu: skripte stranica su zavisnosti scene (preload u školjci),
##     pa su učitane prije instanciranja — nema prevođenja na main threadu (katalog #302).
##  1. Tabovi po kupovinama: bez IAP-a Seasons · Looks · Boosters, s IAP-om i Support (stranica
##     sama kaže `tab_visible`), Support kartice samo s IAP-om.
##  2. ShopSheet: otvaranje (`ui_open`, ekran ispod sakriven, grupa `block_hub_swipe`), povlačenje
##     < 160 px vrati sheet, > 160 px zatvori (`ui_close`, ekran ispod vraćen), Esc, X (`ui_back`),
##     veo, izlazak iz Shopa (`hub_page_left`) zatvara sheet.
##  2b. N-37, pravi prst (emulirani miš + ScreenTouch / ScreenDrag kao telefon): prevlačenje po
##     otvorenom sheetu, ručki i velu ne skrola listu ispod; poslije zatvaranja lista opet skrola;
##     open() usred zatvaranja vrati sheet gore; sheet obrisan dok je otvoren vrati skrol.
##  2c. N-38: brz treći tab usred prelaza — svaka stranica koja izađe dobije on_hidden (page_hidden).
##  3. ShopToast: jedan u isto vrijeme (novi tekst zamijeni stari), K4 „iznad elementa", nazad na dno.
##  4. Reduce motion: K7 prelaz taba bez pomaka 48 px; vraćanje sheeta odmah.
##  5. Dugme kupovine: nova stanja (lice, dodirljivost, zvuk, `short_tapped` za odbijene).
##  6. Kartica `tappable`: pritisak 0,97, tap na puštanje, pomak > TAP_SLOP poništi; pravim dodirom
##     (InputEventScreenTouch / ScreenDrag) u listi taba: tap na puštanje, prevlačenje skrola bez tapa.
##  7. N-39: pravi dodir na dugme kupovine u kartici: dugme klikne na puštanje, kartica ne;
##     prevlačenje s dugmeta skrola bez klika.
## UI klase samo kroz load() (smoke se kompajlira prije autoloada).

const ShopProbe := preload("res://scripts/dev/shop_probes/shop_probe.gd")
const SupportProbe := preload("res://scripts/dev/shop_probes/support_probe.gd")
const SHOP_SCENE := "res://scenes/ui/shop_screen.tscn"
const SHOP_SCRIPT := "res://scripts/ui/shop_screen.gd"
const SHEET := "res://scripts/ui/shop/shop_sheet.gd"
const BUY := "res://scripts/ui/shop_buy_button.gd"
const CARD := "res://scripts/ui/shop_card.gd"
const COIN_PRICE := "res://scripts/visual/ui_coin_price.gd"
const SHOP_V2 := "res://scripts/visual/ui_shop_v2.gd"

var _backup := ""
var _failed := false
var _gs: Node
var _am: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("shop_shell_smoke: %s" % msg)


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


func _new_shop() -> Control:
	var shop := (load(SHOP_SCENE) as PackedScene).instantiate() as Control
	root.add_child(shop)
	await _frames(6)
	return shop


func _clear_sounds() -> void:
	if _am != null:
		(_am.get("_last_ms") as Dictionary).clear()


func _played(id: String) -> bool:
	return _am != null and (_am.get("_last_ms") as Dictionary).has(id)


func _run() -> void:
	_gs = root.get_node_or_null("GameState")
	_am = root.get_node_or_null("AudioManager")
	if _gs == null or _am == null:
		_fail("GameState / AudioManager autoload missing")
		_quit(1)
		return
	_gs.set("reduce_motion", false)
	await _check_threaded_pages()
	await _check_tabs()
	var shop := await _new_shop()
	await _check_sheet(shop)
	await _check_sheet_blocks_scroll(shop)
	await _check_fast_tabs(shop)
	await _check_toast(shop)
	await _check_reduce_motion(shop)
	await _check_buy_states(shop)
	await _check_card_press(shop)
	await _check_card_real_touch(shop)
	await _check_buy_real_touch(shop)
	shop.queue_free()
	await _frames(2)
	if _failed:
		_quit(1)
		return
	print("shop_shell_smoke OK")
	_quit(0)


# --- 0 stranice u threadu scene ---


func _check_threaded_pages() -> void:
	var paths: Dictionary = (load(SHOP_V2) as Script).get_script_constant_map().get("PAGE_SCRIPTS", {})
	for tab in ShopProbe.TABS:
		if ResourceLoader.has_cached(str(paths.get(tab, ""))):
			print("shop_shell_smoke: %s page already cached before the scene load (check is weaker)" % tab)
	if ResourceLoader.load_threaded_request(SHOP_SCENE) != OK:
		_fail("threaded request for the Shop scene failed")
		return
	for _i in 600:
		if ResourceLoader.load_threaded_get_status(SHOP_SCENE) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			break
		await _sec(0.02)
	var packed := ResourceLoader.load_threaded_get(SHOP_SCENE) as PackedScene
	if packed == null:
		_fail("Shop scene did not load in the background")
		return
	for tab in ShopProbe.TABS:
		var path := str(paths.get(tab, ""))
		if not ResourceLoader.has_cached(path):
			_fail("%s page script must load with the scene in the thread (preload in the shell), not in _ready" % tab)
	var pages: Dictionary = (load(SHOP_SCRIPT) as Script).get_script_constant_map().get("PAGES", {})
	for tab in ShopProbe.TABS:
		var script := pages.get(tab) as Script
		if script == null or script.resource_path != str(paths.get(tab, "")):
			_fail("shell PAGES[%s] must match UiShopV2.PAGE_SCRIPTS" % tab)


# --- 1 tabovi ---


func _check_tabs() -> void:
	for iap in [false, true]:
		MonetizationConfig.iap_override = 1 if iap else 0
		var shop := await _new_shop()
		var labels := ShopProbe.tab_labels(shop)
		if labels != SupportProbe.expected_labels(iap):
			_fail("IAP %s: tabs should be %s, got %s" % [iap, SupportProbe.expected_labels(iap), labels])
		var shown: Array = (load(SHOP_V2) as Script).call("visible_tabs")
		if shown != SupportProbe.expected_tabs(iap):
			_fail("IAP %s: visible_tabs %s" % [iap, shown])
		if SupportProbe.sells_for_money(shop) != iap:
			_fail("IAP %s: Support cards built = %s" % [iap, SupportProbe.sells_for_money(shop)])
		for tab in ShopProbe.TABS:
			var page := ShopProbe.page(shop, tab)
			if page == null or page.name != "TabPage_%s" % tab.capitalize():
				_fail("page for %s missing or misnamed" % tab)
		if ShopProbe.active_tab(shop) != "looks":
			_fail("IAP %s: shop should open on Looks, got %s" % [iap, ShopProbe.active_tab(shop)])
		shop.queue_free()
		await _frames(2)
	MonetizationConfig.iap_override = -1


# --- 2 sheet ---


func _new_sheet(shop: Control) -> Control:
	var sheet := (load(SHEET) as Script).new() as Control
	sheet.set("sheet_h", 900.0)
	sheet.set("under", ShopProbe.page(shop, ShopProbe.active_tab(shop)))
	shop.call("add_sheet", sheet)
	await _frames(2)
	return sheet


func _wait_open(sheet: Control) -> bool:
	for _i in 60:
		if bool(sheet.call("is_under_hidden")):
			return true
		await _sec(0.02)
	return false


func _wait_closed(sheet: Control) -> bool:
	for _i in 60:
		if not bool(sheet.call("is_open")):
			return true
		await _sec(0.02)
	return false


func _check_sheet(shop: Control) -> void:
	var sheet := await _new_sheet(shop)
	var under := sheet.get("under") as CanvasItem
	var panel := sheet.get("panel") as Control
	if sheet.visible or bool(sheet.call("is_open")):
		_fail("new sheet should start closed")
	if sheet.z_index <= ShopProbe.tab_bar(shop).z_index:
		_fail("sheet should sit above the tab bar (z %d)" % sheet.z_index)
	_clear_sounds()
	shop.call("open_sheet", sheet, true)
	if not sheet.is_in_group("block_hub_swipe"):
		_fail("open sheet should block the hub swipe")
	if not _played("ui_open"):
		_fail("open should play ui_open")
	if not await _wait_open(sheet):
		_fail("sheet never finished opening")
		return
	if under.visible:
		_fail("screen under the sheet should be hidden (FPS rule 5)")
	if absf(panel.position.y - float(sheet.call("open_y"))) > 1.0:
		_fail("panel should rest at open_y, at %.1f" % panel.position.y)
	# Povlačenje < 160 px: nazad.
	sheet.call("simulate_drag", 100.0)
	if not under.visible:
		_fail("dragging should show the screen under again")
	await _sec(0.4)
	if not bool(sheet.call("is_open")) or absf(panel.position.y - float(sheet.call("open_y"))) > 1.0:
		_fail("short drag should snap the sheet back")
	if under.visible:
		_fail("after the snap the screen under should be hidden again")
	# Povlačenje > 160 px: zatvori.
	_clear_sounds()
	sheet.call("simulate_drag", 200.0)
	if not await _wait_closed(sheet):
		_fail("long drag should close the sheet")
	if not _played("ui_close"):
		_fail("close should play ui_close")
	if not under.visible or sheet.visible or sheet.is_in_group("block_hub_swipe"):
		_fail("closed sheet should restore the screen and leave the swipe group")
	# Esc.
	sheet.call("open", false)
	await _frames(2)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	_clear_sounds()
	root.push_input(esc)
	if not await _wait_closed(sheet):
		_fail("Esc should close the sheet")
	if not _played("ui_close") or (_am != null and _played("ui_back")):
		_fail("Esc / Back should play only the close sound")
	# X: zvuk ui_back iz dugmeta.
	sheet.call("open", false)
	await _frames(2)
	_clear_sounds()
	(sheet.get("close_button") as Node).call("_emit_clicked")
	if not await _wait_closed(sheet):
		_fail("X should close the sheet")
	if not _played("ui_back") or not _played("ui_close"):
		_fail("X should play ui_back on press and ui_close")
	# Veo.
	sheet.call("open", false)
	await _frames(2)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	sheet.call("_on_veil_input", click)
	if not await _wait_closed(sheet):
		_fail("tap on the veil should close the sheet")
	# Izlazak iz Shopa.
	sheet.call("open", false)
	await _frames(2)
	shop.call("hub_page_left")
	await _frames(2)
	if bool(sheet.call("is_open")) or not under.visible:
		_fail("leaving the Shop should close the sheet")
	sheet.queue_free()
	await _frames(2)


# --- 2b sheet i lista ispod (N-37) ---


func _check_sheet_blocks_scroll(shop: Control) -> void:
	ShopProbe.select_tab(shop, "looks", false)
	await _frames(2)
	var page := ShopProbe.page(shop, "looks")
	var scroller := page.get_node("TouchScroller")
	page.scroll_vertical = 500
	await _frames(2)
	var base := page.scroll_vertical
	if base <= 0:
		_fail("Looks list should scroll for this check (max %d)" % base)
		return
	# Providan veo (podrazumijevani): `under` = null, lista ostaje vidljiva ispod sheeta.
	var sheet := (load(SHEET) as Script).new() as Control
	sheet.set("sheet_h", 900.0)
	shop.call("add_sheet", sheet)
	await _frames(2)
	var t0 := Time.get_ticks_usec()
	sheet.call("open", false)
	print("shop_shell_smoke: sheet open() with the list walk took %d us (%d lists held)" % [
		Time.get_ticks_usec() - t0, int(sheet.call("paused_scroller_count"))])
	await _frames(2)
	if int(sheet.call("paused_scroller_count")) < 1 or scroller.is_processing_input():
		_fail("open sheet should hold the list under it (TouchScroller)")
	var view := page.get_global_rect()
	var panel := (sheet.get("panel") as Control).get_global_rect()
	var on_panel := panel.position + Vector2(panel.size.x * 0.5, panel.size.y * 0.35)
	if not view.has_point(on_panel) or not view.has_point(on_panel + Vector2(0.0, -300.0)):
		_fail("drag on the sheet is not over the list (at %s, list %s)" % [on_panel, view])
	await _finger_swipe(on_panel, on_panel + Vector2(0.0, -300.0))
	if page.scroll_vertical != base:
		_fail("drag on an open sheet scrolled the list under it (%d → %d)" % [base, page.scroll_vertical])
	# Ručka: povlačenje dolje pomjeri sheet i pokaže listu — lista ne ide s njim.
	var head := (sheet.get("head") as Control).get_global_rect().get_center()
	await _finger_swipe(head, head + Vector2(0.0, 100.0))
	if page.scroll_vertical != base:
		_fail("dragging the sheet handle moved the list under it (%d → %d)" % [base, page.scroll_vertical])
	if not bool(sheet.call("is_open")):
		sheet.call("open", false)
		await _frames(2)
	await _sec(0.4)
	# Veo: pravi tap zatvara; ostatak iste geste ne skrola listu.
	var on_veil := Vector2(on_panel.x, panel.position.y - 150.0)
	if not view.has_point(on_veil):
		_fail("veil point is not over the list (at %s, list %s)" % [on_veil, view])
	await _finger_swipe(on_veil, on_veil + Vector2(0.0, -300.0))
	if not await _wait_closed(sheet):
		_fail("real tap on the veil should close the sheet")
	if page.scroll_vertical != base:
		_fail("the gesture that closed the sheet scrolled the list (%d → %d)" % [base, page.scroll_vertical])
	if int(sheet.call("paused_scroller_count")) != 0 or not scroller.is_processing_input():
		_fail("closed sheet should give the list its scroll back")
	var on_list := Vector2(on_panel.x, view.get_center().y)
	await _finger_swipe(on_list, on_list + Vector2(0.0, -300.0))
	if page.scroll_vertical <= base:
		_fail("after the sheet closed a swipe should scroll the list again (%d → %d)" % [base, page.scroll_vertical])
	page.scroll_vertical = base
	# open() usred zatvaranja: sheet ide nazad gore, ne gubi se.
	sheet.call("open", false)
	await _frames(2)
	sheet.call("close", true)
	# Dio puta dolje (izlaz 0,28 s), da povratak stvarno animira.
	for _i in 30:
		if (sheet.get("panel") as Control).position.y > float(sheet.call("open_y")) + 20.0:
			break
		await _sec(0.01)
	if not bool(sheet.call("is_closing")) or (sheet.get("panel") as Control).position.y <= float(sheet.call("open_y")) + 20.0:
		_fail("close should be running part of the way down for this check")
	_clear_sounds()
	sheet.call("open", true)
	if bool(sheet.call("is_closing")) or not bool(sheet.call("is_open")):
		_fail("open() during close should turn the sheet back up")
	if not _played("ui_open"):
		_fail("reopen should play ui_open")
	var rest := false
	for _i in 60:
		var py := (sheet.get("panel") as Control).position.y
		if absf(py - float(sheet.call("open_y"))) < 1.0 and is_equal_approx((sheet.get("_veil") as CanvasItem).modulate.a, 1.0):
			rest = true
			break
		await _sec(0.02)
	if not rest or not sheet.is_in_group("block_hub_swipe") or scroller.is_processing_input():
		_fail("reopened sheet should rest open with the veil, swipe group and list held")
	# Obrisan dok je otvoren: lista ne smije ostati bez skrola.
	sheet.queue_free()
	await _frames(2)
	if not scroller.is_processing_input():
		_fail("a sheet freed while open must give the list its scroll back")
	page.scroll_vertical = 0
	await _frames(2)


# --- 2c brz treći tab (N-38) ---


func _check_fast_tabs(shop: Control) -> void:
	ShopProbe.select_tab(shop, "looks", false)
	await _frames(2)
	var shown := {}
	var hidden := {}
	var on_shown := func(tab: String) -> void: shown[tab] = int(shown.get(tab, 0)) + 1
	var on_hidden := func(tab: String) -> void: hidden[tab] = int(hidden.get(tab, 0)) + 1
	shop.connect("page_shown", on_shown)
	shop.connect("page_hidden", on_hidden)
	# Looks → Seasons → Boosters (treći tap usred prelaza).
	ShopProbe.select_tab(shop, "seasons", true)
	await process_frame
	ShopProbe.select_tab(shop, "boosters", true)
	await _sec(0.8)
	if hidden != {"looks": 1, "seasons": 1} or shown != {"seasons": 1, "boosters": 1}:
		_fail("fast third tab: every page that leaves gets on_hidden once (shown %s, hidden %s)" % [shown, hidden])
	_check_only_visible(shop, "boosters")
	# Nazad na stranicu koja je upravo izlazila: on_hidden pa on_shown (par ostaje tačan).
	shown.clear()
	hidden.clear()
	ShopProbe.select_tab(shop, "looks", true)
	await process_frame
	ShopProbe.select_tab(shop, "boosters", true)
	await _sec(0.8)
	if hidden != {"boosters": 1, "looks": 1} or shown != {"looks": 1, "boosters": 1}:
		_fail("back to the leaving tab: on_hidden then on_shown (shown %s, hidden %s)" % [shown, hidden])
	_check_only_visible(shop, "boosters")
	shop.disconnect("page_shown", on_shown)
	shop.disconnect("page_hidden", on_hidden)
	ShopProbe.select_tab(shop, "looks", false)
	await _frames(2)


func _check_only_visible(shop: Control, tab_id: String) -> void:
	for tab in ShopProbe.TABS:
		var page := ShopProbe.page(shop, tab)
		if page == null:
			continue
		if page.visible != (tab == tab_id):
			_fail("only %s should be visible after the fast taps (%s visible %s)" % [tab_id, tab, page.visible])
		if not is_equal_approx(page.modulate.a, 1.0):
			_fail("%s page should end at full alpha, at %.2f" % [tab, page.modulate.a])


# --- 3 toast ---


func _check_toast(shop: Control) -> void:
	var toast := shop.call("get_toast") as Control
	var home := toast.position
	toast.call("show_text", "One")
	toast.call("show_text", "Two")
	await _frames(2)
	var count := 0
	for c in shop.get_children():
		if c.get_script() == toast.get_script():
			count += 1
	if count != 1 or ShopProbe.toast_text(shop) != "Two":
		_fail("one toast at a time: %d toasts, text '%s'" % [count, ShopProbe.toast_text(shop)])
	var el := Rect2(300, 900, 240, 120)
	toast.call("show_text", "Above", el)
	await _frames(1)
	var want_y := el.position.y - 24.0 - toast.size.y
	if absf(toast.position.y - want_y) > 1.0 or absf(toast.position.x + toast.size.x * 0.5 - el.get_center().x) > 1.0:
		_fail("K4 toast above should sit 24 px over the element, at %s" % toast.position)
	toast.call("show_text", "Bottom")
	await _frames(1)
	if toast.position.distance_to(home) > 1.0:
		_fail("toast without an element should go back to its home, at %s" % toast.position)
	await _sec(2.4)
	if not ShopProbe.toast_text(shop).is_empty():
		_fail("toast should hide by itself")


# --- 4 Reduce motion ---


func _check_reduce_motion(shop: Control) -> void:
	_gs.set("reduce_motion", false)
	ShopProbe.select_tab(shop, "looks", false)
	await _frames(2)
	ShopProbe.select_tab(shop, "boosters", true)
	await _frames(1)
	var moving := ShopProbe.page(shop, "boosters").position.x
	if moving < 1.0:
		_fail("tab switch should slide without Reduce motion (x %.1f)" % moving)
	await _sec(0.5)
	_gs.set("reduce_motion", true)
	ShopProbe.select_tab(shop, "seasons", true)
	await _frames(1)
	var page := ShopProbe.page(shop, "seasons")
	if absf(page.position.x) > 0.01:
		_fail("K7: Reduce motion tab switch must not slide (x %.1f)" % page.position.x)
	await _sec(0.4)
	if not page.visible or ShopProbe.page(shop, "boosters").visible:
		_fail("Reduce motion tab switch should still swap the pages")
	var sheet := await _new_sheet(shop)
	sheet.call("open", false)
	await _frames(2)
	sheet.call("simulate_drag", 100.0)
	var panel := sheet.get("panel") as Control
	if absf(panel.position.y - float(sheet.call("open_y"))) > 0.5:
		_fail("Reduce motion: sheet should snap back at once (y %.1f)" % panel.position.y)
	if not bool(sheet.call("is_under_hidden")):
		_fail("Reduce motion: screen under should hide again at once")
	sheet.call("close", false)
	sheet.queue_free()
	_gs.set("reduce_motion", false)
	ShopProbe.select_tab(shop, "looks", false)
	await _frames(2)


# --- 5 dugme kupovine ---


func _check_buy_states(shop: Control) -> void:
	var faces: Dictionary = (load(COIN_PRICE) as Script).get_script_constant_map()
	var btn := (load(BUY) as Script).new() as Control
	btn.position = Vector2(300, 1200)
	shop.add_child(btn)
	btn.set("size_key", "M")
	var clicks := [0]
	var shorts := [0]
	btn.connect("clicked", func() -> void: clicks[0] += 1)
	btn.connect("short_tapped", func() -> void: shorts[0] += 1)
	# stanje → [lice, dodirljivo, zvuk na tap ("" = tiho), odbijeno]
	var table := {
		"coins.buy_flowers": ["BUY_FLOWERS", true, "ui_tap", false],
		"home": ["HOME", true, "ui_play", false],
		"wear": ["WEAR", true, "", false],
		"take_off": ["TAKE_OFF", true, "", false],
		"unlock": ["UNLOCK", true, "ui_tap", false],
		"na": ["NA", true, "ui_denied", true],
		"locked": ["LOCKED", true, "ui_denied", true],
		"wearing": ["WEARING", false, "", false],
		"yours": ["YOURS", false, "", false],
		"max": ["YOURS", false, "", false],
		"progress": ["PROGRESS", false, "", false],
		"done": ["DONE", false, "", false],
	}
	for state in table:
		var row: Array = table[state]
		btn.call("configure", state, "1,200", "Yours", false)
		btn.set("extra", {"flowers": "3", "done": 2, "total": 4})
		await _frames(2)
		var face := str(btn.call("coin_face"))
		if face != str(faces.get(str(row[0]), "?")):
			_fail("%s should draw the %s face, got '%s'" % [state, row[0], face])
		if bool(btn.call("is_tappable")) != bool(row[1]):
			_fail("%s tappable should be %s" % [state, row[1]])
		if not bool(row[1]):
			continue
		clicks[0] = 0
		shorts[0] = 0
		_clear_sounds()
		btn.call("_emit_clicked")
		await _frames(1)
		var sound := str(row[2])
		if not sound.is_empty() and not _played(sound):
			_fail("%s tap should play %s" % [state, sound])
		if sound.is_empty() and _played("ui_tap"):
			_fail("%s tap should stay silent (its action plays the sound)" % state)
		if bool(row[3]) and (shorts[0] != 1 or clicks[0] != 0):
			_fail("%s should be refused (short_tapped), clicks %d shorts %d" % [state, clicks[0], shorts[0]])
		if not bool(row[3]) and clicks[0] != 1:
			_fail("%s tap should emit clicked once, got %d" % [state, clicks[0]])
	# Potvrda: mint (Looks, Boosters) ili ink (stara i Seasons).
	btn.call("configure", "coins.confirm", "1,200", "Yours", false)
	if str(btn.call("coin_face")) != str(faces["CONFIRM"]):
		_fail("default confirm face should stay ink")
	btn.set("confirm_mint", true)
	if str(btn.call("coin_face")) != str(faces["CONFIRM_MINT"]):
		_fail("confirm_mint should draw the mint confirm")
	await _frames(2)
	btn.queue_free()
	await _frames(1)


# --- 6 kartica ---


func _check_card_press(shop: Control) -> void:
	var card := (load(CARD) as Script).new() as Control
	card.position = Vector2(60, 400)
	card.size = Vector2(960, 300)
	shop.add_child(card)
	await _frames(1)
	if card.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		_fail("cards are not tappable unless asked (old behaviour)")
	card.set("tappable", true)
	var taps := [0]
	card.connect("card_tapped", func() -> void: taps[0] += 1)
	var at := Vector2(480, 150)
	_touch_card(card, at, true)
	await _sec(0.2)
	if not bool(card.call("is_card_pressed")) or absf(card.scale.x - 0.97) > 0.005:
		_fail("pressed card should scale to 0.97, at %.3f" % card.scale.x)
	if taps[0] != 0:
		_fail("card must not fire on press (O2)")
	_touch_card(card, at, false)
	await _sec(0.2)
	if taps[0] != 1 or absf(card.scale.x - 1.0) > 0.005:
		_fail("release should fire once and scale back, taps %d scale %.3f" % [taps[0], card.scale.x])
	# Prst krene u skrol: pomak > TAP_SLOP poništi tap.
	_touch_card(card, at, true)
	var drag := InputEventScreenDrag.new()
	drag.position = at + Vector2(0, 60)
	drag.relative = Vector2(0, 60)
	card.call("_gui_input", drag)
	_touch_card(card, at + Vector2(0, 60), false)
	await _frames(2)
	if taps[0] != 1:
		_fail("drag past TAP_SLOP must cancel the card tap")
	card.queue_free()
	await _frames(1)


func _touch_card(card: Control, at: Vector2, pressed: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = at
	t.pressed = pressed
	card.call("_gui_input", t)


## Pravi dodir u skrol listi (O2): kartica u stranici Looks okida na puštanje; prevlačenje koje krene
## s kartice skrola listu (TouchScroller → cancel_press) i ne okida.
func _check_card_real_touch(shop: Control) -> void:
	ShopProbe.select_tab(shop, "looks", false)
	var page := ShopProbe.page(shop, "looks")
	page.scroll_vertical = 0
	var card := (load(CARD) as Script).new() as Control
	card.custom_minimum_size = Vector2(960, 300)
	card.set("tappable", true)
	var content := page.get("content") as Control
	content.add_child(card)
	content.move_child(card, 0)
	ShopProbe.refresh(shop)
	await _frames(4)
	var taps := [0]
	card.connect("card_tapped", func() -> void: taps[0] += 1)
	var at := card.get_global_rect().get_center()
	var view := page.get_global_rect()
	var bar := (ShopProbe.tab_bar(shop) as Control).get_global_rect()
	if not view.has_point(at) or at.y < bar.end.y + 40.0:
		_fail("test card is not under the finger (card %s, view %s)" % [card.get_global_rect(), view])
		card.queue_free()
		return
	_touch(at, true)
	await _frames(2)
	if taps[0] != 0:
		_fail("card in a list must not fire on touch down")
	_touch(at, false)
	await _frames(3)
	if taps[0] != 1:
		_fail("real touch tap on a card should fire once on release, got %d" % taps[0])
	var before := page.scroll_vertical
	_touch(at, true)
	await process_frame
	await _drag(at, at + Vector2(0.0, -300.0))
	_touch(at + Vector2(0.0, -300.0), false)
	await _sec(1.0)
	if taps[0] != 1:
		_fail("swipe that starts on a card must scroll, not tap (%d taps)" % taps[0])
	if page.scroll_vertical <= before:
		_fail("swipe on a card should scroll the list (%d → %d)" % [before, page.scroll_vertical])
	if bool(card.call("is_card_pressed")) or absf(card.scale.x - 1.0) > 0.005:
		_fail("cancelled card should be back at scale 1")
	page.scroll_vertical = 0
	card.queue_free()
	await _frames(2)


# --- 7 pravi dodir na dugme kupovine (N-39) ---


func _check_buy_real_touch(shop: Control) -> void:
	ShopProbe.select_tab(shop, "looks", false)
	var page := ShopProbe.page(shop, "looks")
	page.scroll_vertical = 0
	var card := (load(CARD) as Script).new() as Control
	card.set("tappable", true)
	# Dugme prije ulaska u stablo: HubPressable u _ready vidi da je u listi (tap na puštanje).
	var buy := card.call("_make_buy", "M") as Control
	card.call("set_card_height", 280.0)
	var content := page.get("content") as Control
	content.add_child(card)
	content.move_child(card, 0)
	var states: Dictionary = (load(SHOP_V2) as Script).get_script_constant_map()
	buy.call("configure", str(states["COINS_BUY"]), "100", "Yours", false)
	ShopProbe.refresh(shop)
	await _frames(4)
	var clicks := [0]
	var taps := [0]
	buy.connect("clicked", func() -> void: clicks[0] += 1)
	card.connect("card_tapped", func() -> void: taps[0] += 1)
	var at := buy.get_global_rect().get_center()
	var view := page.get_global_rect()
	var bar := (ShopProbe.tab_bar(shop) as Control).get_global_rect()
	if not view.has_point(at) or at.y < bar.end.y + 40.0:
		_fail("test buy button is not under the finger (button %s, view %s)" % [buy.get_global_rect(), view])
		card.queue_free()
		return
	_finger(at, true)
	await _frames(2)
	if clicks[0] != 0:
		_fail("buy button in a list must not fire on touch down")
	_finger(at, false)
	await _frames(3)
	if clicks[0] != 1:
		_fail("real tap on the buy button should click it once on release, got %d" % clicks[0])
	if taps[0] != 0:
		_fail("a tap on the buy button must not also tap the card")
	var before := page.scroll_vertical
	await _finger_swipe(at, at + Vector2(0.0, -300.0))
	if clicks[0] != 1 or taps[0] != 0:
		_fail("swipe that starts on the buy button must scroll, not click (%d clicks, %d taps)" % [clicks[0], taps[0]])
	if page.scroll_vertical <= before:
		_fail("swipe on the buy button should scroll the list (%d → %d)" % [before, page.scroll_vertical])
	page.scroll_vertical = 0
	card.queue_free()
	await _frames(2)


## Prst kao na telefonu (emulate_mouse_from_touch): emulirani miš stigne prije dodira.
func _finger(pos: Vector2, pressed: bool) -> void:
	var mb := InputEventMouseButton.new()
	mb.device = InputEvent.DEVICE_ID_EMULATION
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = pressed
	mb.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	mb.position = pos
	mb.global_position = pos
	root.push_input(mb, true)
	_touch(pos, pressed)


func _finger_swipe(from: Vector2, to: Vector2, steps: int = 8) -> void:
	_finger(from, true)
	await process_frame
	var prev := from
	for i in range(1, steps + 1):
		var p := from.lerp(to, float(i) / float(steps))
		var mm := InputEventMouseMotion.new()
		mm.device = InputEvent.DEVICE_ID_EMULATION
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		mm.position = p
		mm.global_position = p
		mm.relative = p - prev
		root.push_input(mm, true)
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = p
		ev.relative = p - prev
		ev.velocity = (p - prev) * 60.0
		root.push_input(ev, true)
		prev = p
		await process_frame
	_finger(to, false)
	await _sec(0.5)


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _drag(from: Vector2, to: Vector2, steps: int = 8) -> void:
	var prev := from
	for i in range(1, steps + 1):
		var p := from.lerp(to, float(i) / float(steps))
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = p
		ev.relative = p - prev
		ev.velocity = (p - prev) * 60.0
		root.push_input(ev, true)
		prev = p
		await process_frame

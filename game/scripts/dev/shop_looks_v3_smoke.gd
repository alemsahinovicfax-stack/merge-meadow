extends SceneTree

## U2-a · Shop › Looks v3 (plan-ugradnje § 6.5, spec design/ui-redesign/shop-looks/spec.md) — PRAVI
## InputEventScreenTouch kroz viewport gdje god igrač tapa:
##  1. raspored: traka (Pip · Meadow · Trail, bez Albuma), Album sekcija sagrađena a skrivena, 21
##     CosmeticCard_ + PremiumCard_pip_knight, mreža 2 kolone (502 široko, isti red = isti y), sve
##     kartice iste visine, Spotlight za najnovije nekupljene (Trail, 6) — bez odbrojavanja;
##  2. traka se zalijepi ispod tende i prati sekcije (scroll-spy); tap na pilulu skoči na sekciju;
##  3. filter: „Yours" bez ijedne stvari → „Nothing here yet" u svakoj sekciji + zlatno dugme; tap van
##     menija ga zatvori bez promjene; „All looks" vrati sve;
##  4. tap na karticu skina otvori pop-up (`ui_open`); bina se pripremi (Pip, slojevi, ≤ 24 dijela);
##     tap na Pipa = potpis + `pip_pop`, bez kupovine; tap na tlo = hod pa pozdrav;
##  5. ‹ › na skinu: druga stavka iste sekcije, čuje se samo `wear`;
##  6. kupovina u pop-upu (dva tapa, mint potvrda): coini −, skin kupljen, Pip nosi ono što je nosio i
##     dugme kaže „Wear" (spec § 3); Wear → „✓ Wearing" + „Take off" (`wear`, toast, F3: save odgođen,
##     ne u frejmu tapa); Take off → Classic Pip (toast), `wear`;
##  7. premalo coina u pop-upu: oblačić „Need N more coins" iznad dugmeta pop-upa, ništa se ne troši;
##  8. Meadow u pop-upu: pregled umjesto bine, ‹ › = `ui_swipe`; X zatvara (`ui_close`), bina parkirana;
##  9. Reduce motion: skok na sekciju odmah, bina ulazi bez pomaka, hod bez odskoka.
## Pokretanje: godot --headless --path game -s res://scripts/dev/shop_looks_v3_smoke.gd

const START_COINS := 12500

var _backup := ""
var _failed := false
var _gs: Node
var _shop: Node
var _looks: Node
var _page: ScrollContainer


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("shop_looks_v3_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _tap(pos: Vector2) -> void:
	_touch(pos, true)
	await _frames(2)
	_touch(pos, false)
	await _frames(3)


## Put kao na telefonu: dodir kroz Input (Godot doda emulirani klik mišem — pregled sluša miš).
func _phone_tap(pos: Vector2) -> void:
	var p := root.get_final_transform() * pos
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.position = p
	down.pressed = true
	Input.parse_input_event(down)
	await _frames(2)
	var up := down.duplicate() as InputEventScreenTouch
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(3)


func _heard(sound_id: String) -> bool:
	var am := root.get_node_or_null("AudioManager")
	return am != null and (am.get("recent") as Array).has(sound_id)


func _clear_heard() -> void:
	var am := root.get_node_or_null("AudioManager")
	if am != null:
		(am.get("recent") as Array).clear()


func _reset_looks(owned: Dictionary, equipped: Dictionary) -> void:
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", owned)
	cos.set("equipped", equipped)
	cos.set("looks_seen", CosmeticCatalog.catalog_version())
	_gs.set("wallet_coins", START_COINS)
	_gs.set("tutorial_complete", true)


func _open_shop() -> void:
	change_scene_to_file("res://scenes/ui/shop_screen.tscn")
	await _frames(30)
	_shop = current_scene
	_shop.call("select_tab", "looks", false)
	await _frames(10)
	_looks = _shop.call("_page", "looks") as Node
	_page = _shop.call("page_node", "looks") as ScrollContainer


## Kartica (ili bilo šta na stranici) cijela u prozoru stranice, ispod zalijepljene trake.
func _scroll_to(c: Control) -> void:
	var box := _page.get_child(0) as Control
	_page.scroll_vertical = int(maxf(0.0, c.get_global_rect().position.y - box.get_global_rect().position.y - 420.0))
	await _frames(4)


func _card(id: String) -> Control:
	return _looks.call("get_card", id) as Control


func _sheet() -> Node:
	return _looks.call("get_sheet") as Node


func _run() -> void:
	_gs = root.get_node("GameState")
	await process_frame
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	ProjectSettings.set_setting("input_devices/pointing/emulate_mouse_from_touch", true)
	_reset_looks({}, {})
	await _open_shop()
	await _check_layout()
	await _check_rail()
	await _check_filter()
	await _check_sheet_skin()
	await _check_buy_wear()
	await _check_short()
	await _check_meadow_and_close()
	await _check_reduce_motion()
	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("shop_looks_v3_smoke OK")
	quit(0)


# 1 ─────────────────────────────────────────────────────────────────────────


func _check_layout() -> void:
	var rail := _looks.call("get_rail") as Control
	if rail == null:
		_fail("Looks has no section rail")
		return
	for slot in ["pip_skin", "meadow_bg", "trail"]:
		if rail.call("get_pill", slot) == null:
			_fail("rail is missing the %s pill" % slot)
	if rail.call("get_pill", "journal_frame") != null:
		_fail("Album must not have a pill (comes after the Journal)")
	var album := _shop.find_child("LooksSlot_journal_frame", true, false) as Control
	if album == null or album.visible:
		_fail("Album section should be built but hidden")
	if _shop.find_children("CosmeticCard_*", "", true, false).size() != 21:
		_fail("expected 21 coin cards, got %d" % _shop.find_children("CosmeticCard_*", "", true, false).size())
	if _shop.find_child("PremiumCard_pip_knight", true, false) == null:
		_fail("Sir Pip card missing")
	var a := _card("pip_blossom")
	var b := _card("pip_sky")
	if a == null or b == null:
		_fail("Pip cards missing")
		return
	if absf(a.size.x - UiShopLooks.CARD_W) > 1.0:
		_fail("card width %.0f, expected %.0f" % [a.size.x, UiShopLooks.CARD_W])
	if absf(a.global_position.y - b.global_position.y) > 1.0 or absf(absf(b.global_position.x - a.global_position.x) - (UiShopLooks.CARD_W + UiShopLooks.GRID_GAP_X)) > 1.0:
		_fail("first two Pip cards should share a row 530 apart (a %s, b %s)" % [a.global_position, b.global_position])
	for c in _shop.find_children("CosmeticCard_*", "", true, false):
		if absf((c as Control).get("card_h") - UiShopLooks.CARD_H) > 0.5:
			_fail("%s height %.1f differs" % [c.name, float((c as Control).get("card_h"))])
	var tag := _card("pip_knight").find_child("PremiumTag", true, false)
	if tag == null or str(tag.get("size_key")) != "L":
		_fail("Sir Pip needs the Special tag (L)")
	var spot := _looks.call("get_spotlight") as Control
	if spot == null or not spot.visible:
		_fail("Spotlight should show the newest unowned looks")
	else:
		var items: Array = spot.get("items")
		if items.size() != 6 or CosmeticCatalog.get_slot(str(items[0])) != "trail":
			_fail("Spotlight should show the 6 Trail looks, got %s" % str(items))
	# Kartica: tap na dugme ne otvara pop-up (dugme ima svoje), tap na izlog otvara.
	if str(a.call("get_state")) != UiShopV2.COINS_BUY:
		_fail("Blossom with %d coins should be coins.buy, got %s" % [START_COINS, str(a.call("get_state"))])


# 2 ─────────────────────────────────────────────────────────────────────────


func _check_rail() -> void:
	var rail := _looks.call("get_rail") as Control
	var meadow := _looks.call("section", "meadow_bg") as Control
	_page.scroll_vertical = 0
	await _frames(4)
	if bool(rail.call("is_stuck")):
		_fail("rail should not be stuck at the top of Looks")
	# Sekcija Meadow ispod trake → traka zalijepljena, aktivna pilula Meadow.
	var box := _page.get_child(0) as Control
	_page.scroll_vertical = int(meadow.get_global_rect().position.y - box.get_global_rect().position.y - 300.0)
	await _frames(4)
	var want_y := _page.get_global_rect().position.y + UiShopLooks.RAIL_STICK_Y
	if not bool(rail.call("is_stuck")) or absf(rail.get_global_rect().position.y - want_y) > 3.0:
		_fail("rail should stick at %.0f, is at %.0f (stuck %s)" % [want_y, rail.get_global_rect().position.y, str(rail.call("is_stuck"))])
	if str(rail.call("active_slot")) != "meadow_bg":
		_fail("scroll-spy should pick Meadow, got %s" % str(rail.call("active_slot")))
	# Tap na pilulu Trail (pravi dodir) → zaglavlje Trail odmah ispod trake.
	_clear_heard()
	var pill := rail.call("get_pill", "trail") as Control
	await _tap(pill.get_global_rect().get_center())
	await _wait(UiShopLooks.T_JUMP + 0.25)
	var trail := _looks.call("slot_header", "trail") as Control
	var under := _page.get_global_rect().position.y + UiShopLooks.RAIL_STICK_Y + UiShopLooks.RAIL_ROW_H
	var top := trail.get_global_rect().position.y
	if top < under - 4.0 or top > under + 60.0:
		_fail("Trail header should land under the rail (%.0f), is at %.0f" % [under, top])
	if str(rail.call("active_slot")) != "trail":
		_fail("Trail pill should be active after the jump")
	if not _heard("ui_tap"):
		_fail("pill tap should play ui_tap")


# 3 ─────────────────────────────────────────────────────────────────────────


func _check_filter() -> void:
	var rail := _looks.call("get_rail") as Control
	var menu := _looks.call("get_filter_menu") as Control
	var btn := rail.call("get_filter_button") as Control
	await _tap(btn.get_global_rect().get_center())
	if not bool(menu.call("is_open")):
		_fail("Filter button should open the menu")
		return
	# Tap van menija: zatvori bez promjene.
	await _tap(Vector2(120, _page.get_global_rect().end.y - 200.0))
	if bool(menu.call("is_open")) or int(_looks.call("get_filter")) != 0:
		_fail("tap outside should close the menu without a change")
	await _tap(btn.get_global_rect().get_center())
	var yours := menu.call("get_option", 2) as Control
	await _tap(yours.get_global_rect().get_center())
	if int(_looks.call("get_filter")) != 2:
		_fail("Yours option should set the filter, got %d" % int(_looks.call("get_filter")))
	if not bool(rail.call("is_filter_on")):
		_fail("Filter button should turn gold while a filter is on")
	for slot in ["pip_skin", "meadow_bg", "trail"]:
		var g := _looks.call("section", slot) as Control
		var empty := g.get_node("NothingHere") as Control
		if not empty.visible:
			_fail("%s: 'Nothing here yet' should show with nothing owned" % slot)
	if _card("pip_blossom").visible:
		_fail("unowned card should hide under Yours")
	await _tap(btn.get_global_rect().get_center())
	await _tap((menu.call("get_option", 0) as Control).get_global_rect().get_center())
	if int(_looks.call("get_filter")) != 0 or not _card("pip_blossom").visible or bool(rail.call("is_filter_on")):
		_fail("All looks should bring every card back")


# 4–5 ───────────────────────────────────────────────────────────────────────


func _check_sheet_skin() -> void:
	var frost := _card("pip_frost")
	await _scroll_to(frost)
	_clear_heard()
	var win := frost.get("window") as Control
	await _tap(win.get_global_rect().get_center())
	var sheet := _sheet()
	if sheet == null or not bool(sheet.call("is_open")):
		_fail("tap on a skin card should open its pop-up")
		return
	if str(sheet.get("item_id")) != "pip_frost":
		_fail("pop-up should show Frost, shows %s" % str(sheet.get("item_id")))
	if not _heard("ui_open"):
		_fail("pop-up should open with ui_open")
	if int(_gs.get("wallet_coins")) != START_COINS:
		_fail("opening a pop-up must not spend")
	var stage := sheet.get("stage") as Node
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 6000 and not bool(stage.call("is_prepared", "frost")):
		await process_frame
	if not bool(stage.call("is_prepared", "frost")):
		_fail("Frost stage did not get ready in 6 s")
		return
	await _wait(0.8)
	var actor := stage.get("actor") as Node
	if actor == null or not bool((actor as CanvasItem).visible) or str(actor.get("skin")) != "frost":
		_fail("stage Pip should be visible in the Frost skin")
		return
	if not bool(stage.call("has_layers")):
		_fail("Frost stage should have its baked back / front layers")
	var parts := int(stage.call("part_count"))
	if parts > PartMotion.CARD_MAX_PARTS:
		_fail("stage has %d moving parts (cap %d)" % [parts, PartMotion.CARD_MAX_PARTS])
	_clear_heard()
	var to_global := (stage as Control).get_global_transform_with_canvas()
	await _tap(to_global * (stage.call("pip_point") as Vector2))
	if not bool(actor.call("is_playing", "sig_frost")):
		_fail("tap on the stage Pip should play sig_frost")
	if not _heard("pip_pop"):
		_fail("tap on the stage Pip should play pip_pop")
	if int(_gs.get("wallet_coins")) != START_COINS or bool(_gs.call("owns_cosmetic", "pip_frost")):
		_fail("tap on the stage must not buy")
	await _wait(1.8)
	var x0 := float(stage.call("pip_art_x"))
	await _tap(to_global * (stage.call("ground_point", 700.0) as Vector2))
	if not bool(stage.call("is_walking")):
		_fail("tap on the ground should make Pip walk")
	await _wait(2.2)
	if bool(stage.call("is_walking")) or absf(float(stage.call("pip_art_x")) - 700.0) > 2.0:
		_fail("Pip should arrive at x 700 (from %.0f), is at %.0f" % [x0, float(stage.call("pip_art_x"))])
	# ‹ ›: samo `wear`.
	_clear_heard()
	var nxt := sheet.get("next_button") as Control
	var list: Array = sheet.get("items")
	var want := str(list[(list.find("pip_frost") + 1) % list.size()])
	await _tap(nxt.get_global_rect().get_center())
	if str(sheet.get("item_id")) != want:
		_fail("› should show %s, shows %s" % [want, str(sheet.get("item_id"))])
	if not _heard("wear") or _heard("ui_tap") or _heard("ui_swipe"):
		_fail("› on a skin should play only wear, heard %s" % str(root.get_node("AudioManager").get("recent")))
	var prev := sheet.get("prev_button") as Control
	await _tap(prev.get_global_rect().get_center())
	if str(sheet.get("item_id")) != "pip_frost":
		_fail("‹ should go back to Frost")
	await _wait(0.6)


# 6 ─────────────────────────────────────────────────────────────────────────


func _check_buy_wear() -> void:
	var sheet := _sheet()
	var holder := sheet.get("holder") as Node
	var buy := holder.call("get_buy_button") as Control
	if str(sheet.call("get_state")) != UiShopV2.COINS_BUY:
		_fail("pop-up Frost should be coins.buy, got %s" % str(sheet.call("get_state")))
	await _tap(buy.get_global_rect().get_center())
	if str(sheet.call("get_state")) != UiShopV2.COINS_CONFIRM or not bool(buy.get("confirm_mint")):
		_fail("first tap should arm the mint confirm, got %s" % str(sheet.call("get_state")))
	_clear_heard()
	await _tap(buy.get_global_rect().get_center())
	await _frames(4)
	var price := CosmeticCatalog.get_coin_cost("pip_frost")
	if int(_gs.get("wallet_coins")) != START_COINS - price:
		_fail("wallet %d, expected %d" % [int(_gs.get("wallet_coins")), START_COINS - price])
	if not str(_gs.call("get_equipped_cosmetic", "pip_skin")).is_empty():
		_fail("buying must not change what Pip wears (spec: Wear after purchase)")
	if not _heard("coins_spend"):
		_fail("purchase should play coins_spend")
	await _wait(UiCoinPrice.T_BUYING + 0.2)
	if str(sheet.call("get_state")) != UiShopV2.WEAR_STATE:
		_fail("pop-up should offer Wear after purchase, got %s" % str(sheet.call("get_state")))
	# Wear: F3 — apply_wardrobe odgodi save (0,5 s), ne piše ga u frejmu tapa.
	_gs.call("flush_save_soon")
	_clear_heard()
	await _tap(buy.get_global_rect().get_center())
	if str(_gs.call("get_equipped_cosmetic", "pip_skin")) != "pip_frost":
		_fail("Wear should put Frost on")
	if not bool(_gs.get("_save_soon_pending")):
		_fail("Wear should save through apply_wardrobe (deferred, F3)")
	if not _heard("wear"):
		_fail("Wear should play wear")
	if not str(_shop.call("get_toast_text")).contains("Frost"):
		_fail("Wear toast should name Frost, got '%s'" % str(_shop.call("get_toast_text")))
	_gs.call("flush_save_soon")
	await _frames(3)
	if str(sheet.call("get_state")) != UiShopV2.WEARING_STATE:
		_fail("pop-up should say Wearing, got %s" % str(sheet.call("get_state")))
	var take := holder.call("get_take_off_button") as Control
	if take == null or not take.visible:
		_fail("Wearing needs a Take off button")
		return
	if str(_card("pip_frost").call("get_state")) != UiShopV2.WEARING_STATE:
		_fail("Frost card should say Wearing too")
	_clear_heard()
	await _tap(take.get_global_rect().get_center())
	await _frames(3)
	if not str(_gs.call("get_equipped_cosmetic", "pip_skin")).is_empty():
		_fail("Take off should put Classic Pip back")
	if not _heard("wear"):
		_fail("Take off should play wear")
	if not str(_shop.call("get_toast_text")).contains("Classic Pip"):
		_fail("Take off toast should name Classic Pip, got '%s'" % str(_shop.call("get_toast_text")))
	if str(sheet.call("get_state")) != UiShopV2.WEAR_STATE:
		_fail("after Take off the pop-up should offer Wear, got %s" % str(sheet.call("get_state")))
	if take.visible:
		_fail("Take off should hide once Pip is back in Classic")
	_gs.call("flush_save_soon")
	await _frames(3)


# 7 ─────────────────────────────────────────────────────────────────────────


func _check_short() -> void:
	var sheet := _sheet()
	_gs.set("wallet_coins", 100)
	_shop.call("refresh_shop")
	await _frames(2)
	var list: Array[String] = []
	list.assign(_looks.call("section_list", "pip_skin"))
	sheet.call("show_item", "pip_gardener", list, 1)
	await _frames(3)
	if str(sheet.call("get_state")) != UiShopV2.COINS_SHORT_STATE:
		_fail("Gardener with 100 coins should be coins.short, got %s" % str(sheet.call("get_state")))
	var buy := (sheet.get("holder") as Node).call("get_buy_button") as Control
	await _tap(buy.get_global_rect().get_center())
	await _frames(4)
	var need := str(_shop.call("get_need_text"))
	var short_by := CosmeticCatalog.get_coin_cost("pip_gardener") - 100
	if not need.contains(UiChrome.format_count(short_by)):
		_fail("need bubble should say %d more coins, got '%s'" % [short_by, need])
	if int(_gs.get("wallet_coins")) != 100:
		_fail("short tap must not spend")
	_gs.set("wallet_coins", START_COINS)
	_shop.call("refresh_shop")
	await _frames(2)


# 8 ─────────────────────────────────────────────────────────────────────────


func _check_meadow_and_close() -> void:
	var sheet := _sheet()
	var list: Array[String] = []
	list.assign(_looks.call("section_list", "meadow_bg"))
	sheet.call("show_item", "meadow_moon", list, 0)
	await _frames(4)
	var stage := sheet.get("stage") as CanvasItem
	var preview := sheet.get("preview") as CanvasItem
	if stage.visible or preview == null or not preview.visible:
		_fail("Meadow pop-up should show the run preview, not the skin stage")
	_clear_heard()
	await _tap((sheet.get("next_button") as Control).get_global_rect().get_center())
	if not _heard("ui_swipe") or _heard("wear"):
		_fail("› on Meadow should play ui_swipe only")
	_clear_heard()
	var x := sheet.get("close_button") as Control
	await _tap(x.get_global_rect().get_center())
	await _wait(0.5)
	if bool(sheet.call("is_open")):
		_fail("X should close the pop-up")
	if not _heard("ui_close"):
		_fail("closing should play ui_close")
	if LookStagePip.cached_skins().size() > 2:
		_fail("stage cache should keep at most 2 skins after close, has %s" % str(LookStagePip.cached_skins()))


# 9 ─────────────────────────────────────────────────────────────────────────


func _check_reduce_motion() -> void:
	_gs.set("reduce_motion", true)
	_page.scroll_vertical = 0
	await _frames(3)
	_looks.call("jump_to_section", "trail")
	var trail := _looks.call("slot_header", "trail") as Control
	var under := _page.get_global_rect().position.y + UiShopLooks.RAIL_STICK_Y + UiShopLooks.RAIL_ROW_H
	await _frames(2)
	if absf(trail.get_global_rect().position.y - under) > 60.0:
		_fail("Reduce motion: the jump should land at once")
	var frost := _card("pip_frost")
	await _scroll_to(frost)
	await _tap((frost.get("window") as Control).get_global_rect().get_center())
	var sheet := _sheet()
	var stage := sheet.get("stage") as Control
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4000 and not bool(stage.call("is_prepared", "frost")):
		await process_frame
	await _frames(2)
	if absf(stage.position.x) > 0.5:
		_fail("Reduce motion: stage should enter without sliding (x %.1f)" % stage.position.x)
	await _wait(0.8)
	var to_global := stage.get_global_transform_with_canvas()
	await _tap(to_global * (stage.call("ground_point", 260.0) as Vector2))
	var actor := stage.get("actor") as Node
	if bool(stage.call("is_walking")) and str(actor.get("loop_id")) == "hop":
		_fail("Reduce motion: Pip should slide without the hop loop")
	if not bool((stage.get("_fx_pm") as Node).call("is_still")) and (stage.get("_fx_pm") as CanvasItem).visible:
		_fail("Reduce motion: stage parts should stand still")
	sheet.call("close", false)
	await _frames(3)

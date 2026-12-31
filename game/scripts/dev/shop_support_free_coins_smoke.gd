extends SceneTree

## U3a · Free coins (J2) u Supportu (odluka koordinatora 31. 12.; spec shop-boosters § 3: Free → Store).
##  1. Prekidač isključen: Support nema red ni naslov „Free" (prvi je „Store", bez praznog mjesta),
##     u cijelom Shopu nema reda, ponuda se ne bilježi.
##  2. Prekidač uključen: u cijelom Shopu tačno JEDAN red, na stranici vlasnika iz ugovora
##     (UiShopV2.FREE_COINS_PAGE, review N-52 — ne po imenu funkcije Looksa). Do U2 vlasnik je Looks;
##     nema dva reda ni dvije nagrade za jednu reklamu.
##  3. Red u Supportu (dok vlasnik nije Support, prisilno: test sam ukloni red iz Looksa, kao U2): „Free" → red →
##     „Store"; ponuda `ad_offer` / free_coins jednom kad se Support prikaže; pravi prst → stub
##     reklama → +N jednom; „No ad · Retry" pa nazad; dnevni limit → „done", četvrti tap ne daje ništa.
##   godot --headless --audio-driver Dummy --path game -s res://scripts/dev/shop_support_free_coins_smoke.gd

const SHOP := "res://scenes/ui/shop_screen.tscn"
const SUPPORT := "res://scripts/ui/shop/shop_page_support.gd"
const ROW_SCRIPT := "res://scripts/ui/shop_free_coins_row.gd"
const SHOP_V2 := "res://scripts/visual/ui_shop_v2.gd"
const STUB_AD_SEC := 1.7

var _backup := ""
var _failed := false
var _gs: Node
var _ads: Node
var _offers := 0


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("shop_support_free_coins_smoke: %s" % msg)
	print("shop_support_free_coins_smoke FAIL: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _tap(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	_touch(at, true)
	await _frames(2)
	_touch(at, false)
	await _frames(3)


func _spots() -> Object:
	return _gs.get("rewarded_spots")


func _on_note(kind: String, data: Dictionary) -> void:
	if kind == "ad_offer" and str(data.get("p", "")) == "free_coins":
		_offers += 1


func _open_shop(tab: String) -> Node:
	change_scene_to_file(SHOP)
	await _frames(30)
	var shop: Node = current_scene
	shop.call("select_tab", tab, false)
	await _frames(10)
	return shop


func _rows(shop: Node) -> Array[Control]:
	var out: Array[Control] = []
	for n in shop.find_children("*", "", true, false):
		var s := n.get_script() as Script
		if s != null and s.resource_path == ROW_SCRIPT:
			out.append(n as Control)
	return out


func _support(shop: Node) -> Node:
	return shop.call("get_page", "support") as Node


func _content_names(page: Node) -> Array[String]:
	var out: Array[String] = []
	var box := page.get("content") as Node
	for c in box.get_children():
		if (c as CanvasItem).visible:
			out.append(str(c.name))
	return out


## Vlasnik reda iz ugovora (UiShopV2.FREE_COINS_PAGE, N-52); smoke klase čita kroz load().
func _owner() -> String:
	return str((load(SHOP_V2) as Script).get_script_constant_map().get("FREE_COINS_PAGE", ""))


func _run() -> void:
	_gs = root.get_node("GameState")
	_ads = root.get_node("AdManager")
	if not bool(_ads.call("is_stub_mode")):
		_fail("smoke needs the desktop stub (no real ads)")
		return _finish()
	_gs.set("tutorial_complete", true)
	_gs.connect("analytics_note", _on_note)
	_spots().call("load_config")
	_spots().set("free_day", "")
	_spots().set("free_count", 0)
	await _check_off()
	await _check_one_row()
	await _check_in_support()
	_finish()


# --- 1 ---


func _check_off() -> void:
	_spots().call("set_switches", false, false)
	_offers = 0
	var shop := await _open_shop("support")
	var page := _support(shop)
	if not _rows(shop).is_empty():
		_fail("switch off: no Free coins row anywhere in the Shop")
	if page.call("get_free_coins_row") != null or bool(page.call("is_free_section_visible")):
		_fail("switch off: Support must not build the Free section")
	var names := _content_names(page)
	if names.is_empty() or names[0] != "Section_store":
		_fail("switch off: Store must be the first thing in Support (no gap), got %s" % str(names))
	if _offers != 0:
		_fail("switch off: no ad offer may be noted (%d)" % _offers)


# --- 2 ---


func _check_one_row() -> void:
	_spots().call("set_switches", true, false)
	var shop := await _open_shop("support")
	var rows := _rows(shop)
	if rows.size() != 1:
		_fail("switch on: exactly one Free coins row in the Shop, got %d" % rows.size())
	var owner := _owner()
	var owner_page := shop.call("get_page", owner) as Node
	if owner_page == null:
		_fail("FREE_COINS_PAGE '%s' is not a Shop tab" % owner)
	elif rows.size() == 1 and not owner_page.is_ancestor_of(rows[0]):
		_fail("the Free coins row must be on its owner page '%s'" % owner)
	var in_support := _support(shop).call("get_free_coins_row") != null
	if in_support != (owner == "support"):
		_fail("Support builds the row only when it is the owner (owner '%s', in Support %s)" % [owner, in_support])
	print("shop_support_free_coins_smoke: row owner = %s (%s)" % [owner, "before U2" if owner == "looks" else "after U2"])


# --- 3 ---


func _check_in_support() -> void:
	_spots().call("set_switches", true, false)
	_spots().set("free_day", "")
	_spots().set("free_count", 0)
	(load(SUPPORT) as Script).call("force_free_row_for_test", true)
	var shop := await _open_shop("looks")
	# Prije U2: ukloni red iz Looksa kao da ga U2 izbacio (odspoji reklame, bez reda).
	var looks := shop.call("get_page", "looks") as Node
	if _owner() != "support" and looks.has_method("get_free_coins_row"):
		var lrow := looks.call("get_free_coins_row") as Node
		if lrow != null:
			looks.call("_exit_tree")
			looks.set("_free_coins_row", null)
			lrow.queue_free()
			await _frames(2)
	(load(SUPPORT) as Script).call("force_free_row_for_test", false)
	var page := _support(shop)
	var row := page.call("get_free_coins_row") as Control
	if row == null:
		_fail("Support should build the Free coins row")
		return
	if _rows(shop).size() != 1:
		_fail("after the U2 move there must be exactly one row (got %d)" % _rows(shop).size())
	var names := _content_names(page)
	if names.size() < 3 or names[0] != "Section_free" or names[1] != str(row.name) or names[2] != "Section_store":
		_fail("Support order should be Free › row › Store, got %s" % str(names))
	# Ponuda: jednom kad se Support prikaže (ne na Looksu, ne dvaput u istoj posjeti).
	_offers = 0
	await _frames(4)
	if _offers != 0:
		_fail("offer noted before Support was shown (%d)" % _offers)
	shop.call("select_tab", "support", false)
	await _frames(6)
	if _offers != 1:
		_fail("offer should be noted once when Support is shown (got %d)" % _offers)
	shop.call("select_tab", "looks", false)
	await _frames(3)
	shop.call("select_tab", "support", false)
	await _frames(6)
	if _offers != 1:
		_fail("offer should be noted once per visit (got %d)" % _offers)
	var page_rect := (shop.call("page_node", "support") as Control).get_global_rect()
	if not page_rect.encloses(row.get_global_rect()):
		_fail("row is not on screen at the top of Support (%s in %s)" % [row.get_global_rect(), page_rect])
	# Reklama nije stigla → „No ad · Retry", stigla → nazad.
	_ads.emit_signal("rewarded_failed", "free_coins", "no_fill")
	await _frames(2)
	if str(row.get("state")) != "none":
		_fail("no ad: row state should be none, got %s" % str(row.get("state")))
	_ads.emit_signal("rewarded_ready")
	await _frames(2)
	if str(row.get("state")) != "ready":
		_fail("ad arrived: row state should be ready, got %s" % str(row.get("state")))
	# Pravi prst: +N jednom po reklami, do dnevnog limita.
	var amount := int(_gs.call("free_coins_amount"))
	var daily := int(_gs.call("free_coins_daily"))
	var wallet := int(_gs.get("wallet_coins"))
	for i in daily:
		await _tap(row)
		if str(row.get("state")) != "loading":
			_fail("tap %d: row should wait for the ad (state %s)" % [i + 1, str(row.get("state"))])
		await create_timer(STUB_AD_SEC).timeout
		await _frames(2)
		if int(_gs.get("wallet_coins")) != wallet + amount * (i + 1):
			_fail("after %d ads wallet should be +%d (got +%d)" % [i + 1, amount * (i + 1), int(_gs.get("wallet_coins")) - wallet])
	if str(row.get("state")) != "done":
		_fail("daily limit: row should be done, got %s" % str(row.get("state")))
	await _tap(row)
	await create_timer(STUB_AD_SEC).timeout
	if int(_gs.get("wallet_coins")) != wallet + amount * daily:
		_fail("a tap after the limit must give nothing")


func _finish() -> void:
	(load(SUPPORT) as Script).call("force_free_row_for_test", false)
	_spots().call("load_config")
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("shop_support_free_coins_smoke FAILED")
		quit(1)
		return
	print("shop_support_free_coins_smoke OK")
	quit(0)

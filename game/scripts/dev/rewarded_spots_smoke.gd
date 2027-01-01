extends SceneTree

## Build 24 (J2, docs/06-production/build-24/rewarded-mjesta.md): dva nova rewarded mjesta s
## lažnom reklamom (desktop stub AdManagera: 1,2 s „reklame" pa nagrada) i PRAVIM dodirom
## (InputEventScreenTouch kroz viewport, ne signal):
##   1. prekidač isključen (kao u data fajlu): Shop nema reda „Free coins", sanduk nema „×2";
##   2. uključen: red je u Supportu (U3a; Looks ga nema od U2-a — dok U3a nije spojen, provjere reda
##      se preskaču), tekstovi staju; „No ad · Retry" kad reklama ne stigne i nazad
##      kad stigne; 3 tapa prstom → +120 i „3 → 0 / 3 today", pa „Come back tomorrow" (4. tap ništa);
##   3. sanduk Level Patha: tap prstom na „×2 coins" → coini ×2, cvijeće ×1; reklama nije stigla →
##      „No ad · Retry", tap na Claim radi kao prije.
## Pokretanje: godot --headless --path game -s res://scripts/dev/rewarded_spots_smoke.gd
## Skripte koje (preko zavisnosti) zovu autoload po imenu učitavaju se tek u _run (katalog #108).

const SHOP := "res://scenes/ui/shop_screen.tscn"
const SID := "country_bloom"
const STUB_AD_SEC := 1.7

var _backup := ""
var _failed := false
var _gs: Node
var _ads: Node
var _shop_k: Dictionary = {}
var _kit_k: Dictionary = {}
var _rewards: Dictionary = {}
var _popup_gd: GDScript


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("rewarded_spots_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


## Tap prstom: pritisak i puštanje na istom mjestu (dugme u skrol listi okida na puštanje).
func _tap(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	_touch(at, true)
	await _frames(2)
	_touch(at, false)
	await _frames(3)


func _spots() -> Object:
	return _gs.get("rewarded_spots")


func _finish() -> void:
	_spots().call("load_config")
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("rewarded_spots_smoke FAILED")
		quit(1)
		return
	print("rewarded_spots_smoke OK")
	quit(0)


func _open_shop() -> Node:
	change_scene_to_file(SHOP)
	await _frames(30)
	var shop: Node = current_scene
	shop.call("select_tab", "looks", false)
	await _frames(10)
	return shop


func _run() -> void:
	await _frames(2)
	_gs = root.get_node("GameState")
	_ads = root.get_node("AdManager")
	_shop_k = (load("res://scripts/visual/ui_shop_v2.gd") as GDScript).get_script_constant_map()
	_kit_k = (load("res://scripts/visual/level_path_kit.gd") as GDScript).get_script_constant_map()
	_rewards = (load("res://scripts/economy/level_path.gd") as GDScript).get_script_constant_map()["REWARDS"]
	_popup_gd = load("res://scripts/ui/level_path_reward_popup.gd")
	if not bool(_ads.call("is_stub_mode")):
		_fail("smoke needs the desktop stub (no real ads)")
		return _finish()
	_gs.set("tutorial_complete", true)
	_spots().call("load_config")
	if bool(_spots().get("free_coins_on")) or bool(_spots().get("chest_double_on")):
		_fail("data/ads/rewarded_spots.json should ship with both spots OFF")
	_spots().set("free_day", "")
	_spots().set("free_count", 0)

	# 1 · isključeno: ništa se ne vidi.
	var shop := await _open_shop()
	if shop.call("get_free_coins_row") != null or _free_row_tab(shop) != "":
		_fail("switch off: Shop must not build the Free coins row")
	var popup := await _open_chest()
	if str(popup.get("double_state")) != "" or (popup.call("double_button") as Control).get_parent() != null:
		_fail("switch off: the chest popup must not show ×2 coins")
	popup.queue_free()
	await _frames(2)

	# 2 · uključeno: red u Shopu.
	_spots().call("set_switches", true, true)
	shop = await _open_shop()
	var tab := _free_row_tab(shop)
	if tab == "":
		# U2-a izbacio red iz Looksa; Support ga gradi tek od U3a (builds_free_coins_row).
		var support: Node = shop.call("page_node", "support")
		if support != null and support.has_method("builds_free_coins_row"):
			_fail("switch on: no Free coins row (Support should build it)")
		else:
			print("rewarded_spots_smoke: no page builds the Free coins row yet (Looks dropped it in U2, Support builds it from U3a); row checks skipped")
		await _check_chest()
		return _finish()
	shop.call("select_tab", tab, false)
	await _frames(10)
	var page: ScrollContainer = shop.call("page_node", tab)
	var row: Control = page.call("get_free_coins_row")
	if tab == "looks" and row.get_parent().get_child(0) != row:
		_fail("Free coins row should be first in Looks")
	if not row.is_visible_in_tree():
		_fail("Free coins row is not visible")
	if not page.get_global_rect().encloses(row.get_global_rect()):
		_fail("Free coins row is not on screen at the top of %s (%s in %s)" % [tab, row.get_global_rect(), page.get_global_rect()])
	_check_row(row, "ready", "3 / 3 today", "first look")
	# Reklama nije stigla → poruka; stigne → nazad.
	_ads.emit_signal("rewarded_failed", "free_coins", "no_fill")
	await _frames(2)
	_check_row(row, "none", "3 / 3 today", "after no fill")
	if str(row.call("sub_text")) != UiPopups.S_AD_RETRY:
		_fail("no ad: the row should say '%s' (got '%s')" % [UiPopups.S_AD_RETRY, str(row.call("sub_text"))])
	_ads.emit_signal("rewarded_ready")
	await _frames(2)
	_check_row(row, "ready", "3 / 3 today", "after the ad arrived")

	var wallet := int(_gs.get("wallet_coins"))
	for i in 3:
		await _tap(row)
		if str(row.get("state")) != "loading":
			_fail("tap %d: row should wait for the ad (state %s)" % [i + 1, str(row.get("state"))])
		await _tap(row)  # dupli tap dok reklama traje — ništa
		await create_timer(STUB_AD_SEC).timeout
		await _frames(2)
		var left := 2 - i
		if int(_gs.get("wallet_coins")) != wallet + 40 * (i + 1):
			_fail("after %d ads wallet should be +%d (got +%d)" % [i + 1, 40 * (i + 1), int(_gs.get("wallet_coins")) - wallet])
		if left > 0:
			_check_row(row, "ready", "%d / 3 today" % left, "after ad %d" % (i + 1))
	_check_row(row, "done", "0 / 3 today", "daily limit reached")
	if str(row.call("sub_text")) != str(_shop_k["S_FREE_COINS_DONE"]):
		_fail("limit: row should say '%s'" % str(_shop_k["S_FREE_COINS_DONE"]))
	await _tap(row)
	await create_timer(STUB_AD_SEC).timeout
	if int(_gs.get("wallet_coins")) != wallet + 120:
		_fail("a fourth tap must give nothing (wallet +%d)" % (int(_gs.get("wallet_coins")) - wallet))
	await _check_chest()
	_finish()


## Red „Free coins": do U2 u Looksu, od U3a u Supportu — tab čija ga stranica gradi ("" = nijedna).
func _free_row_tab(shop: Node) -> String:
	for tab: String in ["looks", "support"]:
		var page: Node = shop.call("page_node", tab)
		if page != null and page.has_method("get_free_coins_row") and page.call("get_free_coins_row") != null:
			return tab
	return ""


## 3 · sanduk Level Patha (prekidač uključen).
func _check_chest() -> void:
	# 3 · sanduk: ×2 prstom.
	var popup: Node = await _open_chest()
	var dbl: Control = popup.call("double_button")
	if str(popup.get("double_state")) != "ready" or dbl.get_parent() == null:
		_fail("switch on: chest popup should offer ×2 coins (state %s)" % str(popup.get("double_state")))
	_check_button(dbl, str(_kit_k["S_CHEST_DOUBLE"]), "×2 ready")
	var r: Array = _rewards[5]
	var coins := int(_gs.get("wallet_coins"))
	var flowers := int(_gs.call("get_garden_crystal_total"))
	await _tap(dbl)
	if str(popup.get("double_state")) != "loading":
		_fail("tap on ×2 should start the ad (state %s)" % str(popup.get("double_state")))
	await create_timer(STUB_AD_SEC + 1.2).timeout
	if int(_gs.get("wallet_coins")) != coins + int(r[1]) * 2:
		_fail("×2: coins should be +%d (got +%d)" % [int(r[1]) * 2, int(_gs.get("wallet_coins")) - coins])
	if int(_gs.call("get_garden_crystal_total")) != flowers + int(r[0]):
		_fail("×2: flowers should stay ×1")
	popup.queue_free()
	await _frames(2)

	# Reklama nije stigla → „No ad · Retry", Claim prstom radi kao prije.
	popup = await _open_chest()
	dbl = popup.call("double_button")
	coins = int(_gs.get("wallet_coins"))
	# Kao da je tap krenuo, a reklama nije stigla.
	popup.set("double_state", "loading")
	_ads.emit_signal("rewarded_failed", "chest_double", "no_fill")
	await _frames(2)
	_check_button(dbl, UiPopups.S_AD_RETRY, "×2 after no fill")
	await _tap(popup.call("claim_button"))
	await create_timer(1.0).timeout
	if int(_gs.get("wallet_coins")) != coins + int(r[1]):
		_fail("Claim after no ad should give the plain chest (+%d, got +%d)" % [int(r[1]), int(_gs.get("wallet_coins")) - coins])
	popup.queue_free()
	await _frames(2)


func _open_chest() -> Node:
	var lp: Object = _gs.get("level_path_domain")
	lp.call("set_level", SID, 6)
	(lp.get("claimed") as Dictionary)[SID] = []
	var popup: Control = _popup_gd.new()
	popup.size = Vector2(1080, 1920)
	root.add_child(popup)
	await _frames(2)
	popup.call("open_for", SID, 5)
	await _frames(20)
	return popup


func _check_row(row: Control, state: String, count: String, what: String) -> void:
	if str(row.get("state")) != state:
		_fail("%s: row state %s, want %s" % [what, str(row.get("state")), state])
	if str(row.call("count_text")) != count:
		_fail("%s: '%s', want '%s'" % [what, str(row.call("count_text")), count])
	var need := float(row.call("needed_width"))
	if need > float(_shop_k["CARD_W"]):
		_fail("%s: row texts need %.0f px, row is %.0f" % [what, need, float(_shop_k["CARD_W"])])


func _check_button(btn: Control, label: String, what: String) -> void:
	if str(btn.get("label")) != label:
		_fail("%s: label '%s', want '%s'" % [what, str(btn.get("label")), label])
	if bool(btn.get("disabled")):
		_fail("%s: button should take taps" % what)
	var need := float(btn.call("content_width")) + 2.0 * 24.0
	if need > btn.size.x:
		_fail("%s: '%s' does not fit (%.0f px needed, %.0f px wide)" % [what, label, need, btn.size.x])
	if not btn.is_visible_in_tree():
		_fail("%s: button not visible" % what)

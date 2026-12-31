extends SceneTree

## U3a · Support (spec shop-boosters § 3; O1 = da): tab se vidi i bez kupovina pravim novcem.
##  1. Bez IAP-a: tab Support postoji; sekcija „Store", napomena „Store purchases aren't available yet…"
##     (N-51: bez „in your country" — kupovine su isključene svugdje);
##     Remove Ads i Starter Pack „Not available" (bez cijene u €); Restore se ne gradi; ČUVAR:
##     support_probe.sells_for_money = false; nema reda „Free coins" u Supportu.
##  2. Pravi prst (TouchDrive) na „Not available": `ui_denied`, oblačić „Not available yet" (N-51)
##     iznad dugmeta, nestane poslije 1,6 s; kupovina se ne pokušava.
##  3. S IAP-om (stub): napomene nema, cijene u €, sonda kaže „prodaje", Restore postoji (stub: skriven).
##  4. Kupljeno bez IAP-a: „✓ Ads off" ostaje (ne „Not available"); sonda: ne prodaje.
##  5. Starter Pack bez „6d left" i bez vela: istekao (8 dana) se ne crta i ne prodaje.
## UI klase samo kroz load() / sonde (smoke se kompajlira prije autoloada).

const ShopProbe := preload("res://scripts/dev/shop_probes/shop_probe.gd")
const SupportProbe := preload("res://scripts/dev/shop_probes/support_probe.gd")
const SHOP_SCENE := "res://scenes/ui/shop_screen.tscn"
const S_NA_BUBBLE := "Not available yet"

var _backup := ""
var _failed := false
var _gs: Node
var _am: Node
var _iap: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("shop_support_smoke: %s" % msg)
	print("shop_support_smoke FAIL: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _played(id: String) -> bool:
	return (_am.get("_last_ms") as Dictionary).has(id)


func _new_shop(iap_override: int) -> Control:
	MonetizationConfig.iap_override = iap_override
	var shop := (load(SHOP_SCENE) as PackedScene).instantiate() as Control
	root.add_child(shop)
	await _frames(8)
	ShopProbe.finish_build(shop)
	ShopProbe.refresh(shop)
	ShopProbe.select_tab(shop, "support", false)
	await _frames(4)
	return shop


func _free(shop: Control) -> void:
	shop.queue_free()
	await _frames(2)


func _run() -> void:
	_gs = root.get_node("GameState")
	_am = root.get_node("AudioManager")
	_iap = root.get_node("IAPManager")
	_gs.set("reduce_motion", false)
	_gs.set("tutorial_complete", true)
	_iap.call("reset_purchases_for_dev")
	_gs.set("first_launch_unix", int(Time.get_unix_time_from_system()))
	await _check_iap_off()
	await _check_iap_on()
	await _check_owned_without_iap()
	await _check_expired_starter()
	_finish()


# --- 1, 2 ---


func _check_iap_off() -> void:
	var shop := await _new_shop(0)
	var labels := ShopProbe.tab_labels(shop)
	if not labels.has("Support") or labels != SupportProbe.expected_labels(false):
		_fail("without IAP the tabs should be %s, got %s" % [SupportProbe.expected_labels(false), labels])
	if ShopProbe.active_tab(shop) != "support":
		_fail("Support tab should open without IAP, got %s" % ShopProbe.active_tab(shop))
	var page := ShopProbe.page(shop, "support")
	if page.find_child("Section_store", true, false) == null:
		_fail("Support should have the Store section head")
	if not SupportProbe.note_visible(shop):
		_fail("without IAP the Store note should be shown")
	var note := page.get("_note") as Object
	var note_text := str(note.call("text")) if note != null else ""
	if note_text.findn("country") >= 0 or not note_text.begins_with("Store purchases aren"):
		_fail("N-51: purchases are off everywhere, the Store note must not name a country: '%s'" % note_text)
	for sku in ["remove_ads", "starter_pack"]:
		var st := SupportProbe.state(shop, sku)
		if st != "na":
			_fail("%s should be Not available without IAP, got %s" % [sku, st])
		var price := ShopProbe.price_text(SupportProbe.card(shop, sku))
		if price.contains("€") or price.contains("$"):
			_fail("%s shows a store price without IAP: %s" % [sku, price])
	if shop.find_child("RestoreLink", true, false) != null:
		_fail("Restore purchases must not be built without IAP")
	if SupportProbe.sells_for_money(shop):
		_fail("GUARD: Support sells for money without IAP: %s" % str(SupportProbe.money_offers(shop)))
	# J2 isključen (rewarded_spots.json): ni red ni naslov „Free" (shop_support_free_coins_smoke radi oba smjera).
	if page.call("get_free_coins_row") != null or page.find_child("Section_free", true, false) != null:
		_fail("Free coins must not be built in Support while J2 is off")
	# 2 · pravi prst na „Not available"
	var card := SupportProbe.card(shop, "remove_ads")
	var btn := ShopProbe.buy_control(card)
	var busy_before := bool(_iap.call("is_busy"))
	(_am.get("_last_ms") as Dictionary).clear()
	await TouchDrive.tap(self, btn.get_global_rect().get_center())
	await _frames(3)
	if not _played("ui_denied"):
		_fail("Not available tap should play ui_denied")
	if ShopProbe.need_text(shop) != S_NA_BUBBLE:
		_fail("Not available tap should say '%s', got '%s'" % [S_NA_BUBBLE, ShopProbe.need_text(shop)])
	var bubble := (shop.get("_flow") as Object).get("need_bubble") as Control
	if bubble == null or not bubble.visible:
		_fail("Not available bubble should be visible")
	elif bubble.get_global_rect().end.y > btn.get_global_rect().position.y + 1.0:
		_fail("Not available bubble should sit above the button")
	if bool(_iap.call("is_busy")) != busy_before or _played("purchase_ok"):
		_fail("Not available must not start a purchase")
	await _wait(1.9)
	if bubble != null and bubble.visible:
		_fail("Not available bubble should hide after 1.6 s")
	await _free(shop)


# --- 3 ---


func _check_iap_on() -> void:
	var shop := await _new_shop(1)
	if SupportProbe.note_visible(shop):
		_fail("with IAP the Store note should be hidden")
	for sku in ["remove_ads", "starter_pack"]:
		if SupportProbe.state(shop, sku) != "money.buy":
			_fail("%s should be for sale with IAP, got %s" % [sku, SupportProbe.state(shop, sku)])
	if not SupportProbe.sells_for_money(shop):
		_fail("the guard probe should see the offers when IAP is on")
	if shop.find_child("RestoreLink", true, false) == null:
		_fail("Restore purchases should be built with IAP")
	await _free(shop)


# --- 4 ---


func _check_owned_without_iap() -> void:
	_gs.set("ads_removed", true)
	var shop := await _new_shop(0)
	if SupportProbe.state(shop, "remove_ads") != "owned":
		_fail("bought Remove Ads should stay Ads off without IAP, got %s" % SupportProbe.state(shop, "remove_ads"))
	if SupportProbe.sells_for_money(shop):
		_fail("GUARD: owned + Not available must not count as selling")
	_gs.set("ads_removed", false)
	await _free(shop)


# --- 5 ---


func _check_expired_starter() -> void:
	_gs.set("first_launch_unix", int(Time.get_unix_time_from_system()) - 8 * 86400)
	var shop := await _new_shop(1)
	var starter := SupportProbe.card(shop, "starter_pack") as Control
	if starter == null or starter.visible or bool(starter.call("is_offered")):
		_fail("an expired Starter Pack should not be drawn")
	if bool(starter.call("is_expired_veil_visible")):
		_fail("no Expired veil any more (spec § 3)")
	var offers := SupportProbe.money_offers(shop)
	if offers.has("starter_pack") or not offers.has("remove_ads"):
		_fail("expired Starter Pack must not count as an offer, got %s" % str(offers))
	_gs.set("first_launch_unix", int(Time.get_unix_time_from_system()))
	await _free(shop)


func _finish() -> void:
	MonetizationConfig.iap_override = -1
	if _iap != null:
		_iap.call("reset_purchases_for_dev")
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("shop_support_smoke FAILED")
		quit(1)
		return
	print("shop_support_smoke OK")
	quit(0)

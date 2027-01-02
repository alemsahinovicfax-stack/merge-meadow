extends SceneTree

## Trail v2 (docs/06-production/sljedeci-build/trail-ukrasi-v2.md § 3): stari save s izbačenim ukrasima,
## pravim putem (fajl na disku → load_player_save → Home):
##   1. save iz starog builda (Mushroom Rings uključen, Bunting Flags kupljen, bez trail_enabled) →
##      učitavanje vrati 2 × 2 500 coina, skine oba, Flower Arch ostane uključen, save na disku čist;
##   2. ponovno učitavanje: nema drugog povrata; ni kad stvar nekako ostane u owned (stari build);
##   3. Home s zatvorenim poljem: poruka čeka; otvaranje polja je pokaže jednom
##      („2 trail looks: +5,000 coins back“); sljedeći ulazak na Home je ne pokaže ponovo.
## Pokretanje: godot --headless --audio-driver Dummy --path game -s res://scripts/dev/trail_refund_notice_smoke.gd
## Save se vraća na kraju (CampSmokeUtil); pokreći s APPDATA na kopiji (memorija agenta).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const HUB_SCENE := "res://scenes/meta/meta_hub.tscn"
const SAVE_PATH := "user://player_save.json"
const MUSH := "trail_mushroom_ring"
const BUNT := "trail_bunting"
const KEEP := "trail_flower_arch"
const NOTICE := "2 trail looks: +5,000 coins back"

var _backup := ""
var _failed := false


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _gs() -> Node:
	return get_root().get_node("GameState")


func _fail(msg: String) -> void:
	_failed = true
	push_error("trail_refund_notice_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _until(cond: Callable, sec: float) -> bool:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await process_frame
	return bool(cond.call())


func _hub() -> Node:
	var hubs := get_nodes_in_group("meta_hub")
	return hubs[0] if not hubs.is_empty() else null


func _page(index: int) -> Node:
	var hub := _hub()
	if hub == null:
		return null
	return hub.get_node("RootVBox/SwipePager").call("get_pages_host").get_node_or_null("Page_%d" % index)


func _disk() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	return parsed if parsed is Dictionary else {}


## Napiši save kao stari build (trail = jedan ukras, bez trail_enabled / refundi) i učitaj ga.
func _write_old_save(coins: int, owned_extra: Array, refunded: Dictionary) -> void:
	var gs := _gs()
	gs.call("save_player_save")
	var data := _disk()
	var owned: Dictionary = data.get("owned_cosmetics", {})
	owned[KEEP] = true
	for iid in owned_extra:
		owned[str(iid)] = true
	data["owned_cosmetics"] = owned
	var eq: Dictionary = data.get("equipped_cosmetics", {})
	eq["trail"] = MUSH if owned_extra.has(MUSH) else KEEP
	data["equipped_cosmetics"] = eq
	data.erase("trail_enabled")
	data.erase("cosmetic_refund_notice")
	if refunded.is_empty():
		data.erase("cosmetic_refunds")
	else:
		data["cosmetic_refunds"] = refunded
	data["wallet_coins"] = coins
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	gs.call("load_player_save")


func _run() -> void:
	var gs := _gs()
	gs.set("tutorial_complete", true)
	if not str(gs.call("_build_save_text")).contains("wallet_coins"):
		_fail("save text has no wallet_coins key (test needs the real save shape)")

	# 1. Stari save: Mushroom Rings uključen (equipped), Bunting kupljen, Flower Arch kupljen.
	gs.set("wallet_coins", 0)
	_write_old_save(100, [MUSH, BUNT], {})
	var coins := int(gs.get("wallet_coins"))
	if coins != 100 + 5000:
		_fail("refund: wallet %d, expected 5100" % coins)
	for iid in [MUSH, BUNT]:
		if bool(gs.call("owns_cosmetic", iid)):
			_fail("%s should be gone after the load" % iid)
	var on: Array = gs.call("get_enabled_trail_ids")
	if not on.is_empty():
		_fail("the worn Mushroom Rings should just fall off (enabled %s)" % str(on))
	var disk := _disk()
	if (disk.get("owned_cosmetics", {}) as Dictionary).has(MUSH) or not (disk.get("cosmetic_refunds", {}) as Dictionary).has(MUSH) \
			or not (disk.get("cosmetic_refunds", {}) as Dictionary).has(BUNT):
		_fail("save on disk should hold the refund and no retired look: %s / %s" % [disk.get("owned_cosmetics"), disk.get("cosmetic_refunds")])
	if int(disk.get("wallet_coins", 0)) != 5100:
		_fail("save on disk has %s coins, expected 5100 (same write as the removal)" % disk.get("wallet_coins"))
	if (disk.get("cosmetic_refund_notice", {}) as Dictionary).is_empty():
		_fail("the notice should wait in the save until Home shows it")
	print("trail refund: old save → +5000 coins, Mushroom Rings and Bunting Flags gone")

	# 2. Ponovno učitavanje: bez novog povrata (ni kad stari build vrati stvar u owned).
	gs.call("load_player_save")
	if int(gs.get("wallet_coins")) != 5100:
		_fail("second load paid again: %d" % int(gs.get("wallet_coins")))
	var refunds := {MUSH: 2500, BUNT: 2500}
	_write_old_save(5100, [MUSH], refunds)
	if int(gs.get("wallet_coins")) != 5100 or bool(gs.call("owns_cosmetic", MUSH)):
		_fail("an already refunded look must leave without coins (wallet %d)" % int(gs.get("wallet_coins")))
	if not ((gs.get("cosmetics") as Object).get("refund_notice") as Dictionary).is_empty():
		_fail("no new notice for an already refunded look")
	# Vrati poruku iz koraka 1 (stari save u koraku 2 je obrisao ključ) da Home ima šta pokazati.
	(gs.get("cosmetics") as Object).set("refund_notice", {"titles": ["Mushroom Rings", "Bunting Flags"], "coins": 5000})
	gs.call("set_trail_enabled", KEEP, true)
	gs.call("close_home_season_field")
	gs.call("save_player_save")

	# 3. Home: polje zatvoreno → poruka čeka; otvaranje polja → poruka jednom.
	change_scene_to_file(HUB_SCENE)
	var ok := await _until(func() -> bool: return _page(MetaHubPages.MAIN) != null and _page(MetaHubPages.SHOP) != null, 120.0)
	if not ok:
		_fail("hub pages did not load")
		_finish()
		return
	await _frames(12)
	var home := _page(MetaHubPages.MAIN)
	if not home.has_method("field_toast_text"):
		_fail("Home page has no field_toast_text()")
		_finish()
		return
	if not str(home.call("field_toast_text")).is_empty():
		_fail("toast shown while the field is closed: %s" % home.call("field_toast_text"))
	if ((gs.get("cosmetics") as Object).get("refund_notice") as Dictionary).is_empty():
		_fail("notice was used up before the field opened")
	var stage: Node = home.get_node("%SeasonStage")
	stage.call("open_season_field", str(gs.get("active_season_id")), false)
	await _frames(6)
	var shown := str(home.call("field_toast_text"))
	if shown != NOTICE:
		_fail("field open: toast '%s', expected '%s'" % [shown, NOTICE])
	else:
		print("trail refund: Home field shows '%s'" % shown)
	if not ((gs.get("cosmetics") as Object).get("refund_notice") as Dictionary).is_empty():
		_fail("notice should be used up after it showed")
	await create_timer(4.0).timeout
	_hub().call("go_to_page", MetaHubPages.SHOP, false)
	await _frames(8)
	_hub().call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(8)
	if not str(home.call("field_toast_text")).is_empty():
		_fail("the notice showed twice: %s" % home.call("field_toast_text"))
	var still_on: Array = gs.call("get_enabled_trail_ids")
	if still_on.size() != 1 or str(still_on[0]) != KEEP:
		_fail("Flower Arch should stay on: %s" % str(still_on))
	_finish()


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("trail_refund_notice_smoke OK")
	quit(0)

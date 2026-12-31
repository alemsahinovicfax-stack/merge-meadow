extends SceneTree

## U2-a · Q-04 (QA, 2026-12-29): izgled obučen ili skinut u Shopu (Looks: Wear / Take off, i kupovina)
## dok je Ormar na Homeu otvoren ne smije se vratiti kad se Ormar zatvori. Popravku Ormara radi sesija
## za QA popravke (wardrobe_sheet.gd / main_menu.gd: zatvaranje primijeni samo slotove promijenjene u
## Ormaru, Home zatvori Ormar kad igrač ode); ovaj smoke drži pravilo za Shop › Looks.
##  1. Ormar otvoren (Blossom na Pipu) → Shop obuče Sky → Ormar se zatvori → Pip i dalje nosi Sky;
##  2. Ormar otvoren → Shop skine Sky (Take off) → Ormar se zatvori → Classic Pip ostaje;
##  3. Ormar otvoren → kupovina u Shopu (Pip nosi ono što je nosio) pa Wear → Ormar se zatvori →
##     kupljeni skin ostaje na Pipu;
##  4. pravi put: Ormar otvoren, igrač ode u Shop (Home ga zatvori ili ostane), obuče, vrati se → nosi ga.
## Pokretanje: godot --headless --path game -s res://scripts/dev/looks_wardrobe_q04_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _backup := ""
var _failed := false
var _gs: Node
var _hub: Control
var _home: Control
var _w: Node
var _looks: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("looks_wardrobe_q04_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _skin() -> String:
	return str(_gs.call("get_equipped_cosmetic", "pip_skin"))


func _open_wardrobe() -> bool:
	_home.call("_open_wardrobe")
	await _wait(0.6)
	return bool(_w.call("is_open"))


func _close_wardrobe() -> void:
	if bool(_w.call("is_open")):
		_w.call("close", false)
	await _frames(4)


func _run() -> void:
	_gs = root.get_node("GameState")
	await process_frame
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", true)
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {"pip_blossom": true, "pip_sky": true})
	cos.set("equipped", {"pip_skin": "pip_blossom"})
	cos.set("looks_seen", CosmeticCatalog.catalog_version())
	_gs.set("wallet_coins", 9000)
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		_finish()
		return
	await _wait(2.0)
	_hub = get_nodes_in_group("meta_hub")[0] as Control
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _wait(0.5)
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_home = host.get_node("Page_%d" % MetaHubPages.MAIN) as Control
	var stage := _home.get_node("%SeasonStage") as Control
	if not bool(stage.call("open_season_field")):
		_fail("could not open the season field")
		_finish()
		return
	await _wait(1.2)
	_w = _home.get("wardrobe_sheet") as Node
	# Shop se u hubu učitava u pozadini (lijeno): sačekaj ga (spor laptop), pa ga po potrebi učitaj.
	var shop := host.get_node_or_null("Page_%d" % MetaHubPages.SHOP)
	var t_shop := Time.get_ticks_msec()
	while shop == null and Time.get_ticks_msec() - t_shop < 20000:
		await process_frame
		shop = host.get_node_or_null("Page_%d" % MetaHubPages.SHOP)
	if shop == null:
		_hub.call("_load_page", MetaHubPages.SHOP)
		shop = host.get_node_or_null("Page_%d" % MetaHubPages.SHOP)
	if shop == null:
		_fail("Shop page did not load in the hub")
		_finish()
		return
	var screen := shop if shop.has_method("_page") else shop.find_child("ShopScreen", true, false)
	if screen == null:
		for n in shop.find_children("*", "", true, false):
			if n.has_method("_page") and n.has_method("open_sheet"):
				screen = n
				break
	if screen == null:
		_fail("Shop screen not found on the hub")
		_finish()
		return
	screen.call("_finish_build")
	_looks = screen.call("_page", "looks") as Node

	# 1. Wear u Shopu dok je Ormar otvoren.
	if not await _open_wardrobe():
		_fail("Wardrobe did not open")
	_looks.call("wear", "pip_sky")
	await _frames(3)
	await _close_wardrobe()
	if _skin() != "pip_sky":
		_fail("1: closing the Wardrobe took off the look worn in the Shop (pip_skin = '%s')" % _skin())

	# 2. Take off u Shopu dok je Ormar otvoren.
	if not await _open_wardrobe():
		_fail("Wardrobe did not open (2)")
	_looks.call("take_off", "pip_sky")
	await _frames(3)
	await _close_wardrobe()
	if not _skin().is_empty():
		_fail("2: closing the Wardrobe put back the look taken off in the Shop (pip_skin = '%s')" % _skin())

	# 3. Kupovina u Shopu dok je Ormar otvoren (buy_with_coins obuče).
	if not await _open_wardrobe():
		_fail("Wardrobe did not open (3)")
	_looks.call("buy_confirmed", "pip_frost")
	await _frames(3)
	if not bool(_gs.call("owns_cosmetic", "pip_frost")):
		_fail("3: Frost should be bought (9000 coins)")
	if not _skin().is_empty():
		_fail("3: buying should keep Classic Pip until Wear (pip_skin = '%s')" % _skin())
	_looks.call("wear", "pip_frost")
	await _frames(3)
	await _close_wardrobe()
	if _skin() != "pip_frost":
		_fail("3: closing the Wardrobe took off the look bought in the Shop (pip_skin = '%s')" % _skin())

	# 4. Pravi put: Ormar otvoren, igrač ode u Shop, obuče, vrati se na Home.
	if not await _open_wardrobe():
		_fail("Wardrobe did not open (4)")
	_hub.call("go_to_page", MetaHubPages.SHOP, false)
	await _wait(0.6)
	_looks.call("wear", "pip_blossom")
	await _frames(3)
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _wait(0.6)
	await _close_wardrobe()
	if _skin() != "pip_blossom":
		_fail("4: Blossom worn in the Shop should stay after Home / Wardrobe (pip_skin = '%s')" % _skin())
	_finish()


func _finish() -> void:
	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("looks_wardrobe_q04_smoke OK")
	quit(0)

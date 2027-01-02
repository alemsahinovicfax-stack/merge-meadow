extends SceneTree

## Build 24 · H3 (kozmetika paket 2), Shop · Looks — PRAVI InputEventScreenTouch kroz viewport:
##  1. prvi ulazak: kartice paketa 2 imaju NEW, stare nemaju; tačka na tabu Looks gori; „viđeno"
##     je upisano (looks_seen = verzija kataloga), a NEW i tačka ostaju do kraja posjete;
##  2. (v3, U2-a) tap na izlog skina otvori pop-up; tap na Pipa na bini odigra potpis (sig_frost) i
##     ništa ne kupuje;
##  3. kupovina u dva tapa na istom dugmetu kartice: coini −2500, skin kupljen, dugme „Wear" (Pip nosi
##     ono što je nosio), Wear → nošen; NEW na toj kartici nestane, tačka ostaje dok ima drugih novih;
##  4. premalo coina (Gardener 6000): tap ne troši, oblačić „Need N more coins";
##  5. svaki novi skin se rasterizuje (atlas ima sve dijelove) i potpis mu postoji;
##  5b. paket 3 (slot Trail, build 24 · kozmetika 3): sekcija Trail, NEW na 6 ukrasa, tap na
##     pregled u pop-upu pusti pokret ukrasa + `ui_tap` (ne kupuje), kupovina u dva tapa pa Wear oprema
##     ukras, Crystal Posts (4000) bez dovoljno coina = „Need N more coins";
##  6. sljedeći ulazak u Shop: nema NEW ni tačke;
##  7. hub: tačka na Shop tabu donjeg menija dok Looks nije viđen; ulazak u Shop je ugasi.
## Pokretanje: godot --headless --path game -s res://scripts/dev/shop_looks_v2_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const PACK_2 := [
	"pip_frost", "pip_lantern", "pip_acorn", "pip_honey", "pip_gardener",
	"meadow_moon", "meadow_peach", "meadow_mint", "journal_pressed", "journal_night",
]
## Trail v2: Mushroom Rings i Bunting Flags izbačeni (povrat coina), 8 sezonskih ukrasa.
const PACK_3 := [
	"trail_flower_arch", "trail_paper_lanterns", "trail_windmill", "trail_crystal_post",
	"trail_scarecrow", "trail_iceberg", "trail_firefly_jar", "trail_acorn_house",
	"trail_moon_chimes", "trail_lighthouse", "trail_star_pinwheel", "trail_ember_brazier",
]
const START_COINS := 2600

var _backup := ""
var _failed := false
var _gs: Node


## `-s` test se kompajlira prije autoloada: klase koje (i preko ovisnosti) zovu GameState / IAPManager
## učitavaju se tek u _run() (greske-katalog, -s i autoload).
var _UCP: GDScript

func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("shop_looks_v2_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


## Pop-up potpuno otvoren (ShopSheet.is_fully_open): na sporom FPS-u SheetSlide traje duže od fiksnog
## čekanja, a bina, X i dugmad dotle još putuju — tap na staro mjesto pogodi nešto drugo (integracija 2. 1.).
func _wait_fully_open(s: Node, limit: float = 4.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(limit * 1000.0):
		if bool(s.call("is_fully_open")):
			return true
		if not bool(s.call("is_open")) or bool(s.call("is_closing")):
			return false
		await process_frame
	return bool(s.call("is_fully_open"))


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
## root.push_input preskače to pretvaranje, pa ga koriste samo dugmad koja sama čitaju dodir.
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


func _reset_looks(seen: int) -> void:
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {})
	cos.set("equipped", {})
	cos.set("looks_seen", seen)
	_gs.set("wallet_coins", START_COINS)
	_gs.set("tutorial_complete", true)


## Kartica na ekranu: skrol tako da je kartica (pregled + dugme) cijela u prozoru stranice.
func _scroll_to(shop: Node, card: Control) -> void:
	# Meni kategorija (31. 12.): kartica se vidi samo u svojoj kategoriji.
	var looks := shop.call("_page", "looks") as Node
	var iid := str(card.get("item_id"))
	if looks != null and looks.has_method("select_category") and not iid.is_empty():
		looks.call("select_category", CosmeticCatalog.get_slot(iid))
		await _frames(2)
	var page: ScrollContainer = shop.call("page_node", "looks")
	var box := page.get_child(0) as Control
	page.scroll_vertical = int(maxf(0.0, card.get_global_rect().position.y - box.get_global_rect().position.y - 260.0))
	await _frames(4)


func _open_shop() -> Node:
	change_scene_to_file("res://scenes/ui/shop_screen.tscn")
	await _frames(30)
	var shop: Node = current_scene
	shop.call("select_tab", "looks", false)
	await _frames(10)
	return shop


## Build 24 · kozmetika 3: sekcija Trail u Looksu, pregled, kupovina i premalo coina.
func _check_trail(shop: Node) -> void:
	if shop.find_child("LooksSlot_trail", true, false) == null:
		_fail("Looks should have a Trail section")
		return
	_gs.set("wallet_coins", START_COINS)
	shop.call("refresh_shop")
	await _frames(3)
	var mill := shop.call("get_cosmetic_card", "trail_windmill") as Control
	await _scroll_to(shop, mill)
	var looks: Node = shop.call("_page", "looks")
	await _tap((mill.get("window") as Control).get_global_rect().get_center())
	var sheet: Node = looks.call("get_sheet")
	if not bool(sheet.call("is_open")) or str(sheet.get("item_id")) != "trail_windmill":
		_fail("tap on the windmill card should open its pop-up")
		return
	if not await _wait_fully_open(sheet):
		_fail("windmill pop-up did not settle in 4 s")
	await _wait(0.2)
	var preview := sheet.get("preview") as Control
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3000 and not bool(preview.call("decor_loaded")):
		await process_frame
	if not bool(preview.call("decor_loaded")):
		_fail("windmill pop-up preview should load its art")
	else:
		_clear_heard()
		await _phone_tap(preview.get_global_rect().get_center() + Vector2(0.0, 40.0))
		if not bool(preview.call("is_playing_decor")):
			_fail("tap on the windmill preview should spin the blades once")
		if not _heard("ui_tap"):
			_fail("tap on a Trail decor should play ui_tap")
		if int(_gs.get("wallet_coins")) != START_COINS or bool(_gs.call("owns_cosmetic", "trail_windmill")):
			_fail("tap on a Trail preview must not buy")
		await _wait(TrailDecorArt.TAP_SEC + 0.2)
		if bool(preview.call("is_playing_decor")):
			_fail("decor animation should stop after %.1f s" % TrailDecorArt.TAP_SEC)
	sheet.call("close", false)
	await _frames(3)
	var lanterns := shop.call("get_cosmetic_card", "trail_paper_lanterns") as Control
	await _scroll_to(shop, lanterns)
	var buy := lanterns.call("get_buy_button") as Control
	await _tap(buy.get_global_rect().get_center())
	if str(lanterns.call("get_state")) != "coins.confirm":
		_fail("Trail: first touch should arm confirm, state %s" % str(lanterns.call("get_state")))
	await _tap(buy.get_global_rect().get_center())
	await _frames(4)
	var price := CosmeticCatalog.get_coin_cost("trail_paper_lanterns")
	if int(_gs.get("wallet_coins")) != START_COINS - price:
		_fail("Trail: wallet %d, expected %d" % [int(_gs.get("wallet_coins")), START_COINS - price])
	# Trail v2 (T4): kupovina uključi ukras uz ostale; dugme je prekidač „Wearing ●".
	if not bool(_gs.call("owns_cosmetic", "trail_paper_lanterns")) or not bool(_gs.call("is_trail_enabled", "trail_paper_lanterns")):
		_fail("Paper Lanterns should be bought and switched on for runs (Trail v2 T4)")
	await _wait(_UCP.T_BUYING + 0.2)
	await _tap(buy.get_global_rect().get_center())
	if bool(_gs.call("is_trail_enabled", "trail_paper_lanterns")):
		_fail("the switch should take Paper Lanterns out of runs")
	await _wait(0.3)
	await _tap(buy.get_global_rect().get_center())
	if not bool(_gs.call("is_trail_enabled", "trail_paper_lanterns")):
		_fail("the switch should put Paper Lanterns back in runs")
	if bool(lanterns.call("is_new_shown")):
		_fail("NEW should go away on the bought Trail card")
	var crystal := shop.call("get_cosmetic_card", "trail_crystal_post") as Control
	await _scroll_to(shop, crystal)
	if str(crystal.call("get_state")) != "coins.short":
		_fail("Crystal Posts with %d coins should be coins.short, got %s" % [int(_gs.get("wallet_coins")), str(crystal.call("get_state"))])
	await _tap((crystal.call("get_buy_button") as Control).get_global_rect().get_center())
	await _frames(4)
	var short_by := CosmeticCatalog.get_coin_cost("trail_crystal_post") - int(_gs.get("wallet_coins"))
	if not str(shop.call("get_need_text")).contains(UiChrome.format_count(short_by)):
		_fail("Trail need bubble should say %d more coins, got '%s'" % [short_by, str(shop.call("get_need_text"))])
	if int(_gs.get("wallet_coins")) != START_COINS - price:
		_fail("Trail short tap must not spend")


func _run() -> void:
	_UCP = load("res://scripts/visual/ui_coin_price.gd") as GDScript
	_gs = root.get_node("GameState")
	await process_frame
	_gs.set("reduce_motion", false)
	ProjectSettings.set_setting("input_devices/pointing/emulate_mouse_from_touch", true)
	_reset_looks(1)
	var shop: Node = await _open_shop()
	var version := CosmeticCatalog.catalog_version()

	# 1. NEW na paketu 2 i 3, tačka na Looks, „viđeno" upisano, oznake ostaju u posjeti.
	for iid: String in PACK_2 + PACK_3:
		var c: Node = shop.call("get_cosmetic_card", iid)
		if c == null:
			_fail("card %s missing on Looks" % iid)
			continue
		if not bool(c.call("is_new_shown")):
			_fail("%s should show NEW on the first visit" % iid)
	for iid in ["pip_blossom", "pip_sky", "meadow_sunset", "journal_gold"]:
		var old: Node = shop.call("get_cosmetic_card", iid)
		if old != null and bool(old.call("is_new_shown")):
			_fail("old look %s must not show NEW" % iid)
	if not bool(shop.call("is_looks_dot_on")):
		_fail("Looks tab dot should be on while pack 2 is new")
	var cos: Object = _gs.get("cosmetics")
	if int(cos.get("looks_seen")) != version:
		_fail("opening Looks should write looks_seen %d, got %d" % [version, int(cos.get("looks_seen"))])
	if bool(cos.call("has_new_in_shop")):
		_fail("nothing should be new in the save after Looks was opened")

	# 2. Tap na izlog = pop-up; tap na Pipa na bini = potpis, bez kupovine.
	var frost := shop.call("get_cosmetic_card", "pip_frost") as Control
	await _scroll_to(shop, frost)
	var looks: Node = shop.call("_page", "looks")
	await _phone_tap((frost.get("window") as Control).get_global_rect().get_center())
	var sheet: Node = looks.call("get_sheet")
	if not bool(sheet.call("is_open")) or str(sheet.get("item_id")) != "pip_frost":
		_fail("tap on the Frost card should open its pop-up")
	else:
		var stage := sheet.get("stage") as Control
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 6000 and not bool(stage.call("is_prepared", "frost")):
			await process_frame
		if not await _wait_fully_open(sheet):
			_fail("Frost pop-up did not settle in 4 s")
		await _wait(0.8)
		var actor: Variant = stage.get("actor")
		if actor == null:
			_fail("Frost stage has no Pip")
		else:
			await _phone_tap(stage.get_global_transform_with_canvas() * (stage.call("pip_point") as Vector2))
			if not bool((actor as Object).call("is_playing", "sig_frost")):
				_fail("tap on the stage Pip should play sig_frost (skin %s)" % str((actor as Object).get("skin")))
		if int(_gs.get("wallet_coins")) != START_COINS or bool(_gs.call("owns_cosmetic", "pip_frost")):
			_fail("tap on the stage must not buy")
		sheet.call("close", false)
		await _frames(3)

	# 3. Kupovina dva tapa pravim dodirom.
	var buy := frost.call("get_buy_button") as Control
	await _tap(buy.get_global_rect().get_center())
	if str(frost.call("get_state")) != "coins.confirm":
		_fail("first touch should arm confirm, state %s" % str(frost.call("get_state")))
	await _tap(buy.get_global_rect().get_center())
	await _frames(4)
	var price := CosmeticCatalog.get_coin_cost("pip_frost")
	if int(_gs.get("wallet_coins")) != START_COINS - price:
		_fail("wallet %d, expected %d" % [int(_gs.get("wallet_coins")), START_COINS - price])
	if not bool(_gs.call("owns_cosmetic", "pip_frost")) or not str(_gs.call("get_equipped_cosmetic", "pip_skin")).is_empty():
		_fail("Frost should be bought and Pip still Classic (Wear after purchase)")
	await _wait(_UCP.T_BUYING + 0.2)
	await _tap(buy.get_global_rect().get_center())
	if str(_gs.call("get_equipped_cosmetic", "pip_skin")) != "pip_frost":
		_fail("Wear should put Frost on")
	if bool(frost.call("is_new_shown")):
		_fail("NEW should go away on a bought card")
	if not bool(shop.call("is_looks_dot_on")):
		_fail("Looks dot stays while other new looks are unbought")
	if UiPip.equipped_skin_key() != "frost":
		_fail("equipped skin key should be frost, got %s" % UiPip.equipped_skin_key())

	# 4. Premalo coina: Gardener.
	var gardener := shop.call("get_cosmetic_card", "pip_gardener") as Control
	await _scroll_to(shop, gardener)
	if str(gardener.call("get_state")) != "coins.short":
		_fail("Gardener with %d coins should be coins.short, got %s" % [int(_gs.get("wallet_coins")), str(gardener.call("get_state"))])
	await _tap((gardener.call("get_buy_button") as Control).get_global_rect().get_center())
	await _frames(4)
	var need := str(shop.call("get_need_text"))
	var short_by := CosmeticCatalog.get_coin_cost("pip_gardener") - int(_gs.get("wallet_coins"))
	if not need.contains(UiChrome.format_count(short_by)):
		_fail("need bubble should say %d more coins, got '%s'" % [short_by, need])
	if int(_gs.get("wallet_coins")) != START_COINS - price:
		_fail("short tap must not spend")

	# 5. Svaki novi skin se rasterizuje sa svim dijelovima, potpis postoji.
	for key in ["frost", "lantern", "acorn", "honey", "gardener"]:
		var atlas: Dictionary = UiPip.atlas_for(key)
		var regions: Dictionary = atlas.get("regions", {})
		if regions.size() < 40:
			_fail("%s atlas has only %d parts" % [key, regions.size()])
		for f in regions:
			var r: Rect2 = regions[f]
			if r.size.x <= 0.0 or r.size.y <= 0.0:
				_fail("%s atlas part %s is empty" % [key, f])
		if UiPip.anim_length(UiPip.signature_for_skin(key)) <= 0.0:
			_fail("%s has no signature" % key)

	# 5b. Paket 3: slot Trail.
	await _check_trail(shop)

	# 6. Sljedeći ulazak: nema NEW ni tačke.
	shop = await _open_shop()
	for iid: String in PACK_2 + PACK_3:
		var c: Node = shop.call("get_cosmetic_card", iid)
		if c != null and bool(c.call("is_new_shown")):
			_fail("%s should not show NEW on the next visit" % iid)
	if bool(shop.call("is_looks_dot_on")):
		_fail("Looks dot should be off on the next visit")

	# 7. Hub: tačka na Shop tabu dok Looks nije viđen.
	_reset_looks(1)
	_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
	await _wait(2.5)
	var hub: Node = current_scene
	var shop_tab: Node = (hub.get("_tabs") as Array)[MetaHubPages.SHOP]
	if not bool(shop_tab.call("is_badge_dot_on")):
		_fail("hub Shop tab should have a dot while pack 2 is unseen")
	hub.call("go_to_page", MetaHubPages.SHOP, false)
	await _wait(1.5)
	if bool(shop_tab.call("is_badge_dot_on")):
		_fail("entering the Shop (Looks) should clear the hub Shop tab dot")
	if int(cos.get("looks_seen")) != version:
		_fail("hub Shop entry should write looks_seen")
	_gs.set("tutorial_complete", false)
	cos.set("looks_seen", 1)
	hub.call("refresh_top_bar")
	await _frames(3)
	if bool(shop_tab.call("is_badge_dot_on")):
		_fail("no Shop dot during the tutorial")

	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("shop_looks_v2_smoke OK")
	quit(0)

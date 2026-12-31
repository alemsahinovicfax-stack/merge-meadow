extends SceneTree

## D4 (optimizacija memorije § 8) — „mali RAM" način u pravom hubu (LowRamMode.force(1)):
##  1. Home, hub smiren: u keše UiPipa je samo nošeni skin (Shop pregledi NE traže atlas dva ekrana dalje);
##  2. Journal (susjed Shopa): pregledi iz Looksa traže atlase, Pip se pojavi na karticama;
##  3. Shop: vidljive kartice skinova imaju Pipa;
##  4. run (SceneRouter, kao Play): ostaje samo nošeni skin (+ skinovi živih Pipova);
##  5. povratak u hub na Home: opet samo nošeni skin dok igrač ne priđe Shopu.
## Review N-19: i slike ukrasa staze (Looks → Trail) čekaju isto pravilo — na Homeu se ne učitaju ni
## kad je kartica u vidljivom dijelu Looksa (1c), a na Shopu se učitaju (3b).
## Bez force(1) (normalan telefon) Shop traži atlase već na Homeu — provjerava se u 1b.
## Pokretanje: godot --headless --path game -s res://scripts/dev/low_ram_atlas_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SETTLE_CAP_MS := 90000
## -s skripta se prevodi prije autoloada: item_preview.gd / ui_pip.gd (koriste GameState) se učitavaju tek u _run.
const ITEM_PREVIEW_PATH := "res://scripts/ui/item_preview.gd"
const LOOK_WINDOW_PATH := "res://scripts/ui/shop/shop_look_window.gd"
const UI_PIP_PATH := "res://scripts/visual/ui_pip.gd"
const TRAIL_ITEM := "trail_windmill"

var _backup := ""
var _failed := false
var _gs: Node
var _pip: Variant
var _preview_script: Script
var _window_script: Script


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("low_ram_atlas_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


## Treba samo da postoje Home i Shop (kartice Looksa); ostale stranice nisu bitne za ovaj test.
func _hub_ready(hub: Node) -> bool:
	var loaded: Array = hub.get("_pages_loaded")
	return loaded.size() > MetaHubPages.MAIN and bool(loaded[MetaHubPages.MAIN]) and bool(loaded[MetaHubPages.SHOP])


func _wait_hub() -> Node:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < SETTLE_CAP_MS:
		var cs := current_scene
		if cs != null and cs.is_in_group("meta_hub") and _hub_ready(cs):
			return cs
		await process_frame
	var cs2 := current_scene
	print("low_ram_atlas_smoke: hub nije spreman — scena %s, stranice %s" % [
		cs2.scene_file_path if cs2 != null else "—", str(cs2.get("_pages_loaded")) if cs2 != null else "—"])
	return null


func _atlas_keys() -> Array[String]:
	var out: Array[String] = []
	for k in _pip._atlas:
		out.append(str(k))
	for k in _pip._jobs:
		out.append("%s (nit)" % k)
	for k in _pip._job_queue:
		out.append("%s (red)" % k)
	out.sort()
	return out


func _only_equipped(where: String) -> void:
	var eq := str(_pip.equipped_skin_key())
	var keys := _atlas_keys()
	var extra: Array[String] = []
	for k in keys:
		if k != eq:
			extra.append(k)
	if not extra.is_empty():
		_fail("%s: only the equipped skin %s should have an atlas, also: %s" % [where, eq, ", ".join(PackedStringArray(extra))])
	else:
		print("low_ram_atlas_smoke: %s OK — atlasi %s" % [where, str(keys)])


## Shop u hubu (stranica SHOP) — čvor koji daje kartice Looksa.
func _hub_shop(hub: Node) -> Node:
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var page := host.get_node_or_null("Page_%d" % MetaHubPages.SHOP)
	if page == null:
		return null
	if page.has_method("get_cosmetic_card"):
		return page
	for n in page.find_children("*", "", true, false):
		if n.has_method("get_cosmetic_card") and n.has_method("page_node"):
			return n
	return null


## Pregled kartice ukrasa staze, Looks odskrolan tako da je kartica u vidljivom dijelu.
func _trail_preview_in_view(hub: Node) -> Control:
	var shop := _hub_shop(hub)
	if shop == null:
		return null
	var card := shop.call("get_cosmetic_card", TRAIL_ITEM) as Control
	if card == null:
		return null
	shop.call("select_tab", "looks", false)
	await _frames(3)
	_looks_category(shop, "trail")
	await _frames(2)
	var page: ScrollContainer = shop.call("page_node", "looks")
	var box := page.get_child(0) as Control
	page.scroll_vertical = int(maxf(0.0, card.get_global_rect().position.y - box.get_global_rect().position.y - 260.0))
	await _frames(4)
	return card.get("preview") as Control


## Meni kategorija u Looksu (31. 12.): vidi se samo izabrana kategorija.
func _looks_category(shop: Node, slot: String) -> void:
	var looks := shop.call("_page", "looks") as Node
	if looks != null and looks.has_method("select_category"):
		looks.call("select_category", slot)


## Kartice skinova u Looksu (ItemPreview s Pipom, async; od U2-a izlog ShopLookWindow sa svojim Pipom).
func _shop_previews(hub: Node) -> Array[Control]:
	var out: Array[Control] = []
	for n in hub.find_children("*", "Control", true, false):
		if n.get_script() == _window_script and str(n.get("kind")) == "companion":
			out.append(n as Control)
			continue
		if n.get_script() != _preview_script:
			continue
		var kind := str(n.get("kind"))
		if bool(n.get("async_atlas")) and str(n.get("subject")) == "pip" and (kind == "companion" or kind == "meadow"):
			out.append(n as Control)
	return out


func _run() -> void:
	_gs = root.get_node("GameState")
	_pip = load(UI_PIP_PATH)
	_preview_script = load(ITEM_PREVIEW_PATH)
	_window_script = load(LOOK_WINDOW_PATH)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("wallet_coins", 420)

	# 1b. Normalan telefon: Shop pregledi traže atlase već dok je igrač na Homeu (build 24, katalog #126).
	LowRamMode.force(0)
	_pip.release_atlases_except([] as Array[String])
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	var hub := await _wait_hub()
	if hub == null:
		_fail("hub did not settle")
		_finish()
		return
	await _wait(4.0)
	var normal_keys := _atlas_keys()
	if normal_keys.size() < 2:
		_fail("normal mode: Shop previews should already request atlases on Home, got %s" % str(normal_keys))
	else:
		print("low_ram_atlas_smoke: normalan način — na Homeu atlasi %s" % str(normal_keys))

	# 1. Mali RAM: novi hub, keš prazan.
	LowRamMode.force(1)
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _frames(3)
	_pip.release_atlases_except([] as Array[String])
	hub = await _wait_hub()
	if hub == null:
		_fail("hub did not settle (low RAM)")
		_finish()
		return
	await _wait(4.0)
	_only_equipped("Home")

	# 1c. N-19: ukras staze u vidljivom dijelu Looksa, a Shop je dvije stranice dalje → slike čekaju.
	var trail := await _trail_preview_in_view(hub)
	if trail == null:
		_fail("no Shop trail decor preview (%s) in the hub" % TRAIL_ITEM)
	else:
		await _wait(1.5)
		if bool(trail.call("decor_loaded")):
			_fail("Home: the trail decor preview loaded its art while the Shop is two pages away (N-19)")
		else:
			print("low_ram_atlas_smoke: Home OK — ukras staze čeka")
		# Looks nazad na vrh: koraci 2 i 3 gledaju kartice skinova (vrh liste).
		_looks_category(_hub_shop(hub), "pip_skin")
		var looks: ScrollContainer = _hub_shop(hub).call("page_node", "looks")
		looks.scroll_vertical = 0
		await _frames(4)

	# 2. Journal je susjed Shopa: pregledi traže atlase.
	hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	var previews := _shop_previews(hub)
	if previews.is_empty():
		_fail("no Shop skin previews found in the hub")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 20000 and _atlas_keys().size() < 2:
		await process_frame
	if _atlas_keys().size() < 2:
		_fail("Journal: Shop previews did not request atlases next to the Shop page")
	else:
		print("low_ram_atlas_smoke: Journal OK — atlasi %s" % str(_atlas_keys()))

	# 3. Shop: vidljive kartice dobiju Pipa.
	hub.call("go_to_page", MetaHubPages.SHOP, false)
	t0 = Time.get_ticks_msec()
	var shown := 0
	while Time.get_ticks_msec() - t0 < 30000:
		shown = 0
		var want := 0
		for p in previews:
			if not is_instance_valid(p) or not p.is_visible_in_tree():
				continue
			var vr := p.get_viewport_rect()
			if not vr.intersects(p.get_global_rect()):
				continue
			want += 1
			var actor := p.get("actor") as Node2D
			if actor != null and actor.visible:
				shown += 1
		if want > 0 and shown == want:
			break
		await process_frame
	if shown == 0:
		_fail("Shop: no skin preview shows Pip")
	else:
		print("low_ram_atlas_smoke: Shop OK — Pip na %d vidljivih kartica" % shown)

	# 3b. N-19: na Shopu se ukras staze učita kad mu igrač priđe u Looksu.
	if trail != null and is_instance_valid(trail):
		trail = await _trail_preview_in_view(hub)
	if trail != null:
		t0 = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 10000 and not bool(trail.call("decor_loaded")):
			await process_frame
		if not bool(trail.call("decor_loaded")):
			_fail("Shop: the trail decor preview should load its art")
		else:
			print("low_ram_atlas_smoke: Shop OK — ukras staze učitan")

	# 4. Run kao Play: ostaje nošeni skin.
	_gs.call("set_active_season", "country_bloom")
	_gs.call("begin_campaign_run")
	root.get_node("SceneRouter").call("change_to", str(_gs.get("SCENE_RUN")))
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 20000:
		var cs := current_scene
		if cs != null and cs.scene_file_path == str(_gs.get("SCENE_RUN")) and cs.is_node_ready():
			break
		await process_frame
	await _frames(30)
	var cs2 := current_scene
	if cs2 == null or cs2.scene_file_path != str(_gs.get("SCENE_RUN")):
		_fail("run did not start")
	else:
		_only_equipped("run")

	# 5. Nazad na Home.
	_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
	hub = await _wait_hub()
	if hub == null:
		_fail("hub did not settle after the run")
	else:
		await _wait(4.0)
		_only_equipped("Home poslije runa")
	_finish()


func _finish() -> void:
	LowRamMode.force(-1)
	CampSmokeUtil.restore_save(self, _backup)
	await _frames(2)
	if _failed:
		print("low_ram_atlas_smoke FAILED")
		quit(1)
	else:
		print("low_ram_atlas_smoke OK")
		quit(0)

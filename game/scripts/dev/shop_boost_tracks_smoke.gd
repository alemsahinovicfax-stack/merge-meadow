extends SceneTree

## Integracija talasa 2 (katalog #244): U3a (Shop › Boosters) i U3b (kartice traka) se prvi put sreću
## ovdje — oba paketa su testirana odvojeno. Ugovor: stranica Boosters za svaki red kataloga s trakom
## zove `boost_track_card.gd`.make_shop_card(track). U pravom hubu provjerava:
##  1. svaki red s trakom (auto_merge, magnet, loot_boost, twin_seeds) je BoostTrackCard tog traka,
##     vidljiv, u redoslijedu kataloga; isti čvor daje `get_card(id reda)` i `get_card(trak)` — U3b
##     smokeovi traže karticu po traku, a bez nje su tiho pravili svoju (prava kartica nije testirana);
##  2. tap pravim prstom (TouchDrive) na vinjetu kartice Magnet otvori BoostTrackSheet tog traka u
##     Shop školjci;
##  3. Android Back zatvori samo pregled (BackNav „screen", katalog #242), Shop ostaje.
## Headless: godot --headless --audio-driver Dummy --path game -s res://scripts/dev/shop_boost_tracks_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const BoostersProbe := preload("res://scripts/dev/shop_probes/boosters_probe.gd")
## Katalog #250: klase koje zovu autoload (kartica, sheet) samo kroz load() u _initialize.
const CATALOG := "res://scripts/economy/booster_catalog.gd"
const TRACK_CARD := "res://scripts/ui/boosts/boost_track_card.gd"
const TRACK_SHEET := "res://scripts/ui/boosts/boost_track_sheet.gd"
const UI_BOOSTS := "res://scripts/visual/ui_boosts.gd"
const SID := "country_bloom"
const OPEN_GROUP := "shop_sheet_open"  # ShopSheet.OPEN_GROUP

var K_Card: GDScript
var K_Sheet: GDScript
var K_UiBoosts: GDScript
var K_Catalog: GDScript

var _backup := ""
var _fails := 0
var _gs: Node
var _hub: Node
var _nav: Node


func _initialize() -> void:
	K_Card = load(TRACK_CARD)
	K_Sheet = load(TRACK_SHEET)
	K_UiBoosts = load(UI_BOOSTS)
	K_Catalog = load(CATALOG)
	call_deferred("_run")


func _fail(msg: String) -> void:
	_fails += 1
	push_error("shop_boost_tracks_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_gs.set("save_async_enabled", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.call("set_active_season", SID)
	_nav = root.get_node("SceneRouter").get("back_nav") as Node
	if _nav == null:
		_fail("SceneRouter has no BackNav")
	TouchDrive.reset()
	TouchDrive.phone = TouchDrive.phone_supported(self)
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		_done()
		return
	await SmokeWait.hub_page(MetaHubPages.MAIN)
	await _frames(4)
	_hub = current_scene
	_hub.call("go_to_page", MetaHubPages.SHOP, false)
	var page_node := await SmokeWait.hub_page(MetaHubPages.SHOP)
	await _frames(4)
	var shop := _shop_of(page_node)
	if shop == null:
		_fail("Shop screen not found")
		_done()
		return
	shop.call("select_tab", "boosters", false)
	await _frames(4)
	var boosters := shop.call("get_page", "boosters") as ScrollContainer
	if boosters == null:
		_fail("Boosters page not found")
		_done()
		return
	var magnet := _check_cards(shop, boosters)
	if magnet != null:
		await _check_preview(boosters, magnet)
	_done()


func _shop_of(page_node: Node) -> Node:
	if page_node == null:
		return null
	for n in [page_node] + page_node.find_children("*", "", true, false):
		if (n as Node).has_method("add_sheet") and (n as Node).has_method("get_page"):
			return n
	return null


# --- 1 ---


func _check_cards(shop: Node, boosters: Node) -> Control:
	var rows: Array[Dictionary] = []
	for sec in K_Catalog.call("section_ids"):
		for r in K_Catalog.call("rows_in", sec):
			if not str((r as Dictionary).get("track", "")).is_empty():
				rows.append(r)
	if rows.size() != 4:
		_fail("the catalog should have 4 track rows, got %d" % rows.size())
	var order: Array = BoostersProbe.layout_order(shop)
	var last := -1
	var magnet: Control = null
	for r in rows:
		var id := str(r["id"])
		var track := str(r["track"])
		var card := shop.call("get_booster_card", id) as Control
		if card == null or not K_Card.instance_has(card):
			_fail("Shop Boosters row %s should be the U3b track card, got %s" % [id, str(card)])
			continue
		if str(card.get("track")) != track:
			_fail("row %s: card track %s, want %s" % [id, str(card.get("track")), track])
		if not card.is_visible_in_tree():
			_fail("row %s: the track card should be visible" % id)
		if boosters.call("get_card", track) != card:
			_fail("get_card('%s') should return the %s card (U3b smokes look a card up by its track)" % [track, id])
		var at := order.find(id)
		if at < 0:
			_fail("Boosters layout %s has no %s" % [str(order), id])
		elif at < last:
			_fail("track rows out of catalog order: %s" % str(order))
		last = maxi(last, at)
		if track == "magnet":
			magnet = card
	return magnet


# --- 2, 3 ---


func _check_preview(boosters: ScrollContainer, card: Control) -> void:
	boosters.ensure_control_visible(card)
	await _frames(3)
	boosters.scroll_vertical = maxi(0, boosters.scroll_vertical - 200)
	await _frames(3)
	var vis: Vector2 = card.get_global_transform() * (K_Card.VIS_POS + K_UiBoosts.VIGNETTE * 0.5)
	await TouchDrive.tap(self, vis)
	await TouchDrive.wait(self, 1.0)
	var sheet: Control = null
	for s in get_nodes_in_group(OPEN_GROUP):
		if K_Sheet.instance_has(s):
			sheet = s as Control
	if sheet == null:
		_fail("a finger tap on the Magnet card should open the track preview (open sheets: %s)" % str(get_nodes_in_group(OPEN_GROUP)))
		return
	if str(sheet.get("track")) != "magnet":
		_fail("the preview should show magnet, shows %s" % str(sheet.get("track")))
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	root.go_back_requested.emit()
	await create_timer(0.8).timeout
	if bool(sheet.call("is_open")):
		_fail("Back should close the track preview")
	if _nav != null and str(_nav.get("last_action")) != "screen":
		_fail("Back on the track preview: BackNav action %s, expected screen" % str(_nav.get("last_action")))
	if int(_hub.call("current_page_index")) != MetaHubPages.SHOP:
		_fail("Back on the track preview should stay on Shop, page %d" % int(_hub.call("current_page_index")))


func _done() -> void:
	TouchDrive.reset()
	CampSmokeUtil.restore_save(self, _backup)
	if _fails > 0:
		push_error("shop_boost_tracks_smoke: %d failure(s)" % _fails)
		quit(1)
		return
	print("shop_boost_tracks_smoke OK")
	quit(0)

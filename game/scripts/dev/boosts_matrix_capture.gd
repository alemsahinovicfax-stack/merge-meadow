extends SceneTree

## Dev (U3b · Boosts): slike za matricu omjera (screen-matrix.ps1 -Script … -Offscreen, ili jedan
## prozor van ekrana s --resolution). PNG ide u $MM_OUT/<MM_TAG>_<slika>.png:
##   shop_cards        Shop › Boosters: 4 kartice traka (vinjete pečene)
##   home_boosts       Home Boosts sheet (krug 8: 4 Home kartice jezikom Shopa, vinjete pečene)
##   home_boosts_bought  isti sheet 0,3 s poslije kupovine Loot Boosta jednim tapom („✓ Lv 2", let #17)
##   home_boosts_max   Magnet na Lv 4 (kartica „yours", „✓ Max", „Top level")
##   preview_<trak>    pregled otvoren s Homea (Auto Merge, Magnet, Twin Seeds, Loot Boost)
##   magnet_kept       pregled iz Shopa: red „Uses flowers saved for …" u dva reda (odluka 17)
##   preview_magnet_rm Reduce motion (mirna slika)
## Stanje: Magnet Lv 2, Loot Lv 1, Twin Lv 0, Auto Merge Lv 3; Twin fali cvijet (dugme „fali").

## greske-katalog #46: klase koje zovu autoload učitavaju se tek u _initialize (poslije autoloada).
## = GameState.UPGRADE_TRACKS (smoke s -s ne smije imenovati autoload, greske-katalog #46).
const TRACKS: Array[String] = ["magnet", "loot", "twin", "automerge"]
var K_BoostTrackCard: GDScript

const SID := "country_bloom"
const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")

var _out := ""
var _tag := "cap"
var _gs: Node
var _hub: Node
var _home: Node
var _backup := ""


func _initialize() -> void:
	K_BoostTrackCard = load("res://scripts/ui/boosts/boost_track_card.gd")
	call_deferred("_go")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _shot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	var path := _out.path_join("%s_%s.png" % [_tag, shot])
	root.get_texture().get_image().save_png(path)
	print("captured %s" % path)


func _set_level(track: String, level: int) -> void:
	var row: Dictionary = _gs.call("_upgrade_row", SID)
	row[track] = level
	if track == "magnet":
		_gs.set("magnet_level", level)
	elif track == "loot":
		_gs.set("multiplier_level", level)


func _state() -> void:
	var stash := {}
	for lv in UiCamp.UP_LEVELS:
		stash[str(_gs.call("upgrade_flower_type", SID, lv))] = 30
	stash[str(_gs.call("upgrade_flower_type", SID, 0))] = 1
	_gs.set("garden_crystal_stash", stash)
	_gs.set("wallet_coins", 2400)
	_set_level("magnet", 2)
	_set_level("loot", 1)
	_set_level("twin", 0)
	_set_level("automerge", 3)


func _go() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(_out)
	var t := OS.get_environment("MM_TAG")
	if not t.is_empty():
		_tag = t
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.call("set_active_season", SID)
	_state()
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		push_error("boosts_matrix_capture: hub load failed")
		_end()
		return
	_home = await SmokeWait.hub_page(MetaHubPages.MAIN)
	await _frames(6)
	_hub = current_scene
	var stage: Node = _home.get_node("%SeasonStage")
	stage.call("open_season_field")
	await SmokeWait.until(func() -> bool: return not bool(stage.call("is_field_transitioning")), 20.0)
	await create_timer(0.8).timeout

	# Shop › Boosters
	var card := await _shop_cards()
	await _shot("shop_cards")

	# Home Boosts sheet + pregledi
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await create_timer(0.6).timeout
	_home.call("_open_upgrades_sheet")
	await create_timer(0.6).timeout
	await _home_vignettes()
	await _shot("home_boosts")
	_home.call("_on_upgrade_buy", "loot")
	await create_timer(0.3).timeout
	await _shot("home_boosts_bought")
	await create_timer(1.0).timeout
	_set_level("magnet", 4)
	_home.call("_refresh_field_upgrades", true)
	await _home_vignettes()
	await _shot("home_boosts_max")
	_set_level("magnet", 2)
	_set_level("loot", 1)
	_home.call("_refresh_field_upgrades", true)
	await _home_vignettes()
	for track in ["automerge", "magnet", "twin", "loot"]:
		_home.call("_on_upgrade_preview", track)
		await create_timer(1.6).timeout
		await _shot("preview_%s" % track)
		var preview := _home.call("get_boost_preview") as Control
		if preview != null:
			preview.close(false)
		await _frames(4)
	_gs.set("reduce_motion", true)
	_home.call("_on_upgrade_preview", "magnet")
	await create_timer(0.8).timeout
	await _shot("preview_magnet_rm")
	var rm_preview := _home.call("get_boost_preview") as Control
	if rm_preview != null:
		rm_preview.close(false)
	_gs.set("reduce_motion", false)
	_home.call("_close_upgrades_sheet")

	# Red „Uses flowers saved for …" (pregled iz Shopa)
	var star3 := str(_gs.call("star3_type_id_for_season", SID))
	var reserve := int(_gs.call("upgrade_flower_reserve", star3))
	for lv in UiCamp.UP_LEVELS:
		if str(_gs.call("upgrade_flower_type", SID, lv)) == star3:
			_set_level("magnet", lv)
			_gs.set("garden_crystal_stash", {star3: UiCamp.upgrade_flower_cost(lv) + maxi(0, reserve - 1)})
			break
	card = await _shop_cards()
	var sheet: Control = card.sheet_for_card() if card != null else null
	if sheet != null:
		sheet.open_track("magnet")
		await create_timer(1.4).timeout
		await _shot("magnet_kept")
		sheet.close(false)
	_end()


## Shop › Boosters s 4 kartice traka (U3a ih stavlja u stranicu; bez U3a ih ova skripta doda na vrh
## prave liste stranice). Čeka da se vinjete ispeku. Vraća Magnet karticu.
func _shop_cards() -> Control:
	_hub.call("go_to_page", MetaHubPages.SHOP, false)
	var page_node := await SmokeWait.hub_page(MetaHubPages.SHOP)
	await _frames(6)
	var shop: Node = null
	for n in ([page_node] + page_node.find_children("*", "", true, false)) if page_node != null else []:
		if (n as Node).has_method("add_sheet") and (n as Node).has_method("get_page"):
			shop = n
			break
	if shop == null:
		push_error("boosts_matrix_capture: no Shop screen")
		return null
	shop.call("select_tab", "boosters", false)
	await _frames(4)
	var page := shop.call("get_page", "boosters") as ScrollContainer
	var cards: Array[Control] = []
	for track in TRACKS:
		var found := page.call("get_card", track) as Control
		if K_BoostTrackCard.instance_has(found):
			cards.append(found as Control)
	if cards.is_empty():
		var content := page.get("content") as Container
		for n in content.get_children():
			if K_BoostTrackCard.instance_has(n):
				cards.append(n as Control)
		if cards.is_empty():
			var at := 0
			for track in ["automerge", "magnet", "twin", "loot"]:
				var c = K_BoostTrackCard.make_shop_card(track) as Control
				content.add_child(c)
				content.move_child(c, at)
				at += 1
				cards.append(c)
	for c in cards:
		c.refresh()
	await SmokeWait.until(func() -> bool:
		for c in cards:
			if not c.has_vignette():
				return false
		return true, 20.0)
	page.scroll_vertical = 0
	page.ensure_control_visible(cards[0])
	await create_timer(0.6).timeout
	for c in cards:
		if c.track == "magnet":
			return c
	return cards[0]


## Krug 8: Home kartice uzimaju vinjete iz istog keša kao Shop; čekaj da sve 4 budu pečene.
func _home_vignettes() -> void:
	await SmokeWait.until(func() -> bool:
		for track in TRACKS:
			var c := _home.call("get_upgrade_card", track) as Control
			if c == null or not bool(c.call("has_vignette")):
				return false
		return true, 20.0)
	await create_timer(0.3).timeout


func _end() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)

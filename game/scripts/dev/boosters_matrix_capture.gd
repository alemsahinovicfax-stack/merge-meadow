extends SceneTree

## Dev (U3a · Shop › Boosters + Support, 2026-12-29): slike u pravom hubu, na matrici omjera.
##   .\scripts\screen-matrix.ps1 -Script res://scripts/dev/boosters_matrix_capture.gd -Offscreen
## Slike $MM_OUT/<MM_TAG>_<ime>.png (root viewport, kao screen_matrix_capture):
##   b1_list        Boosters, vrh (sekcije, Merge Hint vinjeta, prst na sjemenci)
##   b2_list_end    Boosters, kraj liste (Season boosts · Loot Burst)
##   b3_sheet       Merge Hint sheet, petlja ≈ 1,8 s (sjemenka u ruci, oznaka na paru, korak 2)
##   b4_sheet_t3    petlja ≈ 4,4 s (T3 trenutak, korak 3)
##   b5_sheet_owned kupljen (sitni tekst „On automatically …", „✓ Yours")
##   b6_sheet_rm    Reduce motion, slika 2 (pill „Reduce motion")
##   s1_support     Support bez IAP (napomena, „Not available")
##   s2_support_na  oblačić „Not available in your country yet" iznad dugmeta
##   s3_support_iap Support s IAP (cijene, Restore) — samo za poređenje
## Pokretanje BEZ --headless (pravo crtanje), APPDATA na kopiji (screen-matrix.ps1 to radi).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")

var _out := ""
var _tag := ""
var _gs: Node
var _hub: Node
var _shop: Control


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _shot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("%s_%s.png" % [_tag, shot]))
	print("captured ", shot, " viewport ", root.get_visible_rect().size)


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_environment("TEMP").path_join("mm_matrix")
	DirAccess.make_dir_recursive_absolute(_out)
	_tag = OS.get_environment("MM_TAG")
	if _tag.is_empty():
		_tag = "%dx%d" % [root.size.x, root.size.y]
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("merge_hint_owned", false)
	_gs.set("wallet_coins", 8450)
	MonetizationConfig.iap_override = 0
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _frames(16)
	_hub = get_nodes_in_group("meta_hub")[0]
	var t0 := Time.get_ticks_msec()
	while (_hub.get("_pages_loaded") as Array).has(false) and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	var pager := _hub.get_node("RootVBox/SwipePager") as SwipePager
	_shop = pager.get_pages_host().get_node("Page_%d" % MetaHubPages.SHOP) as Control
	_hub.call("go_to_page", MetaHubPages.SHOP, false)
	await _wait(1.0)
	_shop.call("select_tab", "boosters", false)
	var page := _shop.call("get_page", "boosters") as Node
	t0 = Time.get_ticks_msec()
	while not bool(page.call("is_sheet_ready")) and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	await _wait(0.8)
	await _shot("b1_list")
	var scroll := _shop.call("page_node", "boosters") as ScrollContainer
	scroll.scroll_vertical = 100000
	await _wait(0.6)
	await _shot("b2_list_end")
	scroll.scroll_vertical = 0
	await _frames(4)
	# Sheet: petlja od početka.
	page.call("open_hint_sheet")
	var sheet := page.call("hint_sheet") as Node
	var stage := sheet.get("stage") as Node
	await _until_loop(stage, 1.8)
	await _shot("b3_sheet")
	await _until_loop(stage, 4.4)
	await _shot("b4_sheet_t3")
	sheet.call("close", false)
	await _frames(4)
	_gs.set("merge_hint_owned", true)
	_shop.call("refresh_shop")
	page.call("open_hint_sheet")
	await _until_loop(stage, 1.8)
	await _shot("b5_sheet_owned")
	sheet.call("close", false)
	_gs.set("merge_hint_owned", false)
	_gs.set("reduce_motion", true)
	_shop.call("refresh_shop")
	await _frames(4)
	page.call("open_hint_sheet")
	t0 = Time.get_ticks_msec()
	while int(stage.call("rm_shot")) < 1 and Time.get_ticks_msec() - t0 < 6000:
		await process_frame
	await _wait(0.3)
	await _shot("b6_sheet_rm")
	sheet.call("close", false)
	_gs.set("reduce_motion", false)
	await _frames(4)
	# Support bez IAP.
	_shop.call("select_tab", "support", false)
	_shop.call("refresh_shop")
	await _wait(0.6)
	await _shot("s1_support")
	var sup := _shop.call("get_page", "support") as Node
	var starter := sup.call("support_card", "starter_pack") as Node
	if starter != null:
		starter.emit_signal("na_tapped", "starter_pack")
		await _wait(0.35)
		await _shot("s2_support_na")
	await _wait(1.8)
	MonetizationConfig.iap_override = 1
	_shop.call("refresh_shop")
	await _wait(0.6)
	await _shot("s3_support_iap")
	MonetizationConfig.iap_override = -1
	_gs.set("merge_hint_owned", false)
	quit(0)


## Čeka da petlja pozornice dođe do `t` (u prvom ciklusu, ili u sljedećem ako je prošla).
func _until_loop(stage: Node, t: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 12000:
		var lt := float(stage.call("loop_time"))
		if lt >= t and lt < t + 0.3:
			return
		await process_frame

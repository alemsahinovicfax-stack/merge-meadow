extends SceneTree

## Dev: slike novog Campa (build 21 P10 / 10b + g4) za vlasnika — stanja iz camp-sell-cd-brief §7:
## Flowers u dvije sekcije, skok izbora, prodaja rezerve, prazan višak, bez rezerve, Seeds zaglavlje,
## tačka + svjetlucanje (3 kadra pojasa + Reduce motion), modal Sell all extra, poslije prodaje,
## footer s tačkom na Campu (Home aktivan).
## Hub se crta u SubViewport (MM_SIZE, npr. 1080x2400); prozor igre je samo nosač (ide van ekrana):
##   godot --path game --rendering-driver opengl3 --position -4000,-4000 --resolution 270x480 \
##     -s res://scripts/dev/camp_sell_capture.gd
## Env: MM_OUT (folder), MM_SIZE (default 1080x1920), MM_ONLY (zarezom, početak imena slike).
## Uvijek s APPDATA kopijom (save se i vraća na kraju — CampSmokeUtil).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SID := "country_bloom"

var _backup := ""
var _svp: SubViewport
var _out := ""
var _tag := ""
var _only: PackedStringArray = []
var _gs: Node
var _hub: Node
var _camp: Node


func _initialize() -> void:
	# Prozor je samo nosač renderera: što manji i van ekrana (Windows ponekad vrati --position na 0,0).
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(64, 64))
	DisplayServer.window_set_position(Vector2i(-12000, -12000))
	_backup = CampSmokeUtil.backup_save()
	CampSmokeUtil.camp_without_arena_jump()
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _wants(shot: String) -> bool:
	if _only.is_empty():
		return true
	for p in _only:
		if shot.begins_with(p):
			return true
	return false


func _capture(shot: String) -> void:
	await RenderingServer.frame_post_draw
	var path := _out.path_join("%s_%s.png" % [shot, _tag])
	_svp.get_texture().get_image().save_png(path)
	print("captured ", path)


func _page(index: int) -> Node:
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node_or_null("Page_%d" % index)


func _set_levels(season_id: String, magnet: int, loot: int, twin: int) -> void:
	if season_id == str(_gs.get("active_season_id")):
		_gs.set("magnet_level", magnet)
		_gs.set("multiplier_level", loot)
	var row: Dictionary = _gs.call("_upgrade_row", season_id)
	row["magnet"] = magnet
	row["loot"] = loot
	row["twin"] = twin


func _flowers(stash: Dictionary) -> void:
	_gs.set("garden_crystal_stash", stash.duplicate())
	_camp.call("_on_tab_pressed", UiCamp.TAB_FLOWERS)
	_camp.call("refresh_for_meta_hub")
	_hub.call("refresh_top_bar")
	await _wait(0.5)


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_environment("TEMP").path_join("mm_camp_sell")
	DirAccess.make_dir_recursive_absolute(_out)
	var size_txt := OS.get_environment("MM_SIZE")
	if size_txt.is_empty():
		size_txt = "1080x1920"
	var wh := size_txt.split("x")
	var vp_size := Vector2i(int(wh[0]), int(wh[1]))
	_tag = size_txt
	var only := OS.get_environment("MM_ONLY")
	if not only.is_empty():
		_only = only.split(",", false)
	print("camp_sell_capture: window at ", DisplayServer.window_get_position(), " size ", DisplayServer.window_get_size(), " viewport ", vp_size)

	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", SID)
	_gs.set("home_season_field_open", false)
	_gs.set("wallet_coins", 1240)
	_set_levels(SID, 0, 1, 1)
	_gs.set("seed_bag", {"clover": 13, "daisy": 6, "buttercup": 9, "tulip": 4, "sunflower": 3, "pumpkin": 2})
	_gs.set("garden_crystal_stash", {})
	(_gs.get("flower_extra_domain") as Object).set("seen", {})

	_svp = SubViewport.new()
	_svp.size = vp_size
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	_hub = (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	_svp.add_child(_hub)
	await _frames(30)
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _wait(0.8)
	_camp = _page(MetaHubPages.CAMP)
	var tulip := str(_gs.call("season_flower_by_slot", SID, 0))
	var sunflower := str(_gs.call("season_flower_by_slot", SID, 1))
	var pumpkin := str(_gs.call("season_flower_by_slot", SID, 2))
	var req := SeasonCatalog.get_def("frost_orchard").t3_flowers_required
	var split := {pumpkin: req + 10, "daisy": 4, "clover": 7, tulip: 3, sunflower: 12}

	# 1. Vrsta u obje sekcije (pumpkin), samo gore (daisy, clover), samo dole (tulip, sunflower).
	if _wants("flowers_split"):
		await _flowers(split)
		await _capture("flowers_split")

	# 2. Oba čipa bundeve na ekranu: izabran daisy → tap na donji pumpkin → izbor skoči gore
	# (kadar prije, usred skoka s bljeskom, kraj).
	if _wants("flowers_jump"):
		await _flowers({pumpkin: req + 6, "daisy": 4, tulip: 3})
		_camp.call("_on_crystal_chip_pressed", "daisy")
		await _wait(0.3)
		await _capture("flowers_jump_0_before")
		_camp.call("_on_kept_chip_pressed", pumpkin)
		await _wait(UiCamp.T_JUMP * 0.3)
		await _capture("flowers_jump_1_pop")
		await _wait(0.6)
		await _capture("flowers_jump_2_end")

	# 3. Višak potrošen → prodaja rezerve (rozo upozorenje kao ranije).
	if _wants("flowers_reserve_sell"):
		await _flowers({pumpkin: req + 1, "daisy": 2})
		_camp.call("_on_crystal_chip_pressed", pumpkin)
		var button := _camp.get_node("%ExchangeButton")
		for _i in 2:
			CampSmokeUtil.press_hold(button)
			await _frames(1)
			button.call("end_press")
			button.set_process(true)
			await _wait(0.2)
		await _wait(0.4)
		await _capture("flowers_reserve_sell")

	# 4. Ništa viška: gore prazna linija, dole pun.
	if _wants("flowers_nothing_extra"):
		await _flowers({pumpkin: 18, tulip: 4, sunflower: 7})
		await _capture("flowers_nothing_extra")

	# 5. Bez rezerve: sve sezone otključane, boostovi na maxu.
	if _wants("flowers_no_reserve"):
		var unlocked: Array = (_gs.get("seasons_domain") as Object).get("unlocked")
		var before := unlocked.duplicate()
		for id in ["frost_orchard", "lantern_meadow", "amber_canopy"]:
			if not unlocked.has(id):
				unlocked.append(id)
		for id in unlocked:
			_set_levels(str(id), 4, 4, 4)
		await _flowers({pumpkin: 9, "daisy": 4, "clover": 7, tulip: 6})
		await _capture("flowers_no_reserve")
		unlocked.clear()
		unlocked.append_array(before)
		_set_levels(SID, 0, 1, 1)
		_gs.set("garden_crystal_stash", {})

	# 6. Seeds: jedno zaglavlje (bez novog viška — Flowers bez tačke).
	if _wants("seeds_header"):
		_gs.set("garden_crystal_stash", {pumpkin: 12})
		_camp.call("_on_tab_pressed", UiCamp.TAB_SEEDS)
		_camp.call("refresh_for_meta_hub")
		await _wait(0.5)
		await _capture("seeds_header")

	# 7. Seeds aktivan, Flowers ima novi višak: tačka + pojas (3 kadra), pa Reduce motion.
	if _wants("seeds_active_dot"):
		(_gs.get("flower_extra_domain") as Object).set("seen", {})
		_gs.set("garden_crystal_stash", split)
		_camp.call("_on_tab_pressed", UiCamp.TAB_SEEDS)
		_camp.call("refresh_for_meta_hub")
		_hub.call("refresh_top_bar")
		await _wait(0.5)
		var tab: Node = _camp.get("flowers_tab")
		var notify := tab.get_node_or_null("TabNotify")
		var frames := [0.18, 0.30, 0.42]
		for i in frames.size():
			if notify != null:
				notify.call("freeze_at", UiCamp.SHIMMER_SWEEP * float(frames[i]) / 0.6)
			await _frames(2)
			await _capture("seeds_active_dot_%d" % (i + 1))
		if notify != null:
			notify.call("freeze_at", -1.0)
		_gs.set("reduce_motion", true)
		_camp.call("refresh_for_meta_hub")
		await _wait(0.3)
		await _capture("seeds_active_dot_rm")
		_gs.set("reduce_motion", false)
		_camp.call("refresh_for_meta_hub")

	# 8. Footer: Home aktivan, Camp ima tačku uz Journal pilulu s brojem.
	if _wants("footer_camp_dot"):
		(_gs.get("flower_extra_domain") as Object).set("seen", {})
		_gs.set("garden_crystal_stash", split)
		var journal_news: Dictionary = _gs.get("collection_journal_pending")
		for id in ["clover", "daisy", "tulip"]:
			journal_news[id] = 1
		_hub.call("go_to_page", MetaHubPages.MAIN, false)
		_hub.call("refresh_top_bar")
		await _wait(1.0)
		await _capture("footer_camp_dot")
		_hub.call("go_to_page", MetaHubPages.CAMP, false)
		await _wait(0.8)

	# 9. Sell all extra: potvrda, pa poslije prodaje (novčići u letu, pa smireno).
	if _wants("sell_all"):
		await _flowers(split)
		_camp.call("open_sell_all_confirm")
		await _wait(0.6)
		await _capture("sell_all_confirm")
		_camp.call("confirm_sell_all")
		await _wait(0.22)
		await _capture("sell_all_done_1_coins")
		await _wait(1.4)
		await _capture("sell_all_done_2")

	CampSmokeUtil.restore_save(self, _backup)
	quit(0)

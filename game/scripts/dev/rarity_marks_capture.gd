extends SceneTree

## Build 24 · K10 — slike znaka rijetkosti za docs/06-production/build-24/rijetkost-oblik.md,
## svaka i kroz sivi filter (`_sivo`): u sivoj slici se tri rijetkosti razlikuju samo oblikom.
##   k10_0_znakovi        tri znaka (24, 30 i uvećan 48) na sve tri pozadine rijetkosti i na kremu
##   k10_1_camp_seeds     Camp Seeds (čipovi + Trade bar)
##   k10_2_camp_flowers   Camp Flowers
##   k10_3_journal        Journal
##   k10_4_home           Home kartica sezone + korpa na polju
##   k10_5_korpa          picker korpe
##   k10_6_popupi         čip nagrade, „You need more seeds!“ pločica, Boosts
##   k10_7_settings       Settings → Gameplay „Rarity shapes“
##   k10_8_iskljuceno     Journal s isključenim prekidačem
## Pravi hub u SubViewportu 1080 × 1920. BEZ --headless, prozor van ekrana, bez zvuka:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 360x640 -s res://scripts/dev/rarity_marks_capture.gd
## PNG ide u $MM_OUT (zadano docs/06-production/build-24/arena-slike; slike se ne commitaju).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SID := "country_bloom"
const SETTINGS_CFG := "user://settings.cfg"

var _svp: SubViewport
var _out := ""
var _gs: Node
var _hub: Node
var _backup := ""
var _settings_backup := ""


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _capture(shot: String, crop: Rect2i = Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var img := _svp.get_texture().get_image()
	if img == null or img.is_empty():
		push_error("rarity_marks_capture: empty image for %s (needs a renderer, not --headless)" % shot)
		return
	if crop.size.x > 0:
		img = img.get_region(crop.intersection(Rect2i(Vector2i.ZERO, img.get_size())))
	img.save_png(_out.path_join("%s.png" % shot))
	# Sivi filter (svjetlina): boje nestanu, ostane oblik.
	var gray := img.duplicate() as Image
	gray.convert(Image.FORMAT_L8)
	gray.convert(Image.FORMAT_RGBA8)
	gray.save_png(_out.path_join("%s_sivo.png" % shot))
	print("captured ", shot)


func _page(index: int) -> Node:
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node_or_null("Page_%d" % index)


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("res://").path_join("../docs/06-production/build-24/arena-slike").simplify_path()
	DirAccess.make_dir_recursive_absolute(_out)
	_backup = CampSmokeUtil.backup_save()
	if FileAccess.file_exists(SETTINGS_CFG):
		_settings_backup = FileAccess.get_file_as_string(SETTINGS_CFG)
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", true)
	_gs.set("_debug_leftover_bag_applied", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", SID)
	_gs.set("seed_unlock_index", SeedUnlockConfig.chain_size() - 1)
	var found := {}
	for id in SeedCatalog.types_for_season(SID):
		found[id] = true
		_gs.call("record_seed_pickup_lifetime", id, 1)
	_gs.set("discovered_blooms", found)
	_gs.set("collection_kept_tiers", {"clover": 3, "daisy": 2, "tulip": 3, "sunflower": 2, "pumpkin": 3, "buttercup": 1})
	_gs.set("seed_bag", {"clover": 13, "daisy": 9, "tulip": 6, "sunflower": 7, "pumpkin": 9})
	_gs.set("garden_crystal_stash", {"clover": 3, "tulip": 2, "pumpkin": 5})
	_gs.set("loadout_type_id", "tulip")
	_gs.set("wallet_coins", 380)
	UiPalette.rarity_shapes = true
	_svp = SubViewport.new()
	_svp.size = Vector2i(1080, 1920)
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	await _shot_marks_board()
	_hub = (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	_svp.add_child(_hub)
	await _wait(1.5)
	await _shots_camp()
	await _shots_journal("k10_3_journal")
	await _shots_home()
	await _shots_popups()
	await _shots_settings()
	await _shots_journal("k10_8_iskljuceno")
	UiPalette.rarity_shapes = true
	if _settings_backup.is_empty():
		if FileAccess.file_exists(SETTINGS_CFG):
			DirAccess.remove_absolute(SETTINGS_CFG)
	else:
		var f := FileAccess.open(SETTINGS_CFG, FileAccess.WRITE)
		f.store_string(_settings_backup)
		f.close()
	CampSmokeUtil.restore_save(self, _backup)
	print("rarity_marks_capture OK")
	quit(0)


class _Board extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#FFF8F0"))
		var bgs := [UiPalette.RARITY_BG_1, UiPalette.RARITY_BG_2, UiPalette.RARITY_BG_3, Color("#FFF8F0")]
		var sizes := [UiPalette.RARITY_MARK_SMALL, UiPalette.RARITY_MARK_SIZE, 48.0]
		for b in bgs.size():
			var y := 40.0 + float(b) * 150.0
			draw_rect(Rect2(40, y, 1000, 120), bgs[b])
			var x := 90.0
			for r in [1, 2, 3]:
				for s in sizes:
					UiPalette.draw_rarity_mark(self, Vector2(x, y + 60.0), r, s)
					x += 50.0 + s
				x += 60.0


func _shot_marks_board() -> void:
	var board := _Board.new()
	board.size = Vector2(1080, 660)
	_svp.add_child(board)
	await _wait(0.2)
	await _capture("k10_0_znakovi", Rect2i(0, 0, 1080, 660))
	board.queue_free()
	await _frames(2)


func _shots_camp() -> void:
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _wait(0.8)
	var camp := _page(MetaHubPages.CAMP)
	camp.call("refresh_for_meta_hub")
	await _wait(0.4)
	camp.call("_on_seed_chip_pressed", "pumpkin")
	await _wait(0.6)
	await _capture("k10_1_camp_seeds")
	camp.call("_on_tab_pressed", UiCamp.TAB_FLOWERS)
	await _wait(0.6)
	await _capture("k10_2_camp_flowers")


func _shots_journal(name: String) -> void:
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	await _wait(1.6)
	await _capture(name)
	await _capture(name + "_izrez", Rect2i(0, 200, 1080, 760))


func _shots_home() -> void:
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _wait(0.8)
	var home := _page(MetaHubPages.MAIN)
	var stage: Node = home.get_node("%SeasonStage")
	stage.call("show_season", SID, false)
	await _wait(0.6)
	await _capture("k10_4_home")
	stage.call("open_season_field", SID, false)
	for _w in 240:
		if bool(stage.call("is_field_transitioning")):
			await _wait(0.02)
		else:
			break
	home.call("_refresh_basket_card")
	await _wait(0.5)
	await _capture("k10_4_home_polje_izrez", Rect2i(560, 150, 520, 560))
	home.call("_open_basket_picker")
	await _wait(0.8)
	await _capture("k10_5_korpa")
	home.call("_close_basket_picker")
	await _wait(0.6)
	# Boosts se otvara samo na otvorenom polju sezone.
	home.call("_open_upgrades_sheet")
	await _wait(0.8)
	await _capture("k10_6_boosts")
	home.call("_close_upgrades_sheet")
	await _wait(0.6)
	stage.call("close_season_field", false)
	await _wait(0.4)


func _shots_popups() -> void:
	# Vlastiti sloj iznad huba (hub crta header i karticu u svojim CanvasLayerima).
	var layer := CanvasLayer.new()
	layer.layer = 100
	_svp.add_child(layer)
	var holder := Control.new()
	holder.size = Vector2(1080, 700)
	layer.add_child(holder)
	var bg := ColorRect.new()
	bg.color = Color("#FFF8F0")
	bg.size = holder.size
	holder.add_child(bg)
	var x := 40.0
	for t in ["clover", "tulip", "pumpkin"]:
		var chip: Control = (load("res://scripts/ui/popup/reward_chip.gd") as Script).new().setup("flower", t, 3)
		chip.position = Vector2(x, 60)
		holder.add_child(chip)
		x += 340.0
	x = 40.0
	for t in ["daisy", "sunflower", "pumpkin"]:
		var tile: Control = (load("res://scripts/ui/popup/need_seed_tile.gd") as Script).new().setup(t, 2)
		tile.position = Vector2(x, 260)
		holder.add_child(tile)
		x += 340.0
	await _wait(0.4)
	await _capture("k10_6_popupi", Rect2i(0, 0, 1080, 600))
	layer.queue_free()
	await _frames(2)


func _shots_settings() -> void:
	(_hub.get_node("RootVBox/TopBar/Panel/HBox/SettingsButton") as Control).emit_signal("clicked")
	await _wait(0.8)
	var screen := _hub.get_node_or_null("SettingsScreen")
	if screen == null:
		push_error("rarity_marks_capture: Settings did not open")
		return
	var row := screen.find_child("ToggleRow_rarity_shapes", true, false) as Control
	(screen.get("_scroll") as ScrollContainer).ensure_control_visible(row)
	await _wait(0.4)
	await _capture("k10_7_settings")
	screen.call("_on_toggle", "rarity_shapes")
	await _wait(0.5)
	await _capture("k10_7_settings_iskljuceno")
	screen.call("close")
	await _wait(0.6)

extends SceneTree

## Build 22 (P11-C, želja vlasnika 2026-12-23): svaka sezona ima svoj plijen — na pravom hubu:
##  · otvoreno polje Country Bloom: Camp Seeds ima samo Country Bloom sjeme, Flowers samo njeno
##    cvijeće, header broji samo nju, vreća u Areni broji samo nju;
##  · Home → polje Frost Orchard: Camp i Arena odmah pokazuju samo Frost Orchard;
##  · ništa se ne izgubi ni ne pomiješa (cijela vreća i stash isti poslije prebacivanja).
## Pokretanje: godot --headless --path game -s res://scripts/dev/season_inventory_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const DEBUG_GD := "res://scripts/autoload/game_state_debug.gd"
const BAG := {"clover": 12, "daisy": 6, "frost_snowdrop": 9, "ice_crocus": 5}
const STASH := {"daisy": 4, "frost_snowdrop": 3}

var _backup := ""
var _failed := false
var _had_flags := false
var _flags_backup := ""
var _gs: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("season_inventory_smoke: %s" % msg)


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _chip_types(grid: Node) -> Array:
	var out: Array = []
	for c in grid.get_children():
		if c.has_method("get_type_id"):
			out.append(str(c.call("get_type_id")))
	out.sort()
	return out


func _check_page(hub: Node, host: Node, label: String, seeds: Array, flowers: Array, seed_sum: int, flower_sum: int) -> void:
	hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _wait(1.0)
	var camp: Node = host.get_node("Page_%d" % MetaHubPages.CAMP)
	if str(camp.get("_active_tab")) != "seeds":
		camp.call("_on_tab_pressed", "seeds")
		await _wait(0.4)
	var got := _chip_types(camp.get("seed_bag_grid"))
	if got != seeds:
		_fail("%s: Camp Seeds should show %s, shows %s" % [label, seeds, got])
	camp.call("_on_tab_pressed", "flowers")
	await _wait(0.4)
	var fl := _chip_types(camp.get("crystal_grid"))
	fl.append_array(_chip_types(camp.get("kept_grid")))
	fl.sort()
	if fl != flowers:
		_fail("%s: Camp Flowers should show %s, shows %s" % [label, flowers, fl])
	camp.call("_on_tab_pressed", "seeds")
	var seeds_label := hub.get("seeds_label") as Label
	var flowers_label := hub.get("flowers_label") as Label
	if seeds_label != null and seeds_label.text != str(seed_sum):
		_fail("%s: header seeds %s, want %d" % [label, seeds_label.text, seed_sum])
	if flowers_label != null and flowers_label.text != str(flower_sum):
		_fail("%s: header flowers %s, want %d" % [label, flowers_label.text, flower_sum])
	hub.call("go_to_page", MetaHubPages.ARENA, false)
	await _wait(1.0)
	var arena: Node = host.get_node("Page_%d" % MetaHubPages.ARENA)
	var bag: Node = arena.get("_seed_bag")
	if bag != null and int(bag.call("get_seed_count")) != seed_sum:
		_fail("%s: Arena bag counts %d, want %d" % [label, int(bag.call("get_seed_count")), seed_sum])
	for t in _gs.call("get_bag_preview_types", 6):
		if not seeds.has(str(t)):
			_fail("%s: Arena bag preview shows %s from another season" % [label, t])


func _run() -> void:
	_gs = root.get_node("GameState")
	await process_frame
	# Razvojna vreća („Test seeds") bi u debug buildu prepisala vreću pri otvaranju Arene.
	var dbg = load(DEBUG_GD)
	_had_flags = FileAccess.file_exists(dbg.DEV_FLAGS_PATH)
	_flags_backup = FileAccess.get_file_as_string(dbg.DEV_FLAGS_PATH) if _had_flags else ""
	dbg.set_test_bag_enabled(false)
	_gs.set("reduce_motion", true)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	(_gs.get("seasons_domain").get("unlocked") as Array).append("frost_orchard")
	_gs.call("set_active_season", "country_bloom")
	_gs.call("mark_tutorial_complete")
	_gs.set("seed_bag", BAG.duplicate())
	_gs.set("garden_crystal_stash", STASH.duplicate())
	_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
	# Stanje, ne vrijeme (#115): stranice huba se učitavaju u pozadini (pod punim CPU-om i 20+ s).
	var menu: Node = await SmokeWait.hub_page(MetaHubPages.MAIN)
	if menu == null:
		_fail("hub never loaded")
		_restore_flags()
		CampSmokeUtil.restore_save(self, _backup)
		print("season_inventory_smoke FAILED")
		quit(1)
		return
	await process_frame
	await process_frame
	var hub: Node = current_scene
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var stage: Node = menu.get_node("%SeasonStage")

	stage.call("open_season_field", "country_bloom", false)
	await _wait(0.8)
	await _check_page(hub, host, "Country Bloom", ["clover", "daisy"], ["daisy"], 18, 4)

	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _wait(0.8)
	stage.call("close_season_field", false)
	await _wait(0.5)
	stage.call("open_season_field", "frost_orchard", false)
	await _wait(0.8)
	if str(_gs.get("active_season_id")) != "frost_orchard":
		_fail("opening the Frost Orchard field should make it the active season")
	await _check_page(hub, host, "Frost Orchard", ["frost_snowdrop", "ice_crocus"], ["frost_snowdrop"], 14, 3)

	if _gs.get("seed_bag") != BAG or _gs.get("garden_crystal_stash") != STASH:
		_fail("switching seasons must not lose or mix loot (bag %s, stash %s)" % [_gs.get("seed_bag"), _gs.get("garden_crystal_stash")])

	_restore_flags()
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("season_inventory_smoke FAILED")
		quit(1)
		return
	print("season_inventory_smoke OK")
	quit(0)


func _restore_flags() -> void:
	var dbg_end = load(DEBUG_GD)
	if _had_flags:
		var f := FileAccess.open(dbg_end.DEV_FLAGS_PATH, FileAccess.WRITE)
		f.store_string(_flags_backup)
		f.close()
	elif FileAccess.file_exists(dbg_end.DEV_FLAGS_PATH):
		DirAccess.remove_absolute(dbg_end.DEV_FLAGS_PATH)

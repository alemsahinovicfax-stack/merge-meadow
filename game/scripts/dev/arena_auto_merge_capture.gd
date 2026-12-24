extends SceneTree

## Build 22 · Auto Merge — slike za izvještaj (boost-auto-merge.md, boost-auto-merge-izvjestaj.md):
##   A  Home → Boosts sheet: kartica Auto Merge na nivoima 0–4 (cijeli sheet + izrez kartice),
##      dugme Boosts s 4 reda tačkica; MM_VP=1080x1920 daje najniži telefon (16:9) da se vidi da sheet stane;
##   B  Arena: prije spoja (značka puni prsten), u letu (S-luk, mint prsten „par“), spoj (vrtlog + pop),
##      poslije; isto u letu s Reduce motion (ravna linija).
## BEZ --headless (treba renderer), prozor van ekrana, APPDATA kopija:
##   godot --path game --rendering-driver opengl3 --position -12000,-12000 --resolution 360x640 \
##         -s res://scripts/dev/arena_auto_merge_capture.gd
## PNG ide u $MM_OUT (zadano docs/06-production/build-22/boost-auto-merge-slike).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SID := "country_bloom"
const DT := 1.0 / 60.0

var _svp: SubViewport
var _out := ""
var _aspect := ""
var _gs: Node
var _backup := ""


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
	if crop.size.x > 0:
		img = img.get_region(crop.intersection(Rect2i(Vector2i.ZERO, img.get_size())))
	var path := _out.path_join("%s.png" % shot)
	img.save_png(path)
	print("captured ", path)


func _set_upgrades(magnet: int, loot: int, twin: int, auto_merge: int) -> void:
	_gs.set("magnet_level", magnet)
	_gs.set("multiplier_level", loot)
	var row: Dictionary = _gs.call("_upgrade_row", SID)
	row["magnet"] = magnet
	row["loot"] = loot
	row["twin"] = twin
	row["automerge"] = auto_merge


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = ProjectSettings.globalize_path("res://").path_join("../docs/06-production/build-22/boost-auto-merge-slike").simplify_path()
	DirAccess.make_dir_recursive_absolute(_out)
	_backup = CampSmokeUtil.backup_save()
	var vp := OS.get_environment("MM_VP")
	var vp_size := Vector2i(1080, 1920) if vp == "1080x1920" else Vector2i(1080, 2400)
	_aspect = "16x9" if vp_size.y == 1920 else "20x9"
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.set("reduce_motion", false)
	_gs.set("last_daily_chest_day", "")
	_gs.call("set_active_season", SID)
	_svp = SubViewport.new()
	_svp.size = vp_size
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	if OS.get_environment("MM_PART") != "arena":
		await _sheet_shots()
	if OS.get_environment("MM_PART") != "sheet":
		await _arena_shots()
	CampSmokeUtil.restore_save(self, _backup)
	print("arena_auto_merge_capture OK")
	quit(0)


# ── A: Boosts sheet ──────────────────────────────────────────────────────────

func _sheet_shots() -> void:
	var hub: Node = (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	_svp.add_child(hub)
	await _frames(30)
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(10)
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var home: Node = host.get_node("Page_%d" % MetaHubPages.MAIN)
	var stage: Node = home.get_node("%SeasonStage")
	var menu: Node = home
	if not menu.has_method("_open_upgrades_sheet"):
		menu = home.find_child("MainMenu", true, false)
	var stash: Dictionary = _gs.get("garden_crystal_stash")
	stash.clear()
	stash[str(_gs.call("season_flower_by_slot", SID, 0))] = 8
	stash[str(_gs.call("season_flower_by_slot", SID, 1))] = 12
	stash[str(_gs.call("season_flower_by_slot", SID, 2))] = 6
	_gs.set("wallet_coins", 900)
	_set_upgrades(2, 1, 1, 0)
	home.call("refresh_for_meta_hub")
	hub.call("refresh_top_bar")
	stage.call("show_season", SID, false)
	await _frames(3)
	stage.call("open_season_field", SID, false)
	await _wait(1.0)
	for level in 5:
		_set_upgrades(2, 1, 1, level)
		home.call("refresh_for_meta_hub")
		menu.call("_open_upgrades_sheet")
		await _wait(0.9)
		await _capture("sheet_%s_auto_l%d" % [_aspect, level])
		var card: Control = menu.call("get_upgrade_card", "automerge")
		if card != null:
			var r := card.get_global_rect().grow(12)
			await _capture("kartica_auto_l%d" % level, Rect2i(r.position, r.size))
		menu.call("_close_upgrades_sheet")
		await _wait(0.5)
	var btn := home.find_child("UpgradesButton", true, false) as Control
	if btn != null:
		var r := btn.get_global_rect().grow(16)
		await _capture("dugme_boosts_%s" % _aspect, Rect2i(r.position, r.size))
	hub.queue_free()
	await _frames(4)


# ── B: Arena ─────────────────────────────────────────────────────────────────

func _arena_shots() -> void:
	_svp.size = Vector2i(1080, 1700)
	var row: Dictionary = _gs.call("_upgrade_row", SID)
	row["automerge"] = 4
	# Vrata Arene poslije prvog spoja: 50 sjemenki u vreći.
	_gs.set("seed_bag", {"clover": 16, "daisy": 16, "buttercup": 14, "tulip": 14})
	var arena: Control = (load("res://scenes/camp/merge_arena.tscn") as PackedScene).instantiate()
	_svp.add_child(arena)
	await _frames(10)
	arena.get_node("Bg").call("set_season", SID)
	arena.get_node("Bg").call("set_t3_level", 2.0, false)
	var auto: Node = arena.call("get_auto_merge")
	# Oblačić „Nibbs is awake" je jednokratna lekcija — ne pripada slikama boosta.
	_gs.call("mark_arena_pest_tutorial_shown")
	auto.call("set_seed", 5)
	arena.call("_on_bag_clicked")
	await _wait(1.6)
	arena.set_process(false)
	(arena.get_node("RootVBox/Playfield/MuncherPest") as Node).call("reset_to_nest")
	var pf: Control = arena.get("playfield")
	# Prije: tajmer na ~60 % (značka puni prsten).
	auto.set("_t", 1.2)
	arena.call("_process", DT)
	await _frames(3)
	await _capture("arena_1_prije")
	var badge: Control = arena.call("get_auto_merge_badge")
	var br := Rect2(pf.get_global_transform() * badge.position, badge.size * pf.get_global_transform().get_scale()).grow(60)
	await _capture("arena_znacka", Rect2i(br.position, br.size))
	# U letu: tajmer pun → par krene; snimak na pola leta.
	auto.set("_t", float(auto.call("interval")))
	auto.set("_recheck", 0.0)
	arena.call("_process", DT)
	# P13: par prvo nišani (mint prsten, miruje) — snimak nišana, pa do starta leta.
	await _frames(2)
	await _capture("arena_2a_nisan")
	while bool(auto.call("is_aiming")):
		arena.call("_process", DT)
	var fly_sec := float(auto.get("_fly_sec"))
	var steps := int(round(fly_sec * 0.5 / DT))
	for _i in steps:
		arena.call("_process", DT)
	await _frames(2)
	await _capture("arena_2_u_letu")
	var pair: Array = auto.call("flight_chips")
	if pair.size() == 2:
		var a: Vector2 = pf.get_global_transform() * (pair[0] as Control).call("get_center")
		var b: Vector2 = pf.get_global_transform() * (pair[1] as Control).call("get_center")
		var box := Rect2(a, Vector2.ZERO).expand(b).grow(150)
		await _capture("arena_2_u_letu_izrez", Rect2i(box.position, box.size))
	# Spoj: do frejma prije slijetanja ručno, pa par normalnih frejmova (tween vrtloga inače dobije
	# cijelo vrijeme ručne petlje kao prvi korak i odmah završi), pa slijetanje i snimak na ~0,06 s.
	while bool(auto.call("is_flying")) and float(auto.get("_fly_t")) + DT / float(auto.get("_fly_sec")) < 0.999:
		arena.call("_process", DT)
	await _frames(3)
	while bool(auto.call("is_flying")):
		arena.call("_process", DT)
	await _wait(0.06)
	await _capture("arena_3_spoj")
	var fx_at: Vector2 = pf.get_global_transform() * (auto.call("meet_point") as Vector2)
	await _capture("arena_3_spoj_izrez", Rect2i(Vector2i(fx_at) - Vector2i(170, 170), Vector2i(340, 340)))
	await _wait(0.7)
	arena.call("_process", DT)
	await _frames(2)
	await _capture("arena_4_poslije")
	# Reduce motion: ravna linija, bez rasta.
	_gs.set("reduce_motion", true)
	auto.set("_t", float(auto.call("interval")))
	auto.set("_recheck", 0.0)
	arena.call("_process", DT)
	while bool(auto.call("is_aiming")):
		arena.call("_process", DT)
	for _i in int(round(0.15 / DT)):
		arena.call("_process", DT)
	await _frames(2)
	await _capture("arena_5_u_letu_reduce_motion")
	while bool(auto.call("is_flying")):
		arena.call("_process", DT)
	_gs.set("reduce_motion", false)
	arena.queue_free()
	await _frames(4)

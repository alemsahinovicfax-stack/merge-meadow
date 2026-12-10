extends SceneTree

## Dev: snimke grma u runu (FIX-TEL-9a) — za svaku od 8 sezona jedan ekran s „vitrinom" grmova
## (coini 1–5, sjeme 1 / 2 komada po raritetu, ista nagrada u 5 varijanti) + izrez 2× i jedan
## kadar u igri (grm na šavu pored Pipa). Radi i sa starim API-jem grma (ključevi `type_id` /
## `variant` se tada ignorišu), pa ista skripta daje snimke PRIJE i POSLIJE.
## BEZ --headless (treba renderer):
##   godot --path game --rendering-driver opengl3 -s scripts/dev/run_bush_capture.gd -- --tag=poslije --out=C:/put
## Argumenti: --tag=<prefiks> (default poslije), --out=<folder> (default %TEMP%/mm_design/bush),
## --seasons=a,b (default svih 8).

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const BUSH_SCRIPT := "res://scripts/run/reward_bush.gd"
const SEASONS := [
	"country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy",
	"moonlit_warren", "coral_tide", "starfall_glade", "ember_fen",
]
const COLS := [270.0, 405.0, 540.0, 675.0, 810.0]
const ROWS := [600.0, 820.0, 1040.0, 1260.0]
const CROP := Rect2i(190, 470, 700, 860)
## Sezone za koje se snima i rasipanje (grm pokupljen → let u čip).
const BURST_SEASONS := ["country_bloom", "starfall_glade"]

var _backup := ""
var _svp: SubViewport
var _out := ""
var _tag := "poslije"
var _gs: Node


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait_ms(ms: int) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < ms:
		await process_frame


func _capture(shot: String, crop: Rect2i = Rect2i(), zoom: int = 1) -> void:
	await RenderingServer.frame_post_draw
	var img := _svp.get_texture().get_image()
	if crop.size.x > 0:
		img = img.get_region(crop)
	if zoom > 1:
		img.resize(img.get_width() * zoom, img.get_height() * zoom, Image.INTERPOLATE_NEAREST)
	img.save_png(_out.path_join("%s.png" % shot))
	print("captured ", shot)


func _arg(key: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return def


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_tag = _arg("tag", "poslije")
	_out = _arg("out", OS.get_environment("TEMP").path_join("mm_design").path_join("bush"))
	DirAccess.make_dir_recursive_absolute(_out)
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", true)
	_gs.call("debug_unlock_all_seasons")
	_svp = SubViewport.new()
	_svp.size = Vector2i(1080, 1920)
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(_svp)
	var list: Array = SEASONS
	var only := _arg("seasons", "")
	if not only.is_empty():
		list = only.split(",")
	for season in list:
		await _season_shots(str(season))
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)


## Tipovi sezone po raritetu (1 → prvi ★1, 2 → prvi ★2, 3 → ★3).
func _types_by_rarity(season: String) -> Dictionary:
	var out := {}
	for t in SeedCatalog.types_for_season(season):
		var r := SeedCatalog.rarity(t)
		if not out.has(r):
			out[r] = []
		(out[r] as Array).append(t)
	return out


func _bush(world: Node, season: String, at: Vector2, kind: String, amount: int, type_id: String, variant: int) -> Node2D:
	var b: Node2D = (load(BUSH_SCRIPT) as GDScript).new()
	b.call("setup", 0, season, {"kind": kind, "amount": amount, "type_id": type_id, "variant": variant})
	b.position = at
	world.add_child(b)
	return b


func _season_shots(season: String) -> void:
	_gs.set("active_season_id", season)
	_gs.call("begin_campaign_run")
	var run := (load(RUN_SCENE) as PackedScene).instantiate()
	_svp.add_child(run)
	await _frames(40)
	var player: Node2D = run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	run.set_process(false)
	var world := run.get_node("World")
	for c in world.get_children():
		c.free()
	run.set("_bush", null)
	var by_r := _types_by_rarity(season)
	var r1: Array = by_r.get(1, ["clover"])
	var r2: Array = by_r.get(2, r1)
	var r3: Array = by_r.get(3, r2)
	# Red 1: coini 1–5. Red 2: sjeme 1 / 2 po raritetu. Red 3: ista nagrada, varijante 0–4.
	# Red 4: ostale vrste sezone (po jedna i dvije).
	for i in 5:
		_bush(world, season, Vector2(COLS[i], ROWS[0]), "coin", i + 1, "", i)
	var seeds := [[r1[0], 1], [r1[0], 2], [r2[0], 1], [r2[0], 2], [r3[0], 1]]
	for i in 5:
		_bush(world, season, Vector2(COLS[i], ROWS[1]), "seed", int(seeds[i][1]), str(seeds[i][0]), i + 5)
	for i in 5:
		_bush(world, season, Vector2(COLS[i], ROWS[2]), "coin", 3, "", 10 + i * 7)
	var rest := [[r1[mini(1, r1.size() - 1)], 1], [r1[mini(2, r1.size() - 1)], 2],
		[r2[mini(1, r2.size() - 1)], 1], [r3[0], 2], [r2[mini(1, r2.size() - 1)], 2]]
	for i in 5:
		_bush(world, season, Vector2(COLS[i], ROWS[3]), "seed", int(rest[i][1]), str(rest[i][0]), 20 + i)
	await _frames(12)
	await _capture("9a_%s_vitrina_%s" % [_tag, season])
	await _capture("9a_%s_vitrina_%s_zoom" % [_tag, season], CROP, 1)
	for c in world.get_children():
		c.free()
	# Kadar u igri: grm na šavu iznad Pipa (kao u pravom runu).
	player.call("reset_lane")
	var b: Node2D = run.call("_spawn_bush", 0, player.position.y - 430.0)
	var b2: Node2D = run.call("_spawn_bush", 1, player.position.y - 860.0)
	if b2 != null:
		b2.position = Vector2(UiRun.bush_seam_x(1, 1080.0), player.position.y - 860.0)
	await _frames(12)
	await _capture("9a_%s_igra_%s" % [_tag, season])
	for c in world.get_children():
		c.free()
	run.set("_bush", null)
	if season in BURST_SEASONS:
		await _burst_shots(run, player, season, r2[0])
	run.queue_free()
	await _frames(10)


## Grm pokupljen: komadi (isti crtež koji je virio) se raspu pa lete u čip — 2 cvijeta i 5 coina.
## Reduce motion se za ovo isključi (inače 1 komad, bez lepeze).
func _burst_shots(run: Node, player: Node2D, season: String, type_id: String) -> void:
	_gs.set("reduce_motion", false)
	var at_y := player.position.y - 300.0
	var cases := [["seed", {"kind": "seed", "amount": 2, "type_id": type_id, "variant": 4}],
		["coin", {"kind": "coin", "amount": 5, "variant": 2}]]
	for cs in cases:
		var b: Node2D = run.call("_spawn_bush", 0, at_y, cs[1])
		await _frames(6)
		await _capture("9a_%s_grm_%s_%s_mir" % [_tag, cs[0], season], Rect2i(255, int(at_y) - 170, 300, 260))
		run.call("_on_bush_collected", b)
		b.free()
		run.set("_bush", null)
		await _wait_ms(230)
		await _capture("9a_%s_grm_%s_%s_let" % [_tag, cs[0], season])
		await _wait_ms(900)
	_gs.set("reduce_motion", true)

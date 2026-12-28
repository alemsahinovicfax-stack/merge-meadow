extends SceneTree

## Dev: cijena stavki build 24 #14 / #17 / #18 (docs/06-production/build-24/run.md) — A / B u
## istom procesu, naizmjenično (A, B, A, B po 2,5 s), da drift mašine ne uđe u razliku.
## MM_BENCH bira dio (prazno = svi):
##   basket  — run teče (galop, staza): Pip i traka bez korpe vs s korpom (+ Reduce motion)
##   upgrade — sheet nadogradnji: pop tačke kao prije vs let 5 cvjetića + coin (svakih 1,0 s)
##   brisk   — Endless: prvih 6 s od 0:00 (Calm) vs od 2:00 (Brisk, gušća staza)
## Prosjek i najgori frejm (ms). Pokretanje BEZ --headless (treba renderer):
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy -s scripts/dev/b24_items_bench.gd

const SEC := 2.5
const BUSH_PATH := "res://scripts/run/reward_bush.gd"

var _backup := ""
var _gs: Node
var _run: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_go")


func _avg(seconds: float, every: float, fx: Callable) -> Vector2:
	var start := Time.get_ticks_usec()
	var last := start
	var next := 0.0
	var frames := 0
	var worst := 0
	while Time.get_ticks_usec() - start < int(seconds * 1000000.0):
		var t := (Time.get_ticks_usec() - start) / 1000000.0
		if every > 0.0 and t >= next:
			fx.call()
			next = t + every
		await process_frame
		frames += 1
		var now := Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		last = now
	return Vector2((Time.get_ticks_usec() - start) / 1000.0 / frames, worst / 1000.0)


## A, B, A, B → prosjek i najgori frejm za oba.
func _ab(name: String, setup_a: Callable, fx_a: Callable, setup_b: Callable, fx_b: Callable, every: float) -> void:
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var worst_a := 0.0
	var worst_b := 0.0
	for i in 2:
		await setup_a.call()
		await _avg(0.3, every, fx_a)
		var ra := await _avg(SEC, every, fx_a)
		await setup_b.call()
		await _avg(0.3, every, fx_b)
		var rb := await _avg(SEC, every, fx_b)
		a += ra * 0.5
		b += rb * 0.5
		worst_a = maxf(worst_a, ra.y)
		worst_b = maxf(worst_b, rb.y)
	print("B24 %-12s A %.3f ms  B %.3f ms  Δ %+.3f ms  worst A %.2f / B %.2f ms" % [name, a.x, b.x, b.x - a.x, worst_a, worst_b])


func _go() -> void:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_gs = get_root().get_node("GameState")
	_gs.set("save_async_enabled", false)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("active_season_id", "country_bloom")
	_gs.set("seed_unlock_index", 4)
	var part := OS.get_environment("MM_BENCH")
	if part.is_empty() or part == "basket":
		await _bench_basket()
	if part.is_empty() or part == "upgrade":
		if has_method("_bench_upgrade"):
			await call("_bench_upgrade")
	if part.is_empty() or part == "brisk":
		if has_method("_bench_brisk"):
			await call("_bench_brisk")
	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


# --- #14 korpa na leđima -------------------------------------------------------------------

func _bench_basket() -> void:
	_gs.set("loadout_type_id", "tulip")
	_gs.call("begin_campaign_run")
	change_scene_to_file("res://scenes/run/run_scene.tscn")
	# Pozadinsko učitavanje (grmovi, cvjetovi, atlas Pipa) završi prije mjerenja.
	await _frames(300)
	_run = current_scene
	var pv: Node = _run.get_node("Player/PipVisual")
	var rail: Node = _run.get("progress_rail")
	var tex := (load(BUSH_PATH) as GDScript).call("flower_texture", "tulip") as Texture2D
	# Isti svijet za A i B: run stoji (bez novih prepreka i grmova), Pip i dalje galopira
	# (AnimationPlayer riga radi sam), traka i HUD se crtaju.
	_run.set_process(false)
	for c in _run.get_node("World").get_children():
		c.free()
	var none := func() -> void: pass
	var off := func() -> void:
		pv.call("set_basket", null)
		rail.call("set_basket", null)
	var on := func() -> void:
		pv.call("set_basket", tex)
		rail.call("set_basket", tex)
	# Zagrijavanje: prvi load SVG teksture korpe ne ulazi u mjerenje.
	on.call()
	await _frames(30)
	off.call()
	await _frames(30)
	await _ab("basket", off, none, on, none, 0.0)
	_gs.set("reduce_motion", true)
	for a: Variant in [pv.get("actor"), rail.call("pip_actor")]:
		if a != null:
			(a as UiPip).on_reduce_motion_changed()
	await _ab("basket_rm", off, none, on, none, 0.0)
	_gs.set("reduce_motion", false)
	_gs.set("loadout_type_id", "")


# --- #17 let cvijeta pri nadogradnji -------------------------------------------------------

## A = stari odziv kupovine (pop tačke 0,4 s), B = let 5 cvjetića + coin pa pop (0,65 + 0,2 s),
## oba svakih 1,0 s na otvorenom sheetu. Reduce motion = A (let se ne pušta).
func _bench_upgrade() -> void:
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", "country_bloom")
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames(60)
	var home := current_scene
	var stage: Node = home.get_node("%SeasonStage")
	stage.call("open_season_field")
	for _w in 240:
		if bool(stage.call("is_field_transitioning")):
			await create_timer(0.02).timeout
		else:
			break
	home.call("_open_upgrades_sheet")
	await _frames(90)
	var card: Node = home.call("get_upgrade_card", "loot")
	var f3 := str(_gs.call("season_flower_by_slot", "country_bloom", 2))
	var pop := func() -> void:
		card.call("_play_pop", 1, 0.35, 0.4)
	var fly := func() -> void:
		card.call("play_buy_flight", 2, f3, 5)
	# Zagrijavanje: prvi let pravi ScatterBurst, bazen i isječak teksture cvijeta.
	fly.call()
	await _frames(90)
	var none := func() -> void: pass
	await _ab("upgrade", none, pop, none, fly, 1.0)


# --- #18 Endless Calm / Brisk --------------------------------------------------------------

## Svjež Endless run (Calm od 0:00 ili Brisk od 2:00), Pip prolazi kroz prepreke (run ne staje).
func _start_endless(brisk: bool) -> void:
	_gs.call("set_active_season", "country_bloom")
	_gs.call("begin_endless_run", brisk)
	change_scene_to_file("res://scenes/run/run_scene.tscn")
	await _frames(90)
	_run = current_scene
	var player := _run.get_node("Player")
	var hit := Callable(_run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)


## A = prve sekunde Calma (0:01–0:04), B = prve sekunde Brisk (2:01–2:04: brža i gušća staza).
func _bench_brisk() -> void:
	_gs.set("loadout_type_id", "")
	var d: LevelPathDomain = _gs.get("level_path_domain")
	d.record_endless("country_bloom", 300.0)
	var calm := func() -> void:
		await _start_endless(false)
	var brisk := func() -> void:
		await _start_endless(true)
	var none := func() -> void: pass
	await _ab("brisk", calm, none, brisk, none, 0.0)
	_gs.set("run_is_endless", false)
	_gs.set("endless_start_sec", 0.0)

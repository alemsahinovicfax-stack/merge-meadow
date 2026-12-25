extends SceneTree

## Dev: cijena stavki build 24 #14 / #17 / #18 (docs/06-production/build-24/run.md) — A / B u
## istom procesu, naizmjenično (A, B, A, B po 2,5 s), da drift mašine ne uđe u razliku.
## MM_BENCH bira dio (prazno = svi):
##   basket  — run teče (galop, staza): Pip i traka bez korpe vs s korpom (+ Reduce motion)
##   upgrade — sheet nadogradnji: kupovina bez leta vs let cvjetića i coina (svakih 0,8 s)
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

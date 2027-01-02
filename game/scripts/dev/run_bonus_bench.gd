extends SceneTree

## Dev: cijena efekata build 24 (docs/06-production/build-24/run.md) — A/B u istom runu, naizmjenično
## (A, B, A, B po 2,5 s), da drift mašine ne uđe u razliku. Run je pauziran (svijet stoji):
##   idle      — obični grm vs zlatni grm na stazi (sjaj je u istom keširanom crtežu)
##   herald    — ništa vs najava zlatnog grma (iskra koja pulsira)
##   golden    — pop običnog grma vs pop zlatnog (prsten ×1,3, zlatni listovi, 2 leta, 8 iskrica,
##               „Golden bush!" + „Bush ×2"), svakih 0,6 s
##   close     — ništa vs „Close!" (6 iskrica, naljepnica, hud_worried + kap), svakih 0,6 s
##   basket    — ništa vs „Basket ×3!" (puls čipa, mint odsjaj, naljepnica), svakih 0,6 s
##   *_rm      — isto s Reduce motion
## Prosjek i najgori frejm (ms). Pokretanje BEZ --headless (treba renderer):
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy -s scripts/dev/run_bonus_bench.gd

const SEC := 2.5
const EVERY := 0.6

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


## A, B, A, B → (A prosjek, B prosjek, B najgori).
func _ab(name: String, setup_a: Callable, fx_a: Callable, setup_b: Callable, fx_b: Callable, every: float) -> void:
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var worst_a := 0.0
	var worst_b := 0.0
	for i in 2:
		setup_a.call()
		await _avg(0.3, every, fx_a)
		var ra := await _avg(SEC, every, fx_a)
		setup_b.call()
		await _avg(0.3, every, fx_b)
		var rb := await _avg(SEC, every, fx_b)
		a += ra * 0.5
		b += rb * 0.5
		worst_a = maxf(worst_a, ra.y)
		worst_b = maxf(worst_b, rb.y)
	print("BONUS %-10s A %.3f ms  B %.3f ms  Δ %+.3f ms  worst A %.2f / B %.2f ms" % [name, a.x, b.x, b.x - a.x, worst_a, worst_b])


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
	change_scene_to_file("res://scenes/run/run_scene.tscn")
	# Dovoljno da pozadinsko učitavanje (grmovi, cvjetovi) završi, kao u igri prije prvog grma (6 s).
	for _i in 300:
		await process_frame
	_run = current_scene
	_run.set("_state", 2)
	_clear()
	var player: Node2D = _run.get_node("Player")
	var pip := player.global_position
	var fx: Node2D = _run.get("bonus_fx")
	var bush_fx: Node2D = _run.get("bush_fx")
	var rail: Node = _run.get("progress_rail")
	var coin_chip: Control = _run.get("coin_chip")
	var seed_chip: Control = _run.get("seed_chip")
	var at := Vector2(pip.x - 150.0, pip.y - 60.0)
	var none := func() -> void: pass
	var plain_bush := func() -> void:
		_clear()
		_run.call("_spawn_bush", 0, 900.0, {"kind": "coin", "amount": 4, "variant": 1})
	var gold_bush := func() -> void:
		_clear()
		var g: Dictionary = _run.call("golden_reward")
		g["variant"] = 1
		_run.call("_spawn_bush", 0, 900.0, g)
	var clear := func() -> void:
		_clear()
		fx.call("clear")
	await _ab("idle", plain_bush, none, gold_bush, none, 0.0)
	var herald_off := func() -> void:
		fx.call("hide_herald")
	var herald_on := func() -> void:
		fx.call("show_herald", Vector2(at.x, 330.0))
	await _ab("herald", herald_off, none, herald_on, none, 0.0)
	fx.call("hide_herald")
	var pop_plain := func() -> void:
		bush_fx.call("play", at, "country_bloom", "coin", 5, coin_chip, "")
	var pop_gold := func() -> void:
		bush_fx.call("play_golden", at, "country_bloom", "tulip", 1, seed_chip, 8, coin_chip)
		fx.call("play_golden", at, pip, "Golden bush!")
		fx.call("play_combo", pip, "Bush ×2")
	var close := func() -> void:
		fx.call("play_close", pip, "Close!")
		rail.call("worry", true)
	var basket := func() -> void:
		fx.call("play_basket", pip, "Basket ×3!", seed_chip)
	for rm in [false, true]:
		_gs.set("reduce_motion", rm)
		var sfx := "_rm" if rm else ""
		await _ab("golden" + sfx, clear, pop_plain, clear, pop_gold, EVERY)
		await _ab("close" + sfx, clear, none, clear, close, EVERY)
		await _ab("basket" + sfx, clear, none, clear, basket, EVERY)
	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)


func _clear() -> void:
	for c in _run.get_node("World").get_children():
		c.free()
	_run.set("_bush", null)

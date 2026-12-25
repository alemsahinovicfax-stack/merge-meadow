extends SceneTree

## Build 23 (F4) — cijena brojanja coina u headeru (male-stavke.md § F4). Home stranica huba u
## SubViewportu 1080 × 1920; svakih 0,4 s novčanik +137 i refresh_top_bar (najgori slučaj: brojanje
## 0,46 s se stalno nastavlja novim ciljem, ikona stalno poskakuje). Stanja naizmjenično:
##   A  brojanje isključeno (broj skoči — kao prije F4)
##   B  brojanje uključeno
##   C  brojanje uključeno uz Reduce motion (broj skoči)
## MM_ROUNDS krugova (default 5) × MM_SEC sekundi po mjerenju (default 3), bez vsynca.
## Ispis: hub_coin_count_bench <stanje> median / avg / p95 ms.
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana, bez zvuka:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 360x640 -s res://scripts/dev/hub_coin_count_bench.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const GAIN := 137
const GAIN_EVERY_SEC := 0.4

var _backup := ""
var _gs: Node
var _hub: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Frejm-vremena (µs) kroz `sec` sekundi; svakih GAIN_EVERY_SEC novčanik + GAIN.
func _sample(sec: float) -> Array:
	var out: Array = []
	var last := Time.get_ticks_usec()
	var end := last + int(sec * 1000000.0)
	var next_gain := last
	while true:
		if Time.get_ticks_usec() >= next_gain:
			_gs.set("wallet_coins", int(_gs.get("wallet_coins")) + GAIN)
			_hub.call("refresh_top_bar")
			next_gain += int(GAIN_EVERY_SEC * 1000000.0)
		await process_frame
		var now := Time.get_ticks_usec()
		out.append(now - last)
		last = now
		if now >= end:
			break
	return out


func _set_mode(mode: String) -> void:
	_hub.set("coin_count_up_enabled", mode != "A")
	_gs.set("reduce_motion", mode == "C")


func _run() -> void:
	_gs = root.get_node("GameState")
	await process_frame
	_gs.set("save_async_enabled", false)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("wallet_coins", 480)
	var svp := SubViewport.new()
	svp.size = Vector2i(1080, 1920)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(svp)
	_hub = (load("res://scenes/meta/meta_hub.tscn") as PackedScene).instantiate()
	svp.add_child(_hub)
	await _frames(30)
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(60)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var rounds := int(OS.get_environment("MM_ROUNDS")) if OS.has_environment("MM_ROUNDS") else 5
	var sec := float(OS.get_environment("MM_SEC")) if OS.has_environment("MM_SEC") else 3.0
	var modes := ["A", "B", "C"]
	var acc := {"A": [], "B": [], "C": []}
	var counted := {"A": 0, "B": 0, "C": 0}
	for k in rounds:
		for mode in modes:
			_set_mode(mode)
			await _frames(10)
			var times := await _sample(sec)
			(acc[mode] as Array).append_array(times)
			if bool((_hub.call("coin_count_state") as Dictionary)["counting"]):
				counted[mode] = int(counted[mode]) + 1
	var names := {"A": "A jump (no count-up)", "B": "B count-up", "C": "C count-up, Reduce motion"}
	for mode in modes:
		var times: Array = acc[mode]
		times.sort()
		var n := times.size()
		var sum := 0.0
		for x in times:
			sum += float(x)
		print("hub_coin_count_bench %-26s median %.3f ms · avg %.3f ms · p95 %.3f ms · frames %d · counting at end %d/%d" % [
			names[mode], float(times[n / 2]) / 1000.0, sum / 1000.0 / n, float(times[int(n * 0.95)]) / 1000.0, n,
			int(counted[mode]), rounds])
	_hub.queue_free()
	await _frames(3)
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)

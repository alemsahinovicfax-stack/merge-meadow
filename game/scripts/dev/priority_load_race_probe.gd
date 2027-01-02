extends SceneTree

## Headless (dummy renderer): koja kombinacija threadova daje „Parameter "t" is null" u texture_2d_initialize
## (greske-katalog #518). Svaki krug učita slike bina svih skinova, a glavni thread za to vrijeme pravi i
## oslobađa male ImageTexture; pa se sve pusti (sljedeći krug ih pravi ponovo).
## MM_RACE_MODE: two_jobs (dva PriorityLoad posla odjednom), job_main (jedan posao + glavni thread),
## bg_main (BackgroundLoad / load_threaded_request + glavni thread, kao bez PriorityLoada).
## Greške se broje u stderr (run-godot .err.txt); ovdje samo krugovi i vrijeme.

const DIR := "res://assets/ui/redesign/looks/stages/"
const ROUNDS := 40

var _pl: Script
var _paths: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _collect() -> void:
	var d := DirAccess.open(DIR)
	if d == null:
		return
	for sub in d.get_directories():
		for layer: String in ["sky", "back", "front"]:
			var p: String = DIR + sub + "/" + layer + ".png"
			if ResourceLoader.exists(p):
				_paths.append(p)


func _churn(keep: Array) -> void:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for i in 20:
		keep.append(ImageTexture.create_from_image(img))
	if keep.size() > 60:
		keep.clear()


func _run() -> void:
	_pl = load("res://scripts/visual/priority_load.gd") as Script
	_collect()
	var mode := OS.get_environment("MM_RACE_MODE")
	# Poslovi moraju ići kroz niti i headless (inače PriorityLoad tamo ide kroz BackgroundLoad).
	_pl.set("use_threads", mode != "bg_main")
	print("priority_load_race_probe: mode %s · %d images" % [mode, _paths.size()])
	var t0 := Time.get_ticks_msec()
	var half: int = _paths.size() / 2
	for r in ROUNDS:
		var jobs: Array = []
		var held: Array = []
		var churn: Array = []
		match mode:
			"two_jobs":
				jobs.append(_pl.call("start", _paths.slice(0, half), "race a"))
				jobs.append(_pl.call("start", _paths.slice(half), "race b"))
			"job_main":
				jobs.append(_pl.call("start", _paths, "race"))
			"bg_main":
				for p in _paths:
					ResourceLoader.load_threaded_request(p)
		var done := false
		while not done:
			_churn(churn)
			await process_frame
			done = true
			if mode == "bg_main":
				for p in _paths:
					if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
						done = false
			else:
				for j in jobs:
					if not bool(j.call("is_done")):
						done = false
		if mode == "bg_main":
			for p in _paths:
				held.append(ResourceLoader.load_threaded_get(p))
		else:
			for j in jobs:
				for p in _paths:
					var res: Variant = j.call("take", p)
					if res != null:
						held.append(res)
		held.clear()
		jobs.clear()
		churn.clear()
		await process_frame
	print("priority_load_race_probe: %d rounds in %d ms" % [ROUNDS, Time.get_ticks_msec() - t0])
	quit(0)

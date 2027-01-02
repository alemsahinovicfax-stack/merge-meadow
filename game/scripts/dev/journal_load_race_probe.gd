extends SceneTree

## #532: izazovi headless utrku Journala. Stranica Journala traži slike scene (kao pri listanju), a glavni
## thread za to vrijeme pravi teksture (kao atlas bine ili cvijeća). Na dummy rendereru spremište tekstura
## nije thread-safe (#518, #530), pa se uz slike iz niti povremeno javi „Parameter "t" is null".
##   MM_TEX_THREADS=1  stari put: slike u niti (TexRequest.use_threads = true)
##   MM_ITER           broj stranica (zadano 400)
## Ispis: PROBE_SUM threads=… iters=… overlaps=… made=… ms=… (overlaps = stranice gdje je glavni thread pravio
## teksture dok je slika bila u niti). Broj „t is null" se čita iz stderr-a (lanac ga broji).
## Headless: godot --headless --path game --audio-driver Dummy --script res://scripts/dev/journal_load_race_probe.gd
## Klase Journala se učitaju tek u _run: ime klase u --script skripti bi ih kompajliralo prije autoloada, pa bi
## zavisnosti (npr. hub_pressable → SceneRouter) pale i stranica se ne bi sagradila.

const TEX_REQUEST := preload("res://scripts/visual/tex_request.gd")
const MAKE_PER_FRAME := 40


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	if OS.get_environment("MM_TEX_THREADS") == "1":
		TEX_REQUEST.use_threads = true
	var iters := int(OS.get_environment("MM_ITER")) if OS.get_environment("MM_ITER").is_valid_int() else 400
	var pages: Array[Dictionary] = []
	var page_script := load("res://scripts/ui/journal/journal_page.gd") as GDScript
	var ui_journal := load("res://scripts/visual/ui_journal.gd") as GDScript
	var scene_dir := str(page_script.get_script_constant_map().get("SCENE_DIR", ""))
	var kind_event := str(ui_journal.get_script_constant_map().get("KIND_EVENT", "event"))
	# Autoload nije poznat pri kompajliranju --script skripte: uzmi ga iz stabla.
	var gs := root.get_node("GameState")
	for p in ui_journal.call("book_pages", gs.call("get_collection_journal_entries")):
		if str(p.get("kind", "")) != kind_event and ResourceLoader.exists(scene_dir % str(p.get("sid", "")) + "back.png"):
			pages.append(p)
	if pages.size() < 2:
		print("journal_load_race_probe FAIL: fewer than 2 seasons with scene art")
		quit(1)
		return
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.4, 0.7, 0.3))
	var overlaps := 0
	var made := 0
	var t0 := Time.get_ticks_msec()
	for i in iters:
		var page: Variant = page_script.new()  # dinamički pozivi (begin, step, finish)
		root.add_child(page)
		page.begin(pages[i % pages.size()])
		page.step()  # zahtjevi za slike scene
		var paths: PackedStringArray = page.call("_scene_paths")
		var hit := false
		var keep: Array[Texture2D] = []
		# Glavni thread pravi teksture dok je ijedna slika stranice u niti (najviše ~2 s po stranici).
		var t_page := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t_page < 2000:
			var busy := false
			for path in paths:
				if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					busy = true
					break
			if not busy:
				break
			hit = true
			for _k in MAKE_PER_FRAME:
				keep.append(ImageTexture.create_from_image(img))
				made += 1
			if keep.size() > 400:
				keep.clear()
		if hit:
			overlaps += 1
		page.finish()
		page.free()
		keep.clear()
		await process_frame
	print("PROBE_SUM threads=%s iters=%d overlaps=%d made=%d ms=%d" % [
		str(TEX_REQUEST.use_threads), iters, overlaps, made, Time.get_ticks_msec() - t0])
	print("journal_load_race_probe OK")
	quit(0)

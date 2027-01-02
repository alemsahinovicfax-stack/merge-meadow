extends GutTest

## #532: u headlessu Journal ne pravi teksture u niti. Dummy renderer nema thread-safe spremište tekstura
## (#518, #530), pa je slika scene iz niti jednom oborila `test_journal_page_orphans` („Parameter "t" is null").
## Zahtjev i dalje postoji, kao na telefonu (napušteni zahtjevi se i dalje preuzimaju, N-53), ali je odmah
## gotov: slika je učitana na glavnom threadu. Na starom kodu je zahtjev u tom trenutku još u niti.
## Slika mora biti neučitana prije provjere (inače je i stari zahtjev odmah gotov iz keša).

const TEX_REQUEST := preload("res://scripts/visual/tex_request.gd")


func before_each() -> void:
	if DisplayServer.get_name() != "headless":
		pending("only the headless path loads on the main thread")


func _scene_pages() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in UiJournal.book_pages(GameState.get_collection_journal_entries()):
		if str(p.get("kind", "")) == UiJournal.KIND_EVENT:
			continue
		if ResourceLoader.exists(JournalPage.SCENE_DIR % str(p.get("sid", "")) + "back.png"):
			out.append(p)
	return out


func _none_cached(paths: PackedStringArray) -> bool:
	for path in paths:
		if ResourceLoader.has_cached(path):
			return false
	return not paths.is_empty()


func _status_line(paths: PackedStringArray) -> String:
	var names := PackedStringArray()
	for path in paths:
		var st := ResourceLoader.load_threaded_get_status(path)
		names.append("%s=%s" % [path.get_file(), ["invalid", "in progress", "failed", "loaded"][st]])
	return ", ".join(names)


func test_scene_requests_are_done_at_once() -> void:
	if DisplayServer.get_name() != "headless":
		return
	var page := JournalPage.new()
	add_child_autofree(page)
	var paths := PackedStringArray()
	for p in _scene_pages():
		page.begin(p)
		var want: PackedStringArray = page.call("_scene_paths")
		if _none_cached(want):
			paths = want
			break
	if paths.is_empty():
		pending("every season scene is already loaded")
		return
	page.step()  # komad 0: zahtjevi za slike scene
	for path in paths:
		assert_eq(ResourceLoader.load_threaded_get_status(path), ResourceLoader.THREAD_LOAD_LOADED,
			"%s is loaded on the main thread, no thread job (%s)" % [path.get_file(), _status_line(paths)])
	page.finish()
	for path in paths:
		assert_not_null(page.texture(path), "the page has %s" % path.get_file())
		assert_eq(ResourceLoader.load_threaded_get_status(path), ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,
			"and the request for %s is taken" % path.get_file())


func test_ui_journal_tex_is_done_at_once_and_still_returns_null_first() -> void:
	if DisplayServer.get_name() != "headless":
		return
	var path := ""
	for p in _scene_pages():
		var front := JournalPage.SCENE_DIR % str(p.get("sid", "")) + "front.png"
		if not ResourceLoader.has_cached(front) and not UiJournal._tex_cache.has(front):
			path = front
			break
	if path.is_empty():
		pending("every scene front is already loaded")
		return
	assert_null(UiJournal.tex(path), "the first call still returns null, as on the phone")
	assert_eq(ResourceLoader.load_threaded_get_status(path), ResourceLoader.THREAD_LOAD_LOADED,
		"but the image is already loaded on the main thread (no thread job)")
	var tex := UiJournal.tex(path)
	assert_not_null(tex, "the next call has the texture")
	assert_eq(ResourceLoader.load_threaded_get_status(path), ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,
		"and the request is taken")
	UiJournal._tex_cache.erase(path)


func test_flower_prefetch_is_done_at_once() -> void:
	if DisplayServer.get_name() != "headless":
		return
	var type_id := ""
	var tier := 0
	for def in SeasonCatalog.all_defs():
		for r in def.roster:
			for t in [1, 2, 3]:
				var id := str(r.get("id", ""))
				var key := "%s_t%d" % [id, t]
				var path := FlowerAssets.DIR + key + ".svg"
				if FlowerAssets.has_file(path) and not FlowerAssets._cache.has(key) \
						and not FlowerAssets._pending.has(key) and not ResourceLoader.has_cached(path):
					type_id = id
					tier = t
					break
			if not type_id.is_empty():
				break
		if not type_id.is_empty():
			break
	if type_id.is_empty():
		pending("every flower is already loaded")
		return
	var key := "%s_t%d" % [type_id, tier]
	var path := FlowerAssets.DIR + key + ".svg"
	FlowerAssets.prefetch([type_id], tier)
	assert_true(FlowerAssets._pending.has(key), "the prefetch is a request, as on the phone")
	assert_eq(ResourceLoader.load_threaded_get_status(path), ResourceLoader.THREAD_LOAD_LOADED,
		"%s is loaded on the main thread, no thread job" % path.get_file())
	assert_false(FlowerAssets.is_loading(type_id, tier), "so it is not loading")
	assert_not_null(FlowerAssets.peek_texture(type_id, tier), "and peek has the art at once")
	assert_false(FlowerAssets._pending.has(key), "nothing is left pending")
	FlowerAssets._cache.erase(key)


## Pomoćnik drži sliku dok je zahtjev ne nađe u kešu: bez toga bi se slika oslobodila, a zahtjev bi je
## učitao u niti. Putanja koju niko ne drži poslije zahtjeva i dalje je gotova.
func test_the_helper_request_finds_the_image_in_the_cache() -> void:
	if DisplayServer.get_name() != "headless":
		return
	assert_false(TEX_REQUEST.use_threads, "headless loads on the main thread")
	var path := ""
	for p in _scene_pages():
		var back := JournalPage.SCENE_DIR % str(p.get("sid", "")) + "back.png"
		if not ResourceLoader.has_cached(back):
			path = back
			break
	if path.is_empty():
		pending("every scene back is already loaded")
		return
	assert_eq(TEX_REQUEST.request(path, "Texture2D"), OK, "the request is accepted")
	assert_eq(ResourceLoader.load_threaded_get_status(path), ResourceLoader.THREAD_LOAD_LOADED,
		"and done at once")
	assert_not_null(ResourceLoader.load_threaded_get(path), "the owner takes the image")

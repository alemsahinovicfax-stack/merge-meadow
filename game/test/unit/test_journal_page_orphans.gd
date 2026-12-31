extends GutTest

## N-53 (review talas 2): JournalPage.begin() je praznio _loading bez load_threaded_get, pa je zahtjev
## stranice koja se prebaci na drugu sezonu (brzo listanje, skok s rail-a) ostao u ResourceLoaderu do
## izlaza iz igre. Isto kad se stranica obriše usred učitavanja (hub ode u run). Svaki zahtjev mora biti
## preuzet: poslije nekoliko frejmova status svake napuštene putanje je INVALID_RESOURCE (nema korisnika).

const WAIT_FRAMES := 600


## Dvije sezone sa slikama scene (bez festivala): različite putanje, pa test gleda samo prvu.
func _two_pages() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in UiJournal.book_pages(GameState.get_collection_journal_entries()):
		if str(p.get("kind", "")) == UiJournal.KIND_EVENT:
			continue
		var dir := JournalPage.SCENE_DIR % str(p.get("sid", ""))
		if ResourceLoader.exists(dir + "back.png"):
			out.append(p)
		if out.size() == 2:
			break
	return out


func _requested(page: JournalPage) -> PackedStringArray:
	return page.call("_scene_paths")


func _all_taken(paths: PackedStringArray) -> bool:
	for path in paths:
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			return false
	return true


func _wait_taken(paths: PackedStringArray) -> bool:
	for _i in WAIT_FRAMES:
		if _all_taken(paths):
			return true
		await get_tree().process_frame
	return _all_taken(paths)


func test_begin_takes_the_abandoned_requests() -> void:
	var two := _two_pages()
	assert_eq(two.size(), 2, "two seasons with scene art")
	if two.size() < 2:
		return
	var page := JournalPage.new()
	add_child_autofree(page)
	page.begin(two[0])
	page.step()  # komad 0: zahtjevi za slike scene prve sezone
	var first := _requested(page)
	assert_gt(first.size(), 0, "the first season requests its scene")
	page.begin(two[1])  # skok na drugu sezonu prije nego što su slike stigle
	var other := _requested(page)
	var only_first := PackedStringArray()
	for path in first:
		if not other.has(path):
			only_first.append(path)
	assert_true(await _wait_taken(only_first), "every request of the abandoned season is taken (no load stays in ResourceLoader)")


func test_freed_page_takes_its_requests() -> void:
	var two := _two_pages()
	if two.size() < 1:
		fail_test("no season with scene art")
		return
	var page := JournalPage.new()
	add_child(page)
	page.begin(two[0])
	page.step()
	var first := _requested(page)
	page.free()  # hub ode (run) dok slike stižu
	assert_true(await _wait_taken(first), "a freed page leaves no request behind")


func test_built_page_still_gets_its_scene() -> void:
	var two := _two_pages()
	if two.size() < 1:
		fail_test("no season with scene art")
		return
	var page := JournalPage.new()
	add_child_autofree(page)
	page.begin(two[0])
	page.step()
	page.begin(two[0])  # ista sezona ponovo (osvježenje): napušteni i novi zahtjev za iste putanje
	page.finish()
	var paths := _requested(page)
	for path in paths:
		assert_not_null(page.texture(path), "scene texture %s" % path.get_file())
	assert_true(await _wait_taken(paths), "both requests for the same path are taken")

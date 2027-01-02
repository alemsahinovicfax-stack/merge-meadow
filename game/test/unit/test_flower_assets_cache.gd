## U4-c: FlowerAssets bez čekanja — `has_file` pita ResourceLoader.exists jednom po putanji (i iz threada,
## pod mutexom), `peek_texture` nikad ne čeka pozadinsko učitavanje: null dok slika stiže, pa tekstura.
extends GutTest

const PATH_OK := "res://assets/sprites/flowers/daisy_t1.svg"
const PATH_MISSING := "res://assets/sprites/flowers/no_such_flower_t1.svg"
const FLOWER := "daisy"


## Ključ ponovo „neučitan": ako se još učitava, preuzme se (da se ne sudari sa novim zahtjevom), pa briše.
func _forget(type_id: String, tier: int) -> void:
	var key := "%s_t%d" % [type_id, tier]
	if FlowerAssets._pending.has(key):
		FlowerAssets.get_texture(type_id, tier)
	FlowerAssets._cache.erase(key)


func test_has_file_asks_once_per_path() -> void:
	FlowerAssets._exists.erase(PATH_OK)
	FlowerAssets._exists.erase(PATH_MISSING)
	assert_true(FlowerAssets.has_file(PATH_OK), "the daisy T1 art exists")
	assert_false(FlowerAssets.has_file(PATH_MISSING), "a missing flower has no art")
	assert_true(FlowerAssets._exists.has(PATH_OK) and FlowerAssets._exists.has(PATH_MISSING),
		"both answers are kept (a miss too)")
	assert_eq(FlowerAssets.has_file(PATH_OK), ResourceLoader.exists(PATH_OK), "same answer as ResourceLoader.exists")


func test_has_file_from_a_thread() -> void:
	FlowerAssets._exists.erase(PATH_OK)
	var out := [null, null]
	var task := WorkerThreadPool.add_task(func() -> void:
		out[0] = FlowerAssets.has_file(PATH_OK)
		out[1] = FlowerAssets.has_file(PATH_MISSING))
	WorkerThreadPool.wait_for_task_completion(task)
	assert_eq(out[0], true, "a worker thread gets the same answer")
	assert_eq(out[1], false)
	assert_true(FlowerAssets.has_file(PATH_OK), "the main thread reads the answer the thread stored")


func test_peek_never_waits_then_returns_the_texture() -> void:
	var id := FLOWER
	_forget(id, 2)
	var first := FlowerAssets.peek_texture(id, 2)
	assert_true(first != null or FlowerAssets.is_loading(id, 2) or FlowerAssets._cache.has("%s_t2" % id),
		"peek either has the art or leaves it loading in the background")
	if first == null:
		assert_true(FlowerAssets._pending.has("%s_t2" % id), "peek requests the art in the background")
	var t0 := Time.get_ticks_msec()
	while FlowerAssets.is_loading(id, 2) and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
	assert_false(FlowerAssets.is_loading(id, 2), "the background load finishes")
	var tex := FlowerAssets.peek_texture(id, 2)
	assert_not_null(tex, "after the load peek returns the texture")
	assert_eq(tex, FlowerAssets.get_texture(id, 2), "the same texture get_texture returns")
	assert_false(FlowerAssets._pending.has("%s_t2" % id), "nothing is left pending")


func test_peek_of_missing_art_is_null_and_not_loading() -> void:
	FlowerAssets._cache.erase("no_such_flower_t1")
	assert_null(FlowerAssets.peek_texture("no_such_flower", 1))
	assert_false(FlowerAssets.is_loading("no_such_flower", 1))
	assert_true(FlowerAssets._cache.has("no_such_flower_t1"), "a miss is cached like in get_texture")

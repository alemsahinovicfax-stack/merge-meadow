extends GutTest

## FPS krug 8 (hladan start, fps-optimizacija-b24.md izmjena 26): SceneRouter traži Home u threadu
## pri _init autoloada, a packed() je preuzme. Testovi i alati (-s skripta) to ne rade.

const ROUTER := preload("res://scripts/autoload/scene_router.gd")
const SMALL_SCENE := "res://scenes/run/coin.tscn"


func test_prefetch_only_for_the_game_or_when_asked() -> void:
	assert_true(ROUTER.boot_prefetch_wanted("", PackedStringArray()), "game start (main scene)")
	assert_true(ROUTER.boot_prefetch_wanted("", PackedStringArray(["--path", "game"])), "game start with a path")
	assert_false(ROUTER.boot_prefetch_wanted("", PackedStringArray(["-s", "res://x.gd"])), "-s script")
	assert_false(ROUTER.boot_prefetch_wanted("", PackedStringArray(["--script", "res://x.gd"])), "--script")
	assert_true(ROUTER.boot_prefetch_wanted("1", PackedStringArray(["-s", "res://x.gd"])), "env 1 wins")
	assert_false(ROUTER.boot_prefetch_wanted("0", PackedStringArray()), "env 0 wins")


func test_boot_scenes_are_home_first_then_its_neighbours() -> void:
	var scenes: Array[String] = ROUTER.boot_scenes()
	assert_eq(scenes.size(), 3)
	assert_eq(scenes[0], MetaHubPages.PAGE_SCENES[MetaHubPages.MAIN], "Home first")
	assert_true(scenes.has(MetaHubPages.PAGE_SCENES[MetaHubPages.COLLECTION]), "Journal")
	assert_true(scenes.has(MetaHubPages.PAGE_SCENES[MetaHubPages.CAMP]), "Camp")
	for path in scenes:
		assert_true(ResourceLoader.exists(path), path)


func test_tests_do_not_prefetch() -> void:
	var live := get_tree().root.get_node("SceneRouter")
	for path in ROUTER.boot_scenes():
		assert_false(bool(live.call("is_boot_pending", path)), "GUT runs with -s: %s" % path)
	assert_false(bool(live.get("_boot_warm")), "no first-frame shader warm under -s")


func test_packed_takes_the_thread_load() -> void:
	var r: Node = ROUTER.new()
	assert_true(BackgroundLoad.request(SMALL_SCENE))
	var pending: Dictionary = r.get("_boot_pending")
	pending[SMALL_SCENE] = true
	assert_true(bool(r.call("is_boot_pending", SMALL_SCENE)))
	assert_true(bool(r.call("is_kept", SMALL_SCENE)), "loading counts as kept (the hub does not request it again)")
	var p := r.call("packed", SMALL_SCENE) as PackedScene
	assert_not_null(p)
	assert_false(bool(r.call("is_boot_pending", SMALL_SCENE)), "taken")
	assert_true(bool(r.call("is_kept", SMALL_SCENE)), "kept for the session")
	assert_eq(r.call("packed", SMALL_SCENE), p, "same PackedScene next time")
	assert_eq(load(SMALL_SCENE), p, "same resource as a plain load")
	assert_eq(ResourceLoader.load_threaded_get_status(SMALL_SCENE), ResourceLoader.THREAD_LOAD_INVALID_RESOURCE,
		"thread request was taken (nothing left for the exit drain)")
	r.free()

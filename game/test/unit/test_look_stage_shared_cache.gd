## N-74 (#524): pop-up Looksa i Ormar su dvije LookStagePip bine sa zajedničkim statičkim kešom atlasa
## dijelova (oblaci, latice, pahulje). park() jedne bine (ili LRU od 2) izbaci skin druge, a ta je i dalje
## mislila da je spremna: prepare() je izašao, pa _apply_ready s praznim kešom sakrije sve dijelove.
## Pozadina i Pip ostanu, a bina je bez oblaka i latica. Isto pod LowRamMode za istu binu i isti skin.
extends GutTest

const CANDIDATES := ["pip_frost", "pip_blossom", "pip_sky", "pip_honey", "pip_lantern", "pip_knight"]

var _skins: Array[String] = []


func before_all() -> void:
	for item: String in CANDIDATES:
		var key := UiShopLooks.skin_key(item)
		var n := 0
		for layer: String in ["sky", "back", "fx"]:
			n += UiShopLooks.part_rows(key, layer).size()
		if n > 0 and not _skins.has(key):
			_skins.append(key)


func after_each() -> void:
	LowRamMode.force(-1)
	var none: Array[String] = []
	LookStagePip.release_cache_except(none)


func _stage() -> LookStagePip:
	var st := LookStagePip.new()
	add_child_autofree(st)
	st.size = Vector2(1032.0, 900.0)
	return st


## show_skin kao na otvaranju; čeka dok bina ne uđe (ili 10 s).
func _show(st: LookStagePip, key: String) -> bool:
	st.show_skin(key)
	var t0 := Time.get_ticks_msec()
	while str(st.get("_shown_key")) != key and Time.get_ticks_msec() - t0 < 10000:
		await get_tree().process_frame
	await get_tree().process_frame
	return str(st.get("_shown_key")) == key


func test_two_skins_with_parts_exist() -> void:
	assert_true(_skins.size() >= 2, "need two stage skins with parts, found %s" % str(_skins))


func test_the_other_stage_closing_keeps_my_parts() -> void:
	if _skins.size() < 2:
		return
	LowRamMode.force(0)
	var x := _skins[0]
	var w := _skins[1]
	var looks := _stage()
	var wardrobe := _stage()
	assert_true(await _show(looks, x), "the Looks pop-up shows %s" % x)
	var parts := looks.part_count()
	assert_gt(parts, 0, "%s has clouds / petals on the Looks stage" % x)
	looks.park()
	assert_true(await _show(wardrobe, w), "the Wardrobe shows %s" % w)
	wardrobe.park()
	assert_false(LookStagePip.cached_skins().has(x), "the Wardrobe closing dropped %s from the shared cache" % x)
	assert_true(await _show(looks, x), "the Looks pop-up opens %s again" % x)
	assert_eq(looks.part_count(), parts, "the Looks stage still has all its parts")
	looks.size = Vector2(1032.0, 700.0)
	await get_tree().process_frame
	assert_eq(looks.part_count(), parts, "a resize after the other stage closed keeps the parts")


func test_low_ram_close_and_reopen_the_same_skin_has_parts() -> void:
	if _skins.is_empty():
		return
	LowRamMode.force(1)
	var x := _skins[0]
	var st := _stage()
	assert_true(await _show(st, x), "shows %s" % x)
	var parts := st.part_count()
	assert_gt(parts, 0, "%s has parts" % x)
	st.park()
	# Sheet se sakrije na kraju zatvaranja; tek tada bina pusti sve (#528).
	st.visible = false
	assert_true(LookStagePip.cached_skins().is_empty(), "LowRamMode: closing keeps no part atlas")
	assert_false(st.is_prepared(x), "and the stage knows it must prepare again")
	st.visible = true
	assert_true(await _show(st, x), "the same skin opens again")
	assert_eq(st.part_count(), parts, "with all its parts")

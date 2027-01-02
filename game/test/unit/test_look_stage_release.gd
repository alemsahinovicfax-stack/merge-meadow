## Bina skina (pop-up Looksa, Ormar): LowRamMode i brzi ‹ ›.
## N-76 (#528): pod LowRamMode zatvorena bina pusti slike bine i atlase dijelova. Ranije se praznio samo
## rječnik, a teksture su držale mreže PartMotion i _sky / _back / _front, a obje bine žive cijeli hub.
## #529: › pa odmah ‹ nazad na spreman skin — priprema susjeda ne smije na kraju prepisati binu i Pipa.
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


func _show(st: LookStagePip, key: String) -> bool:
	st.show_skin(key)
	var t0 := Time.get_ticks_msec()
	while str(st.get("_shown_key")) != key and Time.get_ticks_msec() - t0 < 10000:
		await get_tree().process_frame
	await get_tree().process_frame
	return str(st.get("_shown_key")) == key


func _atlas_textures(st: LookStagePip) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for n in ["_sky_pm", "_back_pm", "_fx_pm", "_fall_pm"]:
		var pm := st.get(n) as PartMotion
		if pm != null and pm.texture != null and not out.has(pm.texture):
			out.append(pm.texture)
	return out


func test_low_ram_closed_stage_lets_go_of_its_images_and_part_atlases() -> void:
	if _skins.is_empty():
		return
	LowRamMode.force(1)
	var x := _skins[0]
	var st := _stage()
	assert_true(await _show(st, x), "shows %s" % x)
	var parts := st.part_count()
	assert_gt(parts, 0, "%s has parts" % x)
	var refs: Array[WeakRef] = []
	for n in ["_sky", "_back", "_front"]:
		var t := st.get(n) as Texture2D
		if t != null:
			refs.append(weakref(t))
	for t in _atlas_textures(st):
		refs.append(weakref(t))
	assert_gte(refs.size(), 3, "the stage held its images and at least one part atlas")
	st.park()
	assert_true(st.has_layers(), "still drawn while the sheet slides away")
	st.visible = false
	await get_tree().process_frame
	assert_false(st.has_layers(), "hidden: no stage images")
	assert_eq(_atlas_textures(st).size(), 0, "hidden: no part atlas in the meshes")
	var alive := 0
	for r in refs:
		if r.get_ref() != null:
			alive += 1
	assert_eq(alive, 0, "and the textures are freed (nothing else holds them)")
	st.visible = true
	assert_true(await _show(st, x), "the same skin opens again")
	assert_eq(st.part_count(), parts, "with all its parts")
	assert_true(st.has_layers(), "and its images")


## Bez LowRamMode zatvorena bina drži svoj skin: ponovno otvaranje je odmah, bez nove pripreme.
func test_without_low_ram_the_closed_stage_keeps_its_skin() -> void:
	if _skins.is_empty():
		return
	LowRamMode.force(0)
	var x := _skins[0]
	var st := _stage()
	assert_true(await _show(st, x), "shows %s" % x)
	st.park()
	st.visible = false
	await get_tree().process_frame
	assert_true(st.has_layers(), "keeps its images")
	assert_true(st.is_prepared(x), "and stays ready")


func test_back_to_the_ready_skin_stops_the_neighbours_prep() -> void:
	if _skins.size() < 2:
		return
	LowRamMode.force(0)
	var a := _skins[0]
	var b := _skins[1]
	var st := _stage()
	assert_true(await _show(st, a), "shows %s" % a)
	st.show_skin(b, 1)
	await get_tree().process_frame
	st.show_skin(a, -1)
	var t0 := Time.get_ticks_msec()
	while str(st.get("_ready_key")) == a and Time.get_ticks_msec() - t0 < 3000:
		await get_tree().process_frame
	assert_eq(str(st.get("_ready_key")), a, "the stage stays ready with %s" % a)
	assert_eq(st.actor.skin, a, "the Pip still wears %s" % a)
	var back := st.get("_back") as Texture2D
	assert_true(back != null and back.resource_path.contains("/%s/" % a), "the backdrop is still %s" % a)


## #531 (N-77), kasni slučaj: susjed je već upisao svoje slike i obukao Pipa (atlas Pipa je u kešu, pa priprema stigne
## do toga prije kraja), a tek onda ‹ nazad. Povratak mora vratiti slike i skin Pipa spremnog skina.
func test_back_to_the_ready_skin_after_the_neighbour_dressed_the_pip() -> void:
	if _skins.size() < 2:
		return
	LowRamMode.force(0)
	var a := _skins[0]
	var b := _skins[1]
	UiPip.atlas_for(a)
	UiPip.atlas_for(b)
	var st := _stage()
	assert_true(await _show(st, a), "shows %s" % a)
	st.show_skin(b, 1)
	var t0 := Time.get_ticks_msec()
	while st.actor.skin != b and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
	assert_eq(st.actor.skin, b, "the neighbour's prep dressed the Pip in %s" % b)
	assert_eq(str(st.get("_ready_key")), a, "before %s was ready" % b)
	st.show_skin(a, -1)
	t0 = Time.get_ticks_msec()
	while str(st.get("_ready_key")) == a and Time.get_ticks_msec() - t0 < 2000:
		await get_tree().process_frame
	assert_eq(str(st.get("_ready_key")), a, "the stage stays ready with %s" % a)
	assert_eq(st.actor.skin, a, "the Pip wears %s again" % a)
	var back := st.get("_back") as Texture2D
	assert_true(back != null and back.resource_path.contains("/%s/" % a), "the backdrop is %s again" % a)
	assert_eq(str(st.get("_shown_key")), a, "and the stage shows %s" % a)


## #531, drugi put: priprema susjeda stane bez povratka (bina izađe iz stabla, pa se vrati), a slike i Pip
## susjeda su već na bini. Sljedeći prikaz spremnog skina mora vratiti njegove slike i Pipa.
func test_the_ready_skin_comes_back_after_a_prep_stopped_by_leaving_the_tree() -> void:
	if _skins.size() < 2:
		return
	LowRamMode.force(0)
	var a := _skins[0]
	var b := _skins[1]
	UiPip.atlas_for(a)
	UiPip.atlas_for(b)
	var st := _stage()
	assert_true(await _show(st, a), "shows %s" % a)
	st.show_skin(b, 1)
	var t0 := Time.get_ticks_msec()
	while st.actor.skin != b and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
	assert_eq(st.actor.skin, b, "the neighbour's prep dressed the Pip in %s" % b)
	var parent := st.get_parent()
	parent.remove_child(st)
	parent.add_child(st)
	assert_eq(str(st.get("_prep_key")), "", "leaving the tree stopped the prep")
	assert_eq(str(st.get("_ready_key")), a, "%s is still the ready skin" % a)
	st.show_skin(a, -1)
	await get_tree().process_frame
	assert_eq(st.actor.skin, a, "the Pip wears %s again" % a)
	var back := st.get("_back") as Texture2D
	assert_true(back != null and back.resource_path.contains("/%s/" % a), "the backdrop is %s again" % a)
	var sky := st.get("_sky") as Texture2D
	assert_true(sky != null and sky.resource_path.contains("/%s/" % a), "the sky is %s again" % a)

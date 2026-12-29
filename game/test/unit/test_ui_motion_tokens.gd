## U0b (plan-ugradnje § 6.2): UiMotion tokeni redizajna i Reduce motion pravila, pritisak 0,08 s (K5),
## PartMotion (mreža + tekstura parametara, `still` = RM), njihanje cvijeta (dijeljeni materijali) i
## SeasonAmbient (`max_particles`, premještanje, RM stvarno zaustavi petlju).
## Headless: shader se ne kompajlira (dummy renderer) — ovdje se provjeravaju podaci i uniformi;
## crtanje mjeri bench (redesign-bench.ps1).
extends GutTest

var _gs: Node
var _was_rm := false


func before_each() -> void:
	_gs = get_node("/root/GameState")
	_was_rm = bool(_gs.get("reduce_motion"))
	_set_rm(false)


func after_each() -> void:
	_set_rm(_was_rm)


func _set_rm(on: bool) -> void:
	_gs.set("reduce_motion", on)
	get_tree().call_group(UiMotion.RM_GROUP, "on_reduce_motion_changed")


# --- tokeni ---

func test_tokens_match_spec() -> void:
	assert_almost_eq(UiMotion.PRESS_SEC, 0.08, 0.0001, "press 0.08 s (K5)")
	assert_almost_eq(UiMotion.PRESS_SCALE, 0.97, 0.0001)
	assert_almost_eq(UiMotion.SHEET_IN_SEC, 0.32, 0.0001)
	assert_almost_eq(UiMotion.SHEET_OUT_SEC, 0.28, 0.0001)
	assert_almost_eq(UiMotion.SEASON_POPUP_IN_SEC, 0.56, 0.0001)
	assert_almost_eq(UiMotion.SEASON_POPUP_OUT_SEC, 0.44, 0.0001)
	assert_almost_eq(UiMotion.TOAST_IN_SEC, 0.2, 0.0001)
	assert_almost_eq(UiMotion.TOAST_HOLD_SEC, 1.6, 0.0001)
	assert_almost_eq(UiMotion.TOAST_OUT_SEC, 0.25, 0.0001)
	assert_almost_eq(UiMotion.TAB_SEC, 0.2, 0.0001)
	assert_almost_eq(UiMotion.TAB_SLIDE_PX, 48.0, 0.0001)
	assert_lt(UiMotion.SHEET_OUT_SEC, UiMotion.SHEET_IN_SEC, "exit is shorter than entry")
	assert_lt(UiMotion.SEASON_POPUP_OUT_SEC, UiMotion.SEASON_POPUP_IN_SEC)


func test_reduce_motion_rules() -> void:
	assert_eq(UiMotion.tab_slide(), UiMotion.TAB_SLIDE_PX, "tab content slides 48 px")
	assert_almost_eq(UiMotion.sheet_snap(), UiMotion.SHEET_SNAP_SEC, 0.0001)
	assert_eq(UiMotion.still(), 0.0)
	assert_almost_eq(UiMotion.dur(UiMotion.SHEET_IN_SEC), UiMotion.SHEET_IN_SEC, 0.0001)
	_set_rm(true)
	assert_eq(UiMotion.tab_slide(), 0.0, "K7: no slide under Reduce motion, only the fade")
	assert_eq(UiMotion.tab_slide(20.0), 0.0)
	assert_eq(UiMotion.sheet_snap(), 0.0, "sheet snaps back at once")
	assert_eq(UiMotion.still(), 1.0, "shader loops stand still")
	assert_almost_eq(UiMotion.dur(UiMotion.SHEET_IN_SEC), UiMotion.SHEET_IN_SEC * UiMotion.DUR_FACTOR, 0.0001)
	assert_almost_eq(UiMotion.dur(UiMotion.PRESS_SEC), UiMotion.DUR_MIN, 0.0001, "dur() floors at DUR_MIN")


func test_press_scales_down_and_up() -> void:
	var b := Control.new()
	b.size = Vector2(200, 80)
	add_child_autofree(b)
	var tw := UiMotion.press(b, true)
	assert_not_null(tw, "press tween")
	assert_eq(b.pivot_offset, Vector2(100, 40), "press scales around the centre")
	await wait_seconds(UiMotion.PRESS_SEC + 0.08)
	assert_almost_eq(b.scale.x, UiMotion.PRESS_SCALE, 0.001, "down = 0.97")
	var up := UiMotion.press(b, false)
	assert_false(tw.is_valid() and tw.is_running(), "a new press replaces the old tween")
	await wait_seconds(UiMotion.PRESS_SEC + 0.08)
	assert_almost_eq(b.scale.x, 1.0, 0.001, "up = 1")
	assert_not_null(up)


func test_press_same_under_reduce_motion() -> void:
	_set_rm(true)
	var b := Control.new()
	b.size = Vector2(100, 100)
	add_child_autofree(b)
	var tw := UiMotion.press(b, true, UiMotion.PRESS_SCALE_HUB)
	assert_not_null(tw, "press tween under RM")
	assert_almost_eq(b.scale.x, 1.0, 0.001, "press is not instant under RM")
	# Pola PRESS_SEC ručno (custom_step), ne frejm: frejm pod opterećenjem traje i > 80 ms. Puno trajanje
	# (0,08 s) → pola puta (0,98); skraćeno kroz UiMotion.dur (~0,044 s) bi bilo skoro na cilju (0,964).
	tw.custom_step(UiMotion.PRESS_SEC * 0.5)
	assert_almost_eq(b.scale.x, 1.0 - (1.0 - UiMotion.PRESS_SCALE_HUB) * 0.5, 0.004, "press keeps its full length under RM (game does not shorten it)")
	await wait_seconds(UiMotion.PRESS_SEC + 0.08)
	assert_almost_eq(b.scale.x, UiMotion.PRESS_SCALE_HUB, 0.001)


func test_press_outside_tree_sets_scale() -> void:
	var b := Control.new()
	b.size = Vector2(10, 10)
	assert_null(UiMotion.press(b, true))
	assert_almost_eq(b.scale.x, UiMotion.PRESS_SCALE, 0.0001)
	b.free()


# --- PartMotion ---

func _img(w: int, h: int, c: Color) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(c)
	return img


func _parts() -> Array:
	return [
		{"kind": "fall", "cx": 100.0, "cy": 50.0, "w": 8.0, "h": 8.0, "sec": 6.0, "a": 300.0, "b": 0.0, "img": _img(8, 8, Color.RED)},
		{"kind": PartMotion.Kind.TWINKLE, "cx": 300.0, "cy": 80.0, "sec": 2.0, "img": _img(4, 12, Color.GREEN)},
		{"kind": "breathe", "cx": 200.0, "cy": 400.0, "w": 6.0, "h": 6.0, "sec": 3.0, "a": 0.6, "b": 0.3, "sway": 4.0},
	]


func test_part_motion_builds_one_mesh() -> void:
	var pm := PartMotion.new()
	add_child_autofree(pm)
	pm.setup_from_images(_parts(), 0.5, Vector2(10, 20))
	assert_eq(pm.part_count(), 3)
	var mesh := pm.mesh as ArrayMesh
	assert_not_null(mesh)
	assert_eq(mesh.get_surface_count(), 1, "one surface = one draw call")
	var arr := mesh.surface_get_arrays(0)
	assert_eq((arr[Mesh.ARRAY_VERTEX] as PackedVector2Array).size(), 12, "4 vertices per part")
	assert_eq((arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), 18, "2 triangles per part")
	var v: PackedVector2Array = arr[Mesh.ARRAY_VERTEX]
	assert_eq(v[0], Vector2(10, 20) + Vector2(100, 50) * 0.5, "corners start at the part centre (origin + c·k)")
	var params := pm.get_shader_material().get_shader_parameter("params") as Texture2D
	assert_eq(Vector2i(params.get_size()), Vector2i(4, 3), "4 texels per part")
	var img := params.get_image()
	assert_almost_eq(img.get_pixel(0, 0).r, 6.0, 0.001, "sec")
	assert_almost_eq(img.get_pixel(3, 0).a, float(PartMotion.Kind.FALL), 0.001, "kind code")
	assert_almost_eq(img.get_pixel(3, 1).a, float(PartMotion.Kind.TWINKLE), 0.001)
	assert_almost_eq(img.get_pixel(3, 1).r, 4.0, 0.001, "w falls back to the image region")
	assert_almost_eq(float(pm.get_shader_material().get_shader_parameter("k")), 0.5, 0.0001)
	# 2D renderer siječe po custom_aabb mreže (MeshStorage.mesh_get_aabb); get_aabb() ga ne vraća.
	var box := mesh.custom_aabb
	var c0 := Vector2(10, 20) + Vector2(100, 50) * 0.5
	assert_true(box.size.x >= PartMotion.MOTION_REACH * 0.5 * 2.0, "cull box covers the motion reach (%s)" % box)
	assert_true(box.has_point(Vector3(c0.x - PartMotion.MOTION_REACH * 0.5 + 1.0, c0.y, 0.0)), "cull box around the centres")


func test_part_motion_shader_is_shared_material_is_not() -> void:
	var a := PartMotion.new()
	var b := PartMotion.new()
	add_child_autofree(a)
	add_child_autofree(b)
	assert_ne(a.get_shader_material(), b.get_shader_material(), "own params texture per instance")
	assert_eq(a.get_shader_material().shader, b.get_shader_material().shader, "shader is one resource (rule 13)")
	assert_eq(a.get_shader_material().shader, PartMotion.SHADER)


func test_part_motion_still_follows_owner_and_rm() -> void:
	var pm := PartMotion.new()
	add_child_autofree(pm)
	var m := pm.get_shader_material()
	assert_eq(float(m.get_shader_parameter("still")), 0.0)
	assert_true(pm.is_in_group(UiMotion.RM_GROUP))
	pm.set_still(true)
	assert_eq(float(m.get_shader_parameter("still")), 1.0, "owner hold (card out of focus)")
	pm.set_still(false)
	assert_eq(float(m.get_shader_parameter("still")), 0.0)
	_set_rm(true)
	assert_true(pm.is_still())
	assert_eq(float(m.get_shader_parameter("still")), 1.0, "Reduce motion stops the parts")
	pm.set_still(false)
	assert_eq(float(m.get_shader_parameter("still")), 1.0, "owner cannot override RM")
	_set_rm(false)
	assert_eq(float(m.get_shader_parameter("still")), 0.0)


func test_kind_of_and_atlas() -> void:
	assert_eq(PartMotion.kind_of({"kind": "Meteor"}), PartMotion.Kind.METEOR)
	assert_eq(PartMotion.kind_of({"kind": "nope"}), PartMotion.Kind.DRIFT)
	assert_eq(PartMotion.kind_of({"kind": 99}), PartMotion.Kind.RIME)
	assert_eq(PartMotion.kind_of({}), PartMotion.Kind.DRIFT)
	var packed := PartMotion.pack_atlas([_img(30, 10, Color.RED), null, _img(20, 40, Color.BLUE), _img(50, 5, Color.WHITE)], 64)
	var regions: Array = packed["regions"]
	assert_eq(regions.size(), 4)
	assert_eq((regions[1] as Rect2).size, Vector2(2, 2), "missing image gets a 2×2 region")
	for i in regions.size():
		var r: Rect2 = regions[i]
		assert_true(r.end.x <= float(packed["size"].x) and r.end.y <= float(packed["size"].y), "region %d inside atlas" % i)
		for j in range(i + 1, regions.size()):
			assert_false(r.intersects(regions[j] as Rect2), "regions %d and %d do not overlap" % [i, j])
	var atlas := (packed["tex"] as Texture2D).get_image()
	var red: Rect2 = regions[0]
	assert_eq(atlas.get_pixelv(Vector2i(red.position) + Vector2i(1, 1)), Color.RED, "image blitted at its region")


func test_sway_materials_are_shared() -> void:
	var a := PartMotion.sway_material(false)
	assert_eq(PartMotion.sway_material(false), a, "one material for all flowers")
	var s := PartMotion.sway_material(true)
	assert_ne(s, a)
	assert_eq(float(s.get_shader_parameter("still")), 1.0)
	assert_eq(float(a.get_shader_parameter("still")), 0.0)
	assert_eq(PartMotion.sway_material(false, 0.01), PartMotion.sway_material(false, 0.02), "same phase bucket")
	assert_ne(PartMotion.sway_material(false, 0.01), PartMotion.sway_material(false, 0.51))
	var tex := ImageTexture.create_from_image(_img(40, 60, Color.WHITE))
	var sp := PartMotion.make_sway_sprite(tex, Vector2(100, 300), 0.25)
	add_child_autofree(sp)
	assert_false(sp.centered, "pivot at the bottom (shader)")
	assert_eq(sp.position, Vector2(80, 240), "base = bottom centre")
	assert_eq(sp.material, PartMotion.sway_material(false, 0.25))
	PartMotion.set_sway_still(sp, true)
	assert_eq(sp.material, PartMotion.sway_material(true, 0.25), "RM swaps the material, keeps the phase")
	_set_rm(true)
	var sp2 := PartMotion.make_sway_sprite(tex, Vector2.ZERO)
	add_child_autofree(sp2)
	assert_eq(float((sp2.material as ShaderMaterial).get_shader_parameter("still")), 1.0, "new sprite under RM is still")


# --- SeasonAmbient ---

## Sezona s najviše ambijentalnih čestica (kit se mijenja; test ne veže ime).
func _rich_season() -> String:
	var best := ""
	var most := 0
	for id in UiSeasons.band(false) + UiSeasons.band(true):
		var n := SeasonAmbient.build_parts(UiSeasons.ambient(str(id))).size()
		if n > most:
			most = n
			best = str(id)
	return best


func _ambient() -> SeasonAmbient:
	var amb := SeasonAmbient.new()
	amb.size = Vector2(540, 960)
	add_child_autofree(amb)
	return amb


func test_ambient_cap_spreads_over_layers() -> void:
	var id := _rich_season()
	assert_ne(id, "", "a season with ambient")
	var amb := _ambient()
	amb.set_season(id)
	var total := amb.total_particle_count()
	assert_gt(total, 12, "%s has more than 12 particles" % id)
	assert_eq(amb.particle_count(), total, "no cap = all")
	amb.max_particles = 12
	assert_eq(amb.particle_count(), 12, "journal page cap")
	amb.set_season(id, 16)
	assert_eq(amb.particle_count(), mini(16, total), "detail cap")
	assert_lte(SeasonAmbient.MAX_PARTICLES_BUDGET, 24)
	var all := SeasonAmbient.build_parts(UiSeasons.ambient(id))
	var capped := SeasonAmbient.cap_parts(all, 12)
	assert_eq(capped[0], all[0])
	assert_eq(capped[11], all[int(floor(11.0 * all.size() / 12.0))], "even stride, not the first N")
	assert_eq(SeasonAmbient.cap_parts(all, 0).size(), all.size())


func test_ambient_move_keeps_time() -> void:
	var amb := _ambient()
	amb.set_season(_rich_season())
	await wait_process_frames(3)
	var t0 := float(amb.get("_time"))
	var card := Control.new()
	card.size = Vector2(600, 400)
	add_child_autofree(card)
	amb.move_to(card, Rect2(10, 20, 300, 200))
	assert_eq(amb.get_parent(), card)
	assert_eq(amb.position, Vector2(10, 20))
	assert_eq(amb.size, Vector2(300, 200))
	assert_gte(float(amb.get("_time")), t0, "time keeps running (no particle jump)")
	assert_true(amb.is_looping())
	amb.move_to(self)
	assert_eq(amb.get_parent(), self)


func test_ambient_follows_reduce_motion() -> void:
	var amb := _ambient()
	amb.set_season(_rich_season())
	assert_true(amb.is_looping())
	_set_rm(true)
	assert_true(amb.is_looping(), "default: Home field still drives it by set_still")
	amb.follow_reduce_motion = true
	assert_true(amb.is_in_group(UiMotion.RM_GROUP))
	assert_false(amb.is_looping(), "RM truly stops the loop (rule 10)")
	assert_true(amb.is_still())
	_set_rm(false)
	assert_true(amb.is_looping(), "switch off → loop again (RM group)")
	# Bez poziva grupe: petlja sama stane u sljedećem frejmu.
	_gs.set("reduce_motion", true)
	await wait_process_frames(2)
	assert_false(amb.is_looping(), "loop stops itself when RM turns on")
	amb.follow_reduce_motion = false
	assert_false(amb.is_in_group(UiMotion.RM_GROUP))

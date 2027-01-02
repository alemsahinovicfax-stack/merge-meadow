## Build 24 · K10 — znak rijetkosti uz boju (dizajn-sljedeci-talas § 8.10): tri različita oblika
## (tačka / romb / kristal), mjesto u uglu okvira i na rubu diska, prekidač „Rarity shapes“
## (Settings → Gameplay, po defaultu uključen) gasi crtanje odmah.
extends GutTest

var _shapes_before: bool = true


func before_each() -> void:
	_shapes_before = UiPalette.rarity_shapes
	UiPalette.rarity_shapes = true
	UiPalette.rarity_mark_probe = true
	UiPalette.rarity_marks_drawn.clear()


func after_each() -> void:
	UiPalette.rarity_shapes = _shapes_before
	UiPalette.rarity_mark_probe = false
	UiPalette.rarity_marks_drawn.clear()


func test_three_different_polygons() -> void:
	var dot := UiPalette.rarity_mark_points(1)
	var rhombus := UiPalette.rarity_mark_points(2)
	var crystal := UiPalette.rarity_mark_points(3)
	assert_eq(rhombus.size(), 4, "Rare is a rhombus (4 corners)")
	assert_eq(crystal.size(), 6, "Epic is a crystal (hexagon)")
	assert_gt(dot.size(), 12, "Common is a dot (round)")
	# Svi stanu u kvadrat 1 × 1 oko centra, a obrisi se razlikuju.
	for pts in [dot, rhombus, crystal]:
		for p in pts:
			assert_true(absf(p.x) <= 0.5001 and absf(p.y) <= 0.5001, "point %s inside the unit square" % str(p))
	assert_ne(rhombus[1], crystal[1], "rhombus and crystal differ")
	# Kristal: šiljak gore i dolje, uži od romba po širini (ne liči na krug).
	assert_true(crystal[0].distance_to(Vector2(0, -0.5)) < 0.001, "crystal tip up")
	assert_true(crystal[3].distance_to(Vector2(0, 0.5)) < 0.001, "crystal tip down")
	# Nijedan znak nema 5 krakova (zvjezdica) ni broj.
	for r in [1, 2, 3]:
		assert_ne(UiPalette.rarity_mark_points(r).size(), 5, "rarity %d is not a star" % r)
		assert_ne(UiPalette.rarity_mark_points(r).size(), 10, "rarity %d is not a star outline" % r)


func test_mesh_is_one_clean_triangle_array() -> void:
	for r in [1, 2, 3]:
		for side in [UiPalette.RARITY_MARK_SMALL, UiPalette.RARITY_MARK_SIZE]:
			var mesh := UiPalette.rarity_mark_mesh(r, side)
			var pts: PackedVector2Array = mesh[0]
			var cols: PackedColorArray = mesh[1]
			var idx: PackedInt32Array = mesh[2]
			var n := UiPalette.rarity_mark_points(r).size()
			assert_eq(pts.size(), cols.size(), "one color per vertex (r%d)" % r)
			assert_eq(pts.size(), 1 + 4 * n + (3 if r == 3 else 0), "center + 4 rings (+ facet) (r%d)" % r)
			assert_eq(idx.size() % 3, 0, "whole triangles (r%d)" % r)
			for i in idx:
				assert_true(i >= 0 and i < pts.size(), "index %d in range (r%d)" % [i, r])
			assert_true(cols[0].is_equal_approx(UiPalette.rarity_deep_color(r)), "center is the rarity color (r%d)" % r)
			# Vanjski prsten je providan (meka ivica), a znak ostaje u svom kvadratu (+ pola meke ivice).
			var far := 0.0
			for i in n:
				var c := cols[1 + 3 * n + i]
				assert_almost_eq(c.a, 0.0, 0.001, "outer ring fades out (r%d)" % r)
			for p in pts:
				far = maxf(far, p.length())
			assert_true(far <= side * 0.5 + UiPalette.RARITY_MARK_AA * 1.5, "r%d side %.0f stays inside (%.2f)" % [r, side, far])
		assert_eq(UiPalette.rarity_mark_mesh(r, 30.0), UiPalette.rarity_mark_mesh(r, 30.0), "mesh is cached")


func test_sizes_and_places() -> void:
	assert_eq(UiPalette.RARITY_MARK_SIZE, 30.0)
	assert_eq(UiPalette.RARITY_MARK_SMALL, 24.0)
	# Ugao okvira: uvučeno 10 px.
	var c := UiPalette.rarity_mark_center_in_rect(Rect2(100, 200, 300, 150), 30.0)
	assert_eq(c, Vector2(125, 225), "top-left corner, inset 10")
	# Disk: na rubu gore lijevo (45°).
	var d := UiPalette.rarity_mark_center_on_disc(Rect2(0, 0, 100, 100))
	assert_almost_eq(d.distance_to(Vector2(50, 50)), 50.0, 0.01, "on the rim")
	assert_true(d.x < 50.0 and d.y < 50.0 and absf(d.x - d.y) < 0.01, "top-left at 45°")


func test_mark_draws_and_toggle_off_draws_nothing() -> void:
	var m := RarityMark.new()
	m.rarity = 3
	add_child_autofree(m)
	m.place()
	await wait_frames(2)
	assert_true(UiPalette.rarity_marks_drawn.has(m.get_instance_id()), "mark drawn with Rarity shapes on")
	assert_eq(int(UiPalette.rarity_marks_drawn.get(m.get_instance_id(), 0)), 3)
	assert_true(m.is_in_group(UiPalette.RARITY_MARK_GROUP))
	UiPalette.rarity_marks_drawn.clear()
	UiPalette.rarity_shapes = false
	m.queue_redraw()
	await wait_frames(2)
	assert_false(UiPalette.rarity_marks_drawn.has(m.get_instance_id()), "nothing drawn with Rarity shapes off")
	assert_false(m.is_shown())


func test_draw_function_off_returns_false() -> void:
	# Isključeno: funkcija se vrati prije ikakvog crtanja (sigurno i van _draw).
	UiPalette.rarity_shapes = false
	var probe := Control.new()
	add_child_autofree(probe)
	assert_false(UiPalette.draw_rarity_mark(probe, Vector2(20, 20), 2, 30.0))
	assert_true(UiPalette.rarity_marks_drawn.is_empty())


func test_settings_toggle_default_on_and_applies_now() -> void:
	assert_true(bool(UiSettings.DEFAULTS.get("rarity_shapes", false)), "Rarity shapes is on by default (Q9)")
	assert_eq(UiSettings.S.rarity_shapes, "Rarity shapes")
	assert_eq(UiSettings.S.rarity_shapes_sub, "Shows a shape next to each rarity color.")
	var values: Dictionary = UiSettings.load_settings()
	var m := RarityMark.new()
	m.rarity = 2
	add_child_autofree(m)
	m.place()
	await wait_frames(2)
	values["rarity_shapes"] = false
	UiSettings.apply(values)
	assert_false(UiPalette.rarity_shapes, "apply turns the shapes off at once")
	UiPalette.rarity_marks_drawn.clear()
	await wait_frames(2)
	assert_false(UiPalette.rarity_marks_drawn.has(m.get_instance_id()), "group redraw: the mark is gone without reopening the screen")
	values["rarity_shapes"] = true
	UiSettings.apply(values)
	await wait_frames(2)
	assert_true(UiPalette.rarity_marks_drawn.has(m.get_instance_id()), "turned on again: the mark is back")

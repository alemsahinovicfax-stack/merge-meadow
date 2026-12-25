## Build 24 · kozmetika paket 3: pravila ukrasa u runu (RunTrailDecor), seedano.
## Spec: docs/06-production/build-23/kozmetika-paket-3.md § 4, § 7.
extends GutTest

const STEP := 16.0
var _rm_before: bool = false


## Ekran viši od najmanjeg razmaka: drugi ukras mora čekati da prvi izađe.
class _TallDecor:
	extends RunTrailDecor

	func _view_h() -> float:
		return 4000.0


func before_each() -> void:
	CosmeticCatalog.reload()
	var gs := get_tree().root.get_node("GameState")
	_rm_before = bool(gs.get("reduce_motion"))
	gs.set("reduce_motion", false)


func after_each() -> void:
	get_tree().root.get_node("GameState").set("reduce_motion", _rm_before)


func _decor(item_id: String, seed: int, tall: bool = false) -> RunTrailDecor:
	var d: RunTrailDecor = _TallDecor.new() if tall else RunTrailDecor.new()
	add_child_autofree(d)
	d.setup(item_id, seed)
	return d


## Skrol u koracima; vraća pređeni put pri svakoj pojavi ukrasa.
func _spawn_marks(d: RunTrailDecor, total: float) -> Array[float]:
	var marks: Array[float] = []
	var seen := 0
	var dist := 0.0
	while dist < total:
		d.add_scroll(STEP)
		dist += STEP
		if d.spawn_count != seen:
			seen = d.spawn_count
			marks.append(dist)
	return marks


func test_first_decor_then_spacing_by_distance() -> void:
	for seed in [1, 7, 42, 2026]:
		var d := _decor("trail_windmill", seed)
		assert_true(d.has_decor())
		var marks := _spawn_marks(d, 60000.0)
		assert_gt(marks.size(), 10, "seed %d: decor keeps coming" % seed)
		assert_between(marks[0], RunTrailDecor.FIRST_MIN, RunTrailDecor.FIRST_MAX + STEP, "seed %d first" % seed)
		for i in range(1, marks.size()):
			var gap := marks[i] - marks[i - 1]
			assert_between(gap, RunTrailDecor.GAP_MIN, RunTrailDecor.GAP_MAX + STEP, "seed %d gap %d" % [seed, i])


func test_never_two_on_screen() -> void:
	var d := _decor("trail_bunting", 3, true)
	var marks := _spawn_marks(d, 40000.0)
	assert_gt(marks.size(), 3)
	var h := 4000.0 + TrailDecorArt.size_of(CosmeticCatalog.get_trail_decor("trail_bunting")).y
	for i in range(1, marks.size()):
		assert_gte(marks[i] - marks[i - 1], h, "next decor waits until the last one left the screen")


func test_spawns_above_the_screen_and_leaves_below() -> void:
	var d := _decor("trail_crystal_post", 5)
	while d.spawn_count == 0:
		d.add_scroll(STEP)
	var r := d.decor_rect_base()
	assert_lte(r.end.y, STEP + 0.01, "the whole frame starts above the screen")
	assert_true(d.is_active())
	while d.is_active():
		d.add_scroll(STEP)
	assert_false(d.is_on_screen())


func test_frame_stays_right_of_lanes_and_off_the_rail() -> void:
	for it in CosmeticCatalog.items_in_slot(CosmeticCatalog.SLOT_TRAIL):
		var d := _decor(str(it["id"]), 11)
		while d.spawn_count == 0:
			d.add_scroll(STEP)
		var r := d.decor_rect_base()
		assert_gte(r.position.x, 918.0, "%s left edge" % it["id"])
		assert_lte(r.end.x, 1072.0, "%s right edge" % it["id"])
		for lane in 3:
			var lr := UiRun.lane_rect(lane)
			assert_true(r.position.x >= lr.end.x or r.end.x <= lr.position.x, "%s clear of lane %d" % [it["id"], lane])
		assert_true(r.position.x >= UiRun.RAIL_RECT.end.x, "%s clear of the progress rail" % it["id"])


func test_no_decor_equipped_draws_nothing() -> void:
	var d := _decor("", 9)
	assert_false(d.has_decor())
	assert_eq(_spawn_marks(d, 20000.0).size(), 0)
	assert_false(d.visible)


func test_part_moves_only_while_the_lane_moves() -> void:
	var d := _decor("trail_paper_lanterns", 2)
	while d.spawn_count == 0:
		d.add_scroll(STEP)
	assert_true(d.is_processing(), "animated decor runs its clock")
	d._process(0.1)
	assert_almost_eq(d.anim_time(), 0.1, 0.001, "moving lane = clock runs")
	d._process(0.1)
	assert_almost_eq(d.anim_time(), 0.1, 0.001, "paused lane (no scroll) = clock stops")
	d.add_scroll(STEP)
	d._process(0.1)
	assert_almost_eq(d.anim_time(), 0.2, 0.001)


func test_reduce_motion_keeps_the_part_still() -> void:
	get_tree().root.get_node("GameState").set("reduce_motion", true)
	var d := _decor("trail_windmill", 2)
	while d.spawn_count == 0:
		d.add_scroll(STEP)
	assert_true(d.is_active(), "decor still shows (it is part of the scene)")
	assert_false(d.is_processing(), "no animation clock in Reduce motion")


func test_static_decor_has_no_clock() -> void:
	var d := _decor("trail_flower_arch", 2)
	while d.spawn_count == 0:
		d.add_scroll(STEP)
	assert_true(d.is_active())
	assert_false(d.is_processing(), "Flower Arches have no moving part")

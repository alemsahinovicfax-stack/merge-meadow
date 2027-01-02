## Build 24 · C7 — iste sjemenke se „pogledaju“ (dizajn-sljedeci-talas § 12.10): do 8 najbližih iste
## vrste i tiera nagne crtež ±6° prema sjemenci u ruci za 0,2 s, na puštanje se vrate; par Auto Mergea,
## sjemenka koju Nibbs jede i sjemenka u letu iz vreće se ne naginju; Reduce motion → ništa.
extends GutTest

var _chips: Array = []
var _next_id := 1


func after_each() -> void:
	for c in _chips:
		if is_instance_valid(c):
			c.free()
	_chips.clear()


func _chip(type_id: String, at: Vector2, tier: int = 1) -> ArenaSeedChip:
	var c := ArenaSeedChip.new()
	c.setup(_next_id, type_id, at, tier)
	_next_id += 1
	_chips.append(c)
	return c


func _hold(c: ArenaSeedChip) -> void:
	c.set("_dragging", true)


## n frejmova po 1/60 s.
func _run(lean: ArenaSeedLean, sec: float) -> void:
	var t := 0.0
	while t < sec:
		lean.tick(1.0 / 60.0, _chips)
		t += 1.0 / 60.0


func test_angle_points_the_top_at_the_hand() -> void:
	var full := deg_to_rad(ArenaSeedLean.LEAN_DEG)
	assert_almost_eq(ArenaSeedLean.lean_angle(Vector2(0, 0), Vector2(300, 0)), full, 0.0001, "hand to the right → clockwise")
	assert_almost_eq(ArenaSeedLean.lean_angle(Vector2(300, 0), Vector2(0, 0)), -full, 0.0001, "hand to the left → counter-clockwise")
	assert_almost_eq(ArenaSeedLean.lean_angle(Vector2(100, 400), Vector2(100, 0)), 0.0, 0.0001, "hand straight above → upright")
	assert_almost_eq(ArenaSeedLean.lean_angle(Vector2(0, 0), Vector2(30, 0)), full * 0.5, 0.0001, "close → smaller")
	assert_eq(ArenaSeedLean.MAX_LEANERS, 8)
	assert_almost_eq(ArenaSeedLean.LEAN_SEC, 0.2, 0.0001)


func test_only_the_8_nearest_of_the_same_kind_lean() -> void:
	var held := _chip("clover", Vector2(540, 800))
	var same: Array = []
	for i in 12:   # na 150 px razmaka udesno i ulijevo: 1.–8. najbliži su prvih 8 po udaljenosti
		var side := 1.0 if i % 2 == 0 else -1.0
		same.append(_chip("clover", Vector2(540 + side * (150 + 40 * i), 800 + 20 * i)))
	var other_type := _chip("tulip", Vector2(600, 800))
	var other_tier := _chip("clover", Vector2(480, 800), 2)
	_hold(held)
	var lean := ArenaSeedLean.new()
	lean.begin(held, _chips)
	_run(lean, 0.25)
	var leaning := lean.leaners()
	assert_eq(leaning.size(), 8, "exactly 8 lean")
	for i in 12:
		var c: ArenaSeedChip = same[i]
		if i < 8:
			assert_true(leaning.has(c), "near #%d leans" % i)
			var want := ArenaSeedLean.lean_angle(c.get_center(), held.get_center())
			assert_almost_eq(c.get_lean(), want, 0.0001, "near #%d reached its angle in 0.25 s" % i)
			assert_true(signf(c.get_lean()) == signf(held.get_center().x - c.get_center().x), "near #%d leans toward the hand" % i)
		else:
			assert_almost_eq(c.get_lean(), 0.0, 0.0001, "#%d is not among the 8 nearest" % i)
	assert_almost_eq(other_type.get_lean(), 0.0, 0.0001, "another type never leans")
	assert_almost_eq(other_tier.get_lean(), 0.0, 0.0001, "another tier never leans")
	assert_almost_eq(held.get_lean(), 0.0, 0.0001, "the held seed itself stays upright")


func test_lean_moves_only_the_art() -> void:
	var held := _chip("clover", Vector2(200, 400))
	var c := _chip("clover", Vector2(500, 400))
	var pos := c.position
	_hold(held)
	var lean := ArenaSeedLean.new()
	lean.begin(held, _chips)
	_run(lean, 0.1)
	assert_gt(absf(c.get_lean()), 0.0, "half way after 0.1 s")
	assert_lt(absf(c.get_lean()), deg_to_rad(ArenaSeedLean.LEAN_DEG), "not there yet after 0.1 s (0.2 s ease)")
	var tilt := c.get_node("Tilt") as Node2D
	assert_almost_eq(tilt.rotation, c.get_lean(), 0.0001, "the drawing is rotated")
	assert_eq(tilt.position, c.size * 0.5, "around its center")
	var art := tilt.get_node("Art") as Control
	assert_eq(art.rotation, 0.0, "through a Node2D, not the Control (no redraw every frame)")
	assert_eq(art.position, -c.size * 0.5, "the drawing still covers the seed rect")
	assert_eq(c.rotation, 0.0, "the chip node is not rotated (hit area, wobble and pop unchanged)")
	assert_eq(c.position, pos, "position unchanged")


func test_release_returns_everyone_upright() -> void:
	var held := _chip("clover", Vector2(200, 400))
	for i in 5:
		_chip("clover", Vector2(400 + 100 * i, 400))
	_hold(held)
	var lean := ArenaSeedLean.new()
	lean.begin(held, _chips)
	_run(lean, 0.25)
	assert_eq(lean.leaners().size(), 5)
	held.set("_dragging", false)
	lean.end()
	_run(lean, 0.25)
	for c in _chips:
		assert_almost_eq((c as ArenaSeedChip).get_lean(), 0.0, 0.0001, "back upright 0.25 s after release")
	assert_false(lean.is_active(), "nothing left to do")


func test_auto_merge_pair_eaten_and_pouring_seeds_do_not_lean() -> void:
	var held := _chip("clover", Vector2(540, 800))
	var aimed := _chip("clover", Vector2(700, 800))
	var flying := _chip("clover", Vector2(380, 800))
	var eaten := _chip("clover", Vector2(540, 950))
	var pouring := _chip("clover", Vector2(540, 650))
	var free_one := _chip("clover", Vector2(800, 800))
	aimed.set_auto_aimed(true)
	flying.set_auto_flying(true)
	eaten.set("_being_eaten", true)
	pouring.set("_pouring", true)
	_hold(held)
	var lean := ArenaSeedLean.new()
	lean.begin(held, _chips)
	_run(lean, 0.25)
	assert_eq(lean.leaners(), [free_one], "only the free seed leans")
	for c in [aimed, flying, eaten, pouring]:
		assert_almost_eq((c as ArenaSeedChip).get_lean(), 0.0, 0.0001, "%s stays upright" % c.name)
	# Auto Merge izabere seme koje se već naginje: odmah uspravno, ne vraća se dok je par.
	free_one.set_auto_aimed(true)
	lean.tick(1.0 / 60.0, _chips)
	assert_almost_eq(free_one.get_lean(), 0.0, 0.0001, "picked by Auto Merge → upright at once")
	_run(lean, ArenaSeedLean.REFRESH_SEC + 0.05)
	assert_almost_eq(free_one.get_lean(), 0.0, 0.0001, "and stays upright while it is the pair")


func test_reduce_motion_and_moving_hand() -> void:
	var held := _chip("clover", Vector2(100, 400))
	var near := _chip("clover", Vector2(300, 400))
	_hold(held)
	var lean := ArenaSeedLean.new()
	lean.enabled = false
	lean.begin(held, _chips)
	_run(lean, 0.3)
	assert_almost_eq(near.get_lean(), 0.0, 0.0001, "Reduce motion: nothing leans")
	# Uključeno, 9 istih: ruka pređe na drugu stranu → za REFRESH_SEC se skup i smjer promijene.
	lean.enabled = true
	var row: Array = []
	for i in 8:
		row.append(_chip("clover", Vector2(300 + 60 * i, 400)))
	var far_left := _chip("clover", Vector2(-900, 400))
	lean.begin(held, _chips)
	_run(lean, 0.25)
	assert_almost_eq(far_left.get_lean(), 0.0, 0.0001, "far seed is not among the 8")
	held.set_center(Vector2(-700, 400))
	_run(lean, ArenaSeedLean.REFRESH_SEC + 0.25)
	assert_true(lean.leaners().has(far_left), "after the hand moves, the now-near seed leans")
	assert_gt(far_left.get_lean(), 0.0, "toward the hand on its right")
	assert_lt((row[0] as ArenaSeedChip).get_lean(), 0.0, "the row now leans left, toward the hand")
	assert_almost_eq((row[7] as ArenaSeedChip).get_lean(), 0.0, 0.0001, "the farthest of the row left the 8 and is upright again")


## Q-14 (QA kritičar): dva prsta — nagib prati zadnju uhvaćenu sjemenku; arena gasi nagib samo kad se pusti baš ta.
func test_release_of_another_seed_keeps_the_lean() -> void:
	var a := _chip("clover", Vector2(100, 400))
	var b := _chip("clover", Vector2(700, 400))
	var near := _chip("clover", Vector2(300, 400))
	_hold(a)
	_hold(b)
	var lean := ArenaSeedLean.new()
	lean.begin(a, _chips)
	lean.begin(b, _chips)
	_run(lean, 0.25)
	assert_true(lean.holds(b), "follows the seed grabbed last")
	assert_false(lean.holds(a), "not the first one")
	assert_false(lean.holds(null), "null is never held")
	# Arena (_on_chip_released): A pušten (B još u prstu) → nagib ostaje.
	a.set("_dragging", false)
	if lean.holds(a):
		lean.end()
	_run(lean, 0.1)
	assert_true(lean.leaners().has(near), "releasing the other seed keeps the lean")
	assert_ne(near.get_lean(), 0.0, "still tilted toward B")
	b.set("_dragging", false)
	if lean.holds(b):
		lean.end()
	assert_false(lean.holds(b), "released → nothing held")
	_run(lean, ArenaSeedLean.LEAN_SEC + 0.1)
	assert_almost_eq(near.get_lean(), 0.0, 0.0001, "B released → upright again")

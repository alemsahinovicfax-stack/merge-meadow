## Build 24 #17 (D6): pri kupovini nivoa boosta 3–5 cvjetića plaćene vrste i jedan coin odlete od
## cijene do tačke novog nivoa (0,45 s, razmak 0,05 s); tačka se upali kad stignu i „popne"
## 1 → 1,2 → 1 (0,2 s). Reduce motion: bez leta. Sheet (pravi dodir): upgrade_sheet_v2_smoke.
extends GutTest

const CARD := preload("res://scripts/ui/popup/upgrade_card.gd")

var _gs: Node
var _rm: bool = false


func before_each() -> void:
	_gs = get_tree().root.get_node("GameState")
	_rm = bool(_gs.get("reduce_motion"))
	_gs.set("reduce_motion", false)


func after_each() -> void:
	_gs.set("reduce_motion", _rm)


func _card(level: int) -> Node:
	var card: Node = CARD.new().setup("loot")
	add_child_autofree(card)
	card.call("apply", level, 4, false, "Loot", "×1", "×2")
	card.get("button").call("set_price", "tulip", 2, 5, 150, 0, 0)
	return card


func test_timing_matches_spec() -> void:
	# Prvi komad: rasip + zastoj + let = 0,45 s; svaki sljedeći 0,05 s kasnije.
	assert_almost_eq(CARD.FLY_SPREAD + CARD.FLY_HOLD + CARD.FLY_TIME, 0.45, 1e-6)
	assert_eq(CARD.FLY_STAGGER, 0.05)
	assert_almost_eq(CARD.flight_time(3), 0.55, 1e-6)
	assert_almost_eq(CARD.flight_time(5), 0.65, 1e-6)
	assert_almost_eq(CARD.flight_time(2), CARD.flight_time(3), 1e-6, "2 flowers still fly 3")
	assert_almost_eq(CARD.flight_time(10), CARD.flight_time(5), 1e-6, "10 flowers fly 5")
	assert_eq(CARD.FLY_POP, 0.2, "dot pops 1 → 1.2 → 1")
	assert_eq(CARD.FLY_POP_SEC, 0.2)


func test_flight_counts_three_to_five_plus_coin() -> void:
	for pair in [[2, 3], [5, 5], [10, 5]]:
		var card := _card(1)
		await wait_frames(2)
		assert_true(card.call("play_buy_flight", 2, "tulip", pair[0]), "flight for cost %d" % pair[0])
		assert_eq(int(card.get("last_flight_pieces")), int(pair[1]) + 1, "cost %d → %d flowers + coin" % [pair[0], pair[1]])


func test_new_dot_waits_for_the_flight_then_pops() -> void:
	var card := _card(1)
	await wait_frames(2)
	assert_true(card.call("play_buy_flight", 2, "tulip", 5))
	card.call("apply", 2, 4, true, "Loot", "×2", "×3")
	assert_true(card.call("is_flying"))
	assert_eq(int(card.get("_fly_index")), 1, "Lv2 dot is index 1")
	assert_eq(int(card.get("_pop_index")), -1, "no pop before the flowers land")
	await wait_seconds(CARD.flight_time(5) + 0.1)
	assert_false(card.call("is_flying"), "flight landed")
	assert_eq(int(card.get("_pop_index")), 1, "Lv2 dot pops when the flight lands")
	assert_almost_eq(float(card.get("_pop_amp")), 0.2, 1e-6)
	var scatter: ScatterBurst = card.get("_scatter")
	await wait_seconds(0.25)
	assert_eq(scatter.active_pieces(), 0, "pieces go back to the pool")
	assert_almost_eq(float(card.get("_pop")), 1.0, 1e-3, "pop finished")


func test_reduce_motion_has_no_flight() -> void:
	_gs.set("reduce_motion", true)
	var card := _card(1)
	await wait_frames(2)
	assert_false(card.call("play_buy_flight", 2, "tulip", 5), "Reduce motion: no flight")
	assert_false(card.call("is_flying"))
	card.call("apply", 2, 4, true, "Loot", "×2", "×3")
	assert_eq(int(card.get("_pop_index")), 1, "dot simply turns on")
	assert_eq(float(card.get("_pop")), 1.0, "without a bounce")


func test_flight_starts_at_the_price_and_ends_at_the_dot() -> void:
	var card := _card(0)
	await wait_frames(2)
	var btn: Control = card.get("button")
	var fp: Vector2 = btn.call("flower_point")
	var disc: Vector2 = btn.get_global_transform_with_canvas() * fp
	assert_true(btn.get_global_rect().has_point(disc), "flower point is on the price button")
	card.call("play_buy_flight", 1, "tulip", 5)
	var target: Control = card.get("_pip_target")
	var pips: Control = card.get("_pips")
	# Krug 8: nivo je crtica (kao Shop kartica), poravnata desno u redu imena.
	var x0: float = pips.size.x - (4.0 * CARD.DASH.x + 3.0 * CARD.DASH_GAP)
	var want: Vector2 = pips.get_global_transform_with_canvas() * Vector2(x0 + CARD.DASH.x * 0.5, CARD.TOP_H * 0.5)
	var got: Vector2 = target.get_global_transform_with_canvas() * (target.size * 0.5)
	assert_almost_eq(got.x, want.x, 0.5, "target is the Lv1 dot")
	assert_almost_eq(got.y, want.y, 0.5)


func test_scatter_default_timing_unchanged() -> void:
	var s := ScatterBurst.new()
	assert_eq(s.spread_time, ScatterBurst.SPREAD_TIME, "run / bush / Home field keep their flight")
	assert_eq(s.fly_time, ScatterBurst.FLY_TIME)
	assert_eq(s.stagger, ScatterBurst.STAGGER)
	assert_eq(s.hold_time, ScatterBurst.HOLD)
	assert_almost_eq(s.total_time(4), ScatterBurst.duration(4), 1e-6)
	s.free()


func test_cropped_flower_texture() -> void:
	var t := CampPlantDraw.cropped_texture("tulip", 3)
	assert_not_null(t, "tulip T3 has a texture")
	assert_eq(CampPlantDraw.cropped_texture("tulip", 3), t, "cached")
	assert_null(CampPlantDraw.cropped_texture("tulip", 0))

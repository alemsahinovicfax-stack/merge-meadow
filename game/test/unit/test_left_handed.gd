## Build 24 · K11 — mod za ljevake (dizajn-sljedeci-talas § 12.9): u runu pauza lijevo, Level · Coin ·
## Seed pomjereni desno istim redom, traka napretka zrcalno u desnom pojasu; u Areni Pip (i značka Auto
## Mergea) dolje desno; vodič vidi zrcaljenu traku kao pravi pravougaonik. Default isključeno.
extends GutTest

var _was: bool


func before_each() -> void:
	_was = GameState.left_handed


func after_each() -> void:
	GameState.left_handed = _was


func _row(lh: bool) -> Dictionary:
	var lvl := UiRun.hud_rect(UiRun.LEVEL_CHIP_RECT, lh)
	return {
		"pause": UiRun.pause_rect(lh),
		"level_max": Rect2(lvl.position, Vector2(UiRun.LEVEL_CHIP_MAX_W, lvl.size.y)),
		"coin": UiRun.hud_rect(UiRun.COIN_CHIP_RECT, lh),
		"seed": UiRun.hud_rect(UiRun.SEED_CHIP_RECT, lh),
	}


## Traka (s tamnim pojasom) u px baze — zrcalno kao čvor sa scale.x < 0.
func _rail_rect(lh: bool) -> Rect2:
	var pos := UiRun.rail_position(lh, 1.0)
	var sc := UiRun.rail_scale(lh, 1.0)
	return Rect2(pos, UiRun.RAIL_RECT.size * sc).abs()


func test_default_is_off() -> void:
	assert_false(bool(UiSettings.DEFAULTS.get("left_handed", true)), "Left-handed is off by default")
	assert_eq(UiRun.pause_rect(false), UiRun.PAUSE_RECT, "right-handed layout unchanged")
	assert_eq(UiRun.hud_rect(UiRun.COIN_CHIP_RECT, false), UiRun.COIN_CHIP_RECT)
	assert_eq(UiRun.rail_position(false, 1.0), UiRun.RAIL_RECT.position)
	assert_eq(UiRun.rail_scale(false, 1.0), Vector2.ONE)


func test_top_row_has_no_overlaps_in_both_modes() -> void:
	for lh in [false, true]:
		var row := _row(lh)
		var keys := row.keys()
		for i in keys.size():
			var a: Rect2 = row[keys[i]]
			assert_true(a.position.x >= 24.0 and a.end.x <= UiRun.BASE_W - 24.0, "%s inside the screen (lh %s): %s" % [keys[i], lh, a])
			for j in range(i + 1, keys.size()):
				var b: Rect2 = row[keys[j]]
				assert_false(a.grow(6.0).intersects(b), "%s and %s keep a gap (lh %s): %s / %s" % [keys[i], keys[j], lh, a, b])
		var feed := UiRun.feed_rect(lh)
		assert_true(feed.position.x >= 0.0 and feed.end.x <= UiRun.BASE_W, "pickup toast inside the screen (lh %s): %s" % [lh, feed])
		# Review N-21: toast (do 2 reda) ne prekriva traku — ljevak: cvijet cilja na vrhu zrcaljene trake.
		assert_false(feed.intersects(_rail_rect(lh)), "pickup toast clears the rail (lh %s): %s / %s" % [lh, feed, _rail_rect(lh)])
		# Pilula toasta je centrirana na CENTER_X (lokalno) u svom rectu — ispod centra Seed čipa; ljevak:
		# Seed čip je iznad trake, pa toast staje na desni rub staza (pod Coin čipom).
		var center_x := float(load("res://scripts/ui/run_pickup_feed.gd").get_script_constant_map()["CENTER_X"])
		if lh:
			assert_eq(feed.end.x, float(UiRun.TRACK_RIGHT), "left-handed toast ends at the lanes' right edge")
			assert_true((row["coin"] as Rect2).grow(80.0).has_point(Vector2(feed.position.x + center_x, (row["coin"] as Rect2).get_center().y)),
				"left-handed toast sits under the Coin chip")
		else:
			assert_almost_eq(feed.position.x + center_x, (row["seed"] as Rect2).get_center().x, 1.0, "toast stays under the Seed chip")
	var lh_row := _row(true)
	assert_lt((lh_row["pause"] as Rect2).end.x, (lh_row["level_max"] as Rect2).position.x, "left-handed: pause is the first item on the left")
	assert_eq((lh_row["pause"] as Rect2).position.x, UiRun.LEVEL_CHIP_RECT.position.x, "same 40 px margin as the level chip had")
	assert_eq((lh_row["seed"] as Rect2).end.x, UiRun.PAUSE_RECT.end.x, "the row ends where the pause ended (1040)")


func test_rail_mirrors_into_the_right_band() -> void:
	var lanes_l := INF
	var lanes_r := -INF
	for i in 3:
		var x := UiRun.lane_x(i, UiRun.BASE_W)
		lanes_l = minf(lanes_l, x - UiRun.LANE_WIDTH * 0.5)
		lanes_r = maxf(lanes_r, x + UiRun.LANE_WIDTH * 0.5)
	var rh := _rail_rect(false)
	var lh := _rail_rect(true)
	assert_lt(rh.end.x, lanes_l, "right-handed rail is left of the lanes")
	assert_gt(lh.position.x, lanes_r, "left-handed rail is right of the lanes (%s, lanes end %.0f)" % [lh, lanes_r])
	assert_almost_eq(lh.position.x, UiRun.BASE_W - rh.end.x, 0.01, "exact mirror around the screen center")
	assert_eq(lh.size, rh.size)
	assert_lt(lh.end.x, UiRun.BASE_W, "inside the screen")
	for key in ["level_max", "coin", "seed", "pause"]:
		assert_false((_row(true)[key] as Rect2).intersects(lh), "rail clears %s" % key)


func test_guide_rect_of_a_mirrored_node_is_a_real_rect() -> void:
	var c := Control.new()
	c.size = Vector2(116, 1540)
	add_child_autofree(c)
	c.position = Vector2(1056, 200)
	c.scale = Vector2(-1, 1)
	var r := Guide.rect_of(c)
	assert_gt(r.size.x, 0.0, "positive width (%s)" % r)
	assert_almost_eq(r.position.x, 940.0, 0.01, "left edge of the mirrored rail")
	assert_almost_eq(r.end.x, 1056.0, 0.01, "right edge")
	c.scale = Vector2.ONE
	c.position = Vector2(24, 200)
	assert_eq(Guide.rect_of(c), Rect2(24, 200, 116, 1540), "unmirrored node unchanged")
	c.scale = Vector2(2, 2)
	assert_eq(Guide.rect_of(c), Rect2(24, 200, 232, 3080), "scaled node: size × scale as before")


func test_arena_pip_and_badge_swap_sides() -> void:
	var field := Vector2(1080, 1553)
	var left := UiArena.pip_position(field, false)
	var right := UiArena.pip_position(field, true)
	assert_eq(left, Vector2(UiArena.PIP_INSET.x, field.y - UiArena.PIP_INSET.y - UiArena.PIP_SIZE), "right-handed Pip unchanged")
	assert_eq(right.y, left.y, "same height")
	assert_almost_eq(right.x + UiArena.PIP_SIZE, field.x - UiArena.PIP_INSET.x, 0.01, "left-handed Pip 30 px from the right edge")
	var badge := ArenaAutoMergeBadge.new()
	add_child_autofree(badge)
	var side := ArenaAutoMergeBadge.SIDE
	badge.place_by_pip(Rect2(left, Vector2.ONE * UiArena.PIP_SIZE), false)
	var c_left := badge.position + Vector2(side, side) * 0.5
	badge.place_by_pip(Rect2(right, Vector2.ONE * UiArena.PIP_SIZE), true)
	var c_right := badge.position + Vector2(side, side) * 0.5
	assert_almost_eq(c_left.x - left.x, UiArena.PIP_SIZE - (c_right.x - right.x), 0.01, "badge mirrored on Pip (bottom-right → bottom-left corner)")
	assert_eq(c_left.y, c_right.y, "same height")
	assert_true(Rect2(Vector2.ZERO, field).has_point(c_right), "badge inside the field")
	# Pip i korpa (sredina) ne smiju se dirati ni u jednom modu.
	var bag := Rect2((field.x - UiArenaV2.BASKET_HIT.x) * 0.5, field.y - UiArenaV2.BASKET_BOTTOM_GAP - UiArenaV2.BASKET_HIT.y,
		UiArenaV2.BASKET_HIT.x, UiArenaV2.BASKET_HIT.y)
	for p in [left, right]:
		assert_false(Rect2(p, Vector2.ONE * UiArena.PIP_SIZE).intersects(bag), "Pip clears the basket (%s)" % p)


func test_settings_apply_sets_the_mode_and_tells_the_layout() -> void:
	var probe := _Probe.new()
	add_child_autofree(probe)
	probe.add_to_group(UiSettings.LEFT_HANDED_GROUP)
	var values: Dictionary = UiSettings.DEFAULTS.duplicate()
	values["reduce_motion"] = GameState.reduce_motion
	values["vibration"] = GameState.vibration_enabled
	GameState.left_handed = false
	values["left_handed"] = true
	UiSettings.apply(values)
	assert_true(GameState.left_handed, "apply turns the mode on")
	assert_eq(probe.calls, 1, "open layouts are told once")
	UiSettings.apply(values)
	assert_eq(probe.calls, 1, "no call when nothing changed")
	values["left_handed"] = false
	UiSettings.apply(values)
	assert_false(GameState.left_handed)
	assert_eq(probe.calls, 2)


class _Probe:
	extends Node
	var calls := 0

	func on_left_handed_changed() -> void:
		calls += 1

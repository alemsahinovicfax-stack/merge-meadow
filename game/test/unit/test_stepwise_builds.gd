## FPS b24: postepena gradnja (LaneBackground.begin_theme / step_theme / finish_theme i
## ArenaMeadowBg.prepare_step) daje iste mreže kao gradnja odjednom (apply_theme / prvi _draw),
## za svaku sezonu — redizajn ih koristi za smjenu sezone i Merge Hint bez zastoja, pa izgled mora
## ostati isti. Čisti podaci (čvorovi van stabla), ne dira save.
extends GutTest

const LaneBg := preload("res://scripts/visual/lane_background.gd")
const SEASONS := ["country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy",
	"moonlit_warren", "coral_tide", "starfall_glade", "ember_fen"]


func test_lane_steps_build_the_same_kit_as_apply_theme() -> void:
	for sid in SEASONS:
		var once: Node = autofree(LaneBg.new())
		once.call("_build_kit", sid)
		var steps: Node = autofree(LaneBg.new())
		steps.call("begin_theme", sid)
		var n := 0
		# Budžet 0 = tačno jedan pod-korak po pozivu (broj ne ovisi o brzini računara).
		while not bool(steps.call("step_theme", 0)) and n < 100000:
			n += 1
		assert_true(bool(steps.call("is_theme_ready")), "%s: steps finish" % sid)
		assert_gt(n, 20, "%s: built in many small steps (%d)" % [sid, n])
		var nxt: Dictionary = steps.get("_next")
		assert_true(nxt["run"] == once.get("_run"), "%s: run def" % sid)
		for pair in [["far", "_far"], ["near", "_near"], ["lane", "_lane_tile"]]:
			var a: Dictionary = nxt[pair[0]]
			var b: Dictionary = once.get(pair[1])
			assert_eq(a.keys().size(), b.keys().size(), "%s %s: same fields" % [sid, pair[0]])
			for key in b:
				assert_true(a[key] == b[key], "%s %s.%s: same as one-shot" % [sid, pair[0], key])
		assert_true(nxt["amb"] == once.get("_amb"), "%s: same ambient parts" % sid)


func test_lane_finish_theme_swaps_in_the_prepared_kit() -> void:
	var lane: Node2D = add_child_autofree(LaneBg.new())
	var sid := "ember_fen"
	lane.call("begin_theme", sid)
	for _i in 5:
		lane.call("step_theme", 0)
	assert_false(bool(lane.call("is_theme_ready")), "still building after 5 steps")
	lane.call("finish_theme")
	assert_true(bool(lane.call("has_kit")), "kit in place after finish_theme")
	assert_true((lane.get("_next") as Dictionary).is_empty(), "nothing pending")
	var once: Node = autofree(LaneBg.new())
	once.call("_build_kit", sid)
	assert_true(lane.get("_far") == once.get("_far"), "finish_theme completes the remaining steps")
	assert_true(lane.get("_lane_tile") == once.get("_lane_tile"), "lane tiles too")
	assert_eq(int(lane.call("ambient_count")), int(once.call("ambient_count")), "ambient too")


## Sezona s kitom koja nije aktivna (za smjenu u testu).
func _other_season(than: String) -> String:
	for sid in SEASONS:
		if sid != than:
			return sid
	return ""


## Review N-09: apply_theme poslije begin_theme je noviji zahtjev — finish_theme ne vraća stariju
## pripremljenu sezonu.
func test_apply_theme_cancels_a_pending_begin_theme() -> void:
	var lane: Node2D = add_child_autofree(LaneBg.new())
	var active := GameState.active_season_id
	var other := _other_season(active)
	lane.call("begin_theme", other)
	for _i in 5:
		lane.call("step_theme", 0)
	lane.call("apply_theme")
	assert_true((lane.get("_next") as Dictionary).is_empty(), "apply_theme drops the pending kit")
	lane.call("finish_theme")
	var want: Node = autofree(LaneBg.new())
	want.call("_build_kit", active)
	assert_true(lane.get("_run") == want.get("_run"), "active season stays after finish_theme")
	assert_true(lane.get("_far") == want.get("_far"), "active season meshes stay")


## Review N-09: begin_theme() bez sezone prati aktivnu — promjena aktivne prije finish_theme
## gradi novu aktivnu, ne zastarjelu pripremu. Save se ne dira (samo polje u memoriji).
func test_finish_theme_builds_the_new_active_season() -> void:
	var lane: Node2D = add_child_autofree(LaneBg.new())
	var was := GameState.active_season_id
	var other := _other_season(was)
	lane.call("begin_theme")
	for _i in 5:
		lane.call("step_theme", 0)
	GameState.active_season_id = other
	lane.call("finish_theme")
	GameState.active_season_id = was
	var want: Node = autofree(LaneBg.new())
	want.call("_build_kit", other)
	assert_true(lane.get("_run") == want.get("_run"), "kit of the season active at finish")
	assert_true(lane.get("_far") == want.get("_far"), "its meshes")
	assert_true((lane.get("_next") as Dictionary).is_empty(), "nothing pending")


## Izričita sezona (snimak u Looksu) se ne mijenja kad se aktivna promijeni.
func test_finish_theme_keeps_an_explicit_season() -> void:
	var lane: Node2D = add_child_autofree(LaneBg.new())
	var was := GameState.active_season_id
	var other := _other_season(was)
	var third := ""
	for sid in SEASONS:
		if sid != was and sid != other:
			third = sid
			break
	lane.call("begin_theme", other)
	GameState.active_season_id = third
	lane.call("finish_theme")
	GameState.active_season_id = was
	var want: Node = autofree(LaneBg.new())
	want.call("_build_kit", other)
	assert_true(lane.get("_far") == want.get("_far"), "explicit season kept")


func test_meadow_prepare_steps_build_the_same_cache_as_first_draw() -> void:
	for sid in SEASONS:
		var once := ArenaMeadowBg.new()
		once.size = Vector2(1080, 1633)
		once.set_season(sid)
		once.call("_build_cache")
		var steps := ArenaMeadowBg.new()
		steps.size = Vector2(1080, 1633)
		steps.set_season(sid)
		assert_false(steps.is_prepared(), "%s: set_season builds nothing" % sid)
		var n := 0
		while not steps.prepare_step(0) and n < 100000:
			n += 1
		assert_true(steps.is_prepared(), "%s: prepared" % sid)
		assert_gt(n, 5, "%s: several steps (%d)" % [sid, n])
		assert_true(steps.get("_chunks") == once.get("_chunks"), "%s: same mesh cache as one-shot" % sid)
		once.free()
		steps.free()


func test_meadow_new_size_or_season_restarts_and_draw_finishes() -> void:
	var bg := ArenaMeadowBg.new()
	bg.size = Vector2(984, 880)
	bg.set_season("coral_tide")
	for _i in 4:
		bg.prepare_step(0)
	bg.size = Vector2(1080, 1633)
	assert_false(bg.is_prepared(), "size change: not prepared")
	# Ono što _draw radi kad keš nije gotov: dovrši odjednom za trenutnu veličinu.
	bg.call("_build_cache")
	assert_true(bg.is_prepared(), "first draw finishes the cache")
	var ref := ArenaMeadowBg.new()
	ref.size = Vector2(1080, 1633)
	ref.set_season("coral_tide")
	ref.call("_build_cache")
	assert_true(bg.get("_chunks") == ref.get("_chunks"), "same cache after a restart")
	bg.set_season("ember_fen")
	assert_false(bg.is_prepared(), "new season: cache rebuilt")
	assert_true(bg.all_layers_triangulated(), "recipe check still triangulates")
	bg.free()
	ref.free()

## Build 24 · § 8.5 (D2): Pip živi na Home polju — planer (scripts/ui/pip_field_life.gd) i host Pipa
## na polju (season_field_pip.gd): izbor sezonske po otvorenoj sezoni, cooldown, nikad ista zaredom,
## Reduce motion bira samo „expr" klipove, tap / poklon usred interakcije prekida je i skloni rekvizit.
## Planer je čist (sat se pomjera ručno); host je pravi UiPip rig u stablu. Ne dira save.
extends GutTest

const PipFieldLife := preload("res://scripts/ui/pip_field_life.gd")
const FieldPipScript := preload("res://scripts/ui/season_field_pip.gd")
const SEASONS := ["country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy",
	"moonlit_warren", "coral_tide", "starfall_glade", "ember_fen"]


func _life(seed_v: int = 7) -> PipFieldLife:
	var l := PipFieldLife.new()
	l.rng.seed = seed_v
	return l


## Sezonska je odmah na redu (razmak već prošao).
func _force_due(l: PipFieldLife) -> void:
	l.season_due = l.clock


func test_every_season_has_two_interactions_with_real_clips() -> void:
	for sid in SEASONS:
		var opts := PipFieldLife.season_options(sid)
		assert_eq(opts.size(), 2, "%s: two seasonal interactions" % sid)
		for e in opts:
			var anim := str((e as Dictionary).get("anim", ""))
			assert_true(PipFieldLife.exists(anim), "%s: clip %s exists in animations.json" % [sid, anim])
			var cd := float((e as Dictionary).get("cooldown_s", 0.0))
			assert_between(cd, 35.0, 50.0, "%s: %s cooldown 35–50 s" % [sid, anim])


func test_pick_follows_the_open_season() -> void:
	for sid in SEASONS:
		var l := _life()
		_force_due(l)
		var anim := l.pick_season(sid, false)
		var allowed: Array = []
		for e in PipFieldLife.season_options(sid):
			allowed.append(str(e["anim"]))
		assert_has(allowed, anim, "%s: picks one of its own interactions" % sid)
	var l2 := _life()
	_force_due(l2)
	assert_eq(l2.pick_season("no_such_season", false), "", "unknown season: nothing")


func test_first_question_only_schedules_the_gap() -> void:
	var l := _life()
	assert_eq(l.pick_season("country_bloom", false), "", "first ask: not due yet")
	assert_between(l.season_due, 14.0, 28.0, "first seasonal after 14–28 s")
	l.clock = l.season_due - 0.01
	assert_eq(l.pick_season("country_bloom", false), "", "before the gap: nothing")
	l.clock = l.season_due
	assert_ne(l.pick_season("country_bloom", false), "", "gap passed: one plays")


func test_gap_after_a_seasonal_is_14_to_28_s() -> void:
	var l := _life()
	for i in 20:
		_force_due(l)
		var anim := l.pick_season("frost_orchard", false)
		if anim.is_empty():
			l.clock += 60.0
			continue
		l.mark_played(anim, PipFieldLife.KIND_SEASON)
		var gap := l.season_due - l.clock
		assert_between(gap, 14.0, 28.0, "gap %d" % i)
		l.clock += 60.0


func test_cooldown_and_never_twice_in_a_row() -> void:
	var l := _life()
	_force_due(l)
	var a := l.pick_season("country_bloom", false)
	l.mark_played(a, PipFieldLife.KIND_SEASON)
	_force_due(l)
	var b := l.pick_season("country_bloom", false)
	assert_ne(b, "", "the other interaction is free")
	assert_ne(b, a, "never the same twice in a row")
	l.mark_played(b, PipFieldLife.KIND_SEASON)
	_force_due(l)
	assert_eq(l.pick_season("country_bloom", false), "", "a still cooling, b was last → nothing")
	l.clock += 60.0
	_force_due(l)
	assert_eq(l.pick_season("country_bloom", false), a, "a off cooldown (b was last)")


func test_seasonal_sequence_never_repeats_and_respects_cooldown() -> void:
	for sid in SEASONS:
		var l := _life(11)
		var prev := ""
		var played_at: Dictionary = {}
		for i in 200:
			l.clock += 0.5
			var anim := l.pick_season(sid, false)
			if anim.is_empty():
				continue
			assert_ne(anim, prev, "%s: same twice in a row at %.1f s" % [sid, l.clock])
			if played_at.has(anim):
				var cd := 0.0
				for e in PipFieldLife.season_options(sid):
					if str(e["anim"]) == anim:
						cd = float(e["cooldown_s"])
				assert_true(l.clock - float(played_at[anim]) >= cd - 0.001,
					"%s: %s again after %.1f s (cooldown %.0f)" % [sid, anim, l.clock - float(played_at[anim]), cd])
			played_at[anim] = l.clock
			l.mark_played(anim, PipFieldLife.KIND_SEASON)
			prev = anim


func test_idle_variants_weights_cooldown_and_no_repeat() -> void:
	var l := _life(3)
	var counts: Dictionary = {}
	var prev := ""
	var binky_at := -1000.0
	for i in 600:
		l.clock += 5.0
		var anim := l.pick_idle(false)
		assert_ne(anim, "", "an idle variant is always free")
		assert_ne(anim, prev, "idle: never the same twice in a row")
		if anim == "binky":
			assert_true(l.clock - binky_at >= 30.0, "binky cooldown 30 s")
			binky_at = l.clock
		counts[anim] = int(counts.get(anim, 0)) + 1
		l.mark_played(anim, PipFieldLife.KIND_IDLE)
		prev = anim
	for e in PipFieldLife.idle_options():
		assert_true(int(counts.get(str(e["anim"]), 0)) > 0, "%s plays sometimes" % str(e["anim"]))
	# Težina 3 (idle_look) češće od težine 1 (yawn).
	assert_gt(int(counts.get("idle_look", 0)), int(counts.get("yawn", 0)), "weights: idle_look (3) > yawn (1)")


func test_reduce_motion_only_expr_clips() -> void:
	var l := _life(5)
	for i in 300:
		l.clock += 5.0
		var anim := l.pick_idle(true)
		if anim.is_empty():
			continue
		assert_true(PipFieldLife.is_expr(anim), "RM idle %s must be expr" % anim)
		assert_false(anim in ["idle_look", "ear_twitch"], "RM: damp variants stay off")
		l.mark_played(anim, PipFieldLife.KIND_IDLE)
	for sid in SEASONS:
		var l2 := _life()
		_force_due(l2)
		var s := l2.pick_season(sid, true)
		assert_true(s.is_empty() or PipFieldLife.is_expr(s), "%s: RM seasonal is expr" % sid)
	assert_true(PipFieldLife.is_expr(PipFieldLife.sneeze_anim()), "sneeze has an expr form")
	assert_true(PipFieldLife.is_expr(PipFieldLife.admire_anim()), "admire has an expr form")


func test_sneeze_about_30_percent() -> void:
	var l := _life(21)
	var hits := 0
	for i in 2000:
		if l.sneeze_roll():
			hits += 1
	assert_between(float(hits) / 2000.0, 0.25, 0.35, "sneeze after a sniff ≈ 30 %")


func test_reset_forgets_everything() -> void:
	var l := _life()
	_force_due(l)
	l.mark_played(l.pick_season("coral_tide", false), PipFieldLife.KIND_SEASON)
	l.reset()
	assert_eq(l.season_due, -1.0)
	assert_eq(l.ready_at.size(), 0)
	assert_eq(str(l.last[PipFieldLife.KIND_SEASON]), "")


# --- host Pipa na polju (pravi rig) ---

func _host() -> Control:
	var host: Control = FieldPipScript.new()
	add_child_autofree(host)
	var t0 := Time.get_ticks_msec()
	while host.get("actor") == null and Time.get_ticks_msec() - t0 < 8000:
		await get_tree().process_frame
	return host


func _seek(host: Control, t: float) -> void:
	var actor: UiPip = host.get("actor")
	actor.body.seek(t, true)
	actor.body.advance(0.0)


func test_seasonal_prop_shows_and_tap_hides_it() -> void:
	var gs := get_tree().root.get_node("GameState")
	var rm_before := bool(gs.get("reduce_motion"))
	gs.set("reduce_motion", false)
	var host := await _host()
	assert_not_null(host.get("actor"), "field Pip rig ready")
	if host.get("actor") == null:
		gs.set("reduce_motion", rm_before)
		return
	var length := float(host.call("play_life", "cb_butterfly", -6.0))
	assert_gt(length, 1.0, "cb_butterfly has a length")
	assert_eq(str(host.call("current_clip")), "cb_butterfly")
	_seek(host, 1.0)
	assert_has(host.call("visible_props"), "prop", "butterfly prop visible mid-clip")
	var actor: UiPip = host.get("actor")
	assert_eq(actor.sfx_db, -6.0, "life sounds −6 dB")
	assert_eq(actor.sfx_budget, 1, "at most one sound per interaction")
	# Tap usred interakcije: reakcija odmah, rekvizit sklonjen, zvuk opet pun.
	host.call("play_reaction", "tap_giggle")
	assert_eq(str(host.call("current_clip")), "tap_giggle", "tap interrupts the interaction")
	assert_false("prop" in host.call("visible_props"), "tap: butterfly gone at once")
	assert_eq(actor.sfx_db, 0.0)
	assert_eq(actor.sfx_budget, -1)
	gs.set("reduce_motion", rm_before)


func test_reduce_motion_life_is_face_only() -> void:
	var gs := get_tree().root.get_node("GameState")
	var rm_before := bool(gs.get("reduce_motion"))
	gs.set("reduce_motion", true)
	var host := await _host()
	if host.get("actor") == null:
		fail_test("field Pip rig not ready")
		gs.set("reduce_motion", rm_before)
		return
	host.call("play_life", "cb_butterfly", -6.0)
	for t in [0.3, 1.0, 1.8, 2.6]:
		_seek(host, t)
		assert_eq((host.call("visible_props") as PackedStringArray).size(), 0, "RM: no prop at %.1f s" % t)
	var actor: UiPip = host.get("actor")
	var pip_node := actor.nodes.get("pip") as Node2D
	if pip_node != null:
		var rest: Array = pip_node.get_meta("rest")
		_seek(host, 1.4)
		assert_eq(pip_node.position, rest[0] as Vector2, "RM: body does not move (expr = face only)")
	# Q3: hod pod Reduce motion klizi — bez hop petlje.
	host.call("set_pose", "walk", true, 1.0)
	assert_ne(str(host.call("current_clip")), "hop", "RM walk: no hop bounce")
	gs.set("reduce_motion", rm_before)
	host.call("set_pose", "walk", true, 1.0)
	assert_eq(str(host.call("current_clip")), "hop", "normal walk: hop")

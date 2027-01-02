extends SceneTree

## Build 24 · K11 — mod za ljevake (dizajn-sljedeci-talas § 12.9), PRAVI InputEventScreenTouch.
## Tri omjera (16:9 1080 × 1920, 20:9 1080 × 2400, tablet 4:3 1440 × 1920 = keep), oba moda:
##   run    pauza · Level (najduži tekst) · Coin · Seed · toast · traka napretka — ništa se ne preklapa,
##          sve je na ekranu, traka je van staza; ljevak: pauza lijevo, traka desno (zrcalno);
##          pravi tap na pauzu otvori pauzu, tap na staro mjesto pauze ne; X zvuka (pauza → Sound)
##          stoji nad pauzom; vodič „Reach the gate“ obasja traku tamo gdje jeste
##   arena  Pip dolje lijevo / desno, značka Auto Mergea uz njega, sve u polju; Pip ne dira korpu,
##          pilulu ni gnijezdo; 40 sipanih sjemenki — nijedna u Pipovoj zoni
## Settings (16:9): pravi tap na red „Left-handed“ u hubu → Arena odmah premjesti Pipa (i nazad).
## Pokretanje: godot --headless --path game -s res://scripts/dev/left_handed_smoke.gd

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const ARENA := "res://scenes/camp/merge_arena.tscn"
const HUB := "res://scenes/meta/meta_hub.tscn"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1440, 1920)]
const STATE_PAUSED := 2
const LONG_LEVEL := "Level 188 · Bramble Run"
## Review N-14: najširi ukras staze (svi su ≤ 150 px baze).
const DECOR := "trail_crystal_post"

var _backup := ""
var _failed := false
var _gs: Node
var _guide: GDScript
var _ui_run: GDScript
var _tag := ""
var _next_id := 9600


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("left_handed_smoke: [%s] %s" % [_tag, msg])


func _check(ok: bool, msg: String) -> bool:
	if not ok:
		_fail(msg)
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _tap(at: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.position = at
		ev.pressed = pressed
		root.push_input(ev, true)
		await _frames(2)


func _set_lh(on: bool) -> void:
	_gs.set("left_handed", on)
	call_group("left_handed_layout", "on_left_handed_changed")


func _vis(c: Control) -> Rect2:
	return _guide.call("rect_of", c) as Rect2


func _inside(r: Rect2, view: Rect2, what: String) -> void:
	_check(view.grow(0.5).encloses(r), "%s inside the screen %s: %s" % [what, view, r])


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_guide = load("res://scripts/ui/guide/guide.gd")
	_ui_run = load("res://scripts/visual/ui_run.gd")
	_gs.set("tutorial_complete", true)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("_debug_leftover_bag_applied", true)
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.call("mark_arena_pest_tutorial_shown")
	var cos: Object = _gs.get("cosmetics")
	(cos.get("owned") as Dictionary)[DECOR] = true
	(cos.get("equipped") as Dictionary)["trail"] = DECOR
	cos.call("set_trail_enabled", DECOR, true)   # Trail v2: run čita uključene ukrase
	var defaults: Dictionary = (load("res://scripts/visual/ui_settings.gd") as GDScript).get_script_constant_map().get("DEFAULTS", {})
	_tag = "defaults"
	_check(defaults.has("left_handed") and not bool(defaults["left_handed"]), "Left-handed exists and is off by default")
	for size in SIZES:
		root.size = size
		_gs.call("_apply_tall_screen")
		await _frames(3)
		for lh in [false, true]:
			_tag = "%dx%d %s" % [size.x, size.y, "left" if lh else "right"]
			_set_lh(lh)
			await _case_run(lh)
			await _case_arena(lh)
	root.size = SIZES[0]
	_gs.call("_apply_tall_screen")
	await _frames(3)
	_tag = "settings"
	await _case_settings_toggle()
	_set_lh(false)
	_guide.set("force_enabled", -1)
	var tw := Time.get_ticks_msec()
	while BackgroundLoad.in_progress() > 0 and Time.get_ticks_msec() - tw < 15000:
		await process_frame
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("left_handed_smoke FAILED")
		quit(1)
		return
	print("left_handed_smoke OK")
	quit(0)


# ── Run ───────────────────────────────────────────────────────────────────────

func _case_run(lh: bool) -> void:
	_gs.call("begin_campaign_run")
	change_scene_to_file(RUN_SCENE)
	await _frames(20)
	var run := current_scene
	if not _check(run != null and run.has_method("_on_pause_pressed"), "run scene loads"):
		return
	var view := (run as Node).get_viewport().get_visible_rect()
	var level: Control = run.get("level_chip")
	var coin: Control = run.get("coin_chip")
	var seed: Control = run.get("seed_chip")
	var pause: Control = run.get("pause_button")
	var feed: Control = run.get("pickup_feed")
	var rail: Control = run.get("progress_rail")
	# Najduži naziv levela (čip raste do max 464 px baze).
	(run.get("mode_label") as Label).text = LONG_LEVEL
	run.call("_layout_level_chip")
	await _frames(2)
	var rects := {
		"pause": _vis(pause), "level": _vis(level), "coin": _vis(coin), "seed": _vis(seed), "rail": _vis(rail),
	}
	var s := view.size.x / 1080.0
	_check(absf((rects["level"] as Rect2).size.x - 464.0 * s) < 2.0, "long level text widens the chip to its max (%s)" % rects["level"])
	var keys := rects.keys()
	for i in keys.size():
		var a: Rect2 = rects[keys[i]]
		_check(a.size.x > 1.0 and a.size.y > 1.0, "%s has a real rect (%s)" % [keys[i], a])
		_inside(a, view, keys[i])
		for j in range(i + 1, keys.size()):
			var b: Rect2 = rects[keys[j]]
			_check(not a.intersects(b), "%s and %s do not overlap: %s / %s" % [keys[i], keys[j], a, b])
	_inside(_vis(feed), view, "pickup toast area")
	var lanes: Array = run.get("lane_x_positions")
	var lane_half: float = float(_ui_run.get_script_constant_map()["LANE_WIDTH"]) * 0.5 * s
	var lanes_l := float(lanes[0]) - lane_half
	var lanes_r := float(lanes[2]) + lane_half
	var r_rail: Rect2 = rects["rail"]
	var r_pause: Rect2 = rects["pause"]
	# Review N-21: poruka plijena (do 2 toasta) ne smije prekriti traku — u modu za ljevake je to cvijet
	# cilja na vrhu zrcaljene trake (meta vodiča „Reach the gate“).
	_check(not _vis(feed).intersects(r_rail), "pickup toast area clears the rail (toast %s, rail %s)" % [_vis(feed), r_rail])
	# Review N-14: kupljeni ukras staze ne smije stajati pod trakom (ljevak: traka je u desnom pojasu).
	var decor: Node2D = run.get("trail_decor")
	if _check(decor != null and bool(decor.call("has_decor")), "a trail decor is equipped (%s)" % DECOR):
		var guard := 0
		while guard < 400 and not (bool(decor.call("is_active")) and (decor.call("decor_rect_base") as Rect2).get_center().y > 700.0):
			decor.call("add_scroll", 40.0)
			guard += 1
		var db: Rect2 = decor.call("decor_rect_base")
		var dr := Rect2(db.position * s, db.size * s)
		_check(bool(decor.call("is_on_screen")) and absf(decor.global_position.x - db.get_center().x * s) < 1.0,
			"decor is drawn where its frame says (x %.1f, frame %s)" % [decor.global_position.x, dr])
		_check(not dr.intersects(r_rail), "the trail decor clears the rail (decor %s, rail %s)" % [dr, r_rail])
		_check(dr.position.x >= lanes_r - 0.5 or dr.end.x <= lanes_l + 0.5, "the trail decor clears the lanes (decor %s)" % dr)
		_check(dr.position.x >= -0.5 and dr.end.x <= view.size.x + 0.5, "the trail decor is on the screen (%s)" % dr)
	if lh:
		_check(r_rail.position.x >= lanes_r - 0.5, "left-handed: rail right of the lanes (rail %s, lanes end %.0f)" % [r_rail, lanes_r])
		_check(r_pause.end.x < (rects["level"] as Rect2).position.x, "left-handed: pause is left of the level chip")
		_check(r_pause.get_center().x < view.size.x * 0.25, "left-handed: pause in the left quarter (%s)" % r_pause)
		_check(rail.scale.x < 0.0, "left-handed: rail drawn mirrored")
	else:
		_check(r_rail.end.x <= lanes_l + 0.5, "rail left of the lanes (rail %s, lanes start %.0f)" % [r_rail, lanes_l])
		_check(r_pause.get_center().x > view.size.x * 0.75, "pause in the right quarter (%s)" % r_pause)
	# Pravi tap: staro mjesto pauze (druga strana) ništa ne pauzira; prava pauza da.
	if lh:
		var old_spot: Vector2 = (Rect2(_ui_run.get_script_constant_map()["PAUSE_RECT"]) as Rect2).get_center() * s
		await _tap(old_spot)
		_check(int(run.get("_state")) != STATE_PAUSED, "left-handed: a tap where the pause used to be does not pause")
	await _tap(r_pause.get_center())
	await _frames(4)
	if _check(int(run.get("_state")) == STATE_PAUSED, "a finger tap on the pause button pauses the run"):
		run.call("open_sound_settings")
		await _frames(6)
		var sound: Node = run.get("_sound_screen")
		if _check(sound != null, "pause → Sound opens"):
			var x := sound.get("_close") as Control
			var xr := _vis(x)
			_check(absf(xr.get_center().x - r_pause.get_center().x) < 4.0, "Sound X sits over the pause button (X %s, pause %s)" % [xr, r_pause])
			var title := sound.get("_bar_title") as Label
			var tr := _vis(title)
			var text_w := title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x * tr.size.x / maxf(title.size.x, 1.0)
			var text_r := Rect2(tr.position, Vector2(text_w, tr.size.y))
			_check(not text_r.intersects(xr), "the Sound title clears the X (title text %s, X %s)" % [text_r, xr])
			_inside(xr, view, "Sound X")
			sound.call("close")
			await _wait(0.5)
	# Vodič „Reach the gate“ — reflektor na traci.
	_guide.set("force_enabled", 1)
	for id in ["run_swipe", "run_obstacle", "run_coins", "run_seeds", "run_bush"]:
		_gs.call("guide_mark_seen", id)
	((_gs.get("tutorial") as Object).get("guide_seen") as Array).erase("run_finish")
	run.set("_state", 0)
	run.set("elapsed", float(_gs.call("get_run_duration")) - 5.0)
	var started := bool(run.call("_guide_run_tick"))
	await _frames(4)
	var ov: Object = _guide.get("active")
	if _check(started and ov != null and is_instance_valid(ov), "the Reach the gate guide starts (started %s)" % started):
		var hole: Rect2 = ov.call("hole")
		var want := _vis(rail)
		_check(hole.grow(2.0).encloses(want) and want.grow(80.0).encloses(hole), "the spotlight is on the rail (hole %s, rail %s)" % [hole, want])
		_check((hole.get_center().x > view.size.x * 0.5) == lh, "the spotlight is on the %s side (hole %s)" % ["right" if lh else "left", hole])
		# Nezavisno od Guide.rect_of (katalog #170): tačke trake kroz njen transform moraju biti u rupi.
		var xf := rail.get_global_transform_with_canvas()
		for local in [Vector2(10, 10), rail.size * 0.5, rail.size - Vector2(10, 10), Vector2(rail.size.x - 10, 10), Vector2(10, rail.size.y - 10)]:
			var at: Vector2 = xf * local
			_check(hole.has_point(at), "the spotlight covers the rail point %s → %s (hole %s)" % [local, at, hole])
			_check(view.has_point(at), "the rail point %s is on the screen: %s" % [local, at])
		ov.call("skip")
		await _frames(4)
	_guide.set("force_enabled", -1)
	run.set("_state", STATE_PAUSED)
	await _frames(2)


# ── Arena ─────────────────────────────────────────────────────────────────────

func _case_arena(lh: bool) -> void:
	change_scene_to_file(ARENA)
	await _frames(16)
	var arena := current_scene
	if not _check(arena != null and arena.has_method("get_seed_lean"), "arena loads"):
		return
	arena.set_process(false)
	var pf: Control = arena.get("playfield")
	var field := Rect2(Vector2.ZERO, pf.size)
	var pip: Control = arena.get("arena_pip")
	var pr := pip.get_rect()
	_check(field.encloses(pr), "Pip inside the field (%s in %s)" % [pr, field])
	_check((pr.get_center().x > field.size.x * 0.5) == lh, "Pip on the %s (%s)" % ["right" if lh else "left", pr])
	_check(absf(pr.end.y - (field.size.y - 26.0)) < 1.0, "Pip 26 px above the bottom (%s)" % pr)
	var bag: Control = arena.get("_seed_bag")
	_check(not pr.intersects(bag.get_rect()), "Pip clears the basket (%s / %s)" % [pr, bag.get_rect()])
	var gate := arena.get("_gate_count") as Control
	if gate != null and gate.visible:
		_check(not pr.intersects(gate.get_rect()), "Pip clears the stock pill")
	var badge := arena.get("_auto_badge") as Control
	if badge != null:
		var bc := badge.get_rect().get_center()
		_check(pr.grow(40.0).has_point(bc), "Auto Merge badge sits on Pip (%s / %s)" % [bc, pr])
		_check((bc.x > pr.get_center().x) != lh, "badge on Pip's %s corner" % ["left" if lh else "right"])
		_check(field.encloses(badge.get_rect()), "badge inside the field")
	# Sipanje: nijedna sjemenka u Pipovoj zoni.
	arena.call("_clear_field_chips")
	arena.set("_session_open", false)
	arena.call("_start_session_if_needed")
	var entries: Array = []
	for i in 40:
		_next_id += 1
		entries.append({"chip_id": _next_id, "type_id": ["clover", "daisy", "tulip"][i % 3], "tier": 1})
	var chips: Array = arena.call("_spawn_poured_chips", entries)
	var zone: Rect2 = arena.call("_get_pip_keepout_rect")
	var inside := 0
	for c in chips:
		if zone.has_point((c as Control).call("get_center")):
			inside += 1
	_check(inside == 0, "no poured seed in Pip's zone (%d of %d)" % [inside, chips.size()])
	arena.call("_clear_field_chips")
	await _frames(2)


# ── Settings → Left-handed (pravi tap) ──────────────────────────────────────────

func _case_settings_toggle() -> void:
	_set_lh(false)
	change_scene_to_file(HUB)
	await _frames(24)
	var hubs := get_nodes_in_group("meta_hub")
	if not _check(not hubs.is_empty(), "hub loads"):
		return
	var hub: Node = hubs[0]
	var pages: Dictionary = (load("res://scripts/meta/meta_hub_pages.gd") as GDScript).get_script_constant_map()
	hub.call("go_to_page", int(pages["ARENA"]), false)
	await _wait(1.0)
	hub.call("set_nav_locked", false)
	var arena: Node = null
	for n in get_nodes_in_group(str((load("res://scripts/visual/ui_settings.gd") as GDScript).get_script_constant_map()["LEFT_HANDED_GROUP"])):
		if n.has_method("get_seed_lean"):
			arena = n
	if not _check(arena != null, "hub has the Arena page"):
		return
	var pip: Control = arena.get("arena_pip")
	var x0 := pip.position.x
	(hub.get_node("RootVBox/TopBar/Panel/HBox/SettingsButton") as Control).emit_signal("clicked")
	await _wait(0.6)
	var screen := hub.get_node_or_null("SettingsScreen")
	if not _check(screen != null, "gear opens Settings"):
		return
	var row := screen.find_child("ToggleRow_left_handed", true, false) as Control
	if not _check(row != null, "Settings → Gameplay has the Left-handed row"):
		return
	_check(row.get_parent() == screen.find_child("ToggleRow_tap_to_move", true, false).get_parent(), "the row sits in Gameplay next to Tap to move")
	var texts: Array = []
	for l in row.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	_check(texts.has("Left-handed"), "row title (%s)" % str(texts))
	(screen.get("_scroll") as ScrollContainer).ensure_control_visible(row)
	await _frames(4)
	await _tap(row.get_global_rect().get_center())
	await _frames(3)
	_check(bool(_gs.get("left_handed")), "a finger tap turns Left-handed on")
	_check(pip.position.x > x0 + 400.0, "the open Arena moves Pip to the right at once (%.0f → %.0f)" % [x0, pip.position.x])
	await _tap(row.get_global_rect().get_center())
	await _frames(3)
	_check(not bool(_gs.get("left_handed")), "a second tap turns it off")
	_check(absf(pip.position.x - x0) < 0.5, "Pip back on the left (%.0f)" % pip.position.x)
	screen.call("close")
	await _wait(0.6)

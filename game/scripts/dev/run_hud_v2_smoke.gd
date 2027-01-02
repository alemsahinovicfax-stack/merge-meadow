extends SceneTree

## Run HUD v2 (design_handoff_run_hud_v2): header u jednom redu (Level · coin · seed · pauza),
## tekst za level / Endless / tutorial, traka napretka (0 / 50 / 90 / 100 %, sakrivena u Endlessu),
## bez dijamanata (izbačeni 2026-10-09), nagradni grm (šav 405 / 675, prvi posle 6 s, jedan na ekranu,
## nikad u tutorial runu 1, fer razmak ±300 px, pokupi se samo prelazom — magnet ga ignoriše,
## nagrada 3–5 coina / 1–2 sjemena, burst ≤ 12 spriteova).
## Tipovi RewardBush / RunProgressRail se ne spominju statički (zavise od GameState autoloada).

const TOL := 2.0
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")

var _backup := ""
var _failed := false
var _gs: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("run_hud_v2_smoke: " + msg)


func _near(what: String, got: float, want: float, tol: float = TOL) -> void:
	if absf(got - want) > tol:
		_fail("%s: got %.1f expected %.1f" % [what, got, want])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


func _run() -> void:
	_gs = get_root().get_node("GameState")
	_gs.set("tutorial_complete", true)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("begin_campaign_run")
	if change_scene_to_file("res://scenes/run/run_scene.tscn") != OK:
		_fail("run scene failed to load")
		_finish()
		return
	await _frames(20)
	var run := current_scene
	if run == null or not run.has_method("start_run"):
		_fail("run scene missing")
		_finish()
		return
	# Zamrzni sat i svijet (paused) — testovi pomjeraju traku i grm ručno.
	run.set("_state", 2)
	_check_header(run)
	_check_modes(run)
	_check_rail(run)
	_check_no_diamonds(run)
	_check_bush_rules(run)
	await _check_bush_cross(run)
	await _check_bush_magnet(run)
	_finish()


func _check_header(run: Node) -> void:
	var want := {
		"HUD/TopHud/LevelChip": UiRun.LEVEL_CHIP_RECT,
		"HUD/TopHud/CoinChip": UiRun.COIN_CHIP_RECT,
		"HUD/TopHud/SeedChip": UiRun.SEED_CHIP_RECT,
		"HUD/TopHud/PauseButton": UiRun.PAUSE_RECT,
	}
	for path in want:
		var c := run.get_node_or_null(path) as Control
		var r: Rect2 = want[path]
		if c == null:
			_fail("%s missing" % path)
			continue
		_near(path + " x", c.position.x, r.position.x)
		_near(path + " y", c.position.y, float(UiRun.TOP_HUD_Y))
		_near(path + " h", c.size.y, float(UiRun.TOP_HUD_H))
		if path != "HUD/TopHud/LevelChip":
			_near(path + " w", c.size.x, r.size.x)
	var level := run.get_node("HUD/TopHud/LevelChip") as Control
	if level.size.x < UiRun.LEVEL_CHIP_RECT.size.x - TOL or level.size.x > UiRun.LEVEL_CHIP_MAX_W + TOL:
		_fail("LevelChip width %.1f outside 200–464" % level.size.x)
	if level.position.x + level.size.x > UiRun.COIN_CHIP_RECT.position.x:
		_fail("LevelChip overlaps CoinChip")
	# Label mora nositi cijeli tekst (playtest capture: overrun ga je sveo na širinu 0).
	var ml := run.get_node("HUD/TopHud/LevelChip/Row/ModeLabel") as Label
	var font := ml.get_theme_font("font")
	var tw := font.get_string_size(ml.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ml.get_theme_font_size("font_size")).x
	if ml.text.is_empty() or ml.size.x + 1.0 < tw:
		_fail("ModeLabel '%s' is %.1f wide, text needs %.1f" % [ml.text, ml.size.x, tw])
	for gone in ["HUD/TopHud/TimerChip", "HUD/TopHud/CompanionChip", "HUD/TopHud/BasketBadge",
			"HUD/TopHud/PickupBar"]:
		if run.get_node_or_null(gone) != null:
			_fail("%s should be deleted" % gone)
	for lbl in ["HUD/TopHud/CoinChip/Row/CoinLabel", "HUD/TopHud/SeedChip/Row/SeedLabel"]:
		var l := run.get_node(lbl) as Label
		if l.get_theme_font_size("font_size") != UiRun.FONT_COUNTER:
			_fail("%s font %d != 56" % [lbl, l.get_theme_font_size("font_size")])
	var feed := run.get_node("HUD/TopHud/PickupFeed") as Control
	_near("PickupFeed toast center x", feed.position.x + 344.0, 806.0)
	_near("PickupFeed y", feed.position.y, 214.0)


func _mode(run: Node) -> Array:
	run.call("_update_hud")
	var label := run.get_node("HUD/TopHud/LevelChip/Row/ModeLabel") as Label
	var flag := run.get_node("HUD/TopHud/LevelChip/Row/FlagIcon") as CanvasItem
	var rail := run.get_node("HUD/TopHud/ProgressRail") as CanvasItem
	return [label.text, flag.visible, rail.visible, label.get_theme_font_size("font_size"), label.clip_text]


func _check_modes(run: Node) -> void:
	_gs.set("run_level", 12)
	run.set("_level_shown", 12)
	var m := _mode(run)
	if m[0] != "Level 12" or not m[1] or not m[2] or m[3] != 48:
		_fail("level mode → %s" % str(m))
	# Pločica pojasa (A1): L12 = Dash (3 strelice), 40 h iza „Level 12".
	var tag := run.get_node_or_null("HUD/TopHud/LevelChip/Row/BandTag") as TextureRect
	if tag == null or not tag.visible or tag.texture != UiLevels.tag_tex(12) or absf(tag.custom_minimum_size.y - 40.0) > 0.5:
		_fail("Level 12 chip should carry the Dash band tag (40 h)")
	_gs.set("run_level", 20)
	run.set("_level_shown", 20)
	_mode(run)
	if tag.texture != UiLevels.tag_tex(20) or absf(tag.custom_minimum_size.x - 40.0 * 86.0 / 30.0) > 0.5:
		_fail("Level 20 chip should carry the Sprint peak tag")
	var lc := run.get_node("HUD/TopHud/LevelChip") as Control
	if lc.size.x > UiRun.LEVEL_CHIP_MAX_W + TOL:
		_fail("Level 20 chip with tag %.1f wider than 464" % lc.size.x)
	_gs.set("run_level", 12)
	run.set("_level_shown", 12)
	_mode(run)
	# Endless (design_handoff_leveli_endless · B3): čip u dva reda (sat · Pace / Best), bez trake.
	_gs.set("run_is_endless", true)
	var was_elapsed := float(run.get("elapsed"))
	var ec = run.get("endless_chip")
	for sec in [0.0, 65.0, 3599.0]:
		run.set("elapsed", sec)
		m = _mode(run)
		var want := UiRun.endless_clock(sec)
		if str(ec.call("clock_text")) != want or not ec.visible or m[1] or m[2] or tag.is_visible_in_tree() \
				or lc.size.x > UiRun.LEVEL_CHIP_MAX_W + TOL or absf(lc.size.y - UiRun.TOP_HUD_H) > TOL:
			_fail("endless %.0f s → clock %s chip %.0f×%.0f (want %s, no flag, no rail, ≤ 464 × 128)" % [
				sec, str(ec.call("clock_text")), lc.size.x, lc.size.y, want])
	run.set("elapsed", was_elapsed)
	_gs.set("run_is_endless", false)
	# Build 21 (10i): nema „Practice" — i prvi run (tutorijal) je „Level N" sa zastavicom i trakom.
	_gs.set("tutorial_complete", false)
	m = _mode(run)
	if not str(m[0]).begins_with("Level ") or not m[1] or not m[2]:
		_fail("first run → %s (want Level N + flag + rail, no Practice)" % str(m))
	_gs.set("tutorial_complete", true)
	_mode(run)


func _check_rail(run: Node) -> void:
	var rail := run.get_node("HUD/TopHud/ProgressRail") as Control
	_near("rail x", rail.position.x, UiRun.RAIL_RECT.position.x)
	_near("rail y", rail.position.y, UiRun.RAIL_RECT.position.y)
	if rail.position.x + rail.size.x > float(UiRun.TRACK_LEFT):
		_fail("rail reaches into the lanes (ends %.1f, lanes from %d)" % [rail.position.x + rail.size.x, UiRun.TRACK_LEFT])
	# Build 22 P8: kamenovi + Pip koji skače (detalji u run_progress_stones_smoke).
	var pip := rail.get_node("ProgressPip") as Node2D
	var ring := rail.get_node("FinishRing") as CanvasItem
	var script: GDScript = rail.get_script()
	rail.call("reset")
	for p in [0.0, 0.5, 0.9, 1.0]:
		rail.call("set_progress", p)
		var k := int(script.call("stone_for", p))
		var want: Vector2 = script.call("feet_on", k)
		if int(rail.call("current_stone")) != k:
			_fail("rail stone @%.0f%% = %d, want %d" % [p * 100.0, int(rail.call("current_stone")), k])
		# Skok iz testa ide bez čekanja: na kraju tweena Pip stoji na kamenu k.
		if not bool(rail.call("is_hopping")):
			_near("pip feet y @%.0f%%" % (p * 100.0), pip.position.y, want.y)
		var low := bool(rail.call("is_low"))
		if low != (p >= 0.9):
			_fail("rail low @%.0f%% low=%s" % [p * 100.0, str(low)])
	if ring.visible:
		_fail("finish ring should wait for finish()")
	rail.call("finish")
	if not ring.visible:
		_fail("finish ring should show at 100 %")
	rail.call("reset")
	if ring.visible or int(rail.call("current_stone")) != 0:
		_fail("reset should clear the finish ring and put Pip on the first stone")


## Dijamanti su izbačeni iz igre (2026-10-09): nema pickupa, popa ni walleta.
func _check_no_diamonds(run: Node) -> void:
	if run.get_node_or_null("HUD/DiamondPop") != null or run.has_method("_on_diamond_collected"):
		_fail("run still has a diamond pickup / pop")
	if _gs.has_method("get_diamonds") or "wallet_diamonds" in _gs:
		_fail("GameState still has a diamond wallet")
	if ResourceLoader.exists("res://assets/ui/chrome/icon_diamond.svg"):
		_fail("icon_diamond.svg should be deleted")


func _clear_world(run: Node) -> void:
	for child in run.get_node("World").get_children():
		child.free()
	run.set("_bush", null)


func _check_bush_rules(run: Node) -> void:
	_near("seam 0", UiRun.bush_seam_x(0, 1080.0), 405.0, 0.1)
	_near("seam 1", UiRun.bush_seam_x(1, 1080.0), 675.0, 0.1)
	for i in 10:
		for j in 10:
			var r := UiRun.roll_bush_reward(float(i) / 10.0, float(j) / 10.0)
			var n := int(r["amount"])
			if r["kind"] == "coin" and (n < 3 or n > 5):
				_fail("coin bush amount %d" % n)
			if r["kind"] == "seed" and (n < 1 or n > 2):
				_fail("seed bush amount %d" % n)
			if (r["kind"] == "coin") != (float(i) / 10.0 < 0.6):
				_fail("bush reward weight broke at roll %.1f" % (float(i) / 10.0))

	_clear_world(run)
	run.set("_next_bush_at", UiRun.BUSH_FIRST_AFTER)
	run.set("elapsed", 5.0)
	var spawned := int(run.get("bushes_spawned"))
	run.call("_update_bush_spawn")
	if int(run.get("bushes_spawned")) != spawned:
		_fail("bush spawned before 6 s")
	run.set("elapsed", 6.2)
	run.call("_update_bush_spawn")
	if int(run.get("bushes_spawned")) != spawned + 1:
		_fail("bush did not spawn after 6 s")
	var bush := run.get("_bush") as Node2D
	if bush == null or not (is_equal_approx(bush.position.x, 405.0) or is_equal_approx(bush.position.x, 675.0)):
		_fail("bush not on a seam: %s" % (str(bush.position) if bush else "null"))
	var gap := float(run.get("_next_bush_at")) - 6.2
	if gap < UiRun.BUSH_GAP_MIN - 0.01 or gap > UiRun.BUSH_GAP_MAX + 0.01:
		_fail("next bush gap %.2f outside 8–12 s" % gap)
	run.set("elapsed", 40.0)
	run.call("_update_bush_spawn")
	if int(run.get("bushes_spawned")) != spawned + 1:
		_fail("a second bush spawned while one is on screen")

	# Fer: prepreka u susjednoj stazi ±300 px blokira šav; grm blokira prepreke uz sebe.
	_clear_world(run)
	run.call("_spawn_obstacle_at_lane", 0)
	if not bool(run.call("_obstacle_near_seam", 0, -80.0)) or bool(run.call("_obstacle_near_seam", 1, -80.0)):
		_fail("obstacle in lane 0 should block seam 405 only")
	_clear_world(run)
	var b2: Node2D = run.call("_spawn_bush", 1, -80.0)
	if not bool(run.call("_bush_blocks_lane", 1, -80.0)) or not bool(run.call("_bush_blocks_lane", 2, 100.0)):
		_fail("bush at seam 675 should block lanes 1 and 2 within 300 px")
	if bool(run.call("_bush_blocks_lane", 0, -80.0)) or bool(run.call("_bush_blocks_lane", 2, 300.0)):
		_fail("bush should not block lane 0 or anything 300+ px away")
	# FIX-TEL-9a: back, nagrada i front su JEDAN crtež (Visual/Art); teksture lišća moraju postojati.
	var parts: Dictionary = b2.call("look") if b2 != null else {}
	if b2 == null or b2.get_node_or_null("Visual/Art") == null or parts.get("back") == null or parts.get("front") == null:
		_fail("bush should draw back / reward / front (Visual/Art)")

	# Build 21 (10i): prvi run je Level 1 — grm dolazi kao u svakom levelu (lekcija „Bushes" ga čeka).
	_clear_world(run)
	_gs.set("tutorial_complete", false)
	_gs.set("tutorial_step", 0)
	run.set("elapsed", 30.0)
	run.set("_next_bush_at", 6.0)
	spawned = int(run.get("bushes_spawned"))
	run.call("_update_bush_spawn")
	if int(run.get("bushes_spawned")) != spawned + 1:
		_fail("first run (Level 1) should get bushes like any level")
	_gs.set("tutorial_complete", true)


## Vidljivi dijelovi bursta (pool u HUD/FlyLayer/BushBurst).
func _fx_count(run: Node) -> int:
	var fx := run.get_node_or_null("HUD/FlyLayer/BushBurst")
	return int(fx.call("active_parts")) if fx else 0


func _check_bush_cross(run: Node) -> void:
	_clear_world(run)
	var player := run.get_node("Player") as Node2D
	player.call("reset_lane")
	run.call("_spawn_bush", 0, player.position.y, {"kind": "coin", "amount": 5})
	var coins := int(run.get("coin_count"))
	var collected := int(run.get("bushes_collected"))
	await _physics(6)
	if int(run.get("bushes_collected")) != collected:
		_fail("bush collected while Pip stayed in his lane")
		return
	player.set("lane_index", 0)
	player.call("_apply_lane", true)
	var fx := 0
	for _i in 30:
		await physics_frame
		fx = maxi(fx, _fx_count(run))
		if int(run.get("bushes_collected")) != collected:
			break
	await process_frame
	fx = maxi(fx, _fx_count(run))
	if int(run.get("bushes_collected")) != collected + 1:
		_fail("crossing the seam over the bush did not collect it")
		return
	if int(run.get("coin_count")) != coins + 5:
		_fail("coin bush should add 5 coins (got +%d)" % (int(run.get("coin_count")) - coins))
	if fx < 8 or fx > 12:
		_fail("bush burst sprites %d (want ring + 6 leaves + ≤ 5, max 12)" % fx)
	# FIX-TEL-8a: komadi grma idu kroz zajednički ScatterBurst — goli icon_coin, bez diska; čip
	# raste tek kad stignu, zbir runa je tačan odmah.
	var sc: Node = run.get("scatter_fx")
	if sc == null or run.get("bush_fx").get("scatter") != sc:
		_fail("bush must use the shared ScatterBurst")
	else:
		var flying := 0
		for c in sc.get_children():
			if not (c is Sprite2D) or c.get_child_count() > 0:
				_fail("bush piece %s is not a bare Sprite2D" % c.name)
			elif (c as Sprite2D).visible:
				flying += 1
				if (c as Sprite2D).texture != UiAssets.get_chrome_icon("icon_coin"):
					_fail("coin bush piece should be icon_coin")
		# FIX-TEL-9a: 5 coina nacrtano u grmu = 5 komada u letu (bilo max 4).
		if flying != 5:
			_fail("coin bush ×5 should scatter 5 pieces, got %d" % flying)
	if int(run.get("_pending_coins")) != 5:
		_fail("coin chip should wait for the bush pieces (pending %d)" % int(run.get("_pending_coins")))
	# Build 23 (d): čeka da se burst počisti i komadi slete (~0,7 s), ne fiksnih 0,8 s — pod
	# opterećenjem jedan frejm od 90 ms prebaci rok (katalog #95). Ako nikad ne slete, i dalje pada.
	var t_fx := Time.get_ticks_msec()
	var coin_label := run.get("coin_counter_label") as Label
	var landed := await SmokeWait.until(func() -> bool:
		return _fx_count(run) == 0 and int(run.get("_pending_coins")) == 0 \
			and int(coin_label.text) == int(run.get("coin_count")), 5.0)
	if not landed:
		if _fx_count(run) != 0:
			_fail("bush fx should clean up after ~0.7 s (still %d after %d ms)" % [_fx_count(run), SmokeWait.since(t_fx)])
		if int(run.get("_pending_coins")) != 0 or int(coin_label.text) != int(run.get("coin_count")):
			_fail("coin chip should show the run total after the bush pieces arrive")
	elif SmokeWait.since(t_fx) > 1200:
		print("run_hud_v2_smoke: bush pieces landed after %d ms (slow frames)" % SmokeWait.since(t_fx))


func _check_bush_magnet(run: Node) -> void:
	_clear_world(run)
	var player := run.get_node("Player") as Node2D
	player.call("reset_lane")
	await _physics(4)
	player.call("set_magnet_radius", 232.0)
	var collected := int(run.get("bushes_collected"))
	run.call("_spawn_bush", 0, player.position.y)
	await _physics(8)
	if int(run.get("bushes_collected")) != collected:
		_fail("magnet pulled the bush (it must ignore it)")
	player.call("set_magnet_radius", float(_gs.call("get_magnet_radius")))


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("run_hud_v2_smoke OK")
	quit(0)

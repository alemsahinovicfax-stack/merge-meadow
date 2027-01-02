extends SceneTree

## Build 24 (B1 + B2) — zlatni grm i niz grmova u pravom runu (docs/06-production/build-24/run.md):
##  1. raspored: level run → jedan zlatni u 25–50 % trajanja; tutorijal → nikad; Endless → 45 s;
##  2. kad je na redu, sljedeći grm je zlatni (bez čekanja razmaka), stvori se iznad ekrana, a iskra
##     ispod headera najavi šav dok grm ne izađe ispod headera;
##  3. Pip ga pokupi PRAVIM swipeom preko šava: +1 sjeme najrjeđe otključane vrste (★2 kad ★3 nije
##     otključan) i +5 coina, „Golden bush!", 8 zlatnih iskrica, veći prsten, ≤ 12 dijelova, oba leta
##     stignu (čipovi tačno za nagradu);
##  4. niz: 2. grm zaredom crta i daje ×1,5 coina (4 → 6) + „Bush ×2", 3. (5 → 8) + „Bush ×3";
##     grm koji prođe ispod Pipa prekida niz (3 → 3);
##  5. Revive: snimak staze čuva zlatni grm (i 8 coina), stanje niza ide dalje;
##  6. Reduce motion: nagrada i naljepnica da, prsten / listovi / iskrice ne; najava miruje;
##  7. kraj runa: „1 golden bush" u pečatu (GameState.last_run_golden), naljepnice u ekranu.
## Pokretanje: godot --headless --audio-driver Dummy --path game -s scripts/dev/run_golden_bush_smoke.gd

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const BONUS_PATH := "res://scripts/run/run_bonus.gd"
const LOOT_PATH := "res://scripts/ui/loot_screen.gd"

var _failed: bool = false
var _backup: String = ""
var _gs: Node
var _bonus: Dictionary = {}


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _quit(code: int) -> void:
	CampSmokeUtil.restore_save(self, _backup)
	quit(code)


func _fail(msg: String) -> void:
	_failed = true
	push_error("run_golden_bush_smoke: " + msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _run() -> void:
	_gs = get_root().get_node("GameState")
	await _frames(2)
	_bonus = (load(BONUS_PATH) as GDScript).get_script_constant_map()
	_gs.set("save_async_enabled", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("active_season_id", "country_bloom")
	# Tulip i Sunflower (★2) otključani, Pumpkin (★3) nije.
	_gs.set("seed_unlock_index", 4)
	_gs.set("loadout_type_id", "")
	_gs.call("begin_campaign_run")
	var run := (load(RUN_SCENE) as PackedScene).instantiate()
	get_root().add_child(run)
	await _frames(40)
	var player: Node2D = run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	run.set_process(false)
	_clear_world(run)
	var fx: Node2D = run.get("bonus_fx")
	if fx == null:
		_fail("run has no BonusFx")
		_quit(1)
		return

	_check_schedule(run)
	await _check_golden_herald_and_pickup(run, player, fx)
	await _check_combo(run, player, fx)
	_check_miss(run, player)
	_check_revive(run)
	await _check_reduce_motion(run, player, fx)
	_check_pause_hides_fx(run, player, fx)
	_check_sticker_see_through(run, player, fx)
	_check_loot(run, player, fx)
	print("run_golden_bush_smoke FAILED" if _failed else "run_golden_bush_smoke OK")
	_quit(1 if _failed else 0)


# 1 · raspored
func _check_schedule(run: Node) -> void:
	var plan: Object = run.get("golden_plan")
	var dur := float(_gs.call("get_run_duration"))
	var at := float(plan.get("next_at"))
	if at < dur * 0.25 - 1e-3 or at > dur * 0.50 + 1e-3:
		_fail("level golden bush at %.2f s, want 25–50 %% of %.1f s" % [at, dur])
	_gs.set("tutorial_complete", false)
	run.call("_start_run_bonus")
	if float((run.get("golden_plan") as Object).get("next_at")) != INF:
		_fail("tutorial (first) run must not have a golden bush")
	_gs.set("tutorial_complete", true)
	_gs.set("run_is_endless", true)
	run.call("_start_run_bonus")
	if float((run.get("golden_plan") as Object).get("next_at")) != 45.0:
		_fail("Endless golden bush should come at 45 s, got %s" % str((run.get("golden_plan") as Object).get("next_at")))
	_gs.set("run_is_endless", false)
	run.call("_start_run_bonus")


# 2 + 3 · najava, pravi swipe, nagrada
func _check_golden_herald_and_pickup(run: Node, player: Node2D, fx: Node2D) -> void:
	var plan: Object = run.get("golden_plan")
	run.set("elapsed", float(plan.get("next_at")))
	run.set("_next_bush_at", 1e9)  # razmak običnih grmova ne smije zadržati zlatni
	run.set("_bush", null)
	run.call("_update_bush_spawn")
	var bush: Node2D = run.get("_bush")
	if bush == null or not bool(bush.get("golden")):
		_fail("the due bush should be golden")
		return
	if bush.position.y > -80.0 - 50.0:
		_fail("golden bush should spawn ~1 s above the screen, y %.0f" % bush.position.y)
	if float(plan.get("next_at")) != INF or int(plan.get("seen")) != 1:
		_fail("level plan after the golden bush: next %s, seen %s" % [str(plan.get("next_at")), str(plan.get("seen"))])
	var type_id := str(bush.get("reward_type_id"))
	if not type_id in ["tulip", "sunflower"]:
		_fail("golden seed should be the rarest unlocked (★2 tulip / sunflower), got %s" % type_id)
	if int(bush.get("bonus_coins")) != 5 or int(bush.get("reward_amount")) != 1:
		_fail("golden reward: %d seed + %d coins, want 1 + 5" % [int(bush.get("reward_amount")), int(bush.get("bonus_coins"))])
	var look: Dictionary = bush.call("look")
	var back: Texture2D = look.get("back")
	if back == null or not back.resource_path.contains("bush_golden_"):
		_fail("golden bush should draw golden leaves, got %s" % (back.resource_path if back else "null"))
	# Najava: iskra ispod headera, iznad šava.
	run.call("_update_run_bonus")
	var herald: Sprite2D = fx.get("herald")
	var head_bottom := float(run.call("_header_bottom"))
	if not herald.visible:
		_fail("herald spark should show while the golden bush is above the screen")
	elif absf(herald.position.x - bush.global_position.x) > 1.0 or herald.position.y <= head_bottom or herald.position.y > head_bottom + 140.0:
		_fail("herald at %s, want x %.0f just under the header (bottom %.0f)" % [str(herald.position), bush.global_position.x, head_bottom])
	# Grm izađe ispod headera → najava nestane.
	bush.position.y = player.position.y
	run.call("_update_run_bonus")
	if herald.visible:
		_fail("herald should hide once the bush is on screen")

	var coins := int(run.get("coin_count"))
	var seeds := int((run.get("seeds_by_type") as Dictionary).get(type_id, 0))
	var played := int(fx.get("golden_played"))
	await _swipe_over(run, player, bush, _dir_over(player, bush))
	if int(fx.get("golden_played")) != played + 1:
		_fail("swipe across the seam should collect the golden bush")
		return
	if int(run.get("coin_count")) != coins + 5:
		_fail("golden bush should add 5 coins (got %d)" % (int(run.get("coin_count")) - coins))
	if int((run.get("seeds_by_type") as Dictionary).get(type_id, 0)) != seeds + 1:
		_fail("golden bush should add 1 %s" % type_id)
	if not (fx.call("live_stickers") as Array).has(str(_bonus["S_GOLDEN"])):
		_fail("„Golden bush!\" sticker should show (live %s)" % str(fx.call("live_stickers")))
	if int(fx.call("live_sparks")) != 8:
		_fail("8 golden sparkles should pop, got %d" % int(fx.call("live_sparks")))
	var bush_fx: Node2D = run.get("bush_fx")
	if not bool(bush_fx.get("last_golden")) or not (bush_fx.get("ring") as Control).visible:
		_fail("golden pop ring should play")
	elif (bush_fx.get("ring") as Control).scale.x < 1.0 * 0.4:
		_fail("golden ring scale looks wrong")
	if int(bush_fx.call("active_parts")) > 12:
		_fail("golden pop uses %d parts (budget 12)" % int(bush_fx.call("active_parts")))
	# Coini i cvijet (ScatterBurst) lete kroz mjesto natpisa: natpis mora biti iznad njih.
	var scatter: Node2D = run.get("scatter_fx")
	if scatter != null and fx.z_index <= scatter.z_index:
		_fail("stickers (z %d) must draw above the reward flyers (z %d)" % [fx.z_index, scatter.z_index])
	_check_sticker_rects(run, fx)
	await _wait(1.3)
	if int(run.get("_pending_coins")) != 0 or int(run.get("_pending_seeds")) != 0:
		_fail("golden flights never arrived (pending %d coins, %d seeds)" % [int(run.get("_pending_coins")), int(run.get("_pending_seeds"))])
	if not (fx.call("live_stickers") as Array).is_empty() or int(fx.call("live_sparks")) != 0:
		_fail("sticker / sparkles should be gone after 1.3 s")
	if int((run.get("golden_plan") as Object).get("taken")) != 1:
		_fail("golden_plan.taken should be 1")


# 4 · niz grmova
func _check_combo(run: Node, player: Node2D, fx: Node2D) -> void:
	var combo: Object = run.get("bush_combo")
	if int(combo.get("streak")) != 1:
		_fail("golden bush should start the bush streak (streak %d)" % int(combo.get("streak")))
	for step in [[4, 6, "Bush ×2"], [5, 8, "Bush ×3"]]:
		_clear_world(run)
		run.set("_bush", null)
		var bush: Node2D = run.call("_spawn_bush", _seam_near(player), player.position.y, {"kind": "coin", "base": int(step[0])})
		var want := int(step[1])
		if int(bush.get("reward_amount")) != want:
			_fail("combo bush (base %d) should give %d coins, got %d" % [int(step[0]), want, int(bush.get("reward_amount"))])
		var drawn: Array = bush.call("drawn_pieces", true)
		if drawn.size() != want:
			_fail("combo bush should draw %d coins, draws %d" % [want, drawn.size()])
		var coins := int(run.get("coin_count"))
		await _swipe_over(run, player, bush, _dir_over(player, bush))
		if int(run.get("coin_count")) != coins + want:
			_fail("combo bush added %d coins, want %d" % [int(run.get("coin_count")) - coins, want])
		if not (fx.call("live_stickers") as Array).has(str(step[2])):
			_fail("sticker %s should show (live %s)" % [step[2], str(fx.call("live_stickers"))])
		_check_sticker_rects(run, fx)
		await _wait(0.95)
		if int(run.get("_pending_coins")) != 0:
			_fail("combo coins never arrived")
	if int(combo.get("streak")) != 3:
		_fail("streak should be 3, got %d" % int(combo.get("streak")))


# 4b · promašen grm prekida niz
func _check_miss(run: Node, player: Node2D) -> void:
	_clear_world(run)
	run.set("_bush", null)
	var miss: Node2D = run.call("_spawn_bush", 1, player.position.y, {"kind": "coin", "amount": 3})
	miss.position.y = player.position.y + float(run.get("BUSH_MISS_PAST")) * float(run.call("_ui_scale")) + 6.0
	run.call("_update_run_bonus")
	var combo: Object = run.get("bush_combo")
	if int(combo.get("streak")) != 0:
		_fail("a bush passing Pip should break the streak (streak %d)" % int(combo.get("streak")))
	if int(combo.get("best")) < 3:
		_fail("best streak should stay 3")
	_clear_world(run)
	run.set("_bush", null)
	var next: Node2D = run.call("_spawn_bush", 0, -400.0, {"kind": "coin", "base": 3})
	if int(next.get("reward_amount")) != 3:
		_fail("after a miss the next bush is plain again (3), got %d" % int(next.get("reward_amount")))
	_clear_world(run)
	run.set("_bush", null)


# 5 · Revive: snimak staze čuva zlatni grm; niz ide dalje
func _check_revive(run: Node) -> void:
	(run.get("bush_combo") as Object).call("collected")
	var gold: Dictionary = run.call("golden_reward")
	if int(gold.get("coins", 0)) != 8:
		_fail("golden coins with a streak should be 8, got %d" % int(gold.get("coins", 0)))
	var b: Node2D = run.call("_spawn_bush", 1, -300.0, gold)
	var snap: Array = run.call("snapshot_revive_world")
	var entry: Dictionary = {}
	for e: Dictionary in snap:
		if str(e.get("k", "")) == "bush":
			entry = e
	var reward: Dictionary = entry.get("reward", {})
	if not bool(reward.get("golden", false)) or int(reward.get("coins", 0)) != 8:
		_fail("revive snapshot should keep the golden bush and its 8 coins: %s" % str(reward))
	_clear_world(run)
	run.call("restore_revive_world", snap)
	var back: Node2D = run.get("_bush")
	if back == null or not bool(back.get("golden")) or int(back.get("bonus_coins")) != 8:
		_fail("restored bush should be golden with 8 coins")
	var d: Dictionary = run.call("run_bonus_dict")
	run.call("_restore_run_bonus", d)
	if int((run.get("bush_combo") as Object).get("streak")) != 1 or int((run.get("golden_plan") as Object).get("taken")) != 1:
		_fail("revive should keep streak and golden count: %s" % str(run.call("run_bonus_dict")))
	if float((run.get("golden_plan") as Object).get("next_at")) != INF:
		_fail("revive in a level never schedules a second golden bush")
	_clear_world(run)
	run.set("_bush", null)
	if b != null and is_instance_valid(b):
		b.free()


# 6 · Reduce motion
func _check_reduce_motion(run: Node, player: Node2D, fx: Node2D) -> void:
	_gs.set("reduce_motion", true)
	_clear_world(run)
	run.set("_bush", null)
	var bush: Node2D = run.call("_spawn_bush", _seam_near(player), -500.0, run.call("golden_reward"))
	run.call("_update_run_bonus")
	var herald: Sprite2D = fx.get("herald")
	var s0 := herald.scale
	await _frames(12)
	run.call("_update_run_bonus")
	if not herald.visible or herald.scale != s0:
		_fail("Reduce motion: herald should show and stay still")
	bush.position.y = player.position.y
	run.call("_update_run_bonus")
	var coins := int(run.get("coin_count"))
	var want := int(bush.get("bonus_coins"))
	await _swipe_over(run, player, bush, _dir_over(player, bush))
	if int(run.get("coin_count")) != coins + want:
		_fail("Reduce motion: golden coins still count")
	if not (fx.call("live_stickers") as Array).has(str(_bonus["S_GOLDEN"])):
		_fail("Reduce motion: the sticker still shows")
	if int(fx.call("live_sparks")) != 0:
		_fail("Reduce motion: no sparkles (got %d)" % int(fx.call("live_sparks")))
	if ((run.get("bush_fx") as Node2D).get("ring") as Control).visible:
		_fail("Reduce motion: no ring")
	var sticker_scale := _sticker_scale(fx)
	if sticker_scale < 0.999:
		_fail("Reduce motion: the sticker does not pop (scale %.2f)" % sticker_scale)
	await _wait(1.3)
	if int(run.get("_pending_coins")) != 0 or int(run.get("_pending_seeds")) != 0:
		_fail("Reduce motion: golden reward still arrives")
	_gs.set("reduce_motion", false)


# 6b · build 24 pregled #4: pauza skloni najavu i naljepnice (ne pulsiraju preko menija pauze);
# poslije pauze najava se vrati dok je zlatni grm još iznad ekrana.
func _check_pause_hides_fx(run: Node, player: Node2D, fx: Node2D) -> void:
	_clear_world(run)
	run.set("_bush", null)
	run.call("_spawn_bush", _seam_near(player), -500.0, run.call("golden_reward"))
	run.set("_state", 0)
	run.call("_update_run_bonus")
	fx.call("play_close", run.call("pip_hud_position"), str(_bonus["S_CLOSE"]))
	var herald: Sprite2D = fx.get("herald")
	if not herald.visible or (fx.call("live_stickers") as Array).is_empty():
		_fail("setup: herald and a sticker should show before the pause (live %s)" % str(fx.call("live_stickers")))
		return
	run.call("_on_pause_pressed")
	if int(run.get("_state")) != 2:
		_fail("setup: pause did not open")
		return
	if herald.visible or int(fx.call("live_parts")) != 0:
		_fail("pause should hide the herald and stickers (herald %s, %d parts)" % [str(herald.visible), int(fx.call("live_parts"))])
	run.call("_on_keep_running")
	run.call("skip_resume_countdown")
	run.call("_update_run_bonus")
	if not herald.visible:
		_fail("after the pause the herald should show again while the golden bush is above the screen")


# 6c · build 24 pregled #8: naljepnica preko prepreke u Pipovoj stazi postane providna (prepreka se
# vidi kroz nju); kad prepreka prođe, naljepnica je opet puna.
func _check_sticker_see_through(run: Node, player: Node2D, fx: Node2D) -> void:
	_clear_world(run)
	run.set("_bush", null)
	run.set("_state", 0)
	fx.call("clear")
	fx.call("play_close", run.call("pip_hud_position"), str(_bonus["S_CLOSE"]))
	var rects: Array = fx.call("sticker_rects")
	if rects.is_empty():
		_fail("setup: the Close! sticker should show")
		return
	var sr: Rect2 = rects[0]
	var lane := int(player.get("lane_index"))
	var ob := run.call("_spawn_obstacle_at_lane", lane) as Node2D
	ob.global_position = Vector2(ob.global_position.x, sr.get_center().y)
	run.call("_update_run_bonus")
	var a := _live_sticker_alpha(fx)
	if a > float(fx.get_script().get_script_constant_map()["STICKER_SEE_THROUGH"]) + 0.01:
		_fail("a sticker over an obstacle in Pip's lane should turn see-through (alpha %.2f)" % a)
	ob.global_position = Vector2(ob.global_position.x, player.global_position.y + 400.0)
	run.call("_update_run_bonus")
	if _live_sticker_alpha(fx) < 0.99:
		_fail("once the obstacle has passed, the sticker should be solid again (alpha %.2f)" % _live_sticker_alpha(fx))
	_clear_world(run)
	fx.call("clear")


## Najmanja providnost vidljivih naljepnica (self_modulate; modulate:a vodi tween nestajanja).
func _live_sticker_alpha(fx: Node2D) -> float:
	var a := 1.0
	for s in fx.get_children():
		if s is PanelContainer and (s as Control).visible:
			a = minf(a, (s as Control).self_modulate.a)
	return a


# 7 · kraj runa (i #4: kraj runa skloni najavu i naljepnice — ne idu preko banera ni u snimak plijena)
func _check_loot(run: Node, player: Node2D, fx: Node2D) -> void:
	run.set("_state", 0)
	fx.call("play_close", run.call("pip_hud_position"), str(_bonus["S_CLOSE"]))
	run.call("_end_run", false)
	if (fx.get("herald") as Sprite2D).visible or int(fx.call("live_parts")) != 0:
		_fail("the end of the run should hide the herald and stickers (%d parts)" % int(fx.call("live_parts")))
	var golden := int(_gs.get("last_run_golden"))
	if golden != 2:
		_fail("loot should know 2 golden bushes, got %d" % golden)
	var carry: Dictionary = _gs.get("carry_run_bonus")
	if not carry.has("combo") or not carry.has("golden"):
		_fail("finish should store the run bonus for Revive: %s" % str(carry))
	var loot: Control = (load(LOOT_PATH) as GDScript).new()
	var stamp := str(loot.call("get_boost_stamp"))
	loot.free()
	if not stamp.contains("2 golden bushes"):
		_fail("loot stamp should say 2 golden bushes, got „%s\"" % stamp)


## Šav uz Pipovu stazu (lijevo ako ima mjesta).
func _seam_near(player: Node2D) -> int:
	var lane := int(player.get("lane_index"))
	return lane - 1 if lane > 0 else 0


## Smjer poteza koji prelazi šav grma (šav k je između staza k i k + 1); Pip prvo ode u susjednu stazu.
func _dir_over(player: Node2D, bush: Node2D) -> int:
	var lane := int(player.get("lane_index"))
	var seam := int(bush.get("seam"))
	if seam == lane - 1:
		return -1
	if seam == lane:
		return 1
	_fail("bush seam %d is not next to Pip's lane %d" % [seam, lane])
	return 1


## Pravi swipe (ScreenTouch + ScreenDrag) preko šava grma; čeka da Pip sleti.
func _swipe_over(run: Node, player: Node2D, bush: Node2D, dir: int) -> void:
	var vp := run.call("_viewport_size") as Vector2
	var start := Vector2(vp.x * 0.5, vp.y * 0.78)
	var end := start + Vector2(160.0 * float(dir), 0.0)
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = start
	t.pressed = true
	root.push_input(t, true)
	var prev := start
	for i in range(1, 5):
		var p := start.lerp(end, float(i) / 4.0)
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = p
		d.relative = p - prev
		d.velocity = (p - prev) * 60.0
		root.push_input(d, true)
		prev = p
		await process_frame
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.position = end
	up.pressed = false
	root.push_input(up, true)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 600 and is_instance_valid(bush) and not bool(bush.call("is_collected")):
		await physics_frame
	await process_frame


func _check_sticker_rects(run: Node, fx: Node2D) -> void:
	var w := (run.call("_viewport_size") as Vector2).x
	var rects: Array = fx.call("sticker_rects")
	for i in rects.size():
		var r: Rect2 = rects[i]
		if r.position.x < 0.0 or r.end.x > w:
			_fail("sticker %s leaves the screen (width %.0f)" % [str(r), w])
		for j in range(i + 1, rects.size()):
			if r.intersects(rects[j] as Rect2):
				_fail("stickers overlap: %s and %s" % [str(r), str(rects[j])])
	for s in fx.get_children():
		if s is PanelContainer and (s as Control).visible:
			var lbl: Label = (s as Node).get("label")
			if lbl.size.x + 0.5 < lbl.get_minimum_size().x:
				_fail("sticker text „%s\" is clipped" % lbl.text)


func _sticker_scale(fx: Node2D) -> float:
	var m := 9.0
	for s in fx.get_children():
		if s is PanelContainer and (s as Control).visible:
			m = minf(m, (s as Control).scale.x)
	return m


func _clear_world(run: Node) -> void:
	for c in run.get_node("World").get_children():
		c.free()

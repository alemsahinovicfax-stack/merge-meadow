extends SceneTree

## Build 21 P9b (10k): nastavak runa poslije Revive reklame — level i Endless, pravi tok:
## run → sudar → Loot → nagrada Revive (loot_screen._on_rewarded_completed) → ista run scena iznova.
##   · priprema: stanje odbrojavanja (3 → 2 → 1), staza stoji, plijen i vrijeme runa sačuvani; prst na
##     ekranu ne pomjera Pipa ni tokom ni poslije odbrojavanja; pauza radi i tu;
##   · build 22 (izmjena 15): gornji dio staze (prepreke s izgledom i parom, coin, sjeme, grm) je na
##     ISTOM mjestu, donji (od granice) prazan; granica čuva ≥ 1 s do Pipa uz ubrzanje (i na velikoj
##     brzini ide više od pola ekrana);
##   · ubrzanje: prva brzina ≈ REVIVE_K0 × brzine pri padu, raste monotono i stigne punu (= brzinu pri
##     padu) za REVIVE_WARM_SEC (+ frejm); nijedna prepreka se ne stvori dok traje (sigurna zona);
##     vrijeme runa teče × k, a staza pređe tačno puna brzina × vrijeme runa (cilj i rekord tačni);
##   · pauza usred ubrzanja zaustavi i ubrzanje i vrijeme; aplikacija u pozadini → pauza;
##   · jedan Revive po runu (drugi pad: nema dugmeta ni clawbacka);
##   · level: Revive pred kraj → run završi CILJEM, traka cilja stigne do Pipa kad istekne vrijeme;
##   · Endless: ista stepenica (Pace) i ista brzina kao pri padu; Reduce motion bez greške.
## Pokretanje: godot --headless --path game -s res://scripts/dev/run_revive_resume_smoke.gd

const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const PLACEMENT_REVIVE := "revive"
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")

var _backup := ""
var _failed := false
var _gs: Node
var _staged_bush_x := 0.0


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run_all")


func _fail(msg: String) -> void:
	_failed = true
	push_error("run_revive_resume_smoke: " + msg)
	print("run_revive_resume_smoke FAIL: " + msg)


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Čeka scenu čiji put sadrži `part` (do `limit` s).
## Stanje, ne vrijeme (#115): scena (run / Loot) se pod punim CPU-om učitava i 20+ s — rok 60 s je
## gornja granica, ne očekivano trajanje.
func _await_scene(part: String, limit: float = 60.0) -> Node:
	var ok: bool = await SmokeWait.until(func() -> bool:
		var cs := current_scene
		return cs != null and cs.scene_file_path.contains(part) and cs.is_node_ready(), limit)
	if ok:
		return current_scene
	_fail("scene %s did not open (now %s)" % [part, current_scene.scene_file_path if current_scene else "none"])
	return null


## Build 22: poznati predmeti na stazi u trenutku pada (bez čekanja frejma — pozicije tačne).
## stage: [{k, lane, y, …}] — k: obstacle / coin / seed / bush (bush: seam).
func _stage_world(run: Node, stage: Array) -> void:
	var world: Node = run.get_node("World")
	for c in world.get_children():
		c.queue_free()
	var lanes: Array = run.get("lane_x_positions")
	for e: Dictionary in stage:
		var y := float(e["y"])
		match str(e["k"]):
			"obstacle":
				var ob: Node2D = (run.get("_obstacle_scene") as PackedScene).instantiate()
				ob.position = Vector2(float(lanes[int(e["lane"])]), y)
				ob.call("set_kind", str(e.get("kind", "stone")))
				ob.call("set_pair", str(e.get("pair", "")), float(e.get("dx", 0.0)), bool(e.get("flip", false)))
				world.add_child(ob)
			"coin":
				var coin: Node2D = (run.get("_coin_scene") as PackedScene).instantiate()
				coin.position = Vector2(float(lanes[int(e["lane"])]), y)
				world.add_child(coin)
			"seed":
				var seed: Node2D = (run.get("_seed_scene") as PackedScene).instantiate()
				seed.position = Vector2(float(lanes[int(e["lane"])]), y)
				seed.call("setup", str(e.get("type_id", "clover")), 1)
				world.add_child(seed)
			"bush":
				var bush: Node2D = run.call("_spawn_bush", int(e["seam"]), y, {"kind": "coin", "amount": 4, "variant": 7})
				_staged_bush_x = bush.position.x


## Šta je na stazi (bez onog u brisanju): [k, x, y, izgled], po y.
func _world_items(run: Node) -> Array:
	var out: Array = []
	for c in run.get_node("World").get_children():
		if c.is_queued_for_deletion() or not (c is Node2D):
			continue
		var p := (c as Node2D).position
		# Grupa, ne class_name: skripta testa se kompajlira prije autoloada (RewardBush zavisi od njih).
		if c.is_in_group("reward_bush"):
			out.append(["bush", p.x, p.y, "%s/%d/%d" % [str(c.get("reward_kind")), int(c.get("reward_amount")), int(c.get("variant"))]])
		elif c.is_in_group("obstacle"):
			out.append(["obstacle", p.x, p.y, "%s/%s/%.0f/%s" % [str(c.get("kind")), str(c.get("pair_kind")), float(c.get("pair_dx")), str(c.get("pair_flip"))]])
		elif c.is_in_group("seed"):
			out.append(["seed", p.x, p.y, str(c.get("type_id"))])
		elif c.is_in_group("coin"):
			out.append(["coin", p.x, p.y, ""])
	return out


func _obstacles(run: Node, skip: Dictionary = {}) -> int:
	var n := 0
	for c in run.get_node("World").get_children():
		if c.is_in_group("obstacle") and not c.is_queued_for_deletion() and not skip.has(c.get_instance_id()):
			n += 1
	return n


func _ids(run: Node) -> Dictionary:
	var out := {}
	for c in run.get_node("World").get_children():
		out[c.get_instance_id()] = true
	return out


func _no_hits(run: Node) -> void:
	var player: Node = run.get("player")
	for conn in player.get_signal_connection_list("hit_obstacle"):
		player.disconnect("hit_obstacle", conn["callable"])


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _drag(from: Vector2, to: Vector2) -> void:
	for i in range(1, 5):
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = from.lerp(to, float(i) / 4.0)
		ev.relative = (to - from) / 4.0
		root.push_input(ev, true)
		await process_frame


## Run do sudara: postavi vrijeme i plijen, sudar, čekaj Loot, pa nagrada Revive (kao poslije reklame).
## Vraća [run poslije Revive, brzina pri padu, vrijeme pri padu, coini pri padu].
func _crash_and_revive(run: Node, at_sec: float, coins: int, stage: Array = []) -> Array:
	run.set("elapsed", at_sec)
	run.set("coin_count", coins)
	await _frames(3)
	var crash_speed := float(run.get("scroll_speed"))
	var crash_sec := float(run.get("elapsed"))
	if not stage.is_empty():
		_stage_world(run, stage)
	run.call("_on_player_hit_obstacle")
	var loot := await _await_scene("loot")
	if loot == null:
		return [null, 0.0, 0.0, 0]
	await _frames(3)
	if not bool(loot.call("shows_revive")):
		_fail("the first fall must offer Revive")
	loot.call("_on_rewarded_completed", PLACEMENT_REVIVE)
	var again := await _await_scene("run_scene")
	await _frames(2)
	return [again, crash_speed, crash_sec, coins]


func _run_all() -> void:
	_gs = root.get_node("GameState")
	await process_frame
	_gs.set("tutorial_complete", true)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("reduce_motion", false)
	await _check_level()
	await _check_level_finish()
	await _check_endless()
	_finish()


# --- 1 · level: priprema, ubrzanje, sigurna zona, prst na ekranu, pauza u pripremi ------------------

func _check_level() -> void:
	_gs.call("begin_campaign_run")
	change_scene_to_file(RUN_SCENE)
	var run := await _await_scene("run_scene")
	if run == null:
		return
	await _wait(0.6)
	var dur := float(_gs.call("get_run_duration"))
	# Build 22: granica za brzinu pri padu, pa predmeti iznad i ispod nje.
	run.set("elapsed", minf(31.0, dur * 0.5))
	# Stanje, ne vrijeme (#115): staza krene (puna brzina > 0); rok je gornja granica za spor računar.
	await SmokeWait.until(func() -> bool: return float(run.call("full_speed")) > 0.0, 30.0)
	await _frames(3)
	var keep_y := float(run.call("revive_keep_y", float(run.call("full_speed"))))
	var view_y := (run.call("_viewport_size") as Vector2).y
	if keep_y > view_y * 0.5 + 0.5:
		_fail("revive: the kept part must end at half the screen or higher (keep y %.0f, half %.0f)" % [keep_y, view_y * 0.5])
	var stage := [
		{"k": "obstacle", "lane": 0, "y": 120.0, "kind": "stump"},
		{"k": "obstacle", "lane": 1, "y": 260.0, "kind": "stone", "pair": "wide", "dx": 135.0},
		{"k": "obstacle", "lane": 2, "y": 260.0, "kind": "stone", "pair": "hidden"},
		{"k": "coin", "lane": 1, "y": 420.0},
		{"k": "bush", "seam": 0, "y": 560.0},
		{"k": "seed", "lane": 2, "y": keep_y - 20.0, "type_id": "clover"},
		{"k": "obstacle", "lane": 1, "y": keep_y + 60.0},
		{"k": "coin", "lane": 0, "y": keep_y + 200.0},
		{"k": "seed", "lane": 1, "y": 1300.0},
	]
	var got := await _crash_and_revive(run, minf(31.0, dur * 0.5), 7, stage)
	run = got[0]
	if run == null:
		return
	var crash_speed := float(got[1])
	var crash_sec := float(got[2])
	var player: Node2D = run.get("player")
	var items := _world_items(run)
	var lanes: Array = run.get("lane_x_positions")
	var want := [
		["obstacle", float(lanes[0]), 120.0, "stump//0/false"],
		["obstacle", float(lanes[1]), 260.0, "stone/wide/135/false"],
		["obstacle", float(lanes[2]), 260.0, "stone/hidden/0/false"],
		["coin", float(lanes[1]), 420.0, ""],
		["bush", _staged_bush_x, 560.0, "coin/4/7"],
		["seed", float(lanes[2]), keep_y - 20.0, "clover"],
	]
	if items.size() != want.size():
		_fail("revive: kept world should be %d items above y %.0f, got %s" % [want.size(), keep_y, str(items)])
	for w in want:
		var found := false
		for a in items:
			if str(a[0]) == str(w[0]) and absf(float(a[1]) - float(w[1])) < 0.01 and absf(float(a[2]) - float(w[2])) < 0.01 and str(a[3]) == str(w[3]):
				found = true
		if not found:
			_fail("revive: missing %s (same place and look) in %s" % [str(w), str(items)])
	for a in items:
		if float(a[2]) > keep_y + 0.01:
			_fail("revive: %s is below the kept line %.0f" % [str(a), keep_y])
	# Fer: od granice do Pipa ≥ 1 s uz ubrzanje; na velikoj brzini granica ide gore.
	if crash_speed < 100.0:
		_fail("revive: crash speed %.0f px/s — the 1 s check would prove nothing" % crash_speed)
	var reach := float(run.call("revive_distance", crash_speed, 1.0)) + float(run.get_script().get_script_constant_map()["REVIVE_REACH_PAD"])
	if player.position.y - keep_y < reach:
		_fail("revive: from the kept line Pip is reached in < 1 s (%.0f px, 1 s = %.0f px)" % [player.position.y - keep_y, reach])
	var fast := 2200.0
	var keep_fast := float(run.call("revive_keep_y", fast))
	if keep_fast >= view_y * 0.5 or player.position.y - keep_fast < float(run.call("revive_distance", fast, 1.0)):
		_fail("revive: at %.0f px/s the kept line must move up (%.0f) to keep ≥ 1 s" % [fast, keep_fast])
	print("run_revive_resume_smoke: kept line y %.0f (half %.0f), 1 s at %.0f px/s = %.0f px; at %.0f px/s → y %.0f" % [
		keep_y, view_y * 0.5, crash_speed, reach, fast, keep_fast])
	# Priprema.
	if int(run.get("_state")) != 3:
		_fail("level revive: should open in the countdown state (state %d)" % int(run.get("_state")))
	var cd: Node = run.get("resume_countdown")
	if not bool(cd.call("is_running")):
		_fail("level revive: 3 → 2 → 1 should be on screen")
	if absf(float(run.get("elapsed")) - crash_sec) > 0.01:
		_fail("level revive: run time %.2f, crash at %.2f" % [float(run.get("elapsed")), crash_sec])
	if int(run.get("coin_count")) != int(got[3]):
		_fail("level revive: coins %d, had %d" % [int(run.get("coin_count")), int(got[3])])
	# Prst na ekranu tokom odbrojavanja i poslije: nema poteza.
	var lane0 := int(player.get("lane_index"))
	var finger := Vector2(540, 1400)
	_touch(finger, true)
	await _drag(finger, finger + Vector2(160, 0))
	if int(player.get("lane_index")) != lane0:
		_fail("level revive: a finger during the countdown must not move Pip")
	# Pauza u pripremi → meni; Keep running → opet odbrojavanje.
	await _wait(0.3)
	var t_before := float(run.get("elapsed"))
	run.call("_on_pause_pressed")
	if int(run.get("_state")) != 2:
		_fail("level revive: pause during the countdown should open the menu")
	await _wait(0.3)
	run.call("_on_keep_running")
	if int(run.get("_state")) != 3 or not bool(cd.call("is_running")):
		_fail("level revive: Keep running should count down again")
	if absf(float(run.get("elapsed")) - t_before) > 0.001:
		_fail("level revive: run time moved during the countdown / pause")
	# Kraj odbrojavanja (realno vrijeme), pa ubrzanje.
	# Stanje, ne vrijeme (#115): odbrojavanje ide najviše 0,1 s po frejmu (COUNTDOWN_MAX_STEP) — na
	# frejmu od 300 ms traje 3× duže od 2,1 s; čekamo stanje, rok je gornja granica.
	await SmokeWait.until(func() -> bool: return int(run.get("_state")) != 3, 30.0)
	if int(run.get("_state")) != 0:
		_fail("level revive: the run should start after the countdown (state %d)" % int(run.get("_state")))
		return
	# Stanje, ne vrijeme (#115): ovdje je počeo frejm poslije _resume_now — sat i vrijeme runa od
	# početka ubrzanja, a prva brzina poslije PRVOG frejma staze (ranije ~6 frejmova kasnije, a pod
	# opterećenjem je tada ubrzanje već skoro gotovo).
	var ramp := {"t0": Time.get_ticks_msec(), "e0": float(run.get("elapsed"))}
	await process_frame
	ramp["first"] = float(run.get("scroll_speed"))
	# Isti prst (nije dignut) se pomjeri poslije odbrojavanja — i dalje ništa.
	await _drag(finger + Vector2(160, 0), finger + Vector2(320, 0))
	_touch(finger + Vector2(320, 0), false)
	if int(player.get("lane_index")) != lane0:
		_fail("level revive: a finger left on the screen must not move Pip after the countdown")
	await _check_ramp(run, crash_speed, "level", ramp)
	# Jedan Revive po runu.
	run.call("_on_player_hit_obstacle")
	var loot := await _await_scene("loot")
	if loot != null:
		await _frames(3)
		if bool(loot.call("shows_revive")) or bool(_gs.call("_apply_revive_clawback")):
			_fail("only one Revive per run")


## Ubrzanje od pada: monotono, od ≈ K0 do pune (= brzina pri padu) za REVIVE_WARM_SEC; bez prepreka;
## vrijeme runa × k; put staze = puna × vrijeme runa.
## `ramp` = {t0, e0, first}: sat, vrijeme runa i brzina s početka ubrzanja (prvi frejm staze).
func _check_ramp(run: Node, crash_speed: float, label: String, ramp: Dictionary) -> void:
	var consts: Dictionary = run.get_script().get_script_constant_map()
	var warm := float(consts["REVIVE_WARM_SEC"])
	var k0 := float(consts["REVIVE_K0"])
	var marker := Node2D.new()
	marker.name = "RampMarker"
	run.get_node("World").add_child(marker)
	marker.position = Vector2(-500.0, -3000.0)
	var y0 := marker.position.y
	var e0 := float(run.get("elapsed"))
	# Stanje, ne vrijeme (#115): prvi uzorak = brzina poslije prvog frejma staze (uzeta odmah na
	# izlazu iz odbrojavanja), ne prvi frejm ove petlje.
	var speeds: Array[float] = [float(ramp["first"])]
	var t0 := Time.get_ticks_msec()
	var full_at := -1
	var spawned := 0
	# Build 22: vraćeni gornji dio staze nije novi spawn.
	var restored := _ids(run)
	while Time.get_ticks_msec() - t0 < int((warm + 0.6) * 1000.0):
		await process_frame
		if int(run.get("_state")) != 0:
			break
		var s := float(run.get("scroll_speed"))
		speeds.append(s)
		spawned = maxi(spawned, _obstacles(run, restored))
		if full_at < 0 and not bool(run.call("is_revive_warming")):
			full_at = Time.get_ticks_msec() - t0
	if speeds.is_empty():
		_fail("%s: no running frames after the countdown" % label)
		return
	var full := float(run.call("full_speed"))
	print("run_revive_resume_smoke: %s crash %.0f px/s · first %.0f · full %.0f after %d ms · %d frames" % [
		label, crash_speed, speeds[0], full, full_at, speeds.size()])
	if absf(full - crash_speed) > crash_speed * 0.06:
		_fail("%s: full speed %.0f should be the speed at the crash %.0f" % [label, full, crash_speed])
	if speeds[0] > crash_speed * (k0 + 0.12) or speeds[0] < crash_speed * k0 * 0.95:
		_fail("%s: first speed %.0f should be ≈ %.0f × %.0f" % [label, speeds[0], k0, crash_speed])
	for i in range(1, speeds.size()):
		if speeds[i] + 0.01 < speeds[i - 1]:
			_fail("%s: speed fell during the ramp (%.1f → %.1f)" % [label, speeds[i - 1], speeds[i]])
			break
	if full_at < 0 or full_at > int((warm + 0.3) * 1000.0):
		_fail("%s: full speed after %d ms, want ≤ %d" % [label, full_at, int((warm + 0.3) * 1000.0)])
	if absf(speeds[speeds.size() - 1] - full) > 0.5:
		_fail("%s: after the ramp the track should run at full speed (%.0f vs %.0f)" % [label, speeds[speeds.size() - 1], full])
	if spawned > 0:
		_fail("%s: %d obstacle(s) spawned during the safe ramp" % [label, spawned])
	var run_time := float(run.get("elapsed")) - e0
	# Stanje, ne vrijeme (#115): usporenje se mjeri od POČETKA ubrzanja (ramp t0 / e0) — petlja kreće
	# ~6 frejmova kasnije, a pod opterećenjem je ubrzanje tada skoro gotovo (k ≈ 1, nema razlike).
	# Delta prvog frejma staze ulazi u vrijeme runa, a ne u sat (t0 je na njegovom početku) — provjera
	# je time stroža, ne blaža (gubitak ubrzanja ≈ 0,86 s > 0,3 s + taj frejm).
	var ramp_run := float(run.get("elapsed")) - float(ramp["e0"])
	var real := float(Time.get_ticks_msec() - int(ramp["t0"])) / 1000.0
	if ramp_run >= real - 0.3:
		_fail("%s: run time should slow down during the ramp (%.2f run s in %.2f real s)" % [label, ramp_run, real])
	if is_instance_valid(marker):
		var moved := marker.position.y - y0
		var want := full * run_time
		if absf(moved - want) > want * 0.04 + 6.0:
			_fail("%s: track moved %.0f px, full speed × run time = %.0f" % [label, moved, want])
		marker.queue_free()


# --- 2 · level: Revive pred kraj → cilj stigne do Pipa tačno kad istekne vrijeme ------------------

func _check_level_finish() -> void:
	_gs.call("begin_campaign_run")
	change_scene_to_file(RUN_SCENE)
	var run := await _await_scene("run_scene")
	if run == null:
		return
	await _wait(0.4)
	var dur := float(_gs.call("get_run_duration"))
	var got := await _crash_and_revive(run, dur - 4.0, 3)
	run = got[0]
	if run == null:
		return
	_no_hits(run)
	run.call("skip_resume_countdown")
	var player: Node2D = run.get("player")
	var gate_gap := -1.0
	# Stanje, ne vrijeme (#115): uz zadnji razmak pamtimo brzinu i trajanje frejma koji slijedi (vidi niže).
	var gate_speed := 0.0
	var gate_dt := 0.0
	var last_ms := Time.get_ticks_msec()
	var t0 := Time.get_ticks_msec()
	while int(run.get("_state")) == 0 and Time.get_ticks_msec() - t0 < 15000:
		var now_ms := Time.get_ticks_msec()
		var g: Node2D = run.get("finish_gate")
		if g != null and is_instance_valid(g):
			gate_gap = player.position.y - g.position.y
			gate_speed = float(run.call("full_speed"))
			# Delta frejma koji upravo počinje: ono što run dobije u _process (process_frame ide prije
			# čvorova), uz razmak od prošlog uzorka (oba na početku frejma) — veće od dva.
			gate_dt = maxf(run.get_process_delta_time(), float(now_ms - last_ms) / 1000.0)
		last_ms = now_ms
		await process_frame
	if int(run.get("_state")) != 1:
		_fail("level finish after Revive: the run did not end")
		return
	if bool(_gs.get("last_failed")):
		_fail("level finish after Revive: should end at the finish, not as a fail")
	# Stanje, ne vrijeme (#115): zadnji razmak je s početka frejma u kojem vrijeme istekne; u tom frejmu
	# staza bi prešla brzina × delta, pa je razmak ≤ brzina × delta (run završi prije pomaka). Na 60 FPS
	# to je ~15 px (stara granica 60 px); pod opterećenjem (frejm 60–380 ms) i 300+ px bez greške.
	# Granica zato raste s izmjerenim frejmom (+10 % za mjerenje sata), a nikad ispod starih 60 px.
	var gap_tol := maxf(60.0, gate_speed * gate_dt * 1.1)
	if gate_gap < 0.0 or gate_gap > gap_tol:
		_fail("level finish after Revive: the finish line should reach Pip as the time runs out (gap %.0f px)" % gate_gap)
	print("run_revive_resume_smoke: level finish after Revive, gate gap at the end %.1f px (limit %.0f px, last frame %.0f ms)" % [gate_gap, gap_tol, gate_dt * 1000.0])
	await _await_scene("loot")


# --- 3 · Endless: ista stepenica i brzina, pauza usred ubrzanja, aplikacija u pozadini, Reduce motion

func _check_endless() -> void:
	_gs.set("reduce_motion", true)
	_gs.call("begin_endless_run")
	change_scene_to_file(RUN_SCENE)
	var run := await _await_scene("run_scene")
	if run == null:
		return
	await _wait(0.4)
	run.set("elapsed", 135.0)
	await _frames(3)
	var tier := int(run.get("_endless_tier"))
	var got := await _crash_and_revive(run, 135.0, 4)
	run = got[0]
	if run == null:
		return
	var crash_speed := float(got[1])
	var restored_e := _ids(run)
	run.call("skip_resume_countdown")
	await _frames(2)
	if int(run.get("_endless_tier")) != tier:
		_fail("Endless revive: Pace %d, fell on %d" % [int(run.get("_endless_tier")), tier])
	# Pauza usred ubrzanja: ubrzanje i vrijeme stoje.
	# Stanje, ne vrijeme (#115): pauza kad sat ubrzanja pređe 0,6 s (faktor k), ne poslije 2 frejma +
	# tajmera 0,6 s — pod opterećenjem (frejm do 380 ms) to se primiče kraju ubrzanja od 2,5 s.
	var rc: Dictionary = run.get_script().get_script_constant_map()
	var k_mid := pow(float(rc["REVIVE_K0"]), 1.0 - 0.6 / float(rc["REVIVE_WARM_SEC"]))
	await SmokeWait.until(func() -> bool: return float(run.call("revive_warm_factor")) >= k_mid, 10.0)
	run.call("_on_pause_pressed")
	var k_paused := float(run.call("revive_warm_factor"))
	var e_paused := float(run.get("elapsed"))
	await _wait(0.5)
	if absf(float(run.call("revive_warm_factor")) - k_paused) > 0.0001 or absf(float(run.get("elapsed")) - e_paused) > 0.0001:
		_fail("Endless revive: the ramp and run time must stand while paused")
	if k_paused >= 1.0:
		_fail("Endless revive: the ramp should still run 0.6 s after the countdown (k %.2f)" % k_paused)
	run.call("_on_keep_running")
	run.call("skip_resume_countdown")
	var t0 := Time.get_ticks_msec()
	var spawned := 0
	while bool(run.call("is_revive_warming")) and Time.get_ticks_msec() - t0 < 4000:
		spawned = maxi(spawned, _obstacles(run, restored_e))
		await process_frame
	await _frames(2)
	var full := float(run.call("full_speed"))
	if absf(full - crash_speed) > crash_speed * 0.02 or absf(float(run.get("scroll_speed")) - full) > 0.5:
		_fail("Endless revive: speed %.0f / full %.0f, fell at %.0f" % [float(run.get("scroll_speed")), full, crash_speed])
	if spawned > 0:
		_fail("Endless revive: obstacles spawned during the ramp")
	# Aplikacija u pozadini usred runa → pauza (meni, pa 3 → 2 → 1).
	run.notification(NOTIFICATION_APPLICATION_PAUSED)
	if int(run.get("_state")) != 2:
		_fail("app in the background during a run should pause it (state %d)" % int(run.get("_state")))
	_gs.set("reduce_motion", false)


func _finish() -> void:
	_gs.set("run_is_endless", false)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("run_revive_resume_smoke FAILED")
		quit(1)
		return
	print("run_revive_resume_smoke OK")
	quit(0)

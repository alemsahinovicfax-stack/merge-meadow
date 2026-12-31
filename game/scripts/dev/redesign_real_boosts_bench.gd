extends SceneTree

## Dev (U3b · Boosts, 2026-12-29): FPS pregleda traka (BoostTrackSheet) i vinjeta Shop kartica.
## Mjeri isto kao shop_shell_bench.gd / redesign_bench_runner.gd (SubViewport 1080 × 2400, vsync off,
## GPU i CPU rendera viewporta, main = od nastavka u process_frame do frame_pre_draw).
## Grupe (MM_ONLY, zarez): auto_merge · boost_magnet · boost_twin · boost_loot · cards
##   build     BoostTrackSheet.for_host (gradnja sheeta bez pozornica): poziv + main tog frejma
##   prewarm   priprema pozornica sheeta: prewarm_step jednom po frejmu — najgori main po frejmu
##   base      isti ekran bez sheeta (A) — kremasta stranica, 2 s
##   open      open_track(animated=false) kad je pripremljeno: trajanje poziva + main prvog frejma
##   play_L1   sheet otvoren, pozornica svira Lv 1 (B)
##   play_L4   isto, Lv 4 (Magnet Lv 4 je najteži u mockupu: 19 ms / frejm)
##   rm        Reduce motion: mirne slike na Timeru 2,4 s
##   cards     4 Shop kartice: pečenje vinjeta (najgori main) pa mirovanje 2 s
##   home      krug 8 · Home Boosts lista: A = stara lista (UpgradeCard iz HEAD-a, scripts/dev/_u3b_old,
##             ne commitati), B = nova (vinjete): gradnja 4 kartice (poziv + main), pečenje vinjeta
##             (najgori main po frejmu), pa mirovanje 2 s
## Env: MM_ONLY · MM_REPS=3 · MM_SECS=3.0 · MM_SIZE=1080x2400 · MM_OUT=putanja.csv · MM_RM=0 (bez rm)
## Pokretanje BEZ --headless (GPU vrijeme), prozor van ekrana, bez zvuka, APPDATA na kopiji:
##   .\scripts\redesign-bench.ps1 -Script res://scripts/dev/redesign_real_boosts_bench.gd \
##     -Groups "auto_merge,boost_magnet,boost_twin,boost_loot,cards"

## greske-katalog #46: klase koje zovu autoload učitavaju se tek u _initialize (poslije autoloada).
## = GameState.UPGRADE_TRACKS (smoke s -s ne smije imenovati autoload, greske-katalog #46).
## greske-katalog #46: klase koje zovu autoload učitavaju se tek u _initialize (poslije autoloada).
var K_UiShopV2: GDScript

const TRACKS: Array[String] = ["magnet", "loot", "twin", "automerge"]
var K_BoostTrackCard: GDScript
var K_BoostTrackSheet: GDScript
var K_UiBoosts: GDScript

const SID := "country_bloom"
const GROUPS := {
	"auto_merge": "automerge",
	"boost_magnet": "magnet",
	"boost_twin": "twin",
	"boost_loot": "loot",
}

var _svp: SubViewport
var _host: Control
var _vp_rid: RID
var _gs: Node
var _size := Vector2i(1080, 2400)
var _reps := 3
var _secs := 3.0
var _rows: Array[Dictionary] = []
var _pre_draw_us := 0
var _pre_cb := Callable()


func _initialize() -> void:
	K_UiShopV2 = load("res://scripts/visual/ui_shop_v2.gd")
	K_BoostTrackCard = load("res://scripts/ui/boosts/boost_track_card.gd")
	K_BoostTrackSheet = load("res://scripts/ui/boosts/boost_track_sheet.gd")
	K_UiBoosts = load("res://scripts/visual/ui_boosts.gd")
	call_deferred("_go")


func _env_f(name: String, def: float) -> float:
	var v := OS.get_environment(name)
	return float(v) if v.is_valid_float() else def


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _set_level(track: String, level: int) -> void:
	var row: Dictionary = _gs.call("_upgrade_row", SID)
	row[track] = level
	if track == "magnet":
		_gs.set("magnet_level", level)
	elif track == "loot":
		_gs.set("multiplier_level", level)


func _go() -> void:
	var backup := CampSmokeUtil.backup_save()
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_reps = maxi(1, int(_env_f("MM_REPS", 3.0)))
	_secs = maxf(0.5, _env_f("MM_SECS", 3.0))
	var sz := OS.get_environment("MM_SIZE")
	if sz.contains("x"):
		_size = Vector2i(int(sz.get_slice("x", 0)), int(sz.get_slice("x", 1)))
	var only := OS.get_environment("MM_ONLY")
	var groups: Array[String] = []
	for g in (only.split(",") if not only.is_empty() else PackedStringArray(GROUPS.keys() + ["cards"])):
		if GROUPS.has(g) or g == "cards" or g == "home":
			groups.append(g)
	var rm := OS.get_environment("MM_RM") != "0"
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.call("set_active_season", SID)
	var stash := {}
	for lv in UiCamp.UP_LEVELS:
		stash[str(_gs.call("upgrade_flower_type", SID, lv))] = 99
	_gs.set("garden_crystal_stash", stash)
	_gs.set("wallet_coins", 100000)
	_svp = SubViewport.new()
	_svp.size = _size
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_svp)
	_vp_rid = _svp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp_rid, true)
	_pre_cb = func() -> void: _pre_draw_us = Time.get_ticks_usec()
	RenderingServer.frame_pre_draw.connect(_pre_cb)
	var page := ColorRect.new()
	page.color = K_UiShopV2.PAGE
	page.size = Vector2(_size)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_svp.add_child(page)
	_host = Control.new()
	_host.size = Vector2(_size)
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_svp.add_child(_host)
	print("boosts_bench: %dx%d, reps %d, secs %.1f, GPU %s, groups %s" % [_size.x, _size.y, _reps, _secs, RenderingServer.get_video_adapter_name(), str(groups)])
	await _frames(10)
	for rep in _reps:
		var order := groups.duplicate()
		if rep % 2 == 1:
			order.reverse()
		for g in order:
			if g == "cards":
				await _run_cards(rep)
			elif g == "home":
				await _run_home(rep, "old" if rep % 2 == 0 else "new")
				await _run_home(rep, "new" if rep % 2 == 0 else "old")
			else:
				await _run_track(g, str(GROUPS[g]), rep, rm)
	_summary()
	_write_csv()
	RenderingServer.frame_pre_draw.disconnect(_pre_cb)
	_pre_cb = Callable()
	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, backup)
	_svp.queue_free()
	await _frames(2)
	quit(0)


func _main_of_last_frame(p_us: int, now: int) -> float:
	if _pre_draw_us > p_us and _pre_draw_us < now:
		return float(_pre_draw_us - p_us) / 1000.0
	return -1.0


func _run_track(group: String, track: String, rep: int, rm: bool) -> void:
	_gs.set("reduce_motion", false)
	for t in TRACKS:
		_set_level(t, 0)
	await process_frame
	var b_us := Time.get_ticks_usec()
	var b0 := Time.get_ticks_usec()
	var sheet = K_BoostTrackSheet.for_host(_host, K_UiBoosts.FROM_SHOP)
	var build_call := float(Time.get_ticks_usec() - b0) / 1000.0
	await process_frame
	var build_main := _main_of_last_frame(b_us, Time.get_ticks_usec())
	_rows.append({"case": "build", "variant": group, "rm": false, "rep": rep, "call_ms": build_call, "main_first": build_main})
	print("BB build   %-12s r%d poziv %6.2f ms, main tog frejma %6.2f" % [group, rep, build_call, build_main])
	await _frames(3)
	# Priprema: jedan komad po frejmu (kao hub / kartica), najgori main po frejmu.
	var p_us := Time.get_ticks_usec()
	var steps := 0
	var worst := 0.0
	var step_max := 0.0
	while steps < 900:
		var s0 := Time.get_ticks_usec()
		var done = sheet.prewarm_step(track)
		step_max = maxf(step_max, float(Time.get_ticks_usec() - s0) / 1000.0)
		await process_frame
		var now := Time.get_ticks_usec()
		var mm := _main_of_last_frame(p_us, now)
		p_us = now
		worst = maxf(worst, mm)
		steps += 1
		if done:
			break
	_rows.append({"case": "prewarm", "variant": group, "rm": false, "rep": rep, "frames": steps, "main_max": worst, "step_max": step_max})
	print("BB prewarm %-12s r%d %3d frejmova, korak max %5.2f ms, main max %6.2f" % [group, rep, steps, step_max, worst])
	await _frames(10)
	_record("base", group, false, rep, await _sample(minf(2.0, _secs)))
	# Otvaranje (pripremljeno): poziv + main prvog frejma = trzaj tapa.
	await process_frame
	p_us = Time.get_ticks_usec()
	var c0 := Time.get_ticks_usec()
	sheet.open_track(track, false)
	var call_ms := float(Time.get_ticks_usec() - c0) / 1000.0
	await process_frame
	var first := _main_of_last_frame(p_us, Time.get_ticks_usec())
	_rows.append({"case": "open", "variant": group, "rm": false, "rep": rep, "call_ms": call_ms, "main_first": first})
	print("BB open    %-12s r%d poziv %6.2f ms, main 1. frejma %6.2f" % [group, rep, call_ms, first])
	await _frames(10)
	_record("play_L1", group, false, rep, await _sample(_secs))
	sheet.select_level(4)
	await _frames(4)
	_record("play_L4", group, false, rep, await _sample(_secs))
	sheet.close(false)
	if rm:
		_gs.set("reduce_motion", true)
		sheet.open_track(track, false)
		sheet.select_level(4)
		await _frames(4)
		_record("rm", group, true, rep, await _sample(_secs))
		sheet.close(false)
		_gs.set("reduce_motion", false)
	_host.remove_meta(K_BoostTrackSheet.META_KEY)
	sheet.queue_free()
	await _frames(6)


func _run_cards(rep: int) -> void:
	K_BoostTrackCard._vignettes.clear()
	var box := VBoxContainer.new()
	box.position = Vector2(24, 200)
	box.add_theme_constant_override("separation", 40)
	_host.add_child(box)
	var cards: Array[Control] = []
	for track in TRACKS:
		var c = K_BoostTrackCard.make_shop_card(track) as Control
		box.add_child(c)
		cards.append(c)
	var p_us := Time.get_ticks_usec()
	var frames := 0
	var worst := 0.0
	var all_done := false
	while frames < 900 and not all_done:
		await process_frame
		var now := Time.get_ticks_usec()
		var mm := _main_of_last_frame(p_us, now)
		p_us = now
		if frames > 0:
			worst = maxf(worst, mm)
		frames += 1
		all_done = true
		for c in cards:
			if not c.has_vignette():
				all_done = false
	_rows.append({"case": "card_bake", "variant": "cards", "rm": false, "rep": rep, "frames": frames, "main_max": worst})
	print("BB cards   bake r%d %3d frejmova, main max %6.2f" % [rep, frames, worst])
	await _frames(20)
	_record("cards_idle", "cards", false, rep, await _sample(minf(2.0, _secs)))
	box.queue_free()
	var sheet = _host.get_meta(K_BoostTrackSheet.META_KEY) as Control if _host.has_meta(K_BoostTrackSheet.META_KEY) else null
	if sheet != null:
		_host.remove_meta(K_BoostTrackSheet.META_KEY)
		sheet.queue_free()
	await _frames(6)


## Krug 8: Home lista (4 kartice kao u Boosts sheetu). `variant` old = HEAD, new = jezik Shopa.
func _run_home(rep: int, variant: String) -> void:
	var path := "res://scripts/dev/_u3b_old/upgrade_card_old.gd" if variant == "old" else "res://scripts/ui/popup/upgrade_card.gd"
	if not ResourceLoader.exists(path):
		print("BB home %s: nema %s" % [variant, path])
		return
	var script := load(path) as GDScript
	if variant == "new":
		K_BoostTrackCard._vignettes.clear()
	_record("home_base", variant, false, rep, await _sample(minf(2.0, _secs)))
	var box := VBoxContainer.new()
	box.position = Vector2(24, 360)
	box.custom_minimum_size = Vector2(1032, 0)
	box.add_theme_constant_override("separation", 22)
	var p_us := Time.get_ticks_usec()
	var t0 := Time.get_ticks_usec()
	var cards: Array[Control] = []
	var levels := {"magnet": 2, "loot": 1, "twin": 0, "automerge": 3}
	for track in TRACKS:
		var c := script.new() as Control
		c.call("setup", track)
		box.add_child(c)
		if variant == "new":
			c.call("set_season", SID)
		var lv := int(levels[track])
		c.call("apply", lv, 4, false, "Reach", "95", "150")
		var b: Control = c.get("button")
		b.call("set_price", str(_gs.call("upgrade_flower_type", SID, lv)), 2, UiCamp.upgrade_flower_cost(lv),
			UiCamp.upgrade_coin_cost(lv), 3 if track == "twin" else 0, 0)
		cards.append(c)
	_host.add_child(box)
	var build_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	await process_frame
	var build_main := _main_of_last_frame(p_us, Time.get_ticks_usec())
	_rows.append({"case": "home_build", "variant": variant, "rm": false, "rep": rep, "call_ms": build_ms, "main_max": build_main})
	print("BB home     build %s r%d poziv %6.2f ms, main frejma %6.2f" % [variant, rep, build_ms, build_main])
	if variant == "new":
		p_us = Time.get_ticks_usec()
		var frames := 0
		var worst := 0.0
		var all_done := false
		while frames < 900 and not all_done:
			all_done = true
			for c in cards:
				if not bool(c.call("prewarm_step")):
					all_done = false
					break
			await process_frame
			var now := Time.get_ticks_usec()
			var mm := _main_of_last_frame(p_us, now)
			p_us = now
			worst = maxf(worst, mm)
			frames += 1
		var got := 0
		for c in cards:
			got += 1 if bool(c.call("has_vignette")) else 0
		_rows.append({"case": "home_bake", "variant": variant, "rm": false, "rep": rep, "frames": frames, "main_max": worst})
		print("BB home     bake  r%d %3d frejmova, main max %6.2f, vinjeta %d / 4" % [rep, frames, worst, got])
	await _frames(20)
	_record("home_idle", variant, false, rep, await _sample(minf(2.0, _secs)))
	box.queue_free()
	await _frames(6)


func _sample(seconds: float) -> Dictionary:
	var start := Time.get_ticks_usec()
	var cpu := 0.0
	var gpu := 0.0
	var gpu_n := 0
	var main := 0.0
	var main_n := 0
	var main_max := 0.0
	var draw := 0.0
	var n := 0
	var p_us := Time.get_ticks_usec()
	while Time.get_ticks_usec() - start < int(seconds * 1000000.0):
		await process_frame
		var now := Time.get_ticks_usec()
		var mm := _main_of_last_frame(p_us, now)
		if mm >= 0.0:
			main += mm
			main_n += 1
			main_max = maxf(main_max, mm)
		p_us = now
		n += 1
		draw += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(_vp_rid)
		var g := RenderingServer.viewport_get_measured_render_time_gpu(_vp_rid)
		if g >= 0.0 and g < 1000.0:
			gpu += g
			gpu_n += 1
	return {"gpu": gpu / maxi(1, gpu_n), "cpu": cpu / maxi(1, n), "main": main / maxi(1, main_n),
		"main_max": main_max, "draw": draw / maxi(1, n), "n": n,
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT)}


func _record(case_id: String, variant: String, rm: bool, rep: int, m: Dictionary) -> void:
	m["case"] = case_id
	m["variant"] = variant
	m["rm"] = rm
	m["rep"] = rep
	_rows.append(m)
	print("BB %-10s %-12s rm%d r%d gpu %5.2f cpu %5.2f main %5.2f (max %6.2f) draw %5.1f n %4d nodes %5d" % [
		case_id, variant, int(rm), rep, m["gpu"], m["cpu"], m["main"], m["main_max"], m["draw"], m["n"], int(m["nodes"])])


func _median(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return float(s[s.size() / 2])


func _summary() -> void:
	var groups := {}
	for r in _rows:
		var key := "%s|%s|%d" % [r["variant"], r["case"], int(r["rm"])]
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(r)
	print("BB ── medijani (%d ponavljanja) ──" % _reps)
	var keys := groups.keys()
	keys.sort()
	for key in keys:
		var rows: Array = groups[key]
		var fields: Array = []
		for f in ["gpu", "cpu", "main", "main_max", "draw", "frames", "step_max", "call_ms", "main_first"]:
			if (rows[0] as Dictionary).has(f):
				var vals: Array = []
				for r in rows:
					vals.append(float(r[f]))
				fields.append("%s %.2f" % [f, _median(vals)])
		print("BB MED %-28s %s" % [key, "  ".join(fields)])


func _write_csv() -> void:
	var out := OS.get_environment("MM_OUT")
	if out.is_empty():
		return
	var fd := FileAccess.open(out, FileAccess.WRITE)
	if fd == null:
		return
	var cols := ["case", "variant", "rm", "rep", "gpu", "cpu", "main", "main_max", "draw", "n", "frames", "step_max", "call_ms", "main_first"]
	fd.store_line(",".join(cols))
	for r in _rows:
		var vals: Array[String] = []
		for c in cols:
			vals.append(str(r.get(c, "")))
		fd.store_line(",".join(vals))
	fd.close()

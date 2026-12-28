extends SceneTree

## Dev (katalog #195): predgrijavanje glifova huba na loot ekranu — A/B u ISTOM procesu (između procesa je šum
## na ovom laptopu ±25 ms na gradnji huba). Hub i pravi loot ekran u SubViewportu veličine telefona
## (MM_PHONE=1440x3200, logička širina 1080). Jedan korak = izlaz huba (GlyphCacheTrim pamti njegove glifove) →
## brisanje keša na 1,0 (kao tokom runa) → loot ekran LOOT_S sekundi → gradnja huba (stranica Arena).
## Varijante idu naizmjenično, MM_CYCLES krugova (zadano 4; prvi krug se ne broji):
##   A — brisanje, bez predgrijavanja (stanje poslije #142)
##   B — brisanje + predgrijavanje na lootu (#195)
##   W — bez brisanja (referenca: keš na 1,0 ostao od prethodnog huba)
## Redovi po koraku: LOOT (najgori frejm i kad, prosjek; prozor WIN, gdje radi predgrijavanje), PREWARM (glifova,
## frejmova, ms, najduži frejm predgrijavanja), HUB (add_child, prvih 11 frejmova zbir i najgori, do smirenog huba +
## 30 frejmova, static). Na kraju SUM po varijanti (prosjek krugova 2..N). Periodično brisanje (tajmer SceneRoutera)
## je zaustavljeno — briše samo ovaj alat.
## Sporiji telefon (krug 5): MM_LOOT_S=0.6 — igrač tapne nazad u hub poslije toliko sekundi (zadano 2); MM_FPS=60 —
## loot ide najviše 60 frejmova u sekundi kao na telefonu (gradnja huba bez ograničenja, mjeri CPU); MM_SLOW=4 —
## predgrijavanje dobije 1/4 budžeta po frejmu (toliko glifova po frejmu uradi 4× sporiji CPU za puni budžet);
## MM_ARMS=A,B — samo te varijante. (`run_bench.ps1 -Affinity 1` — jedna logička jezgra — se pokazao kao
## laptop: ne usporava jednu nit, katalog #208.) Radi i s --headless (raspored i rasterizacija su na CPU-u).
## Red PREWARM tada kaže i kad je predgrijavanje završeno (od otvaranja loota) ili koliko je urađeno do tapa.
##
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana, APPDATA kopija, bez zvuka:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 64x64 -s res://scripts/dev/hub_loot_prewarm_bench.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const HUB_SCENE := "res://scenes/meta/meta_hub.tscn"
const LOOT_SCENE := "res://scenes/ui/loot_screen.tscn"
const LOOT_S := 2.0
## Prozor loot ekrana u kom radi predgrijavanje (početak PREWARM_DELAY_S = 0,5 s; na laptopu traje ~0,5 s).
const WIN := Vector2(0.5, 1.5)
const ARMS: Array[String] = ["A", "B", "W"]

var _backup := ""
var _svp: SubViewport
var _gs: Node
var _trim: GDScript
var _sum := {}
var _loot_s := LOOT_S
var _loot_fps := 0


func _initialize() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Frejmovi dok ne istekne `seconds` ili `until(broj_frejmova)` ne vrati true: [[t početka frejma, ms, ms
## predgrijavanja u tom frejmu], ...].
func _frame_times(seconds: float, until: Callable = Callable()) -> Array:
	var out: Array = []
	var st: Dictionary = _trim.call("prewarm_stats")
	var start := Time.get_ticks_usec()
	var last := start
	var pw_last := float(st["ms"])
	while true:
		var t := float(Time.get_ticks_usec() - start) / 1000000.0
		if t >= seconds:
			break
		if until.is_valid() and bool(until.call(out.size())):
			break
		await process_frame
		var now := Time.get_ticks_usec()
		var pw := float(st["ms"])
		out.append([t, float(now - last) / 1000.0, pw - pw_last])
		pw_last = pw
		last = now
	return out


func _stats(ft: Array, from_t: float = -1.0, to_t: float = 1.0e9) -> Dictionary:
	var n := 0
	var total := 0.0
	var worst := 0.0
	var worst_t := 0.0
	var worst_pw := 0.0
	var over33 := 0
	var all: Array[float] = []
	var spikes: Array[String] = []
	for f in ft:
		var t: float = f[0]
		var ms: float = f[1]
		if t < from_t or t >= to_t:
			continue
		n += 1
		total += ms
		all.append(ms)
		if ms > 33.4:
			over33 += 1
			spikes.append("%.0f ms u %.2f s (predgrijavanje %.1f ms)" % [ms, t, float(f[2]) if f.size() > 2 else 0.0])
		if ms > worst:
			worst = ms
			worst_t = t
			worst_pw = float(f[2]) if f.size() > 2 else 0.0
	all.sort()
	var p95: float = all[int(floor(0.95 * (all.size() - 1)))] if not all.is_empty() else 0.0
	return {"n": n, "sum": total, "avg": total / maxf(1.0, float(n)), "worst": worst, "worst_t": worst_t, "o33": over33,
		"p95": p95, "worst_pw": worst_pw, "spikes": spikes}


func _mb(bytes: float) -> float:
	return bytes / 1048576.0


func _add(arm: String, key: String, v: float) -> void:
	if not _sum.has(arm):
		_sum[arm] = {}
	var d: Dictionary = _sum[arm]
	if not d.has(key):
		d[key] = []
	(d[key] as Array).append(v)


func _hub_settled(hub: Node) -> bool:
	var loaded: Array = hub.get("_pages_loaded")
	var st: Variant = hub.get("_settings")
	return loaded.count(false) == 0 and st != null and not bool(st.call("is_building"))


## Glifovi u kešu na 1,0 (ključ unosa → {glif: true}); bez praznih unosa. Ključ su parametri keša (kao
## GlyphCacheTrim.remember_font): povezane varijacije dijele unose, pa bi brojanje po cache indexu isti glif
## brojalo više puta.
func _glyphs_at_1() -> Dictionary:
	var out := {}
	for f: FontFile in _trim.call("fonts"):
		for ci in f.get_cache_count():
			var base := "%d|%s|%s|%s|%d|" % [f.get_instance_id(), f.get_variation_coordinates(ci), f.get_embolden(ci),
				f.get_transform(ci), f.get_face_index(ci)]
			for sz in f.get_size_cache_list(ci):
				var gl := f.get_glyph_list(ci, sz)
				if gl.is_empty():
					continue
				var d: Dictionary = out.get(base + str(sz), {})
				for g in gl:
					d[g] = true
				out[base + str(sz)] = d
	return out


## Koliko glifova u `after` nema u `before` (= rasterizovano između).
func _new_glyphs(before: Dictionary, after: Dictionary) -> int:
	var n := 0
	for k in after:
		var b: Dictionary = before.get(k, {})
		for g in (after[k] as Dictionary):
			if not b.has(g):
				n += 1
	return n


func _build_hub(arm: String, cycle: int) -> Node:
	_gs.set("meta_hub_pending_page", MetaHubPages.ARENA)
	var g_before := _glyphs_at_1()
	var t0 := Time.get_ticks_usec()
	var hub := (load(HUB_SCENE) as PackedScene).instantiate()
	_svp.add_child(hub)
	var add_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	var f11 := _stats(await _frame_times(30.0, func(n: int) -> bool: return n >= 11))
	var raster11 := _new_glyphs(g_before, _glyphs_at_1())
	var rest: Array = []
	var tail := 0
	var settled := false
	var last := Time.get_ticks_usec()
	while tail < 30 and Time.get_ticks_usec() - t0 < 60_000_000:
		await process_frame
		var now := Time.get_ticks_usec()
		rest.append([0.0, float(now - last) / 1000.0])
		last = now
		if not settled:
			settled = _hub_settled(hub)
		else:
			tail += 1
	var rs := _stats(rest)
	var total := add_ms + float(f11["sum"]) + float(rs["sum"])
	print("HUB  %s k%d  add_child %5.1f ms  prvih 11: zbir %6.1f ms najgori %6.1f ms  do smirenog+30: %7.1f ms (%d frejmova, najgori %6.1f)  static %6.1f MB  glifova na 1,0 nacrtala gradnja (prvih 11) %d" % [
		arm, cycle, add_ms, f11["sum"], f11["worst"], total, 11 + int(rs["n"]), maxf(f11["worst"], rs["worst"]),
		_mb(OS.get_static_memory_usage()), raster11])
	if cycle > 1:
		_add(arm, "add", add_ms)
		_add(arm, "f11_sum", f11["sum"])
		_add(arm, "f11_worst", f11["worst"])
		_add(arm, "build_11", add_ms + float(f11["sum"]))
		_add(arm, "total", total)
		_add(arm, "raster11", float(raster11))
	return hub


func _show_loot(arm: String, cycle: int) -> void:
	_gs.call("begin_fresh_run")
	_gs.call("finish_run", {"clover": 2}, 2, true, 10.0)
	var st: Dictionary = _trim.call("prewarm_stats")
	st["max_ms"] = 0.0
	var d0 := int(st["done"])
	var fr0 := int(st["frames"])
	var ms0 := float(st["ms"])
	var t0 := Time.get_ticks_usec()
	var loot := (load(LOOT_SCENE) as PackedScene).instantiate()
	_svp.add_child(loot)
	var build_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	Engine.max_fps = _loot_fps
	var ft := await _frame_times(_loot_s)
	Engine.max_fps = 0
	var all := _stats(ft)
	var win := _stats(ft, WIN.x, WIN.y)
	var static_mb := _mb(OS.get_static_memory_usage())
	print("LOOT %s k%d  _ready %5.1f ms  frejmova %4d  najgori %6.1f ms (u %4.2f s)  prosjek %5.2f ms  prozor %.1f–%.1f s: najgori %6.1f ms (predgrijavanje u njemu %.1f ms) p95 %5.2f prosjek %5.2f ms >33 %d  static %6.1f MB" % [
		arm, cycle, build_ms, all["n"], all["worst"], all["worst_t"], all["avg"], WIN.x, WIN.y, win["worst"], win["worst_pw"],
		win["p95"], win["avg"], win["o33"], static_mb])
	if not (all["spikes"] as Array).is_empty():
		print("  SPIKES %s k%d  %s" % [arm, cycle, ", ".join(all["spikes"])])
	var total := int(st["total"]) if arm == "B" else 0
	var done_n := int(st["done"]) - d0
	var fin_ms := int(st["finished_ms"])
	var fin_s := float(fin_ms - int(st["hold_started_ms"])) / 1000.0 if fin_ms > 0 and arm == "B" else -1.0
	var pct := 100.0 * float(done_n) / float(total) if total > 0 else 0.0
	print("PREWARM %s k%d  glifova %d od %d (%.0f %%)  frejmova %d  %.1f ms  najduži frejm predgrijavanja %.2f ms  %s" % [
		arm, cycle, done_n, total, pct, int(st["frames"]) - fr0, float(st["ms"]) - ms0, float(st["max_ms"]),
		("završeno u %.2f s od otvaranja loota" % fin_s) if fin_s >= 0.0 else "nije završeno do tapa (%.2f s)" % _loot_s])
	if cycle > 1:
		_add(arm, "loot_worst", all["worst"])
		_add(arm, "loot_avg", all["avg"])
		_add(arm, "win_worst", win["worst"])
		_add(arm, "win_avg", win["avg"])
		_add(arm, "win_p95", win["p95"])
		_add(arm, "loot_o33", float(all["o33"]))
		_add(arm, "loot_static", static_mb)
		_add(arm, "pw_max", float(st["max_ms"]))
		if arm == "B":
			_add(arm, "pw_pct", pct)
			if fin_s >= 0.0:
				_add(arm, "pw_fin_s", fin_s)
	_svp.remove_child(loot)
	loot.queue_free()


func _run() -> void:
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("wallet_coins", 420)
	_gs.set("seed_bag", {"clover": 24, "daisy": 20, "buttercup": 16, "tulip": 12})
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_trim = load("res://scripts/visual/glyph_cache_trim.gd")
	var timer := root.get_node_or_null("SceneRouter/GlyphCacheTrim") as Timer
	if timer != null:
		timer.stop()
	_svp = SubViewport.new()
	var phone := OS.get_environment("MM_PHONE")
	if not phone.contains("x"):
		phone = "1440x3200"
	var pw := int(phone.get_slice("x", 0))
	var ph := int(phone.get_slice("x", 1))
	_svp.size = Vector2i(pw, ph)
	_svp.size_2d_override = Vector2i(1080, roundi(1080.0 * float(ph) / float(pw)))
	_svp.size_2d_override_stretch = true
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_svp)
	_trim.set("target", _svp)
	_trim.set("enabled", true)
	await _frames(2)
	var os := _svp.get_oversampling()
	print("PHONE %s  oversampling %.3f  predgrijavanje moguće: %s  tajmer brisanja zaustavljen: %s" % [
		phone, os, "da" if bool(_trim.call("needed", os)) else "ne (1080 px)", "da" if timer != null else "nema ga"])
	if OS.get_environment("MM_LOOT_S").is_valid_float():
		_loot_s = OS.get_environment("MM_LOOT_S").to_float()
	_loot_fps = int(OS.get_environment("MM_FPS"))
	var slow := OS.get_environment("MM_SLOW").to_float() if OS.get_environment("MM_SLOW").is_valid_float() else 1.0
	_trim.set("prewarm_budget_ms", float(_trim.get_script_constant_map()["PREWARM_BUDGET_MS"]) / maxf(1.0, slow))
	var arms: Array[String] = ARMS.duplicate()
	if not OS.get_environment("MM_ARMS").is_empty():
		arms.clear()
		for a in OS.get_environment("MM_ARMS").split(","):
			arms.append(a.strip_edges())
	print("SLOW loot %.2f s  fps loota %s  budžet predgrijavanja %.3f ms (MM_SLOW %.1f)  varijante %s" % [
		_loot_s, str(_loot_fps) if _loot_fps > 0 else "bez ograničenja", float(_trim.get("prewarm_budget_ms")), slow, ",".join(arms)])
	var cycles := int(OS.get_environment("MM_CYCLES"))
	if cycles <= 0:
		cycles = 4
	# Hladan hub (ne broji se).
	_trim.set("prewarm_enabled", true)
	var hub := (load(HUB_SCENE) as PackedScene).instantiate()
	_svp.add_child(hub)
	var guard := 0
	while not _hub_settled(hub) and guard < 6000:
		await process_frame
		guard += 1
	await _frames(30)
	for c in range(1, cycles + 1):
		for arm in arms:
			# Izlaz huba: pamćenje radi samo kad je predgrijavanje uključeno (B).
			_trim.set("prewarm_enabled", arm == "B")
			hub.queue_free()
			await _frames(3)
			if arm != "W":
				for f: FontFile in _trim.call("fonts"):
					_trim.call("trim_font", f)
			await _frames(3)
			await _show_loot(arm, c)
			await _frames(1)
			hub = await _build_hub(arm, c)
			_trim.call("stop_prewarm")
			(_trim.call("prewarm_stats") as Dictionary)["hold_until_ms"] = 0
			await _frames(10)
	print("---- SUM (prosjek krugova 2..%d) ----" % cycles)
	for arm in arms:
		if not _sum.has(arm):
			continue
		var d: Dictionary = _sum[arm]
		var parts: Array[String] = []
		for k in ["build_11", "f11_worst", "raster11", "total", "add", "loot_worst", "loot_o33", "win_worst", "win_p95", "win_avg", "loot_avg", "loot_static", "pw_max", "pw_pct", "pw_fin_s"]:
			if not d.has(k):
				continue
			var arr: Array = d[k]
			var s := 0.0
			var lo := 1.0e9
			var hi := -1.0e9
			for v in arr:
				s += float(v)
				lo = minf(lo, float(v))
				hi = maxf(hi, float(v))
			parts.append("%s %.1f (%.1f–%.1f)" % [k, s / arr.size(), lo, hi])
		print("SUM %s  %s" % [arm, "  ".join(parts)])
	hub.queue_free()
	await _frames(2)
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)

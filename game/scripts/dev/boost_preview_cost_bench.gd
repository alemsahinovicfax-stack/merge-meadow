extends SceneTree

## U3b · review N-54: koliko košta to što kartica traka sama gradi sheet pregleda i što Shop i Home
## drže svaki svoj (docs/06-production/sljedeci-build/review-bug-security.md § 2g). Pravi hub:
##  1. prvi ulaz u Shop: main po frejmu dok se Shop gradi i kartice pripremaju (najviše 60 s), frejm
##     u kojem sheet pregleda nastane i komadi koje su kartice uradile same (self_drive_stats);
##  2. gradnja sheeta (BoostTrackSheet.new + ulaz u stablo), 1 hladno + 6 toplih, ms;
##  3. memorija jednog pripremljenog sheeta (4 pozornice): static / objekti / čvorovi prije i poslije
##     oslobađanja Shop sheeta (isto toliko drži Home sheet — „dvije kopije").
## Ispis: redovi „N54 …". „main" = od process_frame do frame_pre_draw (sav CPU frejma bez crtanja),
## kao redesign_real_boosts_bench. Prozor van ekrana (pečenje vinjeta je pravo); headless = bez vinjeta.
##   u3b-godot.ps1 -Script res://scripts/dev/boost_preview_cost_bench.gd -Window

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const TRACKS: Array[String] = ["magnet", "loot", "twin", "automerge"]

var K_BoostTrackSheet: GDScript
var K_BoostTrackCard: GDScript
var K_UiBoosts: GDScript
var _backup := ""
var _hub: Node
var _shop: Node
var _pre_draw_us: int = 0


func _initialize() -> void:
	K_BoostTrackSheet = load("res://scripts/ui/boosts/boost_track_sheet.gd")
	K_BoostTrackCard = load("res://scripts/ui/boosts/boost_track_card.gd")
	K_UiBoosts = load("res://scripts/visual/ui_boosts.gd")
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _mem() -> Dictionary:
	return {
		"static_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"tex_mb": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
	}


func _mem_str(m: Dictionary) -> String:
	return "static %.1f MB, objects %d, nodes %d, textures %.1f MB" % [m.static_mb, m.objects, m.nodes, m.tex_mb]


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	var gs: Node = root.get_node("GameState")
	gs.set("tutorial_complete", true)
	gs.set("skip_debug_season_unlock", true)
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		print("N54 hub load failed")
		_done()
		return
	await SmokeWait.hub_page(MetaHubPages.MAIN)
	await create_timer(3.0).timeout
	_hub = current_scene

	# --- 1. prvi ulaz u Shop ---
	_hub.call("go_to_page", MetaHubPages.SHOP, false)
	var page := await SmokeWait.hub_page(MetaHubPages.SHOP)
	for n in page.find_children("*", "", true, false) if page != null and not page.has_method("add_sheet") else []:
		if n.has_method("add_sheet") and n.has_method("open_sheet"):
			_shop = n
			break
	if _shop == null and page != null and page.has_method("add_sheet"):
		_shop = page
	if _shop == null:
		print("N54 no Shop shell")
		_done()
		return
	if str(_shop.call("active_tab")) != "boosters":
		_shop.call("select_tab", "boosters", false)
	# main po frejmu: process_frame (nastavak ove korutine, prije _process čvorova) → frame_pre_draw.
	RenderingServer.frame_pre_draw.connect(func() -> void: _pre_draw_us = Time.get_ticks_usec())
	var frames: Array[float] = []
	var sheet_frame := -1
	var sheet_ms := 0.0
	var big: Array[String] = []
	var t0_ms := Time.get_ticks_msec()
	var t_end := t0_ms + 60000
	var ready_at := -1
	var ready_ms := -1
	var i := 0
	var pf_us := 0
	var sheet_seen := false
	while Time.get_ticks_msec() < t_end:
		await process_frame
		var now_us := Time.get_ticks_usec()
		# Sheet nastao u prošlom frejmu (kartica u _process) — main tog frejma se računa sad.
		if not sheet_seen and _shop.has_meta(K_BoostTrackSheet.META_KEY):
			sheet_seen = true
		if pf_us > 0 and _pre_draw_us > pf_us:
			var ms := float(_pre_draw_us - pf_us) / 1000.0
			frames.append(ms)
			if sheet_seen and sheet_frame < 0:
				sheet_frame = i
				sheet_ms = ms
			if ms > 8.0:
				big.append("%d:%.1f" % [i, ms])
		pf_us = now_us
		i += 1
		if ready_at < 0 and _all_cards_ready():
			ready_at = i
			ready_ms = Time.get_ticks_msec() - t0_ms
			break
	var sorted := frames.duplicate()
	sorted.sort()
	var p := func(q: float) -> float: return sorted[clampi(int(q * float(sorted.size() - 1)), 0, sorted.size() - 1)] if not sorted.is_empty() else 0.0
	var over8 := frames.filter(func(x: float) -> bool: return x > 8.0).size()
	var over16 := frames.filter(func(x: float) -> bool: return x > 16.7).size()
	print("N54 shop_entry frames %d, cards ready at frame %d (%d ms) · main median %.2f · p95 %.2f · max %.2f ms · >8 ms %d · >16.7 ms %d" % [
		frames.size(), ready_at, ready_ms, p.call(0.5), p.call(0.95), p.call(1.0), over8, over16])
	print("N54 shop_entry preview sheet appeared in frame %d: main of that frame %.2f ms" % [sheet_frame, sheet_ms])
	print("N54 shop_entry frames > 8 ms (frame:ms): %s" % ", ".join(big.slice(0, 40)))
	for m in K_BoostTrackCard.get_script_method_list():
		if str(m.get("name", "")) == "self_drive_stats":
			var st: Dictionary = K_BoostTrackCard.call("self_drive_stats")
			print("N54 card self-driven chunks %d, max %.2f ms, over budget %d, waited frames %d" % [
				int(st.get("chunks", 0)), float(st.get("max_ms", 0.0)), int(st.get("over", 0)), int(st.get("waited", 0))])
			break

	# --- 2. gradnja sheeta, sama ---
	var host := Control.new()
	host.name = "N54Host"
	host.size = Vector2(1080, 2400)
	host.visible = false
	root.add_child(host)
	var times: Array[float] = []
	var steps_max: Array[float] = []
	var steps_n := 0
	for k in 7:
		var t0 := Time.get_ticks_usec()
		var sh = K_BoostTrackSheet.new()
		host.add_child(sh)
		times.append(float(Time.get_ticks_usec() - t0) / 1000.0)
		# Gradnja u komadima (N-54 popravka): svaki korak posebno.
		var worst := 0.0
		if sh.has_method("build_step"):
			var n := 0
			while true:
				var s0 := Time.get_ticks_usec()
				var done := bool(sh.call("build_step"))
				worst = maxf(worst, float(Time.get_ticks_usec() - s0) / 1000.0)
				n += 1
				if done or n > 50:
					break
			steps_n = n
		steps_max.append(worst)
		await _frames(2)
		sh.free()
		await _frames(2)
	var warm := times.slice(1)
	warm.sort()
	print("N54 sheet_new+enter cold %.2f ms · warm median %.2f · max %.2f (n %d)" % [times[0], warm[warm.size() / 2], warm[warm.size() - 1], warm.size()])
	if steps_n > 0:
		var sw := steps_max.slice(1)
		sw.sort()
		print("N54 sheet build_step x%d: worst step cold %.2f ms · warm median %.2f · max %.2f" % [steps_n, steps_max[0], sw[sw.size() / 2], sw[sw.size() - 1]])
	host.free()

	# --- 3. memorija jednog pripremljenog sheeta ---
	var sheet = _shop.get_meta(K_BoostTrackSheet.META_KEY) if _shop.has_meta(K_BoostTrackSheet.META_KEY) else null
	if sheet == null:
		print("N54 memory: Shop has no preview sheet")
		_done()
		return
	var ready := 0
	for t in TRACKS:
		var st = sheet.call("get_stage", t, false)
		if st != null and bool(st.call("is_prepared")):
			ready += 1
	await _frames(10)
	var before := _mem()
	_shop.remove_meta(K_BoostTrackSheet.META_KEY)
	sheet.free()
	await _frames(10)
	var after := _mem()
	print("N54 memory with Shop sheet (%d/4 stages prepared): %s" % [ready, _mem_str(before)])
	print("N54 memory without it: %s" % _mem_str(after))
	print("N54 one prepared sheet = static %.2f MB, objects %d, nodes %d, textures %.2f MB" % [
		before.static_mb - after.static_mb, before.objects - after.objects, before.nodes - after.nodes, before.tex_mb - after.tex_mb])
	_done()


func _all_cards_ready() -> bool:
	var boosters: Node = _shop.call("get_page", "boosters")
	if boosters == null:
		return false
	for t in TRACKS:
		var c := boosters.call("get_card", t) as Node
		if c == null or not K_BoostTrackCard.instance_has(c) or not bool(c.get("_ready_all")):
			return false
	return true


func _done() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	print("boost_preview_cost_bench OK")
	quit(0)

extends SceneTree

## FIX-TEL-6c (2026-12-08): štekanje u Campu prvih sekundi poslije runa.
## Tok kao na telefonu: run scena 3 s → povratak u hub na Camp (kao Loot → Continue) → od prvog
## frejma huba lista Campa se skrola gore-dolje 7 s (MM_SCROLL=0 bez skrola, za poređenje).
## Po frejmu: stvarno vrijeme frejma i šta se u njemu desilo (stranica instancirana, Settings
## izgrađen, Journal prewarm, grid Campa izgrađen), pa sažetak i 12 najgorih frejmova s oznakama.
## Scenarij MM_SCENARIO=arena: povratak na Arenu (vrata otvorena), poslije 1 s prelaz na Camp.
## Tok je kao u igri: hub se prvo upali i smiri (kao na startu igre), pa run, pa povratak.
## MM_MODE=old ponaša se kao kod prije FIX-TEL-6c (keš scena se isprazni prije povratka, skrol bez
## dodira pa pozadinska gradnja ne čeka); MM_MODE=new (default) — keš ostaje, „prst" je dolje
## 1,1 s pa pušten 0,4 s, u krug (UiActivity.poke), skrol ide samo dok je prst dolje.
## BEZ --headless, vsync isključen:
##   godot --path game --rendering-driver opengl3 -s res://scripts/dev/camp_return_bench.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const RUN_SCENE := "res://scenes/run/run_scene.tscn"
const MEASURE_SEC := 7.0

var _backup := ""
var _gs: Node
var _frames_ms: Array[float] = []
var _tags: Array[String] = []
var _last_us: int = 0
var _hub: Node = null
var _seen_pages: Array[bool] = [false, false, false, false, false]
var _settings_seen := false
var _camp_chips := -1
var _journal_rows := -1
var _last_obj := 0
var _last_tex := 0.0
var _last_res := 0
var _page_nodes: Dictionary = {}


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _state_after_run() -> void:
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	var unlocked: Array = _gs.get("unlocked_seasons")
	for id in ["frost_orchard", "lantern_meadow", "amber_canopy"]:
		if not unlocked.has(id):
			unlocked.append(id)
	_gs.set("tutorial_complete", true)
	_gs.set("wallet_coins", 3200)
	_gs.set("reduce_motion", false)
	# Vreća kao poslije više runova u četiri sezone: 24 vrste sjemena, plus cvijeće.
	var bag := {}
	var types: Array = []
	for sid in ["country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy"]:
		var def: SeasonDef = _gs.call("get_season_def", sid)
		for t in def.seed_type_ids:
			types.append(t)
	for i in types.size():
		bag[str(types[i])] = 12 + i * 3
	_gs.set("seed_bag", bag)
	var stash: Dictionary = _gs.get("garden_crystal_stash")
	stash.clear()
	for i in types.size():
		if i % 2 == 0:
			stash[str(types[i])] = 2 + i
	# Svježe pokupljeno u zadnjem runu (Loot ga ubacuje u Camp na povratku).
	_gs.set("last_seed_bag", {str(types[0]): 9, str(types[1]): 4})


func _tag(t: String) -> void:
	if _tags.size() > 0:
		_tags[_tags.size() - 1] += ("," if not _tags[_tags.size() - 1].is_empty() else "") + t


func _poll_perf() -> void:
	var obj := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var tex := float(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576.0
	var res := int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	if _last_obj != 0 and absi(obj - _last_obj) >= 20:
		_tag("nodes%+d" % (obj - _last_obj))
		_tag(_which_page_grew())
	if _last_tex > 0.0 and absf(tex - _last_tex) >= 0.5:
		_tag("tex%+.1fMB" % (tex - _last_tex))
	if _last_res != 0 and absi(res - _last_res) >= 10:
		_tag("res%+d" % (res - _last_res))
	_last_obj = obj
	_last_tex = tex
	_last_res = res


func _count(n: Node) -> int:
	var c := 1
	for ch in n.get_children(true):
		c += _count(ch)
	return c


func _which_page_grew() -> String:
	if _hub == null or not is_instance_valid(_hub):
		return ""
	var out := ""
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var groups := {"hub_other": _hub}
	for i in MetaHubPages.PAGE_COUNT:
		var pg := host.get_node_or_null("Page_%d" % i)
		if pg != null:
			groups[MetaHubPages.PAGE_LABELS[i]] = pg
	var total_pages := 0
	for k in groups:
		var c := _count(groups[k])
		if k != "hub_other":
			total_pages += c
		else:
			c = c  # hub incl. pages
		var key := str(k)
		var prev := int(_page_nodes.get(key, c))
		if key != "hub_other" and c - prev >= 10:
			out += "%s%+d " % [key, c - prev]
		_page_nodes[key] = c
	var root_count := _count(get_root())
	var prev_root := int(_page_nodes.get("_root", root_count))
	var prev_hub := int(_page_nodes.get("_hubtotal", _count(_hub)))
	var hub_total := _count(_hub)
	if (root_count - prev_root) - (hub_total - prev_hub) >= 10:
		out += "outside_hub%+d" % ((root_count - prev_root) - (hub_total - prev_hub))
	_page_nodes["_root"] = root_count
	_page_nodes["_hubtotal"] = hub_total
	return out.strip_edges()


func _poll_events() -> void:
	_poll_perf()
	if _hub == null or not is_instance_valid(_hub):
		_hub = current_scene if current_scene != null and current_scene.is_in_group("meta_hub") else null
		if _hub == null:
			return
		_tag("hub_ready")
	var loaded: Array = _hub.get("_pages_loaded")
	for i in loaded.size():
		if bool(loaded[i]) and not _seen_pages[i]:
			_seen_pages[i] = true
			_tag("page_%s" % MetaHubPages.PAGE_LABELS[i])
	if not _settings_seen and _hub.get("_settings") != null:
		_settings_seen = true
		_tag("settings_prebuild")
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var camp := host.get_node_or_null("Page_%d" % MetaHubPages.CAMP)
	if camp != null:
		var grid := camp.get_node_or_null("%SeedBagGrid")
		var n := grid.get_child_count() if grid != null else -1
		if n != _camp_chips:
			_camp_chips = n
			_tag("camp_grid_%d" % n)
	var journal := host.get_node_or_null("Page_%d" % MetaHubPages.COLLECTION)
	if journal != null and journal.has_method("debug_row_count"):
		var r := int(journal.call("debug_row_count"))
		if r != _journal_rows:
			_journal_rows = r
			_tag("journal_rows_%d" % r)


func _camp_scroll() -> ScrollContainer:
	if _hub == null or not is_instance_valid(_hub):
		return null
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var camp := host.get_node_or_null("Page_%d" % MetaHubPages.CAMP)
	return camp.get_node_or_null("%StashScroll") as ScrollContainer if camp != null else null


func _run() -> void:
	_gs = get_root().get_node("GameState")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_state_after_run()
	var scenario := OS.get_environment("MM_SCENARIO")
	var do_scroll := OS.get_environment("MM_SCROLL") != "0"
	var mode := OS.get_environment("MM_MODE")
	var old := mode == "old"
	var tb := Time.get_ticks_msec()
	# Start igre: hub (Home), pa mir dok se sve izgradi u pozadini.
	_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
	await _wait(9.0)
	print("hub boot + settle at %d ms" % (Time.get_ticks_msec() - tb))
	_gs.call("go_to_scene", RUN_SCENE)
	await _wait(3.0)
	print("run scene ready+3s at %d ms" % (Time.get_ticks_msec() - tb))
	if old:
		(get_root().get_node("SceneRouter").get("_kept") as Dictionary).clear()
		await _frames(3)
	print("during run: static mem %.1f MB, texture mem %.1f MB, objects %d, resources %d" % [
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))])
	# Kao Loot → Continue: sjeme u Camp, hub na Campu (ili Areni).
	_gs.call("deposit_loot_to_camp")
	if scenario == "arena":
		_gs.call("go_to_merge_arena")
	else:
		_gs.call("go_to_camp_hub")
	print("deposit+route queued at %d ms" % (Time.get_ticks_msec() - tb))
	# Promjena scene je deferred: čekaj da hub stvarno postoji, pa tek onda mjeri.
	var tw := Time.get_ticks_msec()
	while current_scene == null or not current_scene.is_in_group("meta_hub"):
		await process_frame
	print("hub in tree after %d ms (scene change + build)" % (Time.get_ticks_msec() - tw))
	await process_frame
	_last_us = Time.get_ticks_usec()
	var t0 := Time.get_ticks_msec()
	var swiped := false
	while Time.get_ticks_msec() - t0 < int(MEASURE_SEC * 1000.0):
		await process_frame
		var now := Time.get_ticks_usec()
		_frames_ms.append(float(now - _last_us) / 1000.0)
		_tags.append("")
		_last_us = now
		_poll_events()
		var t := float(Time.get_ticks_msec() - t0) / 1000.0
		if scenario == "arena" and not swiped and t > 1.0 and _hub != null:
			swiped = true
			_hub.call("go_to_page", MetaHubPages.CAMP, true)
			_tag("swipe_to_camp")
		var scroll := _camp_scroll()
		if do_scroll and scroll != null and (scenario != "arena" or t > 1.6):
			var finger := fmod(t, 1.5) < 1.1
			if not old:
				if finger:
					UiActivity.poke(true)
				elif fmod(t, 1.5) - 1.1 < 0.02:
					UiActivity.poke(false)
			if finger or old:
				var span := maxf(0.0, scroll.get_v_scroll_bar().max_value - scroll.size.y)
				scroll.scroll_vertical = int((0.5 - 0.5 * cos(t * 2.4)) * span)
	UiActivity.reset()
	_report("%s/%s" % [scenario if not scenario.is_empty() else "camp", "old" if old else "new"], do_scroll)
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)


func _report(name: String, scrolled: bool) -> void:
	# Prvi frejm je promjena scene (gradnja huba) — prijavljen posebno.
	var first := _frames_ms[0] if not _frames_ms.is_empty() else 0.0
	var rest := _frames_ms.slice(1) if _frames_ms.size() > 1 else [0.0]
	var sorted := rest.duplicate()
	sorted.sort()
	var n := sorted.size()
	var avg := 0.0
	var over16 := 0
	var over33 := 0
	var over50 := 0
	for v in rest:
		avg += v
		if v > 16.7:
			over16 += 1
		if v > 33.3:
			over33 += 1
		if v > 50.0:
			over50 += 1
	avg /= maxf(1.0, n)
	print("== camp_return_bench %s scroll=%s frames=%d" % [name, str(scrolled), n])
	print("first measured frame: %.1f ms" % first)
	print("avg %.2f  p95 %.2f  p99 %.2f  worst %.2f  >16.7: %d  >33: %d  >50: %d" % [
		avg, sorted[int(n * 0.95)], sorted[int(n * 0.99)], sorted[n - 1], over16, over33, over50])
	var idx: Array = []
	for i in range(1, _frames_ms.size()):
		idx.append(i)
	idx.sort_custom(func(a: int, b: int) -> bool: return _frames_ms[a] > _frames_ms[b])
	var t_acc := 0.0
	var at := []
	for i in _frames_ms.size():
		at.append(t_acc)
		t_acc += _frames_ms[i]
	print("worst frames (t ms from hub start | ms | what happened that frame):")
	for k in mini(12, idx.size()):
		var i: int = idx[k]
		print("  t=%6.0f  %6.1f  %s" % [at[i], _frames_ms[i], _tags[i]])
	print("events:")
	for i in _tags.size():
		if not _tags[i].is_empty():
			print("  t=%6.0f  %6.1f  %s" % [at[i], _frames_ms[i], _tags[i]])

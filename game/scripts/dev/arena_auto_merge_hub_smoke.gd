extends SceneTree

## Build 23 · Auto Merge u PRAVOM hubu (meta_hub.tscn, Arena kao stranica) — lov na greške
## (docs/06-production/build-22/boost-auto-merge-bugovi.md). Ostali Auto Merge smokeovi učitavaju samo
## scenu Arene; ovdje su sve stranice, top bar, Settings, vodič i obavještenja aplikacije pravi.
##   live          pravi _process u hubu: nivo 4, sipanje iz vreće → auto spoj za ~2 s (nijedna pauza ne visi)
##   popup         modal „You need more seeds" i Settings preko huba pauziraju tajmer; zatvaranje ga pusti
##   guide         lekcija vodiča na ekranu → pauza „tutorial"; kraj lekcije → teče
##   page_hidden   Arena prestane biti aktivna stranica usred leta → par sleti odmah (P12: spoj, ne prekid)
##   background    NOTIFICATION_APPLICATION_PAUSED kroz cijelo stablo usred leta → let sleti, novi ne kreće (P12)
##   camp_exit     „Back to Camp" usred leta → par prvo sleti, pa sjemenke idu u vreću (P12)
##   hint_magnet   Merge Hint kupljen, prst drži sjemenku: meta Hinta i Magnet partner nikad ne lete
##   scene_change  promjena scene usred leta (hub se ugasi) → bez grešaka
## Pokretanje: godot --headless --path game -s res://scripts/dev/arena_auto_merge_hub_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const DT := 1.0 / 60.0

var _backup := ""
var _failed := false
var _case := ""
var _gs: Node
var _hub: Node
var _arena: Node
var _auto: Node
var _pest: Node
var _next_id := 15000
var _season := ""


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("arena_auto_merge_hub_smoke [%s]: %s" % [_case, msg])


func _check(ok: bool, msg: String) -> bool:
	if not ok:
		_fail(msg)
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _step(sec: float) -> void:
	var n := int(ceil(sec / DT - 0.001))
	for i in n:
		_arena.call("_process", DT)
		if i % 6 == 5:
			await process_frame
	await process_frame


func _pt(frac: Vector2) -> Vector2:
	var b: Rect2 = _arena.call("_playfield_bounds")
	return b.position + b.size * frac


func _set_level(level: int) -> void:
	var row: Dictionary = _gs.call("_upgrade_row", _season)
	row["automerge"] = level


func _spawn(entries: Array) -> Array:
	var data: Array = []
	for e in entries:
		_next_id += 1
		data.append({"chip_id": _next_id, "type_id": str(e[0]), "tier": int(e[1])})
	_arena.call("_start_session_if_needed")
	var chips: Array = _arena.call("_spawn_poured_chips", data)
	for i in chips.size():
		var chip: Node = chips[i]
		chip.call("set_center", _pt(entries[i][2]))
		_arena.call("_sync_chip_pos", chip)
	return chips


func _field() -> Array:
	return (_arena.get("_chips") as Array).duplicate()


func _flying() -> bool:
	return bool(_auto.call("is_flying"))


func _fire_now() -> bool:
	_auto.set("_t", float(_auto.call("interval")))
	_auto.set("_recheck", 0.0)
	await _step(DT)
	# P13 · pravilo 4b: izabran par prvo nišani AIM_SEC (miruje, može se uhvatiti), pa leti.
	if bool(_auto.call("is_aiming")):
		await _step(float(_auto.get_script().get("AIM_SEC")) + DT)
	return _flying()


func _reset_field() -> void:
	_arena.set("_auto_pouring", false)
	_arena.call("_clear_field_chips")
	_arena.set("_session_open", false)
	_arena.call("_clear_combo")
	_gs.set("seed_bag", {"clover": 20, "daisy": 20, "tulip": 20})
	_arena.set("_auto_pouring", true)
	_pest.call("reset_to_nest")
	await _frames(2)


func _quit() -> void:
	paused = false
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("arena_auto_merge_hub_smoke FAILED")
		quit(1)
		return
	print("arena_auto_merge_hub_smoke OK")
	quit(0)


func _boot_hub() -> bool:
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		return false
	await _frames(12)
	var hubs := get_nodes_in_group("meta_hub")
	if hubs.is_empty():
		_fail("no meta_hub")
		return false
	_hub = hubs[0]
	_hub.call("go_to_page", MetaHubPages.ARENA, false)
	await _frames(14)
	var swipe := _hub.get_node_or_null("RootVBox/SwipePager")
	var host: Node = swipe.call("get_pages_host") if swipe and swipe.has_method("get_pages_host") else null
	_arena = host.get_node_or_null("Page_%d" % MetaHubPages.ARENA) if host else null
	if _arena == null or not _arena.has_method("get_auto_merge"):
		_fail("arena page missing")
		return false
	# _deferred_boot čeka 2 frejma; Auto Merge čvor nastaje tamo.
	for _i in 30:
		if _arena.call("get_auto_merge") != null:
			break
		await process_frame
	_auto = _arena.call("get_auto_merge")
	_pest = _arena.get_node_or_null("RootVBox/Playfield/MuncherPest")
	return _check(_auto != null and _pest != null, "Auto Merge node and Nibbs exist in the hub arena")


func _run() -> void:
	_gs = get_root().get_node_or_null("GameState")
	_gs.set("_debug_leftover_bag_applied", true)
	(_gs.get("tutorial") as Object).set("merged", true)
	_season = str(_gs.get("active_season_id"))
	_set_level(4)
	if not await _boot_hub():
		_quit()
		return
	_auto.call("set_seed", 5)
	for c in ["live", "tree_paused", "popup", "guide", "page_hidden", "background", "hint_magnet", "camp_exit", "scene_change"]:
		_case = c
		await call("_case_" + c)
	_quit()


func _case_live() -> void:
	_gs.set("seed_bag", {"clover": 40, "daisy": 30})
	_pest.call("reset_to_nest")
	_arena.call("_on_bag_clicked")
	await _frames(2)
	_check(_field().size() > 0, "pour from the bag in the hub")
	var reasons := {}
	# Stanje, ne vrijeme (#115): Auto Merge korača najviše 0,25 s po frejmu, pa ~2 s igre na sporom
	# frejmu traje mnogo duže od 4,5 s pravog vremena. Čekaj let (rok je gornja granica), razlozi u rječniku.
	var flew: bool = await SmokeWait.until(func() -> bool:
		reasons[str(_auto.call("last_pause_reason"))] = true
		return _flying(), 20.0)
	_check(reasons.has(""), "timer runs in the real hub (reasons seen: %s)" % ", ".join(reasons.keys()))
	_check(flew, "a pair flies in the real hub within ~2 s of game time at level 4")
	_arena.set_process(false)


## SceneTree.paused (pravi _process, ne ručni): let stoji dok je stablo pauzirano, pa sleti.
func _case_tree_paused() -> void:
	await _reset_field()
	_spawn([["clover", 1, Vector2(0.06, 0.3)], ["clover", 1, Vector2(0.94, 0.3)], ["clover", 1, Vector2(0.5, 0.8)], ["clover", 1, Vector2(0.2, 0.8)]])
	if not _check(await _fire_now(), "pair flies"):
		return
	_arena.set_process(true)
	paused = true
	var fly_t := float(_auto.get("_fly_t"))
	await create_timer(0.8, true).timeout
	_check(_flying() and is_equal_approx(float(_auto.get("_fly_t")), fly_t), "paused tree: the flight does not move")
	paused = false
	# Stanje, ne vrijeme (#115): let korača najviše 0,25 s po frejmu — na sporom frejmu 1 s nije dosta.
	await SmokeWait.until(func() -> bool:
		return not _flying() and int(_auto.get("merges_this_round")) >= 1, 5.0)
	_check(not _flying() and int(_auto.get("merges_this_round")) >= 1, "unpaused: the flight lands")
	_arena.set_process(false)


func _case_popup() -> void:
	await _reset_field()
	_spawn([["clover", 1, Vector2(0.06, 0.3)], ["clover", 1, Vector2(0.94, 0.3)], ["clover", 1, Vector2(0.5, 0.8)], ["clover", 1, Vector2(0.2, 0.8)]])
	await _step(DT)
	_check(str(_auto.call("pause_reason")) == "", "no pause before the popup (got %s)" % _auto.call("pause_reason"))
	_arena.call("_show_need_more_seeds_overlay")
	await _frames(2)
	_check(str(_auto.call("pause_reason")) == "popup", "need-more modal pauses (got %s)" % _auto.call("pause_reason"))
	_auto.set("_t", float(_auto.call("interval")))
	await _step(1.0)
	_check(not _flying(), "nothing starts flying under the modal")
	_arena.call("_hide_need_more_overlay")
	await _frames(2)
	await _step(0.3)
	_check(_flying() or int(_auto.get("merges_this_round")) > 0, "closing the modal lets the boost run")
	await _step(0.7)
	var gear := Rect2(Vector2(900, 40), Vector2(100, 100))
	var screen: Node = (load("res://scripts/ui/settings_screen.gd") as GDScript).call("open_over", _hub, gear)
	await _frames(3)
	_check(str(_auto.call("pause_reason")) == "popup", "Settings over the hub pauses (got %s)" % _auto.call("pause_reason"))
	screen.call("close")
	await _frames(3)
	_check(str(_auto.call("pause_reason")) == "", "closed Settings no longer pauses (got %s)" % _auto.call("pause_reason"))
	await create_timer(0.6).timeout


func _case_guide() -> void:
	await _reset_field()
	_spawn([["clover", 1, Vector2(0.06, 0.3)], ["clover", 1, Vector2(0.94, 0.3)], ["clover", 1, Vector2(0.5, 0.8)], ["clover", 1, Vector2(0.2, 0.8)]])
	var guide := load("res://scripts/ui/guide/guide.gd") as GDScript
	var overlay_script := load("res://scripts/ui/guide/guide_overlay.gd") as GDScript
	var o: Node = overlay_script.call("start", _arena, "bughunt_test", [{"title": "Test", "text": "Test"}])
	guide.set("active", o)
	await _frames(2)
	_check(str(_auto.call("pause_reason")) == "tutorial", "guide lesson on screen pauses (got %s)" % _auto.call("pause_reason"))
	_auto.set("_t", float(_auto.call("interval")))
	await _step(1.0)
	_check(not _flying(), "nothing flies during a lesson")
	o.call("_finish", true)
	await _frames(3)
	_check(str(_auto.call("pause_reason")) == "", "lesson over → timer runs (got %s)" % _auto.call("pause_reason"))
	guide.set("active", null)


func _case_page_hidden() -> void:
	await _reset_field()
	var c := _spawn([["clover", 1, Vector2(0.06, 0.3)], ["clover", 1, Vector2(0.94, 0.3)], ["clover", 1, Vector2(0.5, 0.8)], ["clover", 1, Vector2(0.2, 0.8)]])
	if not _check(await _fire_now(), "pair flies"):
		return
	await _step(0.15)
	var m0 := int(_auto.get("merges_this_round"))
	_hub.call("_notify_arena_page_active", false)
	_check(not _flying() and int(_auto.get("merges_this_round")) == m0 + 1, "page goes inactive → the pair lands at once (P12)")
	_check(int(_auto.get("cancels_this_round")) == 0, "page change cancels nothing")
	_check(_field().size() == 3, "three seeds on the field (one T2 + two T1)")
	for chip in _field():
		_check(not bool(chip.call("is_auto_flying")), "no seed left marked flying")
	_hub.call("_notify_arena_page_active", true)
	_arena.set_process(false)
	await _step(2.2)
	_check(_flying() or int(_auto.get("merges_this_round")) > m0 + 1, "back on the page → the boost runs again")
	await _step(0.7)


func _case_background() -> void:
	await _reset_field()
	_spawn([["clover", 1, Vector2(0.06, 0.3)], ["clover", 1, Vector2(0.94, 0.3)], ["clover", 1, Vector2(0.5, 0.8)], ["clover", 1, Vector2(0.2, 0.8)]])
	if not _check(await _fire_now(), "pair flies"):
		return
	var m_bg := int(_auto.get("merges_this_round"))
	get_root().propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(_flying() and int(_auto.get("cancels_this_round")) == 0, "app paused → the flight is not cancelled (P12)")
	await _step(2.0)
	_check(int(_auto.get("merges_this_round")) == m_bg + 1, "the started flight lands")
	_check(str(_auto.call("pause_reason")) == "background" and not _flying(), "nothing new runs in background")
	get_root().propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	var before := int(_auto.get("merges_this_round"))
	_arena.call("_process", 600.0)
	await _step(1.5)
	var gained := int(_auto.get("merges_this_round")) - before
	_check(gained <= 1, "resumed after a long time: at most one merge, no burst (got %d)" % gained)


func _case_hint_magnet() -> void:
	await _reset_field()
	var owned := bool(_gs.get("merge_hint_owned"))
	_gs.set("merge_hint_owned", true)
	var c := _spawn([
		["clover", 1, Vector2(0.3, 0.3)], ["clover", 1, Vector2(0.42, 0.3)], ["clover", 1, Vector2(0.9, 0.3)],
		["daisy", 1, Vector2(0.1, 0.8)], ["daisy", 1, Vector2(0.9, 0.8)], ["daisy", 1, Vector2(0.5, 0.6)], ["daisy", 1, Vector2(0.5, 0.9)],
	])
	var x: Control = c[0]
	x.call("_begin_drag", Vector2(67, 67))
	var bad := []
	for i in 300:
		_arena.call("_process", DT)
		var hint: Variant = _arena.call("get_merge_hint_target")
		for chip in _arena.get("_chips"):
			if bool(chip.call("is_auto_flying")):
				if chip == hint:
					bad.append("hint target flew")
				if bool(chip.get("magnet_partner")):
					bad.append("magnet partner flew")
				if str(chip.get("type_id")) == "clover":
					bad.append("held group flew")
		if i % 6 == 5:
			await process_frame
	_check(bad.is_empty(), "Merge Hint / Magnet target never flies (%s)" % ", ".join(bad.slice(0, 3)))
	_check(_arena.call("get_merge_hint_target") != null, "Merge Hint shows a target while holding")
	_check(int(_auto.get("merges_this_round")) >= 1, "daisies still auto merge")
	x.call("_end_drag")
	_gs.set("merge_hint_owned", owned)


func _case_camp_exit() -> void:
	await _reset_field()
	_spawn([["clover", 1, Vector2(0.06, 0.3)], ["clover", 1, Vector2(0.94, 0.3)], ["daisy", 1, Vector2(0.5, 0.8)], ["daisy", 1, Vector2(0.2, 0.8)]])
	_auto.call("set_seed", 2)
	if not _check(await _fire_now(), "pair flies"):
		return
	await _step(0.1)
	var m0 := int(_auto.get("merges_this_round"))
	_arena.call("_end_session_to_camp")
	await _frames(3)
	_check(int(_auto.get("merges_this_round")) == m0 + 1 and str(_auto.get("last_finish_reason")) == "camp",
		"Back to Camp mid-flight: the pair lands first (P12)")
	_check(not _flying() and _field().is_empty() and (_arena.get("_chip_data") as Dictionary).is_empty(),
		"field committed to the bag after the landing")
	_check(int(_hub.get("_current_page")) == MetaHubPages.CAMP, "hub went to Camp")
	_hub.call("go_to_page", MetaHubPages.ARENA)
	await _frames(4)
	_arena.set_process(false)


func _case_scene_change() -> void:
	await _reset_field()
	_spawn([["clover", 1, Vector2(0.06, 0.3)], ["clover", 1, Vector2(0.94, 0.3)], ["clover", 1, Vector2(0.5, 0.8)], ["clover", 1, Vector2(0.2, 0.8)]])
	if not _check(await _fire_now(), "pair flies"):
		return
	await _step(0.15)
	change_scene_to_file("res://scenes/camp/merge_arena.tscn")
	await _frames(20)
	_check(current_scene != null and current_scene.has_method("get_auto_merge"), "scene changed mid-flight without trouble")

extends SceneTree

## Build 22 · boost Auto Merge — mehanika u Areni (docs/06-production/build-22/boost-auto-merge.md § 3).
## Tajmer se vrti ručno (`_process(DT)`), pa su vremena tačna i ne zavise od brzine računara.
##   1  sva 4 nivoa: interval 8 / 6 / 4 / 2 s, let ≤ 0,55 s, spoj upisan u Journal; nivo 0 ne radi ništa
##   2  pravilo 1: isključenja (držana grupa, drugi tier, meta Nibbsa, jedenje, sipanje, Magnet partner, T3)
##   3  pravilo 3: Nibbs nikad ne jede sjemenku u letu, ni kad joj stoji na putu; tačka susreta ne uz Nibbsa
##   4  pravilo 5: nema para → čeka pun i spoji čim par dođe; pauze hidden / background / tutorial / popup
##   5  pravilo 6: save usred leta ne zna za let; ★3 spoj je jedan atomski korak pri slijetanju
##   6  pravilo 2 / 4: hvatanje sjemenke u letu ili iste grupe poništi let; novi pokušaj za 1 s
##   7  pravilo 7: combo se ne broji i ne prekida; RET-01 prvi spoj ostaje igračev
##   8  Reduce motion: ravna linija, 0,30 s, bez rasta i bez vrtloga
## Dodir pravim InputEventScreenTouch: arena_auto_merge_touch_smoke.gd.
## Pokretanje: godot --headless --path game -s res://scripts/dev/arena_auto_merge_smoke.gd

const ARENA := "res://scenes/camp/merge_arena.tscn"
const DT := 1.0 / 60.0
const STATE_SLEEPING_NEST := 0
const STATE_HUNTING := 2

var _backup := ""
var _failed := false
var _gs: Node
var _arena: Node
var _auto: Node
var _pest: Node
var _next_id := 9500
var _season := ""
## Preko load(): ime klase u -s skripti vuče GameState / SceneRouter prije autoloada.
var AM: GDScript
var UC: GDScript


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("arena_auto_merge_smoke: %s" % msg)


func _check(ok: bool, msg: String) -> bool:
	if not ok:
		_fail(msg)
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Ručni korak Arene (isti _process kao u igri: Magnet, Nibbs, Auto Merge, combo).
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


func _clear() -> void:
	_arena.call("_clear_field_chips")
	_arena.set("_session_open", false)
	_arena.call("_clear_combo")
	_gs.set("seed_bag", {})
	_pest.call("reset_to_nest")
	_gs.set("reduce_motion", false)
	(_arena.call("get_auto_merge_fx") as Node).call("stop")
	await _frames(2)


## entries: [[type_id, tier, Vector2 udio polja], ...]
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


func _merges() -> int:
	return int(_auto.get("merges_this_round"))


## Napuni tajmer do intervala (bez čekanja) — sljedeći korak bira par.
func _fill_timer() -> void:
	_auto.set("_t", float(_auto.call("interval")))
	_auto.set("_recheck", 0.0)


func _fire_now() -> bool:
	_fill_timer()
	await _step(DT)
	# P13 · pravilo 4b: izabran par prvo nišani AIM_SEC (miruje, može se uhvatiti), pa leti.
	if bool(_auto.call("is_aiming")):
		await _step(float(_auto.get_script().get("AIM_SEC")) + DT)
	return _flying()


func _restore_and_quit() -> void:
	paused = false
	CampSmokeUtil.restore_save(self, _backup)
	_gs.call("load_player_save")
	if _failed:
		print("arena_auto_merge_smoke FAILED")
		quit(1)
		return
	print("arena_auto_merge_smoke OK")
	quit(0)


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = get_root().get_node("GameState")
	AM = load("res://scripts/camp/arena_auto_merge.gd")
	UC = load("res://scripts/visual/ui_camp.gd")
	_season = str(_gs.get("active_season_id"))
	var tut: Variant = _gs.get("tutorial")
	tut.set("merged", true)
	_gs.set("seed_bag", {})
	_set_level(0)
	change_scene_to_file(ARENA)
	await _frames(14)
	_arena = current_scene
	if _arena == null or not _arena.has_method("get_auto_merge"):
		_fail("arena controller has no Auto Merge")
		_restore_and_quit()
		return
	_auto = _arena.call("get_auto_merge")
	_pest = _arena.get_node_or_null("RootVBox/Playfield/MuncherPest")
	if _auto == null or _pest == null:
		_fail("Auto Merge node or Nibbs missing")
		_restore_and_quit()
		return
	# Ručni koraci: Arena ne tiče sama (nema duplog vremena).
	_arena.set_process(false)
	_auto.call("set_seed", 7)
	await _case_levels()
	await _case_level_zero()
	await _case_exclusions()
	await _case_nibbs()
	await _case_no_pair_waits()
	await _case_pauses()
	await _case_save_mid_flight_t3()
	await _case_grab_mid_flight()
	await _case_lost_and_round_end()
	await _case_combo_and_activity()
	await _case_reduce_motion()
	await _clear()
	_restore_and_quit()


# ── 1 nivoi ──────────────────────────────────────────────────────────────────

func _case_levels() -> void:
	var badge: Control = _arena.call("get_auto_merge_badge")
	for level in [1, 2, 3, 4]:
		await _clear()
		_set_level(level)
		var kept: Dictionary = _gs.get("collection_kept_tiers")
		kept.erase("clover")
		var sec: float = UC.auto_merge_interval(level)
		_check(is_equal_approx(float(_auto.call("interval")), sec), "L%d interval %.1f" % [level, sec])
		var chips := _spawn([["clover", 1, Vector2(0.2, 0.25)], ["clover", 1, Vector2(0.8, 0.25)]])
		await _step(sec - 0.12)
		if not _check(not _flying(), "L%d: nothing flies before %.1f s" % [level, sec]):
			continue
		_check(badge.visible, "L%d: badge shows while the timer runs" % level)
		_check(absf(float(_auto.call("progress")) - (sec - 0.12) / sec) < 0.03, "L%d: badge progress follows the timer" % level)
		await _step(0.16)
		# P13 · pravilo 4b: na kraju intervala par prvo nišani (mint prsten, miruje), pa leti.
		if not _check(bool(_auto.call("is_aiming")) and not _flying(), "L%d: pair aims at %.1f s" % [level, sec]):
			continue
		for chip in chips:
			_check(bool(chip.call("is_auto_aimed")), "L%d: both chips show the aim ring" % level)
		await _step(float(AM.AIM_SEC))
		if not _check(_flying(), "L%d: pair flies %.2f s after the aim" % [level, float(AM.AIM_SEC)]):
			continue
		for chip in chips:
			_check(bool(chip.call("is_auto_flying")), "L%d: both chips marked flying" % level)
		var fly_sec: float = float(_auto.get("_fly_sec"))
		_check(fly_sec >= AM.FLY_MIN_SEC - 0.001 and fly_sec <= AM.FLY_MAX_SEC + 0.001,
			"L%d: flight %.2f s within 0.32–0.55" % [level, fly_sec])
		await _step(AM.FLY_MAX_SEC + 0.05)
		_check(not _flying(), "L%d: flight landed" % level)
		_check(_merges() == 1, "L%d: one merge, got %d" % [level, _merges()])
		for chip in _field():
			_check(not (str(chip.get("type_id")) == "clover" and int(chip.get("tier")) == 1),
				"L%d: no clover T1 left" % level)
		_check(int(kept.get("clover", 0)) >= 2, "L%d: Journal records clover ★2" % level)
		_check(float(_auto.call("progress")) < 0.1, "L%d: timer restarts after the merge" % level)


func _case_level_zero() -> void:
	await _clear()
	_set_level(0)
	_spawn([["clover", 1, Vector2(0.2, 0.25)], ["clover", 1, Vector2(0.8, 0.25)]])
	await _step(10.0)
	_check(not _flying() and _merges() == 0, "L0: no auto merge")
	_check(str(_auto.call("pause_reason")) == "off", "L0: pause reason off")
	var badge: Control = _arena.call("get_auto_merge_badge")
	_check(not badge.visible, "L0: badge hidden")


# ── 2 isključenja (pravilo 1) ────────────────────────────────────────────────

func _case_exclusions() -> void:
	await _clear()
	_set_level(4)
	var c := _spawn([
		["clover", 1, Vector2(0.15, 0.2)], ["clover", 1, Vector2(0.85, 0.2)], ["clover", 1, Vector2(0.5, 0.45)],
		["daisy", 1, Vector2(0.2, 0.55)], ["daisy", 1, Vector2(0.8, 0.55)],
	])
	# 1a: igrač drži clover → nijedan clover ne leti, daisy par smije.
	c[0].call("_begin_drag", Vector2(67, 67))
	var pair: Dictionary = _auto.call("pick_pair")
	_check(not pair.is_empty() and str(pair["a"].get("type_id")) == "daisy", "1a: held group is skipped, daisy pair picked")
	_check(not bool(_arena.call("auto_merge_eligible", c[0])), "1a: held chip never eligible")
	await _fire_now()
	for chip in [c[0], c[1], c[2]]:
		_check(not bool(chip.call("is_auto_flying")), "1a: no clover flies while one is held")
	_check(bool(c[0].call("is_dragging")), "1a: held chip stays in the finger")
	await _step(0.6)
	c[0].call("set_center", _pt(Vector2(0.15, 0.2)))
	c[0].call("_end_drag")
	await _frames(2)
	_check(_merges() == 1, "1a: the daisy pair merged while clover was held")
	# 1c: drugi tier iste vrste nije par.
	await _clear()
	var d := _spawn([["clover", 1, Vector2(0.2, 0.25)], ["clover", 2, Vector2(0.8, 0.25)]])
	_check((_auto.call("pick_pair") as Dictionary).is_empty(), "1c: T1 + T2 is not a pair")
	# 1b: ★3 nikad (spoj ★3 + ★3 ne postoji).
	d[1].set("tier", int(_gs.get("MAX_MERGE_TIER")))
	_check(not bool(_arena.call("auto_merge_eligible", d[1])), "1b: ★3 never eligible")
	d[1].set("tier", 2)
	# 1d / 1e / 1f / 1g: meta Nibbsa, jedenje, sipanje, Magnet partner.
	await _clear()
	var e := _spawn([["clover", 1, Vector2(0.2, 0.25)], ["clover", 1, Vector2(0.8, 0.25)]])
	_pest.set("_target_chip", e[0])
	_check(not bool(_arena.call("auto_merge_eligible", e[0])), "1d: Nibbs target not eligible")
	_check((_auto.call("pick_pair") as Dictionary).is_empty(), "1d: pair with Nibbs target is skipped")
	_pest.set("_target_chip", null)
	e[0].set("_being_eaten", true)
	_check(not bool(_arena.call("auto_merge_eligible", e[0])), "1e: chip being eaten not eligible")
	e[0].set("_being_eaten", false)
	e[1].set("_pouring", true)
	_check(not bool(_arena.call("auto_merge_eligible", e[1])), "1f: chip still pouring in not eligible")
	e[1].set("_pouring", false)
	e[1].set("magnet_partner", true)
	_check(not bool(_arena.call("auto_merge_eligible", e[1])), "1g: Magnet partner not eligible")
	e[1].set("magnet_partner", false)
	_check(not (_auto.call("pick_pair") as Dictionary).is_empty(), "1: plain pair is eligible again")


# ── 3 Nibbs (pravilo 3) ──────────────────────────────────────────────────────

func _case_nibbs() -> void:
	await _clear()
	_set_level(4)
	var c := _spawn([
		["clover", 1, Vector2(0.15, 0.2)], ["clover", 1, Vector2(0.85, 0.2)], ["daisy", 1, Vector2(0.5, 0.6)],
	])
	# Tačka susreta uz budnog Nibbsa: par se preskače.
	var mid: Vector2 = (c[0].call("get_center") + c[1].call("get_center")) * 0.5
	_pest.set("_state", STATE_HUNTING)
	_pest.set("_pest_center", mid + Vector2(0, 40))
	_check((_auto.call("pick_pair") as Dictionary).is_empty(), "3: no meet point next to awake Nibbs")
	_pest.set("_state", STATE_SLEEPING_NEST)
	_check(not (_auto.call("pick_pair") as Dictionary).is_empty(), "3: sleeping Nibbs does not block")
	# Nibbs lovi daisy, pa stane na put clovera u letu: ne smije ga pojesti.
	_pest.set("_state", STATE_HUNTING)
	_pest.set("_pest_center", _pt(Vector2(0.5, 0.75)))
	_pest.set("_target_chip", c[2])
	if not _check(await _fire_now(), "3: pair flies with Nibbs hunting elsewhere"):
		return
	var flying: Array = _auto.call("flight_chips")
	var a: Node = flying[0]
	var b: Node = flying[1]
	for _i in 40:
		if not _flying():
			break
		_pest.set("_pest_center", a.call("get_center"))
		_pest.set("_target_reeval", 0.0)
		var edible: Array = _arena.call("_get_edible_chips_for_pest")
		_check(not edible.has(a) and not edible.has(b), "3: flying chips are not edible")
		var target: Variant = _pest.call("get_target_chip")
		_check(target != a and target != b, "3: Nibbs never targets a flying chip")
		_check(not bool(a.call("is_being_eaten")) and not bool(b.call("is_being_eaten")), "3: flying chip never eaten")
		await _step(DT)
	_check(_merges() == 1, "3: the pair landed and merged with Nibbs on its path")
	_pest.call("reset_to_nest")


# ── 4 nema para / pauze (pravilo 5) ──────────────────────────────────────────

func _case_no_pair_waits() -> void:
	await _clear()
	_set_level(2)
	_spawn([["clover", 1, Vector2(0.2, 0.25)], ["daisy", 1, Vector2(0.8, 0.25)]])
	await _step(8.0)
	_check(not _flying(), "5: no pair → nothing flies")
	_check(bool(_auto.call("is_ready")), "5: timer waits full")
	var badge: Control = _arena.call("get_auto_merge_badge")
	_check(is_equal_approx(float(badge.call("get_progress")), 1.0), "5: badge full while waiting")
	_check(not bool(badge.call("is_paused_look")), "5: waiting is not the paused look")
	# Par stiže (npr. sipanje): izbor odmah (najkasnije za RECHECK_SEC), pa nišan AIM_SEC i let.
	_arena.call("_spawn_poured_chips", [{"chip_id": 9990, "type_id": "clover", "tier": 1}])
	await _step(AM.RECHECK_SEC + AM.AIM_SEC + 2.0 * DT)
	_check(_flying(), "5: pair that arrives merges right away")
	await _step(0.6)


func _case_pauses() -> void:
	await _clear()
	_set_level(4)
	# 6 clovera: tri leta (hidden, pozadina, popup) bez sipanja.
	_spawn([
		["clover", 1, Vector2(0.15, 0.2)], ["clover", 1, Vector2(0.85, 0.2)], ["clover", 1, Vector2(0.15, 0.5)],
		["clover", 1, Vector2(0.85, 0.5)], ["clover", 1, Vector2(0.3, 0.75)], ["clover", 1, Vector2(0.7, 0.75)],
	])
	var badge: Control = _arena.call("get_auto_merge_badge")
	# hidden (P12): stranica se ugasi usred leta → par sleti odmah (spoj), ne poništava se.
	if not _check(await _fire_now(), "5: flight for the hidden test"):
		return
	var pair: Array = _auto.call("flight_chips")
	var m_hidden := _merges()
	_arena.call("set_arena_page_active", false)
	_check(not _flying() and _merges() == m_hidden + 1, "5: hidden page lands the flight at once (P12)")
	_check(int(_auto.get("cancels_this_round")) == 0, "5: hidden page never cancels (P12)")
	_check(str(_auto.get("last_finish_reason")) == "hidden", "5: finish reason hidden")
	_check(str(_auto.call("pause_reason")) == "hidden", "5: pause reason hidden")
	var survivors := 0
	for chip in pair:
		if is_instance_valid(chip) and (_arena.get("_chips") as Array).has(chip):
			survivors += 1
			_check(int(chip.get("tier")) == 2 and not bool(chip.call("is_auto_flying")), "5: hidden landing made a T2")
			var data: Dictionary = (_arena.get("_chip_data") as Dictionary).get(int(chip.get("chip_id")), {})
			_check(int(data.get("tier", 0)) == 2, "5: chip data has the T2 after the landing")
			_check((data.get("pos", Vector2.ZERO) as Vector2).distance_to(chip.call("get_center")) < 0.5,
				"5: chip data position matches the landed chip")
	_check(survivors == 1, "5: one chip of the pair remains (the merge)")
	var t_hidden := float(_auto.get("_t"))
	await _step(3.0)
	_check(is_equal_approx(float(_auto.get("_t")), t_hidden), "5: timer frozen while hidden")
	_arena.call("set_arena_page_active", true)
	_arena.set_process(false)
	await _step(float(_auto.call("interval")) + 0.1)
	_check(_flying(), "5: flight again after the page returns")
	# background (P12): Android pauza ne poništava let — par sleti, novi let ne kreće.
	var m_bg := _merges()
	_auto.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(_flying() and int(_auto.get("cancels_this_round")) == 0, "5: background does not cancel the flight (P12)")
	_check(str(_auto.call("pause_reason")) == "background", "5: pause reason background")
	await _step(0.7)
	_check(not _flying() and _merges() == m_bg + 1, "5: flight started before the pause lands")
	var t_bg := float(_auto.get("_t"))
	await _step(2.0)
	_check(is_equal_approx(float(_auto.get("_t")), t_bg) and not _flying(), "5: timer frozen in background")
	_check(bool(badge.call("is_paused_look")), "5: badge dims while paused")
	_auto.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_check(str(_auto.call("pause_reason")).is_empty(), "5: resumed")
	# tutorial: prvi spoj je uvijek igračev.
	_auto.set("_t", 0.5)
	var tut: Variant = _gs.get("tutorial")
	tut.set("merged", false)
	_check(str(_auto.call("pause_reason")) == "tutorial", "5: pause reason tutorial before the first merge")
	await _step(3.0)
	_check(is_equal_approx(float(_auto.get("_t")), 0.5) and not _flying(), "5: timer frozen in the tutorial")
	tut.set("merged", true)
	# popup: novi let ne kreće, ali let koji je već krenuo se završi.
	_arena.call("_show_need_more_seeds_overlay")
	await _frames(2)
	_check(str(_auto.call("pause_reason")) == "popup", "5: pause reason popup")
	var t_pop := float(_auto.get("_t"))
	await _step(1.0)
	_check(is_equal_approx(float(_auto.get("_t")), t_pop) and not _flying(), "5: timer frozen under a popup")
	_arena.call("_hide_need_more_overlay")
	await _frames(2)
	_check(str(_auto.call("pause_reason")).is_empty(), "5: popup closed")
	if _check(await _fire_now(), "5: flight before the popup opens"):
		_arena.call("_show_need_more_seeds_overlay")
		await _frames(1)
		await _step(0.6)
		_check(_merges() >= 1 and not _flying(), "5: flight already started finishes under a popup")
		_arena.call("_hide_need_more_overlay")
	# no_round: polje prazno.
	await _clear()
	await _step(DT)
	_check(str(_auto.call("pause_reason")) == "no_round", "5: pause reason no_round on an empty field")
	_check(not badge.visible, "5: badge hidden without a round")


# ── 5 save usred leta, ★3 (pravilo 6) ────────────────────────────────────────

func _case_save_mid_flight_t3() -> void:
	await _clear()
	_set_level(4)
	var stash: Dictionary = _gs.get("garden_crystal_stash")
	var before := int(stash.get("clover", 0))
	# Build 22 P6: ★3 nagrada u Journalu — kreni od „nije pokupljena“ i bez ★3 djeteline u Journalu.
	var claimed: Dictionary = _gs.get("journal_t3_claimed")
	claimed.erase("clover")
	var kept_tiers: Dictionary = _gs.get("collection_kept_tiers")
	if int(kept_tiers.get("clover", 0)) >= 3:
		kept_tiers["clover"] = 2
	_spawn([["clover", 2, Vector2(0.2, 0.25)], ["clover", 2, Vector2(0.8, 0.25)]])
	# Poslije _spawn: nova runda nuluje brojač (ranije je slučaj zavisio od toga da prethodni nije dao ★3).
	var t3_before := int(_arena.get("_session_t3_count"))
	var save_before: Dictionary = JSON.parse_string(_gs.call("_build_save_text"))
	if not _check(await _fire_now(), "6: ★2 pair flies"):
		return
	await _step(0.12)
	_check(_flying(), "6: still in flight")
	var save_mid: Dictionary = JSON.parse_string(_gs.call("_build_save_text"))
	_check(int((save_mid.get("garden_crystal_stash", {}) as Dictionary).get("clover", 0)) == before,
		"6: save mid-flight has no new ★3")
	_check(str(save_mid.get("collection_kept_tiers", {})) == str(save_before.get("collection_kept_tiers", {})),
		"6: save mid-flight has the same Journal")
	_check((_arena.get("_chip_data") as Dictionary).size() == 2, "6: both chips still in chip data mid-flight")
	_check(not bool(_gs.call("is_journal_t3_claimable", "clover")), "6: no Journal ★3 reward mid-flight")
	await _step(0.6)
	_check(not _flying() and _merges() == 1, "6: ★3 landed")
	_check(int(stash.get("clover", 0)) == before + 1, "6: ★3 goes to the stash once")
	var save_after: Dictionary = JSON.parse_string(_gs.call("_build_save_text"))
	_check(int((save_after.get("garden_crystal_stash", {}) as Dictionary).get("clover", 0)) == before + 1,
		"6: save after landing has the ★3")
	_check(int(_arena.get("_session_t3_count")) == t3_before + 1, "6: round counts the ★3 bloom")
	# P6: auto ★3 otključa Journal nagradu kao ručni ★3 — i samo jednom po vrsti (nema farmanja).
	_check(bool(_gs.call("is_journal_t3_claimable", "clover")), "6: auto ★3 unlocks the Journal ★3 reward")
	_check(int(_gs.call("claim_journal_t3", "clover")) > 0, "6: Journal ★3 reward can be claimed")
	_check(int(_gs.call("claim_journal_t3", "clover")) == 0, "6: Journal ★3 reward only once per type")
	for chip in _field():
		_check(str(chip.get("type_id")) != "clover", "6: both ★2 chips are gone")


# ── 6 hvatanje u letu (pravilo 2 / 4, build 22 P12) ─────────────────────────

func _case_grab_mid_flight() -> void:
	await _clear()
	_set_level(4)
	# 4 clovera: s 2 bi pravilo „vakuum" (vrsta bez šanse za ★3) poslije puštanja usisalo oba u vreću.
	_spawn([
		["clover", 1, Vector2(0.15, 0.2)], ["clover", 1, Vector2(0.85, 0.2)],
		["clover", 1, Vector2(0.2, 0.55)], ["clover", 1, Vector2(0.8, 0.55)],
	])
	if not _check(await _fire_now(), "2: flight for the grab test"):
		return
	await _step(0.1)
	var flying: Array = _auto.call("flight_chips")
	var a: Node = flying[0]
	var b: Node = flying[1]
	# P12: dodir na sjemenku u letu je progutan — nema hvatanja, let ide dalje.
	var press := InputEventScreenTouch.new()
	press.pressed = true
	press.position = Vector2(67, 67)
	a.call("_gui_input", press)
	_check(_flying() and not bool(a.call("is_dragging")), "2: a flying seed cannot be grabbed (P12)")
	_check(bool(a.call("is_auto_flying")) and bool(b.call("is_auto_flying")), "2: both stay in the flight")
	var m0 := _merges()
	await _step(0.6)
	_check(not _flying() and _merges() == m0 + 1, "2: the flight lands and merges")
	_check(int(_auto.get("cancels_this_round")) == 0, "2: nothing cancelled the flight")
	# Treća sjemenka iste grupe uhvaćena usred leta para → let se ipak završi (P12).
	await _clear()
	var c := _spawn([
		["clover", 1, Vector2(0.15, 0.2)], ["clover", 1, Vector2(0.85, 0.2)],
		["clover", 1, Vector2(0.5, 0.55)], ["clover", 1, Vector2(0.5, 0.8)],
	])
	_auto.call("set_seed", 3)
	if not _check(await _fire_now(), "2: flight for the held-group test"):
		return
	var pair: Array = _auto.call("flight_chips")
	var third: Node = null
	for chip in c:
		if not pair.has(chip):
			third = chip
			break
	third.call("_begin_drag", Vector2(67, 67))
	_check(_flying(), "2: same-group grab no longer cancels (P12)")
	var m1 := _merges()
	await _step(0.6)
	_check(not _flying() and _merges() == m1 + 1, "2: pair lands while the player holds the same group")
	_check(bool(third.call("is_dragging")), "4: held chip stays in the finger")
	# Dok igrač drži sjemenku, njena grupa ne kreće u NOVI let (pravilo 1h ostaje).
	await _step(2.5)
	_check(not _flying() and _merges() == m1 + 1, "4: held chip's group never starts a new flight")
	third.call("_end_drag")
	await _frames(2)


func _case_lost_and_round_end() -> void:
	await _clear()
	_set_level(4)
	_spawn([["clover", 1, Vector2(0.15, 0.2)], ["clover", 1, Vector2(0.85, 0.2)], ["daisy", 1, Vector2(0.5, 0.55)]])
	if not _check(await _fire_now(), "6: flight for the lost-chip test"):
		return
	var flying: Array = _auto.call("flight_chips")
	var b: Node = flying[1]
	_arena.call("_remove_chip", flying[0])
	_check(not _flying() and str(_auto.get("last_cancel_reason")) == "lost", "6: chip removed mid-flight cancels")
	_check((_arena.get("_chips") as Array).has(b) and int(b.get("tier")) == 1, "6: partner stays a T1 on the field")
	await _clear()
	_spawn([["clover", 1, Vector2(0.15, 0.2)], ["clover", 1, Vector2(0.85, 0.2)]])
	if not _check(await _fire_now(), "6: flight for the round-end test"):
		return
	# P12: kraj runde / odlazak u Camp ne poništava let — `finish_now` ga spusti odmah (spoj).
	# Pravi „Back to Camp" kroz hub: arena_auto_merge_hub_smoke.
	var m_now := _merges()
	_auto.call("finish_now", "camp")
	_check(not _flying() and _merges() == m_now + 1 and int(_auto.get("cancels_this_round")) == 0,
		"6: finish_now lands the flight at once (P12)")


# ── 7 combo i statistika (pravilo 7) ─────────────────────────────────────────

func _case_combo_and_activity() -> void:
	await _clear()
	_set_level(4)
	var activity: Variant = _gs.get("activity")
	var first_before := int(activity.get("first_merge_sec"))
	activity.set("first_merge_sec", -1)
	_spawn([["clover", 1, Vector2(0.15, 0.2)], ["clover", 1, Vector2(0.85, 0.2)]])
	_arena.call("register_arena_combo_merge")
	_arena.call("register_arena_combo_merge")
	_check(int(_arena.call("get_combo_count")) == 2, "7: combo 2 set up")
	if _check(await _fire_now(), "7: flight for the combo test"):
		await _step(0.6)
		_check(_merges() == 1, "7: auto merge landed")
		_check(int(_arena.call("get_combo_count")) == 2, "7: auto merge neither counts nor breaks the combo")
	_check(int(activity.get("first_merge_sec")) == -1, "7: RET-01 first merge stays the player's")
	activity.set("first_merge_sec", first_before)


# ── 8 Reduce motion ──────────────────────────────────────────────────────────

func _case_reduce_motion() -> void:
	await _clear()
	_set_level(4)
	_gs.set("reduce_motion", true)
	_spawn([["clover", 1, Vector2(0.1, 0.2)], ["clover", 1, Vector2(0.9, 0.2)]])
	if not _check(await _fire_now(), "RM: flight"):
		return
	_check(is_equal_approx(float(_auto.get("_fly_sec")), AM.FLY_CALM_SEC), "RM: fixed 0.30 s flight")
	_check(is_zero_approx(float(_auto.get("_arc"))), "RM: straight line")
	var flying: Array = _auto.call("flight_chips")
	await _step(0.12)
	for chip in flying:
		_check((chip.get("scale") as Vector2).is_equal_approx(Vector2.ONE), "RM: no grow in flight")
	var fx: Node = _arena.call("get_auto_merge_fx")
	var plays := int(fx.get("play_count"))
	await _step(0.3)
	_check(_merges() == 1, "RM: merged")
	_check(int(fx.get("play_count")) == plays and not bool(fx.call("is_playing")), "RM: no swirl")
	# Bez Reduce motion vrtlog se vidi.
	await _clear()
	_spawn([["clover", 1, Vector2(0.1, 0.2)], ["clover", 1, Vector2(0.9, 0.2)]])
	if _check(await _fire_now(), "FX: flight"):
		_check(float(_auto.get("_arc")) > 1.0, "FX: S-arc on")
		await _step(0.6)
		_check(int(fx.get("play_count")) == plays + 1 and bool(fx.call("is_playing")), "FX: swirl plays on landing")

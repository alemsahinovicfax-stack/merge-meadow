extends SceneTree

## Build 24 · § 12.5 (D7) — Pip drži najbolji plijen. Pravi hub, pravo polje, pravi tap (push_input),
## sat ubrzan (Engine.time_scale):
##  1. plijen ode u vreću (deposit) → na Home polju Pip drži najrjeđe sjeme (sjeme se vidi u šapama,
##     Pip stoji, nema interakcija § 8.5), pa ga posle 20 s spremi;
##  2. polje van ekrana (stranica Camp) → vrijeme ne teče; nazad na Home → drži dalje;
##  3. berba usred držanja radi kao prije (Pip ode do cvijeta), pa nastavi držati;
##  3b. Ormar usred držanja (apply klip, review N-18): poslije klipa Pip opet drži nalaz — stanje
##     polja „drži" i šape se uvijek slažu (nikad praznih šapa);
##  4. tap na Pipa → oblačić „Best find: … ×N", sjeme spremljeno, uobičajena tap reakcija;
##  5. G4 poklon ima prednost: dok Pip drži poklon, nalaz čeka; poklon usred držanja ga prekine —
##     prvo zamjenom (pip_gift_check), pa pravim G4 iz GameState (daily_gift, claim_pip_gift);
##  6. Reduce motion: drži isto (statično), spremi bez animacije; plijen bez sjemena → ništa;
##  7. tekst oblačića staje na ekran za svaku vrstu sjemena (×99).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const PipBestFind := preload("res://scripts/ui/pip_best_find.gd")
const ST_TAP := 4
const ST_HOLD := 7
const TS := 4.0
const SID := "country_bloom"

var _backup := ""
var _failed := false
var _gs: Node
var _hub: Node
var _stage: Node
var _field: Control
var _pip: Control
var _rare := ""
var _common := ""


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("field_pip_holds_loot_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Stvarne sekunde (sat igre ide TS puta brže).
func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _wait_until(cond: Callable, timeout: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		if cond.call():
			return true
		await process_frame
	return bool(cond.call())


func _tap(pos: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = pos
		ev.global_position = pos
		root.push_input(ev, true)
		await _frames(2)


## 5b — isto s pravim G4 (integracija ima daily-streak): poklon nije uzet danas → Pip ga drži,
## nalaz čeka; GameState.claim_pip_gift() → Pip drži nalaz; nov poklon usred držanja ga prekine.
func _real_gift_first() -> void:
	var dg: Object = _gs.get("daily_gift")
	var today := str(_gs.call("today_key"))
	dg.set("pip_day", "")
	if str(_gs.call("pip_gift_kind")).is_empty():
		_fail("real G4: gift should be pending once pip_day is not today")
		return
	_deposit({_rare: 1})
	await _wait(1.5)
	if _state() == ST_HOLD:
		_fail("real G4: Pip holds the gift → no find")
	if (_gs.get("pip_best_find") as Dictionary).is_empty():
		_fail("real G4: find should wait while the gift is held")
	if (_gs.call("claim_pip_gift") as Dictionary).is_empty():
		_fail("real G4: claim_pip_gift should hand over the gift")
	if not await _wait_until(_holding, 3.0):
		_fail("real G4: gift taken → Pip should hold the find (state %d)" % _state())
	dg.set("pip_day", "")
	if not await _wait_until(func() -> bool: return _state() != ST_HOLD, 2.0):
		_fail("real G4: a gift mid-hold should end the hold")
	dg.set("pip_day", today)
	_gs.set("pip_best_find", {})
	await _wait(0.5)


func _state() -> int:
	return int(_field.get("_pip_state"))


## Sat polja (fizički frejmovi × time_scale) — pod opterećenjem kasni za stvarnim vremenom.
func _clock() -> float:
	return float(_field.call("pip_life").get("clock"))


## Tap; pod opterećenjem (paralelni testovi) pritisak duži od TAP_MS je „dugi pritisak" — ponovi jednom.
func _tap_retry(pos: Vector2, done: Callable) -> void:
	var t0 := Time.get_ticks_msec()
	await _tap(pos)
	if not done.call() and Time.get_ticks_msec() - t0 > 600:
		print("  tap took %d ms (machine busy) — tapping again" % (Time.get_ticks_msec() - t0))
		await _tap(pos)


func _held() -> String:
	return str(_pip.call("held_seed_type"))


func _holding() -> bool:
	return _state() == ST_HOLD and not _held().is_empty()


## Tačka na Pipu koja nije cvijet spreman za berbu (tap na cvijet ima prednost).
func _pip_point() -> Vector2:
	var r := _pip.get_global_rect()
	var c: Dictionary = _field.get_script().get_script_constant_map()
	var body := r.grow_individual(-r.size.x * float(c["PIP_HIT_SIDE"]), -r.size.y * float(c["PIP_HIT_TOP"]), -r.size.x * float(c["PIP_HIT_SIDE"]), 0.0)
	for fy in [0.55, 0.4, 0.7, 0.25, 0.85]:
		for fx in [0.5, 0.35, 0.65, 0.2, 0.8]:
			var p := body.position + body.size * Vector2(fx, fy)
			var hit: Variant = _field.call("_spot_at", p)
			if hit == null or not (hit is SeasonFieldFlower) or not (hit as SeasonFieldFlower).is_ready_to_pick():
				return p
	return Vector2(-1, -1)


## Plijen kao poslije runa: vreća → deposit (kao „To Camp" / Retry).
func _deposit(bag: Dictionary) -> void:
	_gs.set("last_seed_bag", bag.duplicate())
	_gs.call("deposit_loot_to_camp")


func _pick_types() -> void:
	var low := 99
	var high := -1
	for t in SeedCatalog.types_for_season(SID):
		var r := SeedCatalog.rarity(t)
		if r < low:
			low = r
			_common = t
		if r > high:
			high = r
			_rare = t


func _run() -> void:
	_gs = root.get_node("GameState")
	await process_frame
	_gs.set("tutorial_complete", true)
	# Pipov poklon (G4) danas uzet: dok Pip drži poklon, nalaz čeka (korak 5 to provjerava
	# pip_gift_check-om). Bez ovoga test zavisi od savea — na čistom saveu poklon čeka (#145).
	(_gs.get("daily_gift") as Object).set("pip_day", str(_gs.call("today_key")))
	(_gs.get("daily_gift") as Object).set("last_seen_day", str(_gs.call("today_key")))
	(_gs.get("daily_gift") as Object).set("comeback_days", 0)
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", SID)
	var harvest = _gs.get("field_harvest")
	harvest.reset()
	harvest.seed_roll = func() -> float: return 1.0
	var grown: Dictionary = _gs.get("crystal_stash_domain").grown
	grown.clear()
	var def = _gs.call("get_season_def", SID)
	for t in def.seed_type_ids:
		grown[str(t)] = 1
	_pick_types()
	if _rare.is_empty() or _common.is_empty() or SeedCatalog.rarity(_rare) <= SeedCatalog.rarity(_common):
		_fail("country_bloom needs two rarities (%s / %s)" % [_common, _rare])
		_done()
		return
	_deposit({_common: 9, _rare: 2})
	var pending: Dictionary = _gs.get("pip_best_find")
	if str(pending.get("type_id", "")) != _rare or int(pending.get("count", 0)) != 2:
		_fail("deposit should remember the rarest seed: %s" % str(pending))
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(2.5)
	_hub = current_scene
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_stage = host.get_node("Page_%d" % MetaHubPages.MAIN).get_node("%SeasonStage")
	_stage.call("close_season_field", false)
	await _frames(3)
	if not bool(_stage.call("open_season_field", SID, false)):
		_fail("field did not open")
		_done()
		return
	_field = _stage.get_node("%SeasonField")
	_pip = _field.get("meadow_pip") as Control
	Engine.time_scale = TS

	# 1 — drži najrjeđe sjeme, stoji, pa ga spremi poslije 20 s
	if not await _wait_until(_holding, 3.0):
		_fail("after the run Pip should hold the best find (state %d, held '%s')" % [_state(), _held()])
	if _held() != _rare:
		_fail("held %s, want the rarest %s" % [_held(), _rare])
	if not (_gs.get("pip_best_find") as Dictionary).is_empty():
		_fail("the field should take the find from GameState")
	var seed_node: Node2D = _pip.call("held_seed_node")
	var pr := _pip.get_global_rect()
	if seed_node == null or not seed_node.is_visible_in_tree() or not pr.has_point(seed_node.get_global_transform().origin):
		_fail("seed should be drawn in Pip's paws (inside %s)" % pr)
	var feet0: Vector2 = _field.call("pip_feet")
	var plays0 := int(_field.call("pip_life_plays"))
	var moved := 0.0
	var t0 := Time.get_ticks_msec()
	var c0 := _clock()
	while _state() == ST_HOLD and Time.get_ticks_msec() - t0 < 30000:
		moved = maxf(moved, (_field.call("pip_feet") as Vector2).distance_to(feet0))
		await process_frame
	var held_s := _clock() - c0
	print("  hold lasted ~%.1f s of game time" % held_s)
	if _state() == ST_HOLD:
		_fail("hold should end after 20 s")
	elif held_s < 19.0 or held_s > 21.5:
		_fail("hold should last 20 s of field time, got %.1f s" % held_s)
	if not _held().is_empty():
		_fail("seed should be put away at the end")
	if int(_field.call("pip_life_plays")) != plays0:
		_fail("no § 8.5 interaction while Pip holds the find")
	if moved > 0.5:
		_fail("Pip should stand while holding (moved %.1f px)" % moved)

	# 2 — van ekrana vrijeme ne teče
	_deposit({_common: 3})
	if not await _wait_until(_holding, 3.0):
		_fail("new find: Pip should hold %s" % _common)
	await _wait(1.0)
	var left_a := float(_field.call("pip_find_left"))
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _wait(2.5)
	var left_b := float(_field.call("pip_find_left"))
	if absf(left_b - left_a) > 1.0:
		_fail("off screen the hold clock should stop (%.1f → %.1f)" % [left_a, left_b])
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	if not await _wait_until(_holding, 4.0):
		_fail("back on Home Pip should hold again (state %d)" % _state())
	elif _held() != _common:
		_fail("back on Home: held %s, want %s" % [_held(), _common])

	# 3 — berba usred držanja radi kao prije, pa Pip opet drži
	var ready: SeasonFieldFlower = null
	for c in _field.get_children():
		if c is SeasonFieldFlower and (c as SeasonFieldFlower).is_ready_to_pick():
			ready = c
			break
	if ready == null:
		print("  (no ready flower — harvest step skipped)")
	else:
		var r := ready.get_global_rect()
		await _tap_retry(r.get_center(), func() -> bool: return not is_instance_valid(ready) or not ready.is_ready_to_pick())
		if is_instance_valid(ready) and ready.is_ready_to_pick():
			_fail("harvest during the hold should pick the flower")
		if _state() == ST_HOLD:
			_fail("harvest: Pip should go to the picked flower (state %d)" % _state())
		if not await _wait_until(_holding, 25.0 / TS + 4.0):
			_fail("after the visit Pip should hold the find again (state %d)" % _state())

	# 3b — N-18: Ormar (apply klip) usred držanja. Poslije klipa: stanje polja i šape se slažu, a
	# ostatak nalaza Pip opet drži.
	if not _holding():
		_deposit({_common: 3})
		await _wait_until(_holding, 3.0)
	if not _holding():
		_fail("apply: Pip should hold a find first (state %d)" % _state())
	elif not bool(_field.call("play_apply_moment")):
		_fail("apply: the field should play the Wardrobe clip")
	else:
		if not await _wait_until(func() -> bool: return not bool(_pip.call("is_apply_playing")), 5.0):
			_fail("apply: the clip should end")
		await _frames(3)
		if (_state() == ST_HOLD) == _held().is_empty():
			_fail("apply: field state %d but paws hold '%s'" % [_state(), _held()])
		elif _state() != ST_HOLD and float(_field.call("pip_find_left")) > 0.0:
			_fail("apply: Pip should hold the rest of the find (%.1f s left)" % float(_field.call("pip_find_left")))
		elif _held() != _common and _state() == ST_HOLD:
			_fail("apply: held %s, want %s" % [_held(), _common])

	# 4 — tap: oblačić, sjeme spremljeno, tap reakcija
	if not _holding():
		_deposit({_common: 3})
		await _wait_until(_holding, 3.0)
	var p := _pip_point()
	if p.x < 0.0:
		_fail("no tappable point on Pip")
	else:
		var step0 := int(_field.call("pip_tap_step"))
		await _tap_retry(p, func() -> bool: return _state() != ST_HOLD)
		var want := PipBestFind.bubble_text({"type_id": _common, "count": 3}, Callable(_gs, "get_seed_display_name"))
		if str(_field.call("get_bubble_text")) != want:
			_fail("tap: bubble '%s', want '%s'" % [_field.call("get_bubble_text"), want])
		if not _held().is_empty() or _state() == ST_HOLD:
			_fail("tap: seed put away at once")
		if int(_field.call("pip_tap_step")) == step0 and _state() != ST_TAP:
			_fail("tap: usual reaction should play (step %d, state %d)" % [int(_field.call("pip_tap_step")), _state()])
		await _wait(2.0)
		if _state() == ST_HOLD:
			_fail("tap ends the hold for good")

	# 5 — G4 poklon ima prednost
	var gift := [true]
	_field.set("pip_gift_check", func() -> bool: return gift[0])
	_deposit({_rare: 1})
	await _wait(1.5)
	if _state() == ST_HOLD:
		_fail("Pip holds the G4 gift → no find")
	if (_gs.get("pip_best_find") as Dictionary).is_empty():
		_fail("find should wait while the gift is held")
	gift[0] = false
	if not await _wait_until(_holding, 3.0):
		_fail("gift taken → Pip should hold the find")
	gift[0] = true
	if not await _wait_until(func() -> bool: return _state() != ST_HOLD, 2.0):
		_fail("a gift mid-hold should end the hold")
	gift[0] = false
	_field.set("pip_gift_check", Callable())
	await _real_gift_first()

	# 6 — Reduce motion: drži statično, spremi bez animacije; plijen bez sjemena → ništa
	_gs.set("reduce_motion", true)
	_field.call("_restart_wander")
	await _wait(0.5)
	_deposit({_rare: 4})
	if not await _wait_until(_holding, 3.0):
		_fail("RM: Pip should hold the find too (state %d)" % _state())
	var feet_rm: Vector2 = _field.call("pip_feet")
	await _wait(1.5)
	if (_field.call("pip_feet") as Vector2).distance_to(feet_rm) > 0.5:
		_fail("RM: Pip should not move while holding")
	p = _pip_point()
	if p.x >= 0.0:
		await _tap_retry(p, func() -> bool: return _state() != ST_HOLD)
		var sn: Node2D = _pip.call("held_seed_node")
		if sn != null and sn.visible:
			_fail("RM: seed put away without animation")
	_gs.set("reduce_motion", false)
	_deposit({})
	if not (_gs.get("pip_best_find") as Dictionary).is_empty():
		_fail("loot without seeds → nothing to hold")

	# 7 — oblačić staje na ekran za svaku vrstu (×99)
	# Konstante oblačića preko load() (ne class_name: u -s skripti bi povukao shop skripte prije
	# autoloada — katalog #108).
	var bub: Dictionary = load("res://scripts/ui/need_coins_bubble.gd").get_script_constant_map()
	var max_w := 1080.0 - float(bub["MARGIN"]) * 2.0
	var widest := ""
	var widest_w := 0.0
	for t in SeedCatalog.all_type_ids():
		var text := PipBestFind.bubble_text({"type_id": t, "count": 99}, Callable(_gs, "get_seed_display_name"))
		var w := float(bub["PAD_X"]) * 2.0 + UiHomeV3.text_w(900, int(bub["FONT"]), text, 0.0, true)
		if w > widest_w:
			widest_w = w
			widest = text
	print("  widest bubble: '%s' %.0f px (max %.0f)" % [widest, widest_w, max_w])
	if widest_w > max_w:
		_fail("bubble '%s' is %.0f px, wider than the screen (%.0f)" % [widest, widest_w, max_w])
	_done()


func _done() -> void:
	Engine.time_scale = 1.0
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("field_pip_holds_loot_smoke FAILED")
		quit(1)
		return
	print("field_pip_holds_loot_smoke OK")
	quit(0)

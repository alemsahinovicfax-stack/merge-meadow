extends SceneTree

## Build 21 · g2 — Pip na polju reaguje na tap (pravi tap kroz push_input):
##  1. 4 tapa na Pipa unutar 3 s → tap_giggle, tap_hop, tap_huff, tap_flop redom; 5. → opet tap_flop;
##     Pip stoji (ne hoda) dok reaguje;
##  2. poslije pauze duže od prozora (3 s) niz kreće ispočetka (tap_giggle);
##  3. Pip spava → tap → wake (ne broji se kao korak); kad klip prođe FSM nastavi (Pip živi);
##  4. spreman cvijet ispod Pipa → tap ga bere, Pip ne reaguje;
##  5. Reduce motion: tap i dalje daje reakciju, a poslije Pip ostaje miran (bez šetnje).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const STEPS := ["tap_giggle", "tap_hop", "tap_huff", "tap_flop"]
const STATE_SLEEP := 3
const STATE_TAP := 4

var _backup := ""
var _failed := false


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("field_pip_tap_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


## Stanje, ne vrijeme (#115): pritisak i puštanje u istom frejmu (polje broji tap samo do TAP_MS =
## 650 ms po satu) i bez frejma poslije — reakcija Pipa je sinhrona s puštanjem i čita se odmah
## (tap_giggle traje 0,7 s; 2 + 2 frejma pod opterećenjem traju i duže).
func _tap(pos: Vector2, after: int = 0) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	down.global_position = pos
	root.push_input(down, true)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = pos
	up.global_position = pos
	root.push_input(up, true)
	await _frames(after)


## Stanje, ne vrijeme (#115): „stoji dok reaguje" — stanje odmah poslije tapa (bez frejma), pa svaki
## frejm do 0,35 s po satu (prvi frejm uvijek). Reakcija + odmor traju ≥ 1,0 s; uzorak iza prozora se
## ne gleda, pa ni frejm od ~0,6 s ne izađe iz reakcije. Vraća [stanje (prvo koje nije TAP), najveći pomak].
func _still_while_reacting(field: Control, pip: Control) -> Array:
	var p0 := pip.position
	var t0 := Time.get_ticks_msec()
	var state := int(field.get("_pip_state"))
	var moved := 0.0
	var k := 0
	while state == STATE_TAP:
		await process_frame
		if k > 0 and SmokeWait.since(t0) >= 350:
			break
		k += 1
		state = int(field.get("_pip_state"))
		moved = maxf(moved, pip.position.distance_to(p0))
		if SmokeWait.since(t0) >= 350:
			break
	return [state, moved]


func _anim(pip: Control) -> String:
	var actor: Variant = pip.get("actor")
	if actor == null:
		return ""
	var body: AnimationPlayer = actor.get("body")
	return str(body.current_animation) if body != null else ""


## Tačka na tijelu Pipa koju ne pokriva spreman cvijet (inače bi tap brao).
func _pip_point(field: Control, pip: Control) -> Vector2:
	var r := pip.get_global_rect()
	var c: Dictionary = field.get_script().get_script_constant_map()
	var body := r.grow_individual(-r.size.x * float(c["PIP_HIT_SIDE"]), -r.size.y * float(c["PIP_HIT_TOP"]), -r.size.x * float(c["PIP_HIT_SIDE"]), 0.0)
	for fy in [0.55, 0.4, 0.7, 0.25, 0.85]:
		for fx in [0.5, 0.35, 0.65, 0.2, 0.8]:
			var p := body.position + body.size * Vector2(fx, fy)
			var hit: Variant = field.call("_spot_at", p)
			if hit == null or not (hit is SeasonFieldFlower) or not (hit as SeasonFieldFlower).is_ready_to_pick():
				return p
	return Vector2(-1, -1)


func _run() -> void:
	var gs: Node = root.get_node("GameState")
	await process_frame
	gs.set("tutorial_complete", true)
	# Build 23 (G4): Pipov poklon danas uzet — prvi tap je tap_giggle (poklon: daily_gift_smoke).
	(gs.get("daily_gift") as Object).set("pip_day", str(gs.call("today_key")))
	(gs.get("daily_gift") as Object).set("last_seen_day", str(gs.call("today_key")))
	(gs.get("daily_gift") as Object).set("comeback_days", 0)
	gs.set("reduce_motion", false)
	gs.set("skip_debug_season_unlock", true)
	gs.call("reset_seasons_to_s1")
	gs.call("set_active_season", "country_bloom")
	var harvest = gs.get("field_harvest")
	harvest.reset()
	harvest.seed_roll = func() -> float: return 1.0
	var grown: Dictionary = gs.get("crystal_stash_domain").grown
	grown.clear()
	var def = gs.call("get_season_def", "country_bloom")
	for t in def.seed_type_ids:
		grown[str(t)] = 1
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	# Stanje, ne vrijeme (#115): stranice huba se učitavaju u pozadini (pod punim CPU-om i 20+ s).
	var menu: Node = await SmokeWait.hub_page(MetaHubPages.MAIN)
	if menu == null:
		_fail("hub never loaded")
		_done()
		return
	await _frames(2)
	var stage: Node = menu.get_node("%SeasonStage")
	stage.call("open_season_field", "country_bloom", false)
	await _wait(1.5)
	var field: Control = stage.get_node("%SeasonField")
	# Stanje, ne vrijeme (#115): Pipov rig nastaje tek kad je atlas gotov (pozadinski thread), a tapovi
	# rade tek kad polje prima dodir — čekaj oboje (rok 60 s), ne samo 1,5 s.
	await SmokeWait.until(func() -> bool:
		var p := field.get("meadow_pip") as Control
		return bool(field.call("is_harvest_on")) and p != null and p.visible and p.get("actor") != null, 60.0)
	var pip := field.get("meadow_pip") as Control
	if pip == null or not pip.visible or pip.get("actor") == null:
		_fail("meadow Pip missing")
		_done()
		return
	field.call("_restart_wander")
	field.call("_stop_wander")
	await _frames(3)
	var at := _pip_point(field, pip)
	if at.x < 0.0:
		_fail("no free point on Pip's body (ready flowers cover it)")
		_done()
		return

	# 1 — niz u prozoru
	# Stanje, ne vrijeme (#115): reakcija se čita odmah poslije tapa; „stoji" kroz prozor od 0,35 s
	# (_still_while_reacting), pa je razmak tapova ~0,4–0,7 s — niz ostaje u prozoru od 3 s i pod opterećenjem.
	for i in STEPS.size() + 1:
		var want: String = STEPS[mini(i, STEPS.size() - 1)]
		await _tap(at)
		if _anim(pip) != want:
			_fail("tap %d: Pip plays '%s', want '%s'" % [i + 1, _anim(pip), want])
		var still: Array = await _still_while_reacting(field, pip)
		if int(still[0]) != STATE_TAP or float(still[1]) > 0.5:
			_fail("tap %d: Pip should stand still while reacting (moved %.1f px)" % [i + 1, float(still[1])])
	# 2 — poslije pauze ispočetka (prozor istekao)
	field.set("_pip_tap_ms", Time.get_ticks_msec() - 3500)
	await _tap(at)
	if _anim(pip) != STEPS[0] or int(field.call("pip_tap_step")) != 0:
		_fail("after a pause the chain should restart with tap_giggle (got '%s', step %d)" % [_anim(pip), int(field.call("pip_tap_step"))])

	# 3 — spava → wake, pa FSM nastavi
	field.call("_enter_pip_state", STATE_SLEEP)
	await _frames(3)
	at = _pip_point(field, pip)
	await _tap(at)
	if _anim(pip) != "wake" or int(field.call("pip_tap_step")) != -1:
		_fail("sleeping Pip should wake on tap (got '%s', step %d)" % [_anim(pip), int(field.call("pip_tap_step"))])
	# Stanje, ne vrijeme (#115): reakcija (wake + odmor) je gotova kad stanje više nije TAP — rok 10 s,
	# ne trajanje + 0,4 s.
	await SmokeWait.until(func() -> bool:
		return int(field.get("_pip_state")) != STATE_TAP and bool(field.call("is_pip_alive")), 10.0)
	if int(field.get("_pip_state")) == STATE_TAP or not bool(field.call("is_pip_alive")):
		_fail("after the reaction Pip should go back to his routine (state %d)" % int(field.get("_pip_state")))

	# 4 — spreman cvijet ispod Pipa: bere se
	field.call("_stop_wander")
	var flower: SeasonFieldFlower = null
	for c in field.get_children():
		if c is SeasonFieldFlower and (c as SeasonFieldFlower).is_ready_to_pick() and not c.is_queued_for_deletion():
			flower = c
	if flower == null:
		_fail("no ready flower to test with")
	else:
		var fc := flower.get_global_rect().get_center()
		var r := pip.get_global_rect()
		var body_c := r.position + r.size * Vector2(0.5, 0.55)
		var inv := field.get_global_transform().affine_inverse()
		pip.position += inv.basis_xform(fc - body_c)
		await _frames(2)
		if not bool(field.call("_pip_hit", fc)):
			_fail("test setup: the flower should be under Pip's body")
		var step_before := int(field.call("pip_tap_step"))
		var anim_before := _anim(pip)
		await _tap(fc)
		if flower.is_ready_to_pick():
			_fail("a ready flower under Pip should be harvested")
		if int(field.call("pip_tap_step")) != step_before or (_anim(pip) != anim_before and STEPS.has(_anim(pip))):
			_fail("Pip should not react when the tap harvests a flower")
		await _wait(1.2)

	# 5 — Reduce motion
	gs.set("reduce_motion", true)
	field.call("_stop_wander")
	field.set("_pip_tap_ms", -1)
	await _frames(2)
	at = _pip_point(field, pip)
	await _tap(at)
	if _anim(pip) != STEPS[0]:
		_fail("Reduce motion: tap should still give a reaction (got '%s')" % _anim(pip))
	var p_rm := pip.position
	await _wait(UiPip.anim_length(STEPS[0]) + 1.5)
	if pip.position.distance_to(p_rm) > 0.5 or int(field.get("_pip_state")) != 0:
		_fail("Reduce motion: Pip should stay still after the reaction (state %d)" % int(field.get("_pip_state")))
	gs.set("reduce_motion", false)
	print("field_pip_tap_smoke: chain %s, wake, harvest first, Reduce motion" % str(STEPS))
	_done()


func _done() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("field_pip_tap_smoke FAILED")
		quit(1)
		return
	print("field_pip_tap_smoke OK")
	quit(0)

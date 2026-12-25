extends SceneTree

## Build 24 · § 8.5 (D2) — Pip živi na Home polju. Pravi hub, pravo polje, pravi tap (push_input),
## sat ubrzan (Engine.time_scale), planer s fiksnim seedom:
##  1. svaka puštena sezona (7) odigra bar jednu svoju sezonsku interakciju, rekvizit se vidi, Pip stoji;
##     Ember Fen (E1 još nije izašao): nema sezonske na polju, a klip s rekvizitom postoji na rigu;
##  2. sezonska na redu, ali Pip hoda / reaguje na tap / spava → čeka kraj, tek onda kreće;
##  3. tap na Pipa usred sezonske → odmah tap_giggle, rekvizit nestane;
##  4. IDLE: stoji pa odigra idle varijantu; kihanje poslije njuškanja (seed);
##  5. cvijet ponovo izraste na otvorenom polju (berba → run) → Pip ode do njega i divi mu se;
##  6. Reduce motion: Pip stoji (NONE), interakcije samo „expr", bez rekvizita i bez pomaka.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const PipFieldLife := preload("res://scripts/ui/pip_field_life.gd")
const RELEASED := ["country_bloom", "frost_orchard", "lantern_meadow", "amber_canopy",
	"moonlit_warren", "coral_tide", "starfall_glade"]
const PAID := ["moonlit_warren", "coral_tide", "starfall_glade"]
const ST_NONE := 0
const ST_WALK := 1
const ST_SNIFF := 2
const ST_SLEEP := 3
const ST_TAP := 4
const ST_IDLE := 5
const ST_LIFE := 6
const TS := 3.0

var _backup := ""
var _failed := false
var _gs: Node
var _stage: Node
var _field: Control
var _pip: Control


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("field_pip_life_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Stvarne sekunde (sat igre ide TS puta brže).
func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _tap(pos: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = pos
		ev.global_position = pos
		root.push_input(ev, true)
		await _frames(2)


func _state() -> int:
	return int(_field.get("_pip_state"))


func _life() -> PipFieldLife:
	return _field.call("pip_life")


func _log() -> PackedStringArray:
	return _field.call("pip_life_log")


func _props() -> PackedStringArray:
	return _pip.call("visible_props")


## Tačka na tijelu Pipa koju ne pokriva spreman cvijet (inače tap bere).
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


func _open(sid: String) -> bool:
	_stage.call("close_season_field", false)
	await _frames(3)
	_gs.call("set_active_season", sid)
	if not bool(_stage.call("open_season_field", sid, false)):
		return false
	await _wait(1.2)
	_field = _stage.get_node("%SeasonField")
	_pip = _field.get("meadow_pip") as Control
	return _pip != null and _pip.visible and _pip.get("actor") != null


## Čeka da počne klip života koji zadovoljava `want` (Callable(entry) → bool). Vraća unos ili "".
func _wait_life(want: Callable, timeout: float) -> String:
	var n0 := _log().size()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		var lg := _log()
		for i in range(mini(n0, lg.size()), lg.size()):
			if want.call(lg[i]):
				return lg[i]
		n0 = mini(n0, lg.size())
		await process_frame
	return ""


static func _anim_of(entry: String) -> String:
	return entry.get_slice("|", 0)


func _seasonal_for(sid: String) -> Array:
	var out: Array = []
	for e in PipFieldLife.season_options(sid):
		out.append(str(e["anim"]))
	return out


func _run() -> void:
	_gs = root.get_node("GameState")
	await process_frame
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	var dom: Object = _gs.get("seasons_domain")
	for id in ["frost_orchard", "lantern_meadow", "amber_canopy"]:
		if not (dom.get("unlocked") as Array).has(id):
			(dom.get("unlocked") as Array).append(id)
	for id in PAID:
		if not (dom.get("owned_paid") as Array).has(id):
			(dom.get("owned_paid") as Array).append(id)
	_gs.call("set_active_season", "country_bloom")
	var harvest = _gs.get("field_harvest")
	harvest.reset()
	harvest.seed_roll = func() -> float: return 1.0
	var grown: Dictionary = _gs.get("crystal_stash_domain").grown
	grown.clear()
	for sid in RELEASED:
		var def = _gs.call("get_season_def", sid)
		for t in def.seed_type_ids:
			grown[str(t)] = 1
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(2.5)
	var hub: Node = current_scene
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var menu: Node = host.get_node("Page_%d" % MetaHubPages.MAIN)
	_stage = menu.get_node("%SeasonStage")
	Engine.time_scale = TS

	# 1 — sezonska po sezoni, s vidljivim rekvizitom
	var seen: Dictionary = {}
	for sid in RELEASED:
		if not await _open(sid):
			_fail("%s: field / Pip did not open" % sid)
			continue
		_life().rng.seed = 100 + RELEASED.find(sid)
		_life().season_due = _life().clock
		var mine := _seasonal_for(sid)
		var entry := await _wait_life(func(e: String) -> bool: return mine.has(_anim_of(e)), 14.0)
		if entry.is_empty():
			_fail("%s: no seasonal interaction (log %s)" % [sid, str(_log())])
			continue
		var anim := _anim_of(entry)
		var feet0: Vector2 = _field.call("pip_feet")
		var props := {}
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < int(UiPip.anim_length(anim) / TS * 1000.0) and str(_field.call("pip_life_clip")) == anim:
			for p in _props():
				props[p] = true
			if _state() != ST_LIFE:
				_fail("%s: state %d during %s" % [sid, _state(), anim])
				break
			await process_frame
		if props.is_empty():
			_fail("%s: %s showed no prop" % [sid, anim])
		if (_field.call("pip_feet") as Vector2).distance_to(feet0) > 0.5:
			_fail("%s: Pip moved during %s" % [sid, anim])
		seen[sid] = anim
		print("field_pip_life_smoke: %s → %s, props %s" % [sid, anim, str(props.keys())])

	# Ember Fen: zaključan dok E1 ne izađe — nema sezonske na polju; klip i rekvizit postoje.
	if not await _open("country_bloom"):
		_fail("country_bloom reopen failed")
		_done()
		return
	if not bool(_gs.call("is_test_locked_season", "ember_fen")):
		print("field_pip_life_smoke: Ember Fen released — seasonal allowed")
	else:
		_field.set("_open_season_id", "ember_fen")
		if not str(_field.call("_season_life_id")).is_empty():
			_fail("ember_fen: no seasonal while E1 is locked")
		_field.set("_open_season_id", "country_bloom")
	for anim in _seasonal_for("ember_fen"):
		_pip.call("play_life", anim, -6.0)
		var actor: UiPip = _pip.get("actor")
		var got := false
		for t in [0.4, 0.9, 1.4, 2.0]:
			actor.body.seek(t, true)
			actor.body.advance(0.0)
			if not _props().is_empty():
				got = true
		if not got:
			_fail("ember_fen: %s should show its prop on the rig" % anim)
	_field.call("_restart_wander")
	await _frames(2)

	# 2 — sezonska na redu, ali Pip spava / hoda / reaguje → ne kreće usred toga
	_life().ready_at.clear()
	_life().last[PipFieldLife.KIND_SEASON] = ""
	for st in [ST_SLEEP, ST_WALK]:
		_life().season_due = _life().clock
		var n0 := _log().size()
		_field.call("_enter_pip_state", st)
		await _frames(2)
		while _state() == st:
			if _log().size() != n0:
				_fail("state %d: a life clip started mid-%s" % [st, "sleep" if st == ST_SLEEP else "walk"])
				break
			await process_frame
		await _frames(2)
		if _state() != ST_LIFE:
			_fail("after state %d ended, the due seasonal should play (state %d)" % [st, _state()])
		await _wait(UiPip.anim_length("cb_butterfly") / TS + 0.3)
	_field.call("_stop_wander")
	_field.set("_pip_tap_ms", -1)
	_life().season_due = _life().clock
	_life().ready_at.clear()
	var at := _pip_point()
	var n_tap := _log().size()
	await _tap(at)
	if _state() != ST_TAP:
		_fail("tap: Pip should react (state %d)" % _state())
	while _state() == ST_TAP:
		if _log().size() != n_tap:
			_fail("tap: a life clip started during the reaction")
			break
		await process_frame

	# 3 — tap usred sezonske prekida je odmah
	_field.call("_stop_wander")
	_life().ready_at.clear()
	_life().last[PipFieldLife.KIND_SEASON] = ""
	_field.call("_play_life", "cb_butterfly", PipFieldLife.KIND_SEASON)
	await _wait(1.0 / TS + 0.15)
	if not "prop" in _props():
		_fail("interrupt setup: butterfly should be visible")
	_field.set("_pip_tap_ms", -1)
	at = _pip_point()
	await _tap(at)
	if str(_field.call("pip_life_clip")) != "tap_giggle" or _state() != ST_TAP:
		_fail("tap mid-interaction: want tap_giggle / TAP, got '%s' / %d" % [str(_field.call("pip_life_clip")), _state()])
	if "prop" in _props():
		_fail("tap mid-interaction: the butterfly must go at once")
	await _wait((UiPip.anim_length("tap_giggle") + 0.5) / TS + 0.3)

	# 4 — IDLE → idle varijanta; kihanje poslije njuškanja
	_life().season_due = _life().clock + 999.0
	_field.call("_enter_pip_state", ST_IDLE)
	var idle_names: Array = []
	for e in PipFieldLife.idle_options():
		idle_names.append(str(e["anim"]))
	var idle_e := await _wait_life(func(e: String) -> bool: return idle_names.has(_anim_of(e)), 8.0 / TS + 1.0)
	if idle_e.is_empty():
		_fail("IDLE: no idle variant after the 3–7 s gap")
	await _wait(3.5 / TS + 0.3)
	var seed_v := 0
	for s in 200:
		var r := RandomNumberGenerator.new()
		r.seed = s
		if r.randf() < 0.3:
			seed_v = s
			break
	var fl: SeasonFieldFlower = null
	for c in _field.get_children():
		if c is SeasonFieldFlower and not c.is_queued_for_deletion():
			fl = c
	_field.call("_stop_wander")
	_field.set("_last_sniff_id", fl.get_instance_id() if fl else 0)
	_life().rng.seed = seed_v
	_field.call("_start_sniff_idle")
	var sn := await _wait_life(func(e: String) -> bool: return _anim_of(e) == "sneeze", 2.0 / TS + 1.0)
	if sn.is_empty():
		_fail("sneeze should follow the sniff (seeded 30 % roll)")
	await _wait(1.6 / TS + 0.3)

	# 5 — cvijet ponovo izraste na otvorenom polju → Pip ode i divi mu se
	var ready_fl: SeasonFieldFlower = null
	for c in _field.get_children():
		if c is SeasonFieldFlower and (c as SeasonFieldFlower).is_ready_to_pick() and not c.is_queued_for_deletion():
			ready_fl = c
	if ready_fl == null:
		_fail("admire: no ready flower to pick")
	else:
		await _tap(ready_fl.get_global_rect().get_center())
		await _wait(4.0 / TS + 0.5)
		_field.call("_stop_wander")
		# Pip kod kuće: do cvijeta mora odhodati (behaviors flower.admire.walk_to).
		_field.call("_place_pip_home")
		_field.call("_enter_pip_state", ST_IDLE)
		await _frames(2)
		harvest.note_run()
		harvest.note_run()
		_field.call("refresh_growth")
		await _frames(2)
		if not ready_fl.is_ready_to_pick():
			_fail("admire setup: the picked flower should be back")
		var walking := bool(_field.call("is_pip_wandering")) and _state() == ST_LIFE
		var ad := await _wait_life(func(e: String) -> bool: return _anim_of(e) == "admire", 6.0 / TS + 1.0)
		if ad.is_empty():
			_fail("admire: Pip should admire the bloom that grew (walking=%s, state %d)" % [str(walking), _state()])
		else:
			var slot: Vector2 = _field.call("_slot_for_flower", ready_fl, _field.call("pip_feet"))
			var d := (_field.call("pip_feet") as Vector2).distance_to(slot)
			print("field_pip_life_smoke: admire — walked %s, %.0f px from the bloom" % [str(walking), d])
			if d > 140.0:
				_fail("admire: Pip should stand at the bloom (%.0f px away)" % d)
		await _wait(2.2 / TS + 0.5)

	# 6 — Reduce motion: stoji, samo lice
	_gs.set("reduce_motion", true)
	_field.call("_restart_wander")
	await _frames(2)
	if _state() != ST_NONE or bool(_field.call("is_pip_wandering")):
		_fail("RM: Pip stands (state %d)" % _state())
	_life().ready_at.clear()
	_life().last = {PipFieldLife.KIND_IDLE: "", PipFieldLife.KIND_SEASON: ""}
	_life().season_due = _life().clock
	var feet_rm: Vector2 = _field.call("pip_feet")
	var n_rm := _log().size()
	var t_rm := Time.get_ticks_msec()
	var rm_props := false
	while Time.get_ticks_msec() - t_rm < int(22.0 / TS * 1000.0):
		if not _props().is_empty():
			rm_props = true
		if _state() != ST_NONE:
			_fail("RM: state must stay NONE (got %d)" % _state())
			break
		await process_frame
	var rm_entries := _log().slice(n_rm)
	if rm_entries.is_empty():
		_fail("RM: a face-only interaction should still play")
	for e in rm_entries:
		if not e.ends_with("|rm") or not PipFieldLife.is_expr(_anim_of(e)):
			_fail("RM: only expr clips (got %s)" % e)
	if rm_props:
		_fail("RM: no props")
	if (_field.call("pip_feet") as Vector2).distance_to(feet_rm) > 0.5:
		_fail("RM: Pip must not move")
	print("field_pip_life_smoke: RM clips %s" % str(rm_entries))
	_gs.set("reduce_motion", false)
	print("field_pip_life_smoke: seasons %s" % str(seen))
	_done()


func _done() -> void:
	Engine.time_scale = 1.0
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("field_pip_life_smoke FAILED")
		quit(1)
		return
	print("field_pip_life_smoke OK")
	quit(0)

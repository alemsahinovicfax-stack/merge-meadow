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
## Čekanja su na stanje, a rokovi u sekundama IGRE (greske-katalog #115, #145): polje (tweenovi,
## AnimationPlayer) ide po skaliranom deltu frejma, pa pod opterećenjem pravo vrijeme ne prati sat polja.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const PipFieldLife := preload("res://scripts/ui/pip_field_life.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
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
## Rok za kraj klipa / reakcije (s igre) — gornja granica, ne očekivano trajanje.
const CLIP_END_SEC := 30.0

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


## Pritisak i puštanje u istom frejmu (#115): polje broji tap samo do TAP_MS (650 ms po satu), a
## pod opterećenjem pritisak držan 2 frejma postane „držanje". Reakcija krene sinhrono.
func _tap(pos: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = pos
		ev.global_position = pos
		root.push_input(ev, true)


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


## Polje otvoreno do kraja: prima tapove (otkrivanje gotovo) i Pip stoji na njemu s rigom.
func _field_live() -> bool:
	var f := _stage.get_node("%SeasonField") as Control
	var p := f.get("meadow_pip") as Control
	return bool(f.call("is_harvest_on")) and p != null and p.visible and p.get("actor") != null


func _open(sid: String) -> bool:
	_stage.call("close_season_field", false)
	await _frames(3)
	_gs.call("set_active_season", sid)
	if not bool(_stage.call("open_season_field", sid, false)):
		return false
	await SmokeWait.until(_field_live, 30.0)
	_field = _stage.get_node("%SeasonField")
	_pip = _field.get("meadow_pip") as Control
	return _pip != null and _pip.visible and _pip.get("actor") != null


## Čeka da počne klip života koji zadovoljava `want` (Callable(entry) → bool), najviše `game_sec`
## sekundi igre. Vraća unos ili "".
func _wait_life(want: Callable, game_sec: float) -> String:
	var found: Array = [""]
	var n0: Array = [_log().size()]
	await SmokeWait.until_game(func() -> bool:
		var lg := _log()
		for i in range(mini(int(n0[0]), lg.size()), lg.size()):
			if want.call(lg[i]):
				found[0] = lg[i]
				return true
		n0[0] = mini(int(n0[0]), lg.size())
		return false, game_sec)
	return str(found[0])


## Kraj klipa života / reakcije (FSM krenuo dalje).
func _until_not(state: int) -> void:
	if not await SmokeWait.until_game(func() -> bool: return _state() != state, CLIP_END_SEC):
		_fail("state %d did not end within %.0f s of game time" % [state, CLIP_END_SEC])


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
	# Pipov poklon danas uzet (kao field_pip_tap_smoke, #117): dok Pip drži poklon, sezonska
	# interakcija namjerno ne kreće (_season_life_id) i tap predaje poklon — bez ovoga test zavisi od
	# toga je li vlasnik danas uzeo poklon u saveu iz kojeg smoke-all pravi kopiju (#145).
	(_gs.get("daily_gift") as Object).set("pip_day", str(_gs.call("today_key")))
	(_gs.get("daily_gift") as Object).set("last_seen_day", str(_gs.call("today_key")))
	(_gs.get("daily_gift") as Object).set("comeback_days", 0)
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
	var menu: Node = await SmokeWait.hub_page(MetaHubPages.MAIN)
	if menu == null:
		_fail("hub did not load")
		_done()
		return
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
		var entry := await _wait_life(func(e: String) -> bool: return mine.has(_anim_of(e)), 14.0 * TS)
		if entry.is_empty():
			_fail("%s: no seasonal interaction (log %s)" % [sid, str(_log())])
			continue
		var anim := _anim_of(entry)
		var feet0: Vector2 = _field.call("pip_feet")
		var props := {}
		var len_game := UiPip.anim_length(anim)
		# Svaki frejm dok klip sigurno traje: t_max je gornja granica vremena igre koje je polje
		# odradilo od početka klipa (frejm u kojem je krenuo + svi do tekućeg). Dok je t_max manji od
		# dužine klipa, tween klipa (dužina + odmor) nije gotov, pa Pip mora biti u LIFE. Pod
		# opterećenjem frejm je 0,75 s igre: provjera poslije kraja klipa bi vidjela da Pip već hoda.
		# Rekviziti se skupljaju dok je klip na tijelu (najviše 3 × njegova dužina u vremenu igre).
		var t_max := 2.0 * root.get_process_delta_time()
		var end := Time.get_ticks_msec() + 120000
		while str(_field.call("pip_life_clip")) == anim and t_max < 3.0 * len_game + 1.0 and Time.get_ticks_msec() < end:
			for p in _props():
				props[p] = true
			if t_max < len_game:
				if _state() != ST_LIFE:
					_fail("%s: state %d during %s" % [sid, _state(), anim])
					break
				if (_field.call("pip_feet") as Vector2).distance_to(feet0) > 0.5:
					_fail("%s: Pip moved during %s" % [sid, anim])
					break
			await process_frame
			t_max += root.get_process_delta_time()
		if props.is_empty():
			_fail("%s: %s showed no prop" % [sid, anim])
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
		# Svaki frejm dok stanje traje: nijedan klip ne smije krenuti usred njega.
		var mid := await SmokeWait.until_game(func() -> bool:
			if _state() != st:
				return true
			if _log().size() != n0:
				_fail("state %d: a life clip started mid-%s" % [st, "sleep" if st == ST_SLEEP else "walk"])
				return true
			return false, 60.0)
		if not mid:
			_fail("state %d did not end within 60 s of game time" % st)
		# Tačka odluke na kraju stanja pokrene sezonsku na redu (sinhrono, u istom frejmu).
		if _state() != ST_LIFE:
			_fail("after state %d ended, the due seasonal should play (state %d)" % [st, _state()])
		await _until_not(ST_LIFE)
	_field.call("_stop_wander")
	_field.set("_pip_tap_ms", -1)
	_life().season_due = _life().clock
	_life().ready_at.clear()
	var at := _pip_point()
	var n_tap := _log().size()
	_tap(at)
	if _state() != ST_TAP:
		_fail("tap: Pip should react (state %d)" % _state())
	await SmokeWait.until_game(func() -> bool:
		if _state() != ST_TAP:
			return true
		if _log().size() != n_tap:
			_fail("tap: a life clip started during the reaction")
			return true
		return false, CLIP_END_SEC)

	# 3 — tap usred sezonske prekida je odmah
	_field.call("_stop_wander")
	_life().ready_at.clear()
	_life().last[PipFieldLife.KIND_SEASON] = ""
	_field.call("_play_life", "cb_butterfly", PipFieldLife.KIND_SEASON)
	# Leptir se pojavi u klipu; tap ide u prvom frejmu u kojem se vidi (usred interakcije).
	await SmokeWait.until_game(func() -> bool:
		return "prop" in _props() or str(_field.call("pip_life_clip")) != "cb_butterfly", UiPip.anim_length("cb_butterfly"))
	if not "prop" in _props():
		_fail("interrupt setup: butterfly should be visible")
	_field.set("_pip_tap_ms", -1)
	at = _pip_point()
	_tap(at)
	if str(_field.call("pip_life_clip")) != "tap_giggle" or _state() != ST_TAP:
		_fail("tap mid-interaction: want tap_giggle / TAP, got '%s' / %d" % [str(_field.call("pip_life_clip")), _state()])
	if "prop" in _props():
		_fail("tap mid-interaction: the butterfly must go at once")
	await _frames(2)
	if _state() == ST_TAP and "prop" in _props():
		_fail("tap mid-interaction: the butterfly must stay gone during the reaction")
	await _until_not(ST_TAP)

	# 4 — IDLE → idle varijanta; kihanje poslije njuškanja
	_life().season_due = _life().clock + 999.0
	_field.call("_enter_pip_state", ST_IDLE)
	var idle_names: Array = []
	for e in PipFieldLife.idle_options():
		idle_names.append(str(e["anim"]))
	var idle_e := await _wait_life(func(e: String) -> bool: return idle_names.has(_anim_of(e)), 8.0 + TS)
	if idle_e.is_empty():
		_fail("IDLE: no idle variant after the 3–7 s gap")
	await _until_not(ST_LIFE)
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
	var sn := await _wait_life(func(e: String) -> bool: return _anim_of(e) == "sneeze", 2.0 + TS)
	if sn.is_empty():
		_fail("sneeze should follow the sniff (seeded 30 % roll)")
	await _until_not(ST_LIFE)

	# 5 — cvijet ponovo izraste na otvorenom polju → Pip ode i divi mu se
	var ready_fl: SeasonFieldFlower = null
	for c in _field.get_children():
		if c is SeasonFieldFlower and (c as SeasonFieldFlower).is_ready_to_pick() and not c.is_queued_for_deletion():
			ready_fl = c
	if ready_fl == null:
		_fail("admire: no ready flower to pick")
	else:
		_tap(ready_fl.get_global_rect().get_center())
		# Berba gotova (cvijet se klanja 0,8 s; polje preskoči cvijet usred berbe pri rastu).
		if not await SmokeWait.until_game(func() -> bool:
			return not ready_fl.is_ready_to_pick() and not bool(_field.call("_any_flower_picking")), CLIP_END_SEC):
			_fail("admire setup: the tapped flower should be picked")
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
		var ad := await _wait_life(func(e: String) -> bool: return _anim_of(e) == "admire", 6.0 + TS)
		if ad.is_empty():
			_fail("admire: Pip should admire the bloom that grew (walking=%s, state %d)" % [str(walking), _state()])
		else:
			var slot: Vector2 = _field.call("_slot_for_flower", ready_fl, _field.call("pip_feet"))
			var d := (_field.call("pip_feet") as Vector2).distance_to(slot)
			print("field_pip_life_smoke: admire — walked %s, %.0f px from the bloom" % [str(walking), d])
			if d > 140.0:
				_fail("admire: Pip should stand at the bloom (%.0f px away)" % d)
		await _until_not(ST_LIFE)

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
	var rm_props: Array = [false]
	# 22 s igre posmatranja, svaki frejm.
	await SmokeWait.until_game(func() -> bool:
		if not _props().is_empty():
			rm_props[0] = true
		if _state() != ST_NONE:
			_fail("RM: state must stay NONE (got %d)" % _state())
			return true
		return false, 22.0)
	var rm_entries := _log().slice(n_rm)
	if rm_entries.is_empty():
		_fail("RM: a face-only interaction should still play")
	for e in rm_entries:
		if not e.ends_with("|rm") or not PipFieldLife.is_expr(_anim_of(e)):
			_fail("RM: only expr clips (got %s)" % e)
	if bool(rm_props[0]):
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

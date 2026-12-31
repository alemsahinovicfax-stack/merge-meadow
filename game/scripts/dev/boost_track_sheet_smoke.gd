extends SceneTree

## U3b · BoostTrackSheet (shop-boosters/spec.md § 2, plan-ugradnje § 6.6b), pravim dodirom (TouchDrive):
##  1. priprema u komadima: sva 4 traka spremna kroz prewarm_step, najteži komad mjeren;
##  2. sva 4 traka: naslov, odabran sljedeći nivo, pregled TIH cijelu petlju, pozornica svira dok je
##     sheet otvoren i stane kad se zatvori; čipovi nivoa 1–4 (`ui_tap`), pozornica prati nivo;
##  3. kupovina u DVA tapa (odluka 15): prvi tap = potvrda, ništa kupljeno; drugi = nivo +1, `upgrade`
##     jednom, `bought`, odabran sljedeći nivo; potvrda istekne poslije 3 s;
##  4. zatvaranje: X (`ui_back`), Esc, povlačenje, veo — po jedan trak svaki;
##  5. ostali boostovi trke na Lv 0 (odluka 16): rezultat pozornice isti bez obzira na druge trakove;
##  6. red ispod dugmeta: „Same price …" iz Shopa i s Homea, „Uses flowers saved for …", max nivo;
##  7. Reduce motion: mirne slike, smjena svake 2,4 s, _process isključen, bez zvuka.

## greske-katalog #46: klase koje zovu autoload učitavaju se tek u _initialize (poslije autoloada).
## = GameState.UPGRADE_TRACKS (smoke s -s ne smije imenovati autoload, greske-katalog #46).
## greske-katalog #46: klase koje zovu autoload učitavaju se tek u _initialize (poslije autoloada).
## greske-katalog #46: klase koje zovu autoload učitavaju se tek u _initialize (poslije autoloada).
var K_UiCoinPrice: GDScript

var K_UiShopV2: GDScript

const TRACKS: Array[String] = ["magnet", "loot", "twin", "automerge"]
var K_BoostTrackSheet: GDScript
var K_UiBoosts: GDScript

const SID := "country_bloom"
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const CLOSERS: Array[String] = ["x", "esc", "drag", "veil"]
## Komad pripreme: budžet 2,5 ms (pravilo 12); headless uz druge procese dozvoljava šum.
const PREWARM_FAIL_MS := 12.0

var _backup := ""
var _fails := 0
var _gs: Node
var _sounds: Array[String] = []
var _bought: Array = []
var _holder: Control


func _initialize() -> void:
	K_UiCoinPrice = load("res://scripts/visual/ui_coin_price.gd")
	K_UiShopV2 = load("res://scripts/visual/ui_shop_v2.gd")
	K_BoostTrackSheet = load("res://scripts/ui/boosts/boost_track_sheet.gd")
	K_UiBoosts = load("res://scripts/visual/ui_boosts.gd")
	call_deferred("_run")


func _fail(msg: String) -> void:
	_fails += 1
	push_error("boost_track_sheet_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _set_level(track: String, level: int) -> void:
	var row: Dictionary = _gs.call("_upgrade_row", SID)
	row[track] = level
	if track == "magnet":
		_gs.set("magnet_level", level)
	elif track == "loot":
		_gs.set("multiplier_level", level)


func _level(track: String) -> int:
	return int(_gs.call("get_upgrade_level", track, SID))


func _rich() -> void:
	var stash := {}
	for lv in UiCamp.UP_LEVELS:
		stash[str(_gs.call("upgrade_flower_type", SID, lv))] = 99
	_gs.set("garden_crystal_stash", stash)
	_gs.set("wallet_coins", 100000)


func _face(btn: Control) -> Vector2:
	return btn.get_global_transform() * (btn.call("face_rect") as Rect2).get_center()


## Hladna jednokratna učitavanja podataka (JSON, prva tekstura) — nedjeljivi komadi, kao
## ATOMIC_PHASES u boost_track_sheet_arena_smoke; ispisuju se, a budžet važi za sve ostale komade.
const ATOMIC_JOBS: Array[String] = [
	"pick_json", "data", "kit", "icons", "art", "plants", "pip_atlas",
	"SEASON_DATA", "MUNCHER_DATA", "PIP_DATA", "MUNCHER_ATLAS", "PIP_ATLAS", "PIP",
]


func _is_atomic(label: String) -> bool:
	var i := label.find("(")
	return i >= 0 and ATOMIC_JOBS.has(label.substr(i + 1, label.length() - i - 2))


## Koja pozornica je na redu u prewarm_step (prva nepripremljena; "load:" = skripta se još učitava).
func _prep_label(sheet: Control) -> String:
	var stages: Dictionary = sheet.get("_stages")
	for t: String in ["magnet", "loot", "twin", "automerge"]:
		if not stages.has(t):
			return "load:" + t
		var st: Control = stages[t]
		if not bool(st.call("is_prepared")):
			var job := "?"
			if st.has_method("prepare_phase"):
				job = str(st.call("prepare_phase"))
			elif st.get("_jobs") is Array and not (st.get("_jobs") as Array).is_empty():
				job = str(((st.get("_jobs") as Array)[0] as Array)[0])
			return "%s (%s)" % [t, job]
	return "done"


func _open(sheet: Control, track: String) -> bool:
	sheet.open_track(track)
	var ok := await SmokeWait.until(func() -> bool:
		# Kraj ulaza = SheetSlide gotov (tada `opened` pušta pozornicu); 1 px od vrha još nije kraj.
		return sheet.is_open() and not sheet.is_closing() and not SheetSlide.is_running_on(sheet.panel) \
			and absf(sheet.panel.position.y - sheet.open_y()) < 1.0, 8.0)
	await _frames(2)
	if not ok:
		_fail("%s: sheet did not open" % track)
	return ok


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.call("set_active_season", SID)
	_gs.set("home_season_field_open", false)
	var audio := root.get_node_or_null("AudioManager")
	if audio != null and audio.has_signal("played"):
		audio.connect("played", func(id: String) -> void: _sounds.append(id))
	TouchDrive.reset()
	TouchDrive.phone = TouchDrive.phone_supported(self)
	_holder = Control.new()
	_holder.name = "SheetHolder"
	_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_holder)
	_holder.size = root.get_visible_rect().size
	await _frames(2)
	for track in TRACKS:
		_set_level(track, 0)
	_rich()

	var sheet = K_BoostTrackSheet.for_host(_holder, K_UiBoosts.FROM_SHOP)
	sheet.bought.connect(func(t: String, lv: int) -> void: _bought.append([t, lv]))
	await _frames(3)
	if K_BoostTrackSheet.for_host(_holder, K_UiBoosts.FROM_SHOP) != sheet:
		_fail("one sheet per host")

	# --- 1. priprema u komadima ---
	var worst := 0.0
	var steps := 0
	var worst_at := ""
	var atomic := 0.0
	var atomic_at := ""
	var over: Array[String] = []
	while steps < 600:
		var at := _prep_label(sheet)
		var t0 := Time.get_ticks_usec()
		var done = sheet.prewarm_step("magnet")
		var dt := float(Time.get_ticks_usec() - t0) / 1000.0
		if _is_atomic(at):
			if dt > atomic:
				atomic = dt
				atomic_at = at
		else:
			if dt > PREWARM_FAIL_MS:
				over.append("%s %.1f" % [at, dt])
			if dt > worst:
				worst = dt
				worst_at = at
		steps += 1
		if done:
			break
		await process_frame
	print("boost_track_sheet_smoke: prewarm %d steps, worst step %.2f ms (%s); nedjeljivo hladno učitavanje max %.2f ms (%s)" % [
		steps, worst, worst_at, atomic, atomic_at])
	if not sheet.is_prewarmed():
		_fail("prewarm_step never finished all 4 stages")
	# Težinu svakog posla mjere smokeovi pozornica (dva prolaza, medijan); ovdje: raspored (komad po
	# frejmu, skripte u pozadini) — otet CPU smije pogoditi ≤ 2 % koraka.
	if over.size() > maxi(1, steps / 50):
		_fail("%d prewarm steps over %.0f ms (budget 2.5 ms): %s" % [over.size(), PREWARM_FAIL_MS, ", ".join(over)])
	elif not over.is_empty():
		print("boost_track_sheet_smoke: WARN prewarm outliers %s" % ", ".join(over))

	# --- 2–4. sva 4 traka ---
	var tracks: Array[String] = TRACKS.duplicate()
	for i in tracks.size():
		await _track_round(sheet, tracks[i], CLOSERS[i])

	# --- 3b. potvrda istekne ---
	_rich()
	_set_level("magnet", 0)
	if await _open(sheet, "magnet"):
		await TouchDrive.tap(self, _face(sheet.buy_button()))
		if sheet.buy_button().state != K_UiShopV2.COINS_CONFIRM:
			_fail("first tap must ask to confirm")
		await _wait(K_UiShopV2.T_CONFIRM_TIMEOUT + 0.4)
		if sheet.buy_button().state != K_UiShopV2.COINS_BUY_FLOWERS or _level("magnet") != 0:
			_fail("unconfirmed buy goes back to the price after 3 s, nothing bought")
		sheet.close(false)

	# --- 5. ostali boostovi na Lv 0 ---
	await _check_other_tracks_off(sheet)

	# --- 6. red ispod dugmeta ---
	await _check_fine_lines(sheet)

	# --- 7. Reduce motion ---
	await _check_reduce_motion(sheet)
	_done()


func _track_round(sheet: Control, track: String, closer: String) -> void:
	_rich()
	_set_level(track, 0)
	if not await _open(sheet, track):
		return
	if sheet.title_text() != K_UiBoosts.track_name(track):
		_fail("%s: title '%s'" % [track, sheet.title_text()])
	if sheet.selected != 1 or sheet.say_text() != K_UiBoosts.preview_say(track, 1, 0):
		_fail("%s: opens on the next level (Lv 1): selected %d, say '%s'" % [track, sheet.selected, sheet.say_text()])
	var stage = sheet.current_stage()
	if stage == null:
		_fail("%s: no stage" % track)
	elif not stage.is_playing() or not stage.visible:
		_fail("%s: stage must play while the sheet is open (playing %s, visible %s, in tree %s, prepared %s, process %s)" % [
			track, stage.is_playing(), stage.visible, stage.is_visible_in_tree(), stage.is_prepared(), stage.is_processing()])
	# Pregled je tih (B1 A): cijela petlja bez ijednog zvuka.
	var s0 := _sounds.size()
	await _wait(minf(stage.loop_sec(), 8.0) + 0.2 if stage != null else 1.0)
	if _sounds.size() != s0:
		_fail("%s: the preview is quiet, heard %s" % [track, str(_sounds.slice(s0))])
	# Čipovi nivoa (pravi dodir): `ui_tap`, pozornica prati nivo.
	for lv: int in [3, 1, 4, 2]:
		# `ui_tap` ima cooldown 40 ms (sounds.json); headless tap traje 4 kratka frejma.
		await _wait(0.08)
		var t0 := _sounds.count("ui_tap")
		await TouchDrive.tap(self, sheet.level_chip(lv).get_global_rect().get_center())
		if sheet.selected != lv or (stage != null and stage.level != lv):
			_fail("%s: chip Lv %d → selected %d, stage %d" % [track, lv, sheet.selected, stage.level if stage else -1])
		if _sounds.count("ui_tap") - t0 != 1:
			_fail("%s: a level chip tap plays ui_tap once (Lv %d: %d×, sounds %s)" % [track, lv, _sounds.count("ui_tap") - t0, str(_sounds.slice(maxi(0, _sounds.size() - 4)))])
	if not sheet.say_text().begins_with("Preview: Lv 2"):
		_fail("%s: say line follows the chip: '%s'" % [track, sheet.say_text()])
	# Kupovina u dva tapa.
	var up0 := _sounds.count("upgrade")
	_bought.clear()
	await TouchDrive.tap(self, _face(sheet.buy_button()))
	if sheet.buy_button().state != K_UiShopV2.COINS_CONFIRM or _level(track) != 0:
		_fail("%s: first tap only confirms (state %s, level %d)" % [track, sheet.buy_button().state, _level(track)])
	await TouchDrive.tap(self, _face(sheet.buy_button()))
	if _level(track) != 1:
		_fail("%s: second tap buys Lv 1, level %d" % [track, _level(track)])
	if _sounds.count("upgrade") - up0 != 1:
		_fail("%s: a bought level plays `upgrade` once (P13)" % track)
	if _bought != [[track, 1]]:
		_fail("%s: bought signal %s" % [track, str(_bought)])
	if sheet.selected != 2 or not (sheet.level_chip(1).call("is_owned") as bool):
		_fail("%s: after buying the preview moves to Lv 2, Lv 1 owned" % track)
	if not sheet.fine_text().begins_with(K_UiBoosts.upgrade_to_text(track, 2)):
		_fail("%s: fine line moves to Lv 2: '%s'" % [track, sheet.fine_text()])
	await _wait(K_UiCoinPrice.T_BUYING + 0.2)
	# Zatvaranje.
	await _close(sheet, closer, track)
	if sheet.is_open():
		_fail("%s: '%s' must close the sheet" % [track, closer])
	if stage != null and stage.is_playing():
		_fail("%s: the stage stops when the sheet closes" % track)


func _close(sheet: Control, how: String, track: String) -> void:
	match how:
		"x":
			var b0 := _sounds.count("ui_back")
			await TouchDrive.tap(self, sheet.close_button.get_global_rect().get_center())
			if _sounds.count("ui_back") - b0 != 1:
				_fail("%s: X plays ui_back" % track)
		"esc":
			var ev := InputEventKey.new()
			ev.keycode = KEY_ESCAPE
			ev.physical_keycode = KEY_ESCAPE
			ev.pressed = true
			root.push_input(ev)
			var up := ev.duplicate() as InputEventKey
			up.pressed = false
			root.push_input(up)
		"drag":
			if TouchDrive.phone:
				var from = sheet.head.get_global_rect().get_center()
				await TouchDrive.drag(self, from, from + Vector2(0, 520))
			else:
				sheet.simulate_drag(520.0)
		"veil":
			if TouchDrive.phone:
				var top = sheet.panel.get_global_rect().position.y
				await TouchDrive.tap(self, Vector2(540, maxf(20.0, top * 0.5)))
			else:
				sheet.close()
	await SmokeWait.until(func() -> bool: return not sheet.is_open(), 5.0)
	await _frames(2)


## Odluka 16: pregled jednog traka drži ostale boostove trke na Lv 0 — isti rezultat pozornice bez
## obzira na kupljene druge trakove.
func _check_other_tracks_off(sheet: Control) -> void:
	for track in TRACKS:
		var stage = sheet.get_stage(track)
		if stage == null:
			continue
		var results: Array[String] = []
		for others in [0, UiCamp.UP_LEVELS]:
			for t in TRACKS:
				_set_level(t, others if t != track else 0)
			stage.set_level(2)
			stage.seek(stage.loop_sec() - 0.01)
			results.append(str(stage.result()))
		if results[0] != results[1]:
			_fail("%s: other boosts must stay at Lv 0 in the preview: %s vs %s" % [track, results[0], results[1]])
	for t in TRACKS:
		_set_level(t, 0)


func _check_fine_lines(sheet: Control) -> void:
	_rich()
	_set_level("twin", 0)
	if await _open(sheet, "twin"):
		if not sheet.fine_text().ends_with(K_UiBoosts.S_SAME_PRICE_SHOP):
			_fail("from the Shop: '%s'" % sheet.fine_text())
		sheet.close(false)
	var home_holder := Control.new()
	home_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(home_holder)
	home_holder.size = root.get_visible_rect().size
	var home = K_BoostTrackSheet.for_host(home_holder, K_UiBoosts.FROM_HOME)
	await _frames(3)
	if await _open(home, "twin"):
		if not home.fine_text().ends_with(K_UiBoosts.S_SAME_PRICE_HOME):
			_fail("from Home: '%s'" % home.fine_text())
		home.close(false)
	# Max nivo.
	_set_level("loot", UiCamp.UP_LEVELS)
	if await _open(sheet, "loot"):
		if sheet.fine_text() != K_UiBoosts.top_level_text("loot") or sheet.buy_button().state != K_UiShopV2.MAX_STATE:
			_fail("max level: '%s' / %s" % [sheet.fine_text(), sheet.buy_button().state])
		if sheet.selected != UiCamp.UP_LEVELS:
			_fail("max level opens on Lv 4")
		sheet.close(false)
	# Rezerva ★3 sljedeće sezone (odluka 17).
	var next := str(_gs.call("next_locked_free_id"))
	var star3 := str(_gs.call("star3_type_id_for_season", SID))
	var reserve := int(_gs.call("upgrade_flower_reserve", star3))
	var star3_level := -1
	for lv in UiCamp.UP_LEVELS:
		if str(_gs.call("upgrade_flower_type", SID, lv)) == star3:
			star3_level = lv
			break
	if next.is_empty() or reserve <= 0 or star3_level < 0:
		_fail("no ★3 reserve to test the kept note (next '%s', reserve %d)" % [next, reserve])
		return
	_set_level("magnet", star3_level)
	_gs.set("garden_crystal_stash", {star3: UiCamp.upgrade_flower_cost(star3_level) + reserve - 1})
	_gs.set("wallet_coins", 100000)
	if await _open(sheet, "magnet"):
		var note = K_UiBoosts.kept_note("magnet", SID)
		if note.is_empty() or not note.begins_with("Uses flowers saved for ") or not sheet.fine_text().ends_with(note):
			_fail("kept note: '%s' / '%s'" % [note, sheet.fine_text()])
		var fine := sheet.get_node_or_null("Panel/Body/Fine")
		if fine == null:
			for n in sheet.find_children("Fine", "Label", true, false):
				fine = n
		if fine is Label and (fine as Label).get_line_count() > K_UiBoosts.FINE_LINES:
			_fail("kept note fits in 2 lines, got %d" % (fine as Label).get_line_count())
		sheet.close(false)
	home_holder.queue_free()


func _check_reduce_motion(sheet: Control) -> void:
	_gs.set("reduce_motion", true)
	_rich()
	for track in TRACKS:
		_set_level(track, 1)
		if not await _open(sheet, track):
			continue
		var stage = sheet.current_stage()
		if stage == null:
			sheet.close(false)
			continue
		if not stage.is_rm_active() or stage.is_processing():
			_fail("%s RM: stills on a Timer, _process off (rm %s, process %s)" % [track, stage.is_rm_active(), stage.is_processing()])
		var i0 = stage.rm_index()
		var s0 := _sounds.size()
		await _wait(K_UiBoosts.RM_STEP_SEC + 0.3)
		if stage.rm_index() == i0:
			_fail("%s RM: the still changes every %.1f s" % [track, K_UiBoosts.RM_STEP_SEC])
		if stage.is_processing():
			_fail("%s RM: _process stays off" % track)
		if _sounds.size() != s0:
			_fail("%s RM: no sound, heard %s" % [track, str(_sounds.slice(s0))])
		sheet.close(false)
		await _frames(2)
		if stage.is_rm_active():
			_fail("%s RM: the timer stops when the sheet closes" % track)
	_gs.set("reduce_motion", false)


func _done() -> void:
	TouchDrive.reset()
	CampSmokeUtil.restore_save(self, _backup)
	if _fails > 0:
		push_error("boost_track_sheet_smoke: %d failure(s)" % _fails)
		quit(1)
		return
	print("boost_track_sheet_smoke OK")
	quit(0)

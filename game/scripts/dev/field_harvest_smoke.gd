extends SceneTree

## FIX-TEL-7c (2026-12-09): berba cvijeća na Home polju.
##  A. Domen: spreman na početku, coini po rijetkosti, faza po runu i po satu, save → load.
##  B. Polje: pravi tap (push_input) na ★3 cvijet daje coine i pravi sivi ★1 izdanak; tap na
##     izdanak ne daje ništa i pokaže oblačić; dva runa → cvijet opet ★3; tap na zemlju kaže
##     koju vrstu treba uzgojiti; povlačenje preko cvijeta ne bere.
##  C. FIX-TEL-8b: sjeme uz berbu („Basket full" jednom dnevno); tap s injektovanim bacanjem → 1 sjeme
##     te vrste u korpi, novčići i sjeme se raspu (ScatterBurst u hubu), brojači čekaju zadnji komad.
##  D. FIX-TEL-9c (bug „cvijeće ne pušta ništa" = dnevni stropovi 60 coina / 6 sjemena): BEZ stropova —
##     30 berbi u danu sve daju coine; svako mjesto najviše 1 sjeme dnevno (sutra opet); mjesto koje nije
##     palo baca i na sljedećoj berbi; migracija starih saveova (7c / 8b ključevi), save → load dana
##     sjemena, prune starih dana; polje: 3 kruga punog polja tapom → svaka berba plati i raspe coine.
## S MM_OUT snimi polje s mješavinom faza i rasipanje usred leta (prozor).
## Bug sivila (Pip njuši cvijet koji se bere): field_grey_smoke.gd.
## Build 23: čeka STANJE, ne vrijeme (greske-katalog #115). Tap je pritisak i puštanje u istom
## frejmu (polje broji tap samo do TAP_MS = 650 ms po satu), let novčića se prati svaki frejm.

## Build 23 (F4): najduže brojanje coina u headeru (CoinCountUp.MAX_SEC).
const COUNT_UP_SEC := 0.6
const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const DOMAIN := preload("res://scripts/economy/field_harvest.gd")
const DEBUG_GD := "res://scripts/autoload/game_state_debug.gd"

var _backup := ""
var _failed := false
var _had_flags := false
var _flags_backup := ""


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("field_harvest_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _check_domain() -> void:
	var d = DOMAIN.new(null)
	var now := 1_800_000_000
	if int(d.stage("country_bloom", 3, now)) != DOMAIN.READY:
		_fail("an untouched spot must be ready")
	if int(d.pick("country_bloom", 3, 1, now)) != 2:
		_fail("rarity 1 pays 2 coins")
	if int(d.stage("country_bloom", 3, now)) != 0:
		_fail("a picked spot starts as a grey sprout")
	if int(d.pick("country_bloom", 3, 1, now)) != -1:
		_fail("a sprout can't be picked")
	d.note_run()
	if int(d.stage("country_bloom", 3, now)) != 1:
		_fail("one run = one step")
	d.note_run()
	if int(d.stage("country_bloom", 3, now)) != DOMAIN.READY:
		_fail("two runs = ready again")
	d.pick("country_bloom", 5, 3, now)
	if int(d.stage("country_bloom", 5, now + DOMAIN.STEP_SEC - 1)) != 0:
		_fail("just under one step of time = still a sprout")
	if int(d.stage("country_bloom", 5, now + DOMAIN.STEP_SEC)) != 1:
		_fail("one step of time = bud")
	d.note_run()
	if int(d.stage("country_bloom", 5, now + DOMAIN.STEP_SEC)) != DOMAIN.READY:
		_fail("a run and a step of time add up")
	if int(d.secs_to_next("country_bloom", 5, now + 600)) != DOMAIN.STEP_SEC - 600:
		_fail("secs to next step")
	# FIX-TEL-9c: bez dnevnog stropa coina — 30 berbi u jednom danu (svaka poslije 2 runa) sve plate.
	var e = DOMAIN.new(null)
	var total := 0
	var paid := 0
	for i in 30:
		e.note_run()
		e.note_run()
		var c := int(e.pick("s", i % 13, 3, now))
		total += maxi(0, c)
		if c == DOMAIN.coins_for_rarity(3):
			paid += 1
	if paid != 30 or total != 30 * DOMAIN.coins_for_rarity(3):
		_fail("no daily coin cap: 30 picks must all pay (paid %d, total %d)" % [paid, total])
	for gone in ["DAILY_COIN_CAP", "DAILY_SEED_CAP"]:
		if (DOMAIN as Script).get_script_constant_map().has(gone):
			_fail("%s must be gone (owner: no limits)" % gone)
	for gone_fn in ["coins_left_today", "take_cap_note", "seeds_left_today", "note_seeds"]:
		if e.has_method(gone_fn):
			_fail("%s must be gone with the caps" % gone_fn)
	# Save → load.
	var f = DOMAIN.new(null)
	f.apply_from_save(JSON.parse_string(JSON.stringify(d.to_save_dict())))
	if int(f.runs_total) != int(d.runs_total) or int(f.stage("country_bloom", 5, now)) != int(d.stage("country_bloom", 5, now)):
		_fail("save round trip")
	d.prune(now + DOMAIN.STEP_SEC * 3)
	if not (d.picked as Dictionary).is_empty():
		_fail("prune drops ready spots")
	# FIX-TEL-8b / 9c: sjeme uz berbu — šansa (injektovano bacanje), najviše 1 po mjestu dnevno.
	var g = DOMAIN.new(null)
	g.seed_roll = func() -> float: return DOMAIN.SEED_CHANCE - 0.01
	if not bool(g.roll_seed("s", 0, "2026-12-09")):
		_fail("a roll under SEED_CHANCE gives a seed")
	g.seed_roll = func() -> float: return DOMAIN.SEED_CHANCE
	if bool(g.roll_seed("s", 0, "2026-12-09")):
		_fail("a roll at SEED_CHANCE gives no seed")
	# Mjesto koje danas nije palo baca i na sljedećoj berbi (ništa nije zabilježeno).
	g.seed_roll = func() -> float: return 0.0
	if not bool(g.roll_seed("s", 0, "2026-12-09")):
		_fail("a spot that missed keeps rolling the same day")
	g.note_seed("s", 0, "2026-12-09")
	for _i in 5:
		if bool(g.roll_seed("s", 0, "2026-12-09")):
			_fail("a spot drops at most one seed a day")
			break
	if not bool(g.roll_seed("s", 1, "2026-12-09")) or not bool(g.roll_seed("frost_orchard", 0, "2026-12-09")):
		_fail("the once-a-day rule is per spot and per season")
	if not bool(g.roll_seed("s", 0, "2026-12-10")):
		_fail("the spot drops again the next day")
	# Sve mjesto po mjesto: 13 mjesta × 3 kruga u danu, bacanje uvijek „pogodi" → tačno 13 sjemena.
	var seeds_day := 0
	for _round in 3:
		for spot in 13:
			if bool(g.roll_seed("country_bloom", spot, "2026-12-11")):
				g.note_seed("country_bloom", spot, "2026-12-11")
				seeds_day += 1
	if seeds_day != 13:
		_fail("13 spots, 3 rounds: expected 13 seeds (one per spot) got %d" % seeds_day)
	if not bool(g.take_bag_note("2026-12-10")) or bool(g.take_bag_note("2026-12-10")):
		_fail("basket-full note shows once a day")
	var h = DOMAIN.new(null)
	h.apply_from_save(JSON.parse_string(JSON.stringify(g.to_save_dict())))
	if bool(h.can_drop_seed("country_bloom", 4, "2026-12-11")) or not bool(h.can_drop_seed("country_bloom", 4, "2026-12-12")):
		_fail("seed days save round trip")
	if str(h.bag_note_day) != "2026-12-10":
		_fail("bag note save round trip")
	h.prune(now, "2026-12-12")
	if not (h.seed_days as Dictionary).is_empty():
		_fail("prune drops seed days that are not today")
	# Stari saveovi: 7c (day / coins / cap_note) i 8b (seeds_day / seeds) — strop je pun, ali se više
	# ne čita: mjesta su spremna, sjeme pada, runovi i ubrana mjesta ostaju.
	var old = DOMAIN.new(null)
	old.apply_from_save({"field_harvest": {"runs": 4, "day": "2026-12-09", "coins": 60, "cap_note": "2026-12-09",
		"seeds_day": "2026-12-09", "seeds": 6, "bag_note": "", "picked": {"country_bloom": {"2": [now, 4]}}}})
	old.seed_roll = func() -> float: return 0.0
	if int(old.runs_total) != 4 or int(old.stage("country_bloom", 2, now)) != 0:
		_fail("an old save keeps runs and picked spots")
	if int(old.pick("country_bloom", 7, 2, now)) != DOMAIN.coins_for_rarity(2):
		_fail("an old save with a full coin cap still pays")
	if not bool(old.roll_seed("country_bloom", 7, "2026-12-09")):
		_fail("an old save with a full seed cap still drops seeds")
	var saved: Dictionary = old.to_save_dict()["field_harvest"]
	for k in ["day", "coins", "cap_note", "seeds_day", "seeds"]:
		if saved.has(k):
			_fail("old cap key '%s' must not be written back" % k)
	var bad = DOMAIN.new(null)
	bad.apply_from_save({"field_harvest": {"seed_days": {"s": {"0": 5, "1": ""}, "x": "junk"}, "picked": []}})
	if not (bad.seed_days as Dictionary).is_empty() or not (bad.picked as Dictionary).is_empty():
		_fail("broken seed_days / picked in a save load as empty")


## Tap bez povlačenja: pritisak i puštanje u istom frejmu (pod opterećenjem 2 frejma traju duže od
## TAP_MS pa bi to bilo „držanje"). Povlačenje ide kroz frejmove (ono ionako ne smije brati).
func _tap(pos: Vector2, drag: Vector2 = Vector2.ZERO, after: int = 3) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	down.global_position = pos
	root.push_input(down, true)
	if drag != Vector2.ZERO:
		await _frames(2)
		for k in range(1, 7):
			var mv := InputEventMouseMotion.new()
			mv.position = pos + drag * (float(k) / 6.0)
			mv.global_position = mv.position
			mv.relative = drag / 6.0
			mv.button_mask = MOUSE_BUTTON_MASK_LEFT
			root.push_input(mv, true)
			await _frames(1)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = pos + drag
	up.global_position = up.position
	root.push_input(up, true)
	await _frames(after)


## „Run" (note_run + refresh_growth) tek kad nijedan cvijet nije usred berbe: polje preskoči cvijet
## koji se klanja (0,8 s). U igri run traje duže od berbe; pod opterećenjem test bi ga preduhitrio.
func _runs_after_picks(field: Node, harvest: Variant, runs: int) -> void:
	await SmokeWait.until(func() -> bool: return not bool(field.call("_any_flower_picking")), 10.0)
	for _r in runs:
		harvest.note_run()
	field.call("refresh_growth")


func _flower(field: Node, spot: int) -> Control:
	return field.get_node_or_null("MeadowSpot_%d" % spot) as Control


func _spot_of_type(gs: Node, type_id: String) -> int:
	var spots: Array = load("res://scripts/visual/ui_seasons.gd").spots("country_bloom")
	var roster: Array = (gs.call("get_season_def", "country_bloom")).seed_type_ids
	for i in spots.size():
		if str(roster[int(spots[i][3])]) == type_id:
			return i
	return -1


## Koje mjesto bi tap_at pogodio na `at` (isti redoslijed: zadnje dijete prvo) — za poruku o grešci.
func _hit_name(field: Control, at: Vector2) -> String:
	var cm: Dictionary = (field.get_script() as Script).get_script_constant_map()
	var pad := float(cm["HIT_PAD"])
	var hmin := float(cm["HIT_MIN"])
	var kids := field.get_children()
	for k in range(kids.size() - 1, -1, -1):
		var c := kids[k] as Control
		if c == null or not c.has_meta("spot_index") or c.is_queued_for_deletion():
			continue
		var r := c.get_global_rect().grow(pad)
		if r.size.x < hmin:
			r = r.grow_individual((hmin - r.size.x) * 0.5, 0.0, (hmin - r.size.x) * 0.5, 0.0)
		if r.size.y < hmin:
			r = r.grow_individual(0.0, hmin - r.size.y, 0.0, 0.0)
		if r.has_point(at):
			return "%s (spot %d, rect %s)" % [c.name, int(c.get_meta("spot_index")), str(c.get_global_rect())]
	return "none"


## Bug s telefona: poslije ~2 kruga punog polja u danu berba je davala 0 coina i 0 sjemena (strop).
## Ovdje: 3 kruga (svaki poslije 2 runa) — svaka berba plati po rijetkosti, sjeme pada najviše
## jednom po mjestu (bacanje „uvijek pogodi" → tačno 1 po izraslom mjestu u danu), brojači stignu
## (ništa ne ostane „u zraku").
func _check_no_cap_taps(gs: Node, hub: Node, field: Control, harvest: Variant) -> void:
	harvest.seed_roll = func() -> float: return 0.0
	var spots_all: Array = load("res://scripts/visual/ui_seasons.gd").spots("country_bloom")
	var picks := 0
	var coins_total := 0
	var seeds_total := 0
	var seeded_spots := {}
	var bag0 := int(gs.call("sum_seed_bag_only"))
	var grown_n := 0
	for round_i in 3:
		await _runs_after_picks(field, harvest, 2)
		# Izdanci izrastu animacijom — čekaj dok svako izraslo mjesto ne prikaže ★3 (najviše 30 s;
		# petlja izlazi čim je sve spremno). Bilo je 4 s: pod punim CPU-om (2026-12-23, kapija
		# builda 22) test je padao i na kodu bez izmjena (A/B), jer animacije nisu stigle; 10 s
		# nije bilo dosta uz 8–14 tuđih Godota (2026-12-25, #115).
		var grown_spots: Array[int] = []
		var t_settle := Time.get_ticks_msec()
		while true:
			await _wait(0.2)
			grown_spots.clear()
			var all_ready := true
			for i in spots_all.size():
				var g := _flower(field, i)
				if g == null or g.is_queued_for_deletion():
					continue
				grown_spots.append(i)
				if not bool(g.call("is_ready_to_pick")):
					all_ready = false
			if all_ready or Time.get_ticks_msec() - t_settle > 30000:
				break
		if Time.get_ticks_msec() - t_settle > 4000:
			print("field_harvest_smoke: round %d took %d ms to grow (machine busy)" % [round_i + 1, Time.get_ticks_msec() - t_settle])
		if round_i == 0:
			grown_n = grown_spots.size()
		for i in grown_spots:
			var fl := _flower(field, i)
			if not bool(fl.call("is_ready_to_pick")):
				_fail("round %d spot %d: two runs after the last pick the bloom must be ready again" % [round_i + 1, i])
				continue
			var w0 := int(gs.get("wallet_coins"))
			var s0 := int(gs.call("sum_seed_bag_only"))
			var can_seed := bool(gs.call("field_can_drop_seed", "country_bloom", i))
			var at := fl.get_global_rect().get_center()
			var hit := _hit_name(field, at)
			var t_tap := Time.get_ticks_msec()
			await _tap(at)
			t_tap = Time.get_ticks_msec() - t_tap
			var gain := int(gs.get("wallet_coins")) - w0
			var want := FieldHarvestDomain.coins_for_rarity(int(gs.call("get_seed_rarity", str(fl.get("type_id")))))
			if gain != want:
				_fail("round %d spot %d: a grown bloom must always pay %d, got %d (tap %d ms at %s, hit-test → %s, hovered %s)" % [
					round_i + 1, i, want, gain, t_tap, str(at.round()), hit, str(root.gui_get_hovered_control())])
			var seeds := int(gs.call("sum_seed_bag_only")) - s0
			if seeds != (1 if can_seed else 0):
				_fail("round %d spot %d: seed %d (spot could drop today: %s)" % [round_i + 1, i, seeds, str(can_seed)])
			if seeds > 0:
				seeded_spots[i] = int(seeded_spots.get(i, 0)) + seeds
			picks += 1
			coins_total += gain
			seeds_total += seeds
		await _wait(ScatterBurst.duration(ScatterBurst.MAX_PER_BURST) + 0.4)
	# Zadnji komadi rasipanja slete (pod opterećenjem let traje duže od pauze iznad).
	var burst_end: Node = hub.call("get_harvest_burst")
	var coins_end := hub.get("coins_label") as Label
	await SmokeWait.until(func() -> bool:
		return (burst_end == null or int(burst_end.call("active_pieces")) == 0) \
			and coins_end.text == UiChrome.format_count(int(gs.get("wallet_coins"))), 15.0)
	if grown_n < 10 or picks != grown_n * 3:
		_fail("no-cap rounds: every grown bloom (%d) picked in each of 3 rounds — got %d picks" % [grown_n, picks])
	for spot in seeded_spots:
		if int(seeded_spots[spot]) != 1:
			_fail("spot %d dropped %d seeds in one day (max 1)" % [int(spot), int(seeded_spots[spot])])
	if int(gs.call("sum_seed_bag_only")) - bag0 != seeds_total:
		_fail("seed bag must hold every dropped seed (bag %d → %d, dropped %d, bag %s)" % [
			bag0, int(gs.call("sum_seed_bag_only")), seeds_total, str(gs.get("seed_bag"))])
	# Build 23 (F4): header odbroji naviše poslije zadnjeg novčića (najviše CoinCountUp.MAX_SEC).
	await _wait(COUNT_UP_SEC + 0.1)
	var coins_label := hub.get("coins_label") as Label
	if coins_label.text != UiChrome.format_count(int(gs.get("wallet_coins"))):
		_fail("after all bursts the coin counter must show the wallet (%s)" % coins_label.text)
	if str(field.call("get_bubble_text")) == "Field coins full today":
		_fail("the daily-cap bubble must be gone")
	print("field_harvest_smoke: no-cap rounds — %d picks, %d coins, %d seeds (one per spot)" % [picks, coins_total, seeds_total])
	harvest.seed_roll = func() -> float: return 1.0


func _run() -> void:
	var gs: Node = root.get_node("GameState")
	await process_frame
	# Build 21: razvojna vreća („Test seeds") dolije korpu (1 → 100) — to je bio „flaky" pad
	# „seed bag must hold every dropped seed". Isključena za test, vraća se na kraju.
	var dbg = load(DEBUG_GD)
	_had_flags = FileAccess.file_exists(dbg.DEV_FLAGS_PATH)
	_flags_backup = FileAccess.get_file_as_string(dbg.DEV_FLAGS_PATH) if _had_flags else ""
	dbg.set_test_bag_enabled(false)
	_check_domain()

	gs.set("tutorial_complete", true)
	gs.set("reduce_motion", false)
	gs.set("skip_debug_season_unlock", true)
	gs.call("reset_seasons_to_s1")
	gs.call("set_active_season", "country_bloom")
	var harvest = gs.get("field_harvest")
	harvest.reset()
	var grown: Dictionary = gs.get("crystal_stash_domain").grown
	grown.clear()
	for t in ["clover", "daisy", "buttercup", "tulip", "pumpkin"]:
		grown[t] = 1
	# Sunflower nije uzgojen → njegova mjesta su zemlja.
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	# Stranice huba se učitavaju u pozadini (pod opterećenjem i 40+ s): čeka stranicu, ne 2,5 s.
	var menu: Node = await SmokeWait.hub_page(MetaHubPages.MAIN)
	if menu == null:
		_fail("hub pages did not load")
		CampSmokeUtil.restore_save(self, _backup)
		quit(1)
		return
	await _frames(4)
	var hub: Node = current_scene
	var stage: Node = menu.get_node("%SeasonStage")
	stage.call("open_season_field", "country_bloom", false)
	var field: Control = stage.get_node("%SeasonField")
	await SmokeWait.until(func() -> bool: return bool(field.call("is_harvest_on")), 10.0)
	await _wait(0.5)
	field.call("_stop_wander")
	if not bool(field.call("is_harvest_on")):
		_fail("the open field must take taps")

	# --- tap na ★3 (pumpkin, rijetkost 3 → 5 coina) ---
	var spot := _spot_of_type(gs, "pumpkin")
	var fl := _flower(field, spot)
	if fl == null:
		_fail("pumpkin spot %d not grown" % spot)
	else:
		var before := int(gs.get("wallet_coins"))
		var bag_before := int((gs.get("seed_bag") as Dictionary).get("pumpkin", 0))
		var seeds_before := int(gs.call("sum_seed_bag_only"))
		harvest.seed_roll = func() -> float: return 0.0
		var coins_label := hub.get("coins_label") as Label
		var seeds_label := hub.get("seeds_label") as Label
		var burst: Node = hub.call("get_harvest_burst")
		await _tap(fl.get_global_rect().get_center(), Vector2.ZERO, 0)
		# FIX-TEL-8b: nagrada je odmah u GameStateu, a brojači čekaju zadnji komad rasipanja.
		# Let traje < 1 s, a pod opterećenjem i 3 frejma toliko: prati se SVAKI frejm leta —
		# najviše komada u zraku, i šta brojači pokazuju dok komadi lete.
		var fly := {"peak": 0, "coins": "", "seeds": ""}
		var watch := func() -> bool:
			var n := int(burst.call("active_pieces")) if burst != null else 0
			fly["peak"] = maxi(int(fly["peak"]), n)
			if n > 0 and str(fly["coins"]).is_empty():
				fly["coins"] = coins_label.text
				fly["seeds"] = seeds_label.text
			return int(fly["peak"]) > 0 and n == 0
		var landed: bool = await SmokeWait.until(watch, 10.0)
		if burst == null:
			_fail("the hub must own the harvest ScatterBurst")
		elif int(fly["peak"]) < 2:
			_fail("coins + seed must scatter (live pieces %d)" % int(fly["peak"]))
		if str(fly["coins"]) != UiChrome.format_count(before):
			_fail("coin counter must wait for the last coin (shows %s)" % str(fly["coins"]))
		if str(fly["seeds"]) != UiChrome.format_count(seeds_before):
			_fail("seed counter must wait for the seed (shows %s)" % str(fly["seeds"]))
		if int((gs.get("seed_bag") as Dictionary).get("pumpkin", 0)) != bag_before + 1:
			_fail("a lucky pick puts one seed of that type in the basket")
		if not landed:
			_fail("the scatter never landed (pieces %d)" % (int(burst.call("active_pieces")) if burst else -1))
		await SmokeWait.until(func() -> bool:
			return coins_label.text == UiChrome.format_count(int(gs.get("wallet_coins"))) \
				and seeds_label.text == UiChrome.format_count(int(gs.call("sum_seed_bag_only"))), 5.0)
		if coins_label.text != UiChrome.format_count(int(gs.get("wallet_coins"))):
			_fail("coin counter after the last coin: %s" % coins_label.text)
		if seeds_label.text != UiChrome.format_count(int(gs.call("sum_seed_bag_only"))):
			_fail("seed counter after the seed: %s" % seeds_label.text)
		if burst != null and int(burst.call("active_pieces")) != 0:
			_fail("all pieces must land")
		harvest.seed_roll = func() -> float: return 1.0
		var got := int(gs.get("wallet_coins")) - before
		if got != 5:
			_fail("picking a rare bloom pays 5, got %d" % got)
		await SmokeWait.until(func() -> bool:
			var g := _flower(field, spot)
			return g != null and int(g.get("plant_tier")) == 1 and bool(g.get("grey")), 5.0)
		fl = _flower(field, spot)
		if fl == null or int(fl.get("plant_tier")) != 1 or not bool(fl.get("grey")):
			_fail("a picked bloom turns into a grey T1 sprout")
		# Tap na izdanak: ništa, oblačić.
		before = int(gs.get("wallet_coins"))
		await _tap(fl.get_global_rect().get_center(), Vector2.ZERO, 0)
		if int(gs.get("wallet_coins")) != before:
			_fail("a sprout pays nothing")
		var txt := str(field.call("get_bubble_text"))
		if not txt.begins_with("Blooms after 2 cleared levels"):
			_fail("sprout bubble: '%s'" % txt)
		# Dva runa → opet ★3.
		await _runs_after_picks(field, harvest, 1)
		await SmokeWait.until(func() -> bool:
			var g := _flower(field, spot)
			return g != null and int(g.get("plant_tier")) == 2 and not bool(g.get("grey")), 8.0)
		fl = _flower(field, spot)
		if int(fl.get("plant_tier")) != 2 or bool(fl.get("grey")):
			_fail("one run → coloured T2 bud (tier %d grey %s)" % [int(fl.get("plant_tier")), str(fl.get("grey"))])
		await _runs_after_picks(field, harvest, 1)
		await SmokeWait.until(func() -> bool:
			var g := _flower(field, spot)
			return g != null and bool(g.call("is_ready_to_pick")), 10.0)
		fl = _flower(field, spot)
		if not bool(fl.call("is_ready_to_pick")):
			_fail("two runs → ready again")

	# --- povlačenje preko cvijeta ne bere ---
	var clover := _flower(field, _spot_of_type(gs, "clover"))
	if clover:
		var b2 := int(gs.get("wallet_coins"))
		await _tap(clover.get_global_rect().get_center(), Vector2(0, 140))
		await _wait(0.4)
		if int(gs.get("wallet_coins")) != b2 or not bool(clover.call("is_ready_to_pick")):
			_fail("a drag across a bloom must not pick it")

	# --- zemlja ---
	var soil := field.get_node_or_null("MeadowSoil_%d" % _spot_of_type(gs, "sunflower")) as Control
	if soil == null:
		_fail("sunflower spot should be soil")
	else:
		await _tap(soil.get_global_rect().get_center(), Vector2.ZERO, 0)
		var t2 := str(field.call("get_bubble_text"))
		if t2 != "Grow %s to T3 in the Arena" % str(gs.call("get_seed_display_name", "sunflower")):
			_fail("soil bubble: '%s'" % t2)
		# P14 (vlasnik 2026-12-24): oblačić ne smije preći na sljedeću stranicu. Prije ispravke je
		# ostajao nad Campom (Home pauziran → tajmer stao); provjera je prije isteka 1,6 s.
		await _tap(soil.get_global_rect().get_center(), Vector2.ZERO, 0)
		if str(field.call("get_bubble_text")).is_empty():
			_fail("soil bubble must show before leaving Home")
		hub.call("go_to_page", MetaHubPages.CAMP)
		await _wait(0.9)
		var bub := field.get_node_or_null("FieldBubble") as CanvasItem
		if bub == null or bub.visible:
			_fail("the field bubble must hide when the player leaves Home (it followed to Camp)")
		hub.call("go_to_page", MetaHubPages.MAIN)
		await _wait(1.0)
		await SmokeWait.until(func() -> bool: return bool(field.call("is_harvest_on")), 10.0)
		if not bool(field.call("is_harvest_on")):
			_fail("back on Home the field must take taps again")

	# --- D: FIX-TEL-9c — bez stropa: 3 kruga punog polja PRAVIM tapom (stari kod: od 2. kruga 0) ---
	await _check_no_cap_taps(gs, hub, field, harvest)

	# --- slika: mješavina faza ---
	var out := OS.get_environment("MM_OUT")
	if not out.is_empty():
		var tulip := _spot_of_type(gs, "tulip")
		var daisy := _spot_of_type(gs, "daisy")
		for s in [tulip, daisy]:
			var f2 := _flower(field, s)
			if f2:
				await _tap(f2.get_global_rect().get_center())
				await _wait(1.0)
		harvest.note_run()
		harvest.pick("country_bloom", _spot_of_type(gs, "buttercup"), 1, int(Time.get_unix_time_from_system()))
		field.call("refresh_growth")
		await _wait(0.8)
		var f3 := _flower(field, tulip)
		if f3:
			await _tap(f3.get_global_rect().get_center())
		await _wait(0.4)
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(out)
		root.get_texture().get_image().save_png(out.path_join("field_harvest.png"))
		print("captured field_harvest")
		# FIX-TEL-8b: rasipanje usred leta (novčići + sjeme) — veliki pumpkin naprijed.
		harvest.seed_roll = func() -> float: return 0.0
		var pumpkins: Array[int] = []
		var all_spots: Array = load("res://scripts/visual/ui_seasons.gd").spots("country_bloom")
		for i in all_spots.size():
			var fp := _flower(field, i)
			if fp and str(fp.get("type_id")) == "pumpkin" and bool(fp.call("is_ready_to_pick")):
				pumpkins.append(i)
		if not pumpkins.is_empty():
			await _tap(_flower(field, pumpkins[pumpkins.size() - 1]).get_global_rect().get_center())
			for k in 2:
				await _wait(0.14 if k == 0 else 0.2)
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out.path_join("field_harvest_burst_%d.png" % k))
			print("captured field_harvest_burst")

	var dbg_end = load(DEBUG_GD)
	if _had_flags:
		var f := FileAccess.open(dbg_end.DEV_FLAGS_PATH, FileAccess.WRITE)
		f.store_string(_flags_backup)
		f.close()
	elif FileAccess.file_exists(dbg_end.DEV_FLAGS_PATH):
		DirAccess.remove_absolute(dbg_end.DEV_FLAGS_PATH)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("field_harvest_smoke FAILED")
		quit(1)
		return
	print("field_harvest_smoke OK")
	quit(0)

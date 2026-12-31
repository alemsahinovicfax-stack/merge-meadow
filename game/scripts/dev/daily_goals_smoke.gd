extends SceneTree

## Build 23 · G1 Daily Goals (DG-01) na pravom hubu, PRAVI InputEventScreenTouch kroz viewport:
##   1. pločica „Goals" (UiHomeField.GOALS_RECT, ispod Gifta) tek poslije tutorijala, ne preklapa
##      Gift / Boosts / Basket / ime sezone / hint;
##   2. run (begin_fresh_run + finish_run), Arena merge i berba na polju pomjeraju zadatke; gotov
##      zadatak pali tačku na pločici i na tabu Home (HomeNews „goals");
##   3. tap na pločicu otvara modal „Daily goals" (3 reda + bonus + Close), goals_open jednom dnevno;
##   4. tap na Claim: +20 coina, zvuk seed_pick + gift, coini se raspu (hubov ScatterBurst), red
##      pokupljen; drugi tap ništa; sva tri → bonus +40 i +3 sjemenke aktivne sezone; „New goals
##      tomorrow"; tačke se gase;
##   5. tap van panela (scrim) zatvara; odlazak sa stranice zatvara;
##   6. ponoć (stari dan u saveu): nepokupljeno se samo doda, novi zadaci, poruka „Added from
##      yesterday" jednom;
##   7. svi naslovi / „gdje" / brojač stanu u red (sve vrste i ciljevi);
##   8. Reduce motion: red ne poskakuje, jedan coin leti ravno, zvuk ostaje;
##   9. modal i pločica na ekranu na 1080×1920, 1080×2400 i 1440×1920.
## Pokretanje: godot --headless --audio-driver Dummy --path game -s res://scripts/dev/daily_goals_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const NEWS := "res://scripts/ui/home_news.gd"
const DG := "res://scripts/economy/daily_goals.gd"
const PANEL := "res://scripts/ui/daily_goals_panel.gd"
const POPUPS := "res://scripts/visual/ui_popups.gd"
const HOME_FIELD := "res://scripts/visual/ui_home_field.gd"
const SWIPE_GROUP := "block_hub_swipe"
const SID := "country_bloom"
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1440, 1920)]

var _backup := ""
var _failed := false
var _gs: Node
var _news: GDScript
var _hub: Node
var _home: Node
var _stage: Node
var _heard: Array[String] = []
var _events: Array[String] = []
var _claims: Array = []
## Komadi ScatterBursta koji su sletjeli (broji signal, ne zavisi od brzine mašine).
var _landed := 0
var _landed_last := false


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("daily_goals_smoke: %s" % msg)
	print("daily_goals_smoke FAIL: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _tap(pos: Vector2) -> void:
	_touch(pos, true)
	await _frames(2)
	_touch(pos, false)
	await _frames(3)


func _dg() -> Object:
	return _gs.get("daily_goals")


func _wallet() -> int:
	return int(_gs.get("wallet_coins"))


func _tile() -> Control:
	return _home.get("goals_button") as Control


func _panel() -> Node:
	return _home.call("get_goals_panel")


func _home_tab() -> Node:
	return (_hub.get("_tabs") as Array)[MetaHubPages.MAIN]


func _reasons() -> Array:
	return _news.call("reasons")


## Ništa drugo na Homeu ne čeka (Gift otvoren, Pipov poklon uzet, nema coina za Boosts, korpa
## viđena, polje ubrano) — da je „goals" jedini razlog tačke na tabu Home.
func _others_off() -> void:
	_gs.set("last_daily_chest_day", str(_gs.call("_today_key")))
	# Build 23 · G4 / G3: Pip na čistom saveu drži poklon (razlog `pip_gift`) — integracija.
	var gift := _gs.get("daily_gift") as Object
	gift.set("pip_day", str(_gs.call("_today_key")))
	gift.set("last_seen_day", str(_gs.call("_today_key")))
	gift.set("comeback_days", 0)
	_gs.set("garden_crystal_stash", {})
	_gs.set("loadout_type_id", "")
	(_gs.get("crystal_stash_domain").grown as Dictionary).clear()
	(_gs.get("field_harvest") as Object).call("reset")
	(_gs.get("cosmetics") as Object).call("mark_wardrobe_seen")


## Današnji zadaci po mjeri testa: [[vrsta, cilj], …].
func _fixed(spec: Array) -> void:
	_gs.call("ensure_daily_goals")
	var dg := _dg()
	var goals: Array = dg.get("goals")
	goals.clear()
	for e in spec:
		goals.append({"k": str(e[0]), "t": int(e[1]), "p": 0, "c": false})
	dg.set("bonus_claimed", false)


## Pločica se osvježi sama (1 × u s); čekaj da tačka dođe u stanje `want`.
## Stanje, ne vrijeme (#115): rok 8 s (bio 3 s) — osvježavanje ide po delti, pod opterećenjem kasni.
func _expect_tile_dot(want: bool, label: String) -> void:
	var dot_is := func() -> bool:
		return bool(_tile().call("is_dot_visible")) == want and (_tile().call("notify_dot") as CanvasItem).visible == want
	if await SmokeWait.until(dot_is, 8.0):
		return
	_fail("%s: Goals tile dot should be %s" % [label, "on" if want else "off"])


## Stanje, ne vrijeme (#115): rok 8 s (bio 3 s) — tačke taba se osvježe jednom u sekundi (po delti).
func _expect_tab_dot(want: bool, label: String) -> void:
	if await SmokeWait.until(func() -> bool: return bool(_home_tab().call("is_badge_dot_on")) == want, 8.0):
		return
	_fail("%s: Home tab dot should be %s (reasons %s)" % [label, "on" if want else "off", _reasons()])


## Modal otvoren / zatvoren (spor frejm pod opterećenjem; hub javi odlazak s Homea tek poslije
## HOME_LEFT_DELAY_SEC). Stanje, ne vrijeme (#115): rok 8 s (bio 3 s).
func _await_open(want: bool) -> bool:
	return await SmokeWait.until(func() -> bool: return bool(_home.call("is_daily_goals_open")) == want, 8.0)


func _open_by_tap(label: String) -> void:
	if bool(_home.call("is_daily_goals_open")):
		_fail("%s: modal should be closed before the tap" % label)
	await _tap(_tile().get_global_rect().get_center())
	if not await _await_open(true):
		_fail("%s: a tap on the Goals tile should open the Daily goals modal" % label)
	await _wait(0.6)   # animacija otvaranja (rect-ovi na mjestu)


func _claim_tap(slot: int, label: String) -> void:
	var btn: Control = _panel().call("claim_button", slot)
	if btn == null or not btn.is_visible_in_tree():
		_fail("%s: Claim on row %d should be visible" % [label, slot])
		return
	await _tap(btn.get_global_rect().get_center())


func _watch_burst(burst: Node) -> void:
	_landed = 0
	_landed_last = false
	if burst != null and not burst.is_connected("piece_arrived", _on_piece_arrived):
		burst.connect("piece_arrived", _on_piece_arrived)


func _on_piece_arrived(_tag: Variant, _index: int, last: bool) -> void:
	_landed += 1
	if last:
		_landed_last = true


## Čeka zadnji komad leta. Stanje, ne vrijeme (#115): rok 8 s (bio 4 s), gornja granica za spor laptop.
func _await_landed() -> bool:
	return await SmokeWait.until(func() -> bool: return _landed_last, 8.0)


func _row_state(slot: int) -> String:
	return str((_panel().call("row", slot) as Node).call("state"))


func _hub_page(index: int) -> Node:
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node("Page_%d" % index)


## Vraća false kad hub nije došao (test tada staje).
func _enter_home() -> bool:
	var old: Node = _hub
	_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
	# Stanje, ne vrijeme (#115): stranice huba se učitavaju u pozadini (pod punim CPU-om i 20+ s).
	# Ponovni ulazak: promjena scene ide odloženo, pa prvo čekaj da stari hub ode iz stabla.
	if old != null:
		await SmokeWait.until(func() -> bool: return not is_instance_valid(old) or not old.is_inside_tree(), 30.0)
	_home = await SmokeWait.hub_page(MetaHubPages.MAIN)
	if _home == null:
		_fail("hub never loaded")
		return false
	await _frames(2)
	_hub = current_scene
	_stage = _home.get_node("%SeasonStage")
	_stage.call("open_season_field", SID, false)
	await _wait(1.0)
	return true


func _run() -> void:
	_gs = root.get_node("GameState")
	_news = load(NEWS) as GDScript
	await process_frame
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", SID)
	_gs.call("mark_tutorial_complete")
	_gs.set("wallet_coins", 0)
	_dg().call("reset")
	_others_off()
	_gs.connect("daily_goals_event", func(n: String, _p: Dictionary) -> void: _events.append(n))
	root.get_node("AudioManager").connect("played", func(id: String) -> void: _heard.append(id))
	var entered: bool = await _enter_home()
	if not entered:
		CampSmokeUtil.restore_save(self, _backup)
		print("daily_goals_smoke FAILED")
		quit(1)
		return
	_others_off()

	await _step_tile()
	await _step_progress()
	await _step_modal_and_claims()
	await _step_close()
	await _step_midnight()
	_step_text_fit()
	await _step_reduce_motion()
	await _step_sizes()

	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("daily_goals_smoke FAILED")
		quit(1)
		return
	print("daily_goals_smoke OK")
	quit(0)


# 1 · pločica ----------------------------------------------------------------------------

func _step_tile() -> void:
	var tile := _tile()
	if tile == null:
		_fail("main_menu should build the Goals tile")
		return
	_gs.set("tutorial_complete", false)
	_home.call("refresh_for_meta_hub")
	if tile.visible or bool(_gs.call("has_daily_goal_reward")):
		_fail("before the tutorial: no Goals tile and no goal reward")
	_gs.set("tutorial_complete", true)
	_home.call("refresh_for_meta_hub")
	await _frames(2)
	if not tile.is_visible_in_tree():
		_fail("after the tutorial the Goals tile should show on the season field")
	# Konstante kroz load (ne ime klase): -s skripta se kompajlira prije autoloada (#46).
	var gr: Rect2i = (load(HOME_FIELD) as GDScript).get_script_constant_map()["GOALS_RECT"]
	var want := Rect2(Vector2(gr.position), Vector2(gr.size))
	if Rect2(tile.position, tile.size) != want:
		_fail("Goals tile should sit at %s, got %s" % [want, Rect2(tile.position, tile.size)])
	var tr := tile.get_global_rect()
	var view := root.get_visible_rect()
	if not view.encloses(tr):
		_fail("Goals tile %s should be on screen %s" % [tr, view])
	for path in ["GiftChest", "BasketButton", "UpgradesButton"]:
		var other := (_home.get("top_chrome") as Node).get_node_or_null(path) as Control
		if other != null and other.is_visible_in_tree() and other.get_global_rect().intersects(tr):
			_fail("Goals tile overlaps %s (%s vs %s)" % [path, tr, other.get_global_rect()])
	if bool(tile.call("is_dot_visible")):
		_fail("fresh goals: no dot on the tile")
	if not tile.is_in_group(SWIPE_GROUP):
		_fail("Goals tile on the open field should block the hub swipe (like the other tiles)")
	print("daily_goals_smoke: tile %s" % tr)


# 2 · napredak ---------------------------------------------------------------------------

func _step_progress() -> void:
	_fixed([["runs", 1], ["merge", 2], ["harvest", 1]])
	_events.clear()
	await _wait(1.2)
	if bool(_tile().call("is_dot_visible")) or _reasons().has("goals"):
		_fail("nothing done yet: no dot")
	# Run: kao pravi kraj runa (finish_run), nivo 1, 12 coina.
	_gs.set("run_is_endless", false)
	_gs.call("begin_fresh_run")
	_gs.call("finish_run", {"clover": 2}, 12, false, 60.0)
	_others_off()
	if not bool(_dg().call("is_done", 0)):
		_fail("finish_run should finish 'Play a run'")
	# Arena: T2 merge + T3 cvijet = 2 spajanja.
	_gs.call("note_arena_daily_event", "merge_t2")
	_gs.call("note_arena_daily_event", "make_t3")
	if not bool(_dg().call("is_done", 1)):
		_fail("two Arena merges should finish 'Merge 2 times'")
	# Berba na polju.
	var res: Dictionary = _gs.call("field_pick", SID, 0, "clover")
	if int(res.get("coins", -1)) < 0 or not bool(_dg().call("is_done", 2)):
		_fail("a field pick should finish 'Pick a bloom' (pick %s)" % res)
	_others_off()
	_gs.set("wallet_coins", 0)
	if _events.count("goal_done") != 3:
		_fail("three goal_done events expected, got %s" % [_events])
	await _expect_tile_dot(true, "goals ready")
	if int(_tile().call("done_count")) != 3:
		_fail("tile pips should show 3 done, got %d" % int(_tile().call("done_count")))
	if _reasons() != ["goals"]:
		_fail("HomeNews should name only 'goals', got %s" % [_reasons()])
	await _expect_tab_dot(true, "goals ready")


# 3–4 · modal i claim -------------------------------------------------------------------

func _step_modal_and_claims() -> void:
	_events.clear()
	await _open_by_tap("first open")
	var panel := _panel()
	if panel == null:
		_fail("modal has no goals panel")
		return
	panel.connect("claimed", func(s: int, c: int, n: int) -> void: _claims.append([s, c, n]))
	for slot in 4:
		if panel.call("row", slot) == null:
			_fail("row %d missing" % slot)
			return
	var close_btn: Control = panel.call("close_button")
	if close_btn == null or not close_btn.is_visible_in_tree():
		_fail("Close button should show")
	if _events.count("goals_open") != 1:
		_fail("goals_open once on the first open, got %s" % [_events])
	for slot in 3:
		if _row_state(slot) != "ready":
			_fail("row %d should be ready, is %s" % [slot, _row_state(slot)])
	# Bonus se otvori čim su sva tri zadatka gotova (ne tek pokupljena).
	if _row_state(3) != "ready":
		_fail("all three goals done: bonus should be ready, is %s" % _row_state(3))
	var tomorrow := panel.get_node("TomorrowNote") as Control
	if tomorrow.visible:
		_fail("'New goals tomorrow' only after everything is claimed")

	# Claim reda 0 pravim dodirom.
	_heard.clear()
	var burst: Node = _hub.call("get_harvest_burst")
	_watch_burst(burst)
	await _claim_tap(0, "claim 0")
	if _wallet() != 20 or _row_state(0) != "claimed":
		_fail("Claim should add 20 coins once (wallet %d, row %s)" % [_wallet(), _row_state(0)])
	if not _heard.has("seed_pick") or not _heard.has("gift"):
		_fail("claim should sound like a harvest: seed_pick + gift (heard %s)" % [_heard])
	if burst == null or not await _await_landed():
		_fail("coins should scatter to the header (hub ScatterBurst)")
	elif _landed < 2:
		_fail("coins should scatter as several pieces, got %d" % _landed)
	if (_panel().call("claim_button", 0) as Control).visible:
		_fail("Claim button should hide after the claim")
	# Drugi tap na isto mjesto: ništa.
	await _tap((_panel().call("row", 0) as Control).get_global_rect().get_center())
	if _wallet() != 20:
		_fail("a second tap must not pay again (wallet %d)" % _wallet())
	var coins_label: Label = _hub.get("coins_label")
	# Stanje, ne vrijeme (#115): header se poslije zadnjeg novčića još odbrojava (0,25–0,6 s) — čekaj
	# broj 20 (rok 5 s), ne 1,3 s.
	await SmokeWait.until(func() -> bool:
		return coins_label.text.replace(",", "").replace(".", "").replace(" ", "") == "20", 5.0)
	if coins_label.text.replace(",", "").replace(".", "").replace(" ", "") != "20":
		_fail("header coins should reach 20 after the flight ('%s')" % coins_label.text)

	await _claim_tap(1, "claim 1")
	await _claim_tap(2, "claim 2")
	if _wallet() != 60:
		_fail("three claims = 60 coins, wallet %d" % _wallet())
	if _row_state(3) != "ready" or tomorrow.visible:
		_fail("bonus still waits for its tap (is %s)" % _row_state(3))
	var seed_type := str(_gs.call("_daily_goals_seed_type"))
	var bag_before := int((_gs.get("seed_bag") as Dictionary).get(seed_type, 0))
	await _claim_tap(3, "bonus")
	if _wallet() != 100:
		_fail("bonus should add 40 coins (wallet %d)" % _wallet())
	var bag_after := int((_gs.get("seed_bag") as Dictionary).get(seed_type, 0))
	if bag_after - bag_before != 3:
		_fail("bonus should add 3 %s seeds (bag %d → %d)" % [seed_type, bag_before, bag_after])
	if _claims.size() != 4 or int(_claims[3][0]) != 3 or int(_claims[3][1]) != 40 or int(_claims[3][2]) != 3:
		_fail("panel.claimed should report 3 goals + bonus (got %s)" % [_claims])
	if _events.count("goals_bonus") != 1:
		_fail("goals_bonus once (events %s)" % [_events])
	if not tomorrow.visible or _row_state(3) != "claimed":
		_fail("everything claimed: 'New goals tomorrow' shows, bonus claimed")
	_others_off()
	_gs.set("wallet_coins", 0)
	await _expect_tile_dot(false, "all claimed")
	await _expect_tab_dot(false, "all claimed")


# 5 · zatvaranje -------------------------------------------------------------------------

func _step_close() -> void:
	var modal: Control = _home.get("goals_overlay")
	var outside := (modal.get("scrim") as Control).get_global_rect().position + Vector2(40.0, 40.0)
	if (modal.get("panel") as Control).get_global_rect().has_point(outside):
		_fail("scrim probe point lands on the panel")
	await _tap(outside)
	if not await _await_open(false):
		_fail("a tap outside the panel should close the modal")
	_events.clear()
	await _open_by_tap("second open")
	if _events.has("goals_open"):
		_fail("goals_open is sent once a day, not on every open")
	# Android Back (greske-katalog #232): zatvara prozor kao tap van, a polje ispod ostaje otvoreno.
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	if not await _await_open(false):
		_fail("Back should close the Daily goals modal")
	await _wait(0.8)
	if not bool(_gs.get("home_season_field_open")):
		_fail("Back with the modal open should not close the season field under it")
		_stage.call("open_season_field", SID, false)
		await _wait(1.0)
	await _open_by_tap("open after Back")
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	if not await _await_open(false):
		_fail("leaving Home should close the modal")
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _wait(0.8)
	if not _tile().is_visible_in_tree():
		_fail("back on Home the Goals tile should show again")


# 6 · ponoć ------------------------------------------------------------------------------

func _step_midnight() -> void:
	# Jučerašnji zadaci: dva gotova, nepokupljena (+40), bonus ne (treći nije gotov).
	_fixed([["runs", 1], ["levels", 1], ["merge", 6]])
	var dg := _dg()
	var goals: Array = dg.get("goals")
	goals[0]["p"] = 1
	goals[1]["p"] = 1
	dg.set("day", "2000-01-01")
	_gs.set("wallet_coins", 0)
	# Pločica sama pogleda (1 × u s) i otvori novi dan.
	# Stanje, ne vrijeme (#115): rok 8 s (bio 3 s) — pogled ide po delti, pod opterećenjem kasni.
	await SmokeWait.until(func() -> bool: return str(dg.get("day")) != "2000-01-01", 8.0)
	if str(dg.get("day")) != str(_gs.call("_today_key")):
		_fail("the Home tile should roll the new day by itself")
	if _wallet() != 40:
		_fail("unclaimed goals from yesterday should be added (wallet %d, want 40)" % _wallet())
	if int(dg.call("done_count")) != 0 or (dg.get("goals") as Array).size() != 3:
		_fail("new day: three fresh goals")
	await _open_by_tap("after midnight")
	if not bool(_panel().call("has_carry_note")):
		_fail("the modal should say 'Added from yesterday' once")
	var lab := _panel().get_node_or_null("CarryNote/CarryText") as Label
	if lab == null or lab.text.find("40") < 0:
		_fail("carry note should name +40 (%s)" % (lab.text if lab else "missing"))
	_home.call("close_daily_goals", false)
	await _open_by_tap("after midnight, again")
	if bool(_panel().call("has_carry_note")):
		_fail("the carry note shows only once")
	_home.call("close_daily_goals", false)
	await _frames(2)


# 7 · tekst stane ------------------------------------------------------------------------

func _step_text_fit() -> void:
	var panel_s := load(PANEL) as GDScript
	var pop := load(POPUPS) as GDScript
	var k := panel_s.get_script_constant_map()
	var targets: Dictionary = (load(DG) as GDScript).get_script_constant_map()["TARGETS"]
	var text_room := float(k["W"]) - float(k["TEXT_X"]) - float(k["PAD_X"]) - float(k["RIGHT_W"]) - 8.0
	var bar_end := float(k["TEXT_X"]) + float(k["BAR_W"]) + 16.0
	for kind in targets:
		for t in (targets[kind] as Array):
			var title := str(panel_s.call("goal_title", kind, int(t)))
			var where := str(panel_s.call("goal_where", kind))
			var tw := float(pop.call("text_w", 900, float(k["TITLE_PX"]), title))
			var ww := float(pop.call("text_w", 800, float(k["WHERE_PX"]), where))
			if tw > text_room or ww > text_room:
				_fail("'%s' / '%s' does not fit (%.0f / %.0f px, room %.0f)" % [title, where, tw, ww, text_room])
			var count := "%d / %d" % [int(t), int(t)]
			var cw := float(pop.call("text_w", 900, float(k["COUNT_PX"]), count))
			if bar_end + cw > float(k["W"]) - float(k["PAD_X"]) - float(k["RIGHT_W"]):
				_fail("counter '%s' runs into the reward column" % count)
			if where.is_empty() or title == kind:
				_fail("kind %s has no text" % kind)
	for s in [str(k["S_BONUS"]), str(k["S_BONUS_SUB"])]:
		if float(pop.call("text_w", 900, float(k["TITLE_PX"]), s)) > text_room:
			_fail("'%s' does not fit" % s)


# 8 · Reduce motion ----------------------------------------------------------------------

func _step_reduce_motion() -> void:
	_gs.set("reduce_motion", true)
	_fixed([["runs", 1], ["levels", 1], ["merge", 6]])
	var goals: Array = _dg().get("goals")
	goals[0]["p"] = 1
	await _open_by_tap("reduce motion")
	_heard.clear()
	var wallet := _wallet()
	var burst: Node = _hub.call("get_harvest_burst")
	await _wait(1.2)   # prethodni letovi slete
	_watch_burst(burst)
	await _claim_tap(0, "reduce motion")
	var row: Control = _panel().call("row", 0)
	if _wallet() != wallet + 20:
		_fail("Reduce motion: claim still pays (wallet %d)" % _wallet())
	if not _heard.has("gift"):
		_fail("Reduce motion: claim is still heard (%s)" % [_heard])
	if row.scale != Vector2.ONE:
		_fail("Reduce motion: the row must not pop (scale %s)" % row.scale)
	if not await _await_landed():
		_fail("Reduce motion: the coin should still fly to the header")
	elif _landed != 1:
		_fail("Reduce motion: one coin flies straight, %d pieces landed" % _landed)
	elif not _heard.has("reward_tick"):
		_fail("Reduce motion: the coin should really fly and land with a tick (heard %s)" % [_heard])
	await _frames(4)
	if row.scale != Vector2.ONE:
		_fail("Reduce motion: the row must not pop (scale %s)" % row.scale)
	_home.call("close_daily_goals", false)
	_gs.set("reduce_motion", false)
	await _frames(2)


# 9 · tri omjera -------------------------------------------------------------------------

func _step_sizes() -> void:
	for size in SIZES:
		root.size = size
		_gs.call("_apply_tall_screen")
		await _frames(2)
		var entered: bool = await _enter_home()
		if not entered:
			return
		_fixed([["runs", 2], ["run_coins", 100], ["merge", 10]])
		var goals: Array = _dg().get("goals")
		goals[0]["p"] = 2
		goals[1]["p"] = 40
		_dg().set("carry", {"coins": 60, "seeds": 0, "type": ""})
		var tag := "%dx%d" % [size.x, size.y]
		var view := root.get_visible_rect()
		if not view.encloses(_tile().get_global_rect()):
			_fail("%s: Goals tile off screen (%s in %s)" % [tag, _tile().get_global_rect(), view])
		await _open_by_tap(tag)
		var modal: Control = _home.get("goals_overlay")
		var panel_r := (modal.get("panel") as Control).get_global_rect()
		if not view.encloses(panel_r):
			_fail("%s: Daily goals panel %s should fit the screen %s" % [tag, panel_r, view])
		for slot in 4:
			var r := (_panel().call("row", slot) as Control).get_global_rect()
			if not panel_r.encloses(r):
				_fail("%s: row %d %s outside the panel %s" % [tag, slot, r, panel_r])
		var close_r := (_panel().call("close_button") as Control).get_global_rect()
		if not panel_r.encloses(close_r):
			_fail("%s: Close button outside the panel" % tag)
		print("daily_goals_smoke: %s view %s panel %s" % [tag, view.size, panel_r])
		_home.call("close_daily_goals", false)
		await _frames(2)

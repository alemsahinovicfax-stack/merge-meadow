extends SceneTree

## Build 24 § 8.8 (D9 + F2) — sezona spremna, na pravom hubu, pravim dodirom (InputEventScreenTouch /
## ScreenDrag kroz Input.parse_input_event, kao prst na telefonu):
##   1. Frost Orchard spremna (2500 coina, 40 ★3 Country Blooma) → tačka na tabu Home, poruka
##      „Frost Orchard is ready to unlock!" jednom; pilula poruke stane u karticu za svaku sezonu;
##   2. prevlačenje kartice na Frost Orchard → tačka u gornjem desnom uglu kartice, mint kvačice u oba
##      čipa uslova; tačka na tabu Home se gasi (kartica otvorena); vraćanjem i ponovnim dolaskom
##      tačke na kartici više nema;
##   3. promjena stanja (coini ispod cijene) → nema kvačice coina ni tačke; ponovo dovoljno → tačka
##      se vraća; poruka se ne ponavlja;
##   4. Camp: tačka na Unlock dok igrač nije otvorio karticu na Homeu, kvačica na kraju pune trake;
##   5. sve besplatne otključane (sljedeća je plaćena tema) → bez tačke i kvačica.
##   godot --headless --path game -s res://scripts/dev/season_ready_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SeasonReady := preload("res://scripts/economy/season_ready.gd")
const NEWS := "res://scripts/ui/home_news.gd"
const S1 := "country_bloom"
const S2 := "frost_orchard"

var _backup := ""
var _failed := false
var _gs: Node
var _news: GDScript
var _hub: Node
var _stage: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("season_ready_smoke: %s" % msg)
	print("season_ready_smoke FAIL: %s" % msg)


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
	Input.parse_input_event(ev)


## Kanvas (globalne koordinate kontrole) → koordinate prozora za InputEvent.
func _screen(p: Vector2) -> Vector2:
	return root.get_final_transform() * p


## Prst preko kartice sezone: dx < 0 → sljedeća sezona.
func _swipe_card(dx: float) -> void:
	var card: Control = _stage.get("season_card")
	var c := card.get_global_rect().get_center()
	var from := _screen(c - Vector2(dx * 0.5, 0.0))
	var to := _screen(c + Vector2(dx * 0.5, 0.0))
	_touch(from, true)
	await _frames(2)
	var prev := from
	for i in range(1, 13):
		var p := from.lerp(to, float(i) / 12.0)
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = p
		ev.relative = p - prev
		ev.velocity = (p - prev) * 60.0
		Input.parse_input_event(ev)
		prev = p
		await process_frame
	_touch(to, false)
	await _frames(2)
	var t0 := Time.get_ticks_msec()
	while bool(_stage.call("is_busy")) and Time.get_ticks_msec() - t0 < 3000:
		await process_frame
	await _frames(3)


func _home_tab() -> Node:
	return (_hub.get("_tabs") as Array)[MetaHubPages.MAIN]


func _reasons() -> Array:
	return _news.call("reasons")


## Hub osvježava tačke tabova jednom u sekundi — čeka do 3 s.
func _expect_tab_dot(want: bool, label: String) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3000:
		if bool(_home_tab().call("is_badge_dot_on")) == want:
			return
		await process_frame
	_fail("%s: Home tab dot should be %s (reasons %s)" % [label, "on" if want else "off", _reasons()])


## Sve druge tačke na tabu Home ugašene, da tačku pali samo sezona. Isti spisak kao u
## home_tab_news_smoke: i Pipov poklon (G4) i dnevni zadaci (G1) — na čistom saveu bi inače gorjeli.
func _all_off() -> void:
	_gs.set("last_daily_chest_day", str(_gs.call("_today_key")))
	(_gs.get("daily_gift") as Object).set("pip_day", str(_gs.call("_today_key")))
	(_gs.get("daily_gift") as Object).set("last_seen_day", str(_gs.call("_today_key")))
	(_gs.get("daily_gift") as Object).set("comeback_days", 0)
	_gs.set("wallet_coins", 0)
	_gs.set("garden_crystal_stash", {})
	_gs.set("loadout_type_id", "")
	(_gs.get("crystal_stash_domain").grown as Dictionary).clear()
	(_gs.get("field_harvest") as Object).call("reset")
	(_gs.get("cosmetics") as Object).call("mark_wardrobe_seen")
	_goals_all_claimed()


## Dnevni zadaci pokupljeni (kao u home_tab_news_smoke), da run ili berba u testu ne upale „goals".
func _goals_all_claimed() -> void:
	_gs.call("ensure_daily_goals")
	var dg: Object = _gs.get("daily_goals")
	for g in (dg.get("goals") as Array):
		g["p"] = int(g["t"])
		g["c"] = true
	dg.set("bonus_claimed", true)


## Coini i ★3 Country Blooma (uslov Frost Orcharda se broji u njegovom ★3 cvijetu).
func _fund(coins: int, stars: int) -> void:
	var star3 := str(_gs.get("seasons_domain").call("star3_type_id_for_season", S1))
	_gs.set("wallet_coins", coins)
	_gs.set("garden_crystal_stash", {star3: stars} if stars > 0 else {})


## ★3 u stashu rastu i na polju (berba bi upalila tab Home) — uberi ih, da tačku pali samo sezona.
func _pick_all(season_id: String) -> void:
	var spots: Array = UiSeasons.spots(season_id)
	var pool: Array = (_gs.call("get_season_def", season_id) as Object).get("seed_type_ids")
	for i in spots.size():
		var spec: Array = spots[i]
		_gs.call("field_pick", season_id, i, str(pool[clampi(int(spec[3]), 0, pool.size() - 1)]))


func _ready_obj() -> Object:
	return _gs.get("season_ready") as Object


## Ista tačka kao svuda u igri (Build 22 P7): NotifyDot, crvena, rub 4, diše na shaderu.
func _std_dot(what: String, dot: NotifyDot) -> void:
	if dot == null or not dot.is_on():
		_fail("%s: NotifyDot should be on" % what)
		return
	var mat := dot.material as ShaderMaterial
	if mat == null or not (mat.get_shader_parameter("dot_color") as Color).is_equal_approx(NotifyDot.RED):
		_fail("%s: the dot should be the shared red NotifyDot" % what)
	if not dot.is_moving():
		_fail("%s: the dot should breathe without Reduce motion" % what)
	var c := dot.dot_center_global()
	var vw := float(root.get_visible_rect().size.x)
	if c.x + float(NotifyDot.SIZE) * 0.5 > vw + 0.5:
		_fail("%s: the dot leaves the screen (center x %.1f)" % [what, c.x])


func _card_dot_on() -> bool:
	return bool(_stage.call("has_badge"))


func _chip_checks() -> Array:
	var content: Object = _stage.call("get_card_content")
	return content.call("chip_checks") if content != null else []


func _run() -> void:
	_gs = root.get_node("GameState")
	_news = load(NEWS) as GDScript
	await process_frame
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", S1)
	_gs.call("mark_tutorial_complete")
	_all_off()
	(_gs.get("level_path_domain") as Object).call("reset")
	_ready_obj().call("reset")
	var def2: Object = _gs.call("get_season_def", S2)
	var cost := int(def2.get("coins_cost"))
	var need := int(def2.get("t3_flowers_required"))
	_fund(cost, need)
	_pick_all(S1)
	_fund(cost, need)
	_gs.set("last_daily_chest_day", str(_gs.call("_today_key")))
	if str(_ready_obj().call("ready_id")) != S2:
		_fail("setup: Frost Orchard should be ready with %d coins and %d ★3" % [cost, need])
		return _finish()

	# 1 · Home: tačka na tabu, poruka jednom
	_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
	await _wait(2.5)
	_hub = current_scene
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var home: Node = host.get_node("Page_%d" % MetaHubPages.MAIN)
	_stage = home.get_node("%SeasonStage")
	if not _reasons().has("season_ready"):
		_fail("HomeNews should list season_ready (got %s)" % _reasons())
	await _expect_tab_dot(true, "season ready")
	var want_toast := SeasonReady.toast_text(str(def2.get("display_name")))
	if str(_stage.call("get_toast_text")) != want_toast:
		_fail("Home should say '%s' once (got '%s')" % [want_toast, str(_stage.call("get_toast_text"))])
	if not bool((_ready_obj().get("toasted") as Dictionary).get(S2, false)):
		_fail("the toast should be remembered in the save (season_ready_toast)")
	var card_w := UiHomeV3.card_rect_at(0.0, UiHomeV3.PAGE).size.x
	for d in SeasonCatalog.free_defs_sorted():
		var w := PopupToast.pill_width(SeasonReady.toast_text(d.display_name), true)
		if w > card_w:
			_fail("toast for %s is %.0f px, wider than the card (%.0f)" % [d.id, w, card_w])
	if str(_stage.call("viewed_id")) != S1:
		_fail("Home should open on the active season card (got %s)" % str(_stage.call("viewed_id")))
	if _card_dot_on() and not bool(_gs.call("has_level_reward_ready", S1)):
		_fail("the active (unlocked) season card should have no ready dot")

	# 2 · prst na karticu Frost Orcharda: tačka u uglu, kvačice, tab se gasi
	await _swipe_card(-460.0)
	if str(_stage.call("viewed_id")) != S2:
		_fail("a swipe left should show Frost Orchard (got %s)" % str(_stage.call("viewed_id")))
		return _finish()
	if not _card_dot_on():
		_fail("the ready season card should show the dot while the player looks at it")
	else:
		var dot: NotifyDot = _stage.call("badge_dot")
		_std_dot("Home card", dot)
		var card: Control = _stage.get("season_card")
		var cr := card.get_global_rect()
		var dc := dot.get_global_rect().get_center()
		if dc.x < cr.get_center().x or dc.y > cr.get_center().y:
			_fail("the card dot should sit in the top-right corner (dot %s, card %s)" % [str(dc), str(cr)])
	if _chip_checks() != [true, true]:
		_fail("both requirement chips should carry the mint check (got %s)" % str(_chip_checks()))
	if bool(_ready_obj().call("dot_on")):
		_fail("opening the card should mark the season as seen")
	if not bool((_ready_obj().get("seen") as Dictionary).get(S2, false)):
		_fail("seen should be saved (season_ready_seen)")
	await _expect_tab_dot(false, "card opened")
	await _swipe_card(460.0)
	if str(_stage.call("viewed_id")) != S1:
		_fail("a swipe right should go back to Country Bloom")
	await _swipe_card(-460.0)
	if _card_dot_on():
		_fail("coming back to a seen card: no dot")
	if _chip_checks() != [true, true]:
		_fail("the checks stay while the requirement is met")

	# 3 · promjena stanja: coini ispod cijene → bez kvačice i tačke; opet dovoljno → tačka se vraća
	var t0 := Time.get_ticks_msec()
	while str(_stage.call("get_toast_text")) != "" and Time.get_ticks_msec() - t0 < 6000:
		await process_frame
	_fund(cost - 1, need)
	_stage.call("refresh")
	await _frames(3)
	if _chip_checks() != [false, true]:
		_fail("coins short: only the ★3 chip keeps its check (got %s)" % str(_chip_checks()))
	if _card_dot_on():
		_fail("not ready any more: no dot on the card")
	await _expect_tab_dot(false, "coins short")
	if not (_ready_obj().get("seen") as Dictionary).is_empty():
		_fail("seen should be forgotten once the season stops being ready")
	_fund(cost, need)
	_stage.call("refresh")
	await _frames(3)
	if not _card_dot_on():
		_fail("ready again while the card is open: the dot is back on the card")
	if str(_stage.call("get_toast_text")) == want_toast:
		_fail("the ready toast is once per season, not again after a state change")
	# Kartica je otvorena (igrač je gleda), pa tab ostaje ugašen.
	await _expect_tab_dot(false, "ready again, card open")

	# 4 · Camp: tačka na Unlock i kvačice na punim trakama
	await _swipe_card(460.0)
	_fund(cost - 1, need)
	_ready_obj().call("dot_on")
	_fund(cost, need)
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _wait(0.6)
	var camp: Node = host.get_node("Page_%d" % MetaHubPages.CAMP)
	var link: Node = camp.get_node_or_null("%SeasonLinkCard")
	if link == null:
		_fail("Camp season link card missing")
		return _finish()
	link.call("refresh")
	await _frames(2)
	if str(link.call("get_season_id")) != S2:
		_fail("Camp card should show Frost Orchard (got %s)" % str(link.call("get_season_id")))
	if not bool(link.call("has_ready_dot")):
		_fail("Camp: the Unlock button should carry the ready dot")
	else:
		_std_dot("Camp Unlock", link.get_node("%SeasonLinkUnlock").get_node("SeasonReadyDot") as NotifyDot)
	if link.call("bar_checks_visible") != [true, true]:
		_fail("Camp: both full bars should end in a check (got %s)" % str(link.call("bar_checks_visible")))
	await _expect_tab_dot(true, "Camp does not mark the season as seen")
	_fund(cost - 1, need)
	link.call("refresh")
	await _frames(2)
	if link.call("bar_checks_visible") != [false, true]:
		_fail("Camp: coins short, only the ★3 bar keeps its check (got %s)" % str(link.call("bar_checks_visible")))
	if bool(link.call("has_ready_dot")):
		_fail("Camp: not ready, no dot")

	# 5 · sve besplatne otključane: plaćena tema nije „spremna"
	var unlocked: Array = _gs.get("seasons_domain").get("unlocked")
	for d in SeasonCatalog.free_defs_sorted():
		if not unlocked.has(d.id):
			unlocked.append(d.id)
	_gs.set("wallet_coins", 999999)
	link.call("refresh")
	await _frames(2)
	if str(_ready_obj().call("ready_id")) != "":
		_fail("no free season left: nothing is ready")
	if _reasons().has("season_ready"):
		_fail("a paid theme must not light the Home tab")
	if bool(link.call("has_ready_dot")):
		_fail("Camp: a paid theme has no ready dot")
	if link.call("bar_checks_visible").has(true):
		_fail("Camp: the paid offer shows no bar checks")
	_finish()


func _finish() -> void:
	_gs.set("reduce_motion", false)
	var t0 := Time.get_ticks_msec()
	while BackgroundLoad.in_progress() > 0 and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("season_ready_smoke FAILED")
		quit(1)
		return
	print("season_ready_smoke OK")
	quit(0)

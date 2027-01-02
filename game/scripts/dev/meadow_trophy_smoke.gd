extends SceneTree

## Build 23 · D3 — vijenac pune livade na pravom hubu (build-23/ember-fen-trofej.md § D3):
##  A. dok fali jedna vrsta (zemlja na polju) nema vijenca, kartica kaže „Meadow 11 / 13";
##  B. zadnja vrsta izraste (povratak iz Arene → refresh_growth): vijenac uđe POSLIJE rasta cvijeća,
##     u sredini gore ispod imena, ne preklapa Gift / Boosts / Basket; pilula „Claim 300";
##  C. tab Home gori samo zbog trofeja (berba ubrana), kartica sezone ima tačku i „Meadow complete";
##     ponovno otvaranje polja: vijenac stoji odmah (ulaz se ne ponavlja u sesiji);
##  D. PRAVI dodir (InputEventScreenTouch) na pilulu: +300 coina, pilula nestane, vijenac ostane,
##     tačke se ugase; drugi dodir ništa ne daje;
##  E. Reduce motion: ulaz bez odskoka (skala 1), samo fade.
## Pokretanje: godot --headless --audio-driver Dummy --path game -s res://scripts/dev/meadow_trophy_smoke.gd
## S MM_OUT=<folder> (prozor van ekrana) snimi polje s vijencem prije i poslije claima.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
## Skripte koje zovu GameState se učitavaju u _run (katalog #108: -s skripta se prevodi prije autoloada).
const NEWS := "res://scripts/ui/home_news.gd"
const BADGE := "res://scripts/ui/meadow_trophy_badge.gd"
const TROPHY := "trophy"
const SID := "country_bloom"
const MISSING := "sunflower"

var _backup := ""
var _failed := false
var _gs: Node
var _hub: Node
var _stage: Node
var _menu: Node
var _news: GDScript
var _badge_gd: GDScript


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("meadow_trophy_smoke: %s" % msg)


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _tap_touch(pos: Vector2) -> void:
	_touch(pos, true)
	await _frames(2)
	_touch(pos, false)
	await _frames(3)


func _badge() -> Variant:
	return _menu.get("meadow_trophy")


func _reasons() -> Array:
	return _news.call("reasons")


func _field() -> Node:
	return _stage.get_node("%SeasonField")


func _home_dot_on() -> bool:
	return bool((_hub.get("_tabs") as Array)[MetaHubPages.MAIN].call("is_badge_dot_on"))


func _expect_dot(want: bool, label: String) -> void:
	# Stanje, ne vrijeme (#115): tačke se osvježe jednom u sekundi (po delti) — rok 8 s, ne 3 s.
	if await SmokeWait.until(func() -> bool: return _home_dot_on() == want, 8.0):
		return
	_fail("%s: Home tab dot should be %s (reasons %s)" % [label, "on" if want else "off", _reasons()])


func _strip_texts(sid: String) -> Array:
	var out: Array = []
	for item in (_stage.call("_card_data", sid) as Dictionary).get("strip", []):
		out.append(str((item as Dictionary).get("text", "")))
	return out


func _pick_all(sid: String) -> void:
	var spots: Array = UiSeasons.spots(sid)
	var pool: Array = (_gs.call("get_season_def", sid) as Object).get("seed_type_ids")
	for i in spots.size():
		var spec: Array = spots[i]
		_gs.call("field_pick", sid, i, str(pool[clampi(int(spec[3]), 0, pool.size() - 1)]))
	_gs.set("wallet_coins", 0)


func _grow(sid: String, skip: String = "") -> void:
	var grown: Dictionary = _gs.get("crystal_stash_domain").grown
	for tp in (_gs.call("get_season_def", sid) as Object).get("seed_type_ids"):
		if str(tp) != skip:
			grown[str(tp)] = 1


## Ekran (viewport) tačka iz lokalne tačke bedža.
func _screen(badge: Control, local: Vector2) -> Vector2:
	return badge.get_global_transform_with_canvas() * local


func _capture(name: String) -> void:
	var out := OS.get_environment("MM_OUT")
	if out.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(out)
	var tag := OS.get_environment("MM_TAG")
	root.get_texture().get_image().save_png(out.path_join(name + ("_" + tag if not tag.is_empty() else "") + ".png"))
	print("meadow_trophy_smoke: captured %s" % name)


func _run() -> void:
	_gs = root.get_node("GameState")
	_news = load(NEWS) as GDScript
	_badge_gd = load(BADGE) as GDScript
	await process_frame
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	(_gs.get("seasons_domain").get("unlocked") as Array).append("frost_orchard")
	_gs.call("set_active_season", SID)
	_gs.call("mark_tutorial_complete")
	_gs.set("last_daily_chest_day", str(_gs.call("_today_key")))
	# Build 23 · G4 / G3: Pip na čistom saveu drži poklon (razlog `pip_gift`) — integracija.
	var gift := _gs.get("daily_gift") as Object
	gift.set("pip_day", str(_gs.call("_today_key")))
	gift.set("last_seen_day", str(_gs.call("_today_key")))
	gift.set("comeback_days", 0)
	# Build 23 · G1: današnji zadaci već pokupljeni — berba u testu ne smije upaliti razlog `goals`.
	_gs.call("ensure_daily_goals")
	var dg := _gs.get("daily_goals") as Object
	for g in (dg.get("goals") as Array):
		g["p"] = int(g["t"])
		g["c"] = true
	dg.set("bonus_claimed", true)
	_gs.set("wallet_coins", 0)
	_gs.set("garden_crystal_stash", {})
	_gs.set("loadout_type_id", "")
	(_gs.get("crystal_stash_domain").grown as Dictionary).clear()
	(_gs.get("field_harvest") as Object).call("reset")
	(_gs.get("meadow_trophies") as Object).call("reset")
	(_gs.get("level_path_domain") as Object).call("reset")
	(_gs.get("cosmetics") as Object).call("mark_wardrobe_seen")
	_badge_gd.call("reset_presented")
	_grow(SID, MISSING)

	_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
	# Stanje, ne vrijeme (#115): stranice huba se učitavaju u pozadini (pod punim CPU-om i 20+ s).
	_menu = await SmokeWait.hub_page(MetaHubPages.MAIN)
	if _menu == null:
		_fail("hub never loaded")
		_finish()
		return
	await _frames(2)
	_hub = current_scene
	_stage = _menu.get_node("%SeasonStage")
	_stage.call("open_season_field", SID, false)
	await _wait(1.2)
	var badge: Variant = _badge()
	if badge == null:
		_fail("MainMenu must build the MeadowTrophy badge")
		_finish()
		return

	# --- A: jedna vrsta fali ---
	if badge.visible:
		_fail("A: no wreath while %s was never grown" % MISSING)
	var strip := _strip_texts(SID)
	if not strip.has("Meadow 11 / 13"):
		_fail("A: card strip should count 11 / 13, got %s" % strip)
	if _reasons().has(TROPHY):
		_fail("A: no trophy reason yet")

	# --- B: zadnja vrsta izraste dok je polje otvoreno (povratak iz Arene) ---
	(_gs.get("crystal_stash_domain").grown as Dictionary)[MISSING] = 1
	_field().call("refresh_growth")
	# Stanje, ne vrijeme (#115): refresh_growth sinhrono pripremi vijenac (alpha 0) i pusti rast
	# (0,42 s) — provjera odmah, bez frejma (2 frejma pod opterećenjem = rast je već gotov).
	if not badge.visible or badge.modulate.a > 0.01:
		_fail("B: the wreath waits invisible while the new blooms grow (visible %s, alpha %.2f)" % [badge.visible, badge.modulate.a])
	if not bool(_field().call("is_any_flower_growing")):
		_fail("B: the new %s spots should be growing" % MISSING)
	# Stanje, ne vrijeme (#115): ulaz (0,45 s) jedan dug frejm može cijelog preskočiti, pa se „ulaz je
	# bio" čita iz stanja: pop_in ostavi tween u bedžu (_fx_tween), prepare_pop ga obriše. Svaki
	# frejm s tim tweenom (prvi i dok traje): cvijeće više ne raste. Rok 10 s.
	var pop := {"seen": false, "growing": false}
	var watch_pop := func() -> bool:
		if badge.get("_fx_tween") != null and (not bool(pop["seen"]) or badge.is_animating()):
			pop["seen"] = true
			if bool(_field().call("is_any_flower_growing")):
				pop["growing"] = true
		return bool(pop["seen"]) and not badge.is_animating()
	await SmokeWait.until(watch_pop, 10.0)
	var saw_pop := bool(pop["seen"])
	if bool(pop["growing"]):
		_fail("B: the wreath must pop only after the blooms finished growing")
	if not saw_pop:
		_fail("B: the wreath should pop in once the meadow is full")
	if not badge.visible or not badge.claimable or absf(badge.modulate.a - 1.0) > 0.01 or badge.scale != Vector2.ONE:
		_fail("B: wreath settled, claimable (visible %s claim %s a %.2f scale %s)" % [badge.visible, badge.claimable, badge.modulate.a, badge.scale])
	var r: Rect2 = badge.get_global_rect()
	if absf(r.get_center().x - 540.0) > 2.0:
		_fail("B: wreath is centred (%s)" % str(r))
	if r.position.y < 92.0:
		_fail("B: wreath must sit under the season name (top %.0f)" % r.position.y)
	var top_chrome: Control = _menu.get("top_chrome")
	for key in ["gift_chest", "upgrades_button", "field_basket", "goals_button", "week_sticker"]:
		var c := _menu.get(key) as Control
		if c != null and c.visible and c.get_global_rect().intersects(r):
			_fail("B: wreath overlaps %s (%s vs %s)" % [key, str(r), str(c.get_global_rect())])
	# Integracija build 24: tagline sezone (§ 8.6) stoji između imena i vijenca (vijenac ide ispod).
	var stage := _menu.get("season_stage") as Control
	var tl: Variant = stage.call("tagline_node") if stage != null and stage.has_method("tagline_node") else null
	if tl is Control and (tl as Control).is_visible_in_tree() and (tl as Control).get_global_rect().intersects(r):
		_fail("B: wreath overlaps the season tagline (%s vs %s)" % [str(r), str((tl as Control).get_global_rect())])
	if badge.get_parent() != top_chrome:
		_fail("B: wreath lives in the field's top chrome (fades with it)")
	if not badge.is_in_group("block_hub_swipe"):
		_fail("B: a tap on the wreath must not start a hub swipe")
	await _capture("trofej_1_claim")

	# --- C: tačke ---
	_pick_all(SID)
	await _wait(0.3)
	var reasons := _reasons()
	if reasons != [TROPHY]:
		_fail("C: only the trophy should wait on Home, got %s" % reasons)
	await _expect_dot(true, "C: trophy waiting")
	_stage.call("close_season_field", false)
	await _wait(0.5)
	if not bool(_stage.call("has_badge")):
		_fail("C: the season card shows a dot while the wreath waits")
	strip = _strip_texts(SID)
	if not strip.has("Meadow complete"):
		_fail("C: card strip should say Meadow complete, got %s" % strip)
	if badge.visible:
		_fail("C: no wreath on the card view")
	_stage.call("open_season_field", SID, false)
	await _wait(1.2)
	if not badge.visible or badge.is_animating() or absf(badge.modulate.a - 1.0) > 0.01:
		_fail("C: reopening the field shows the wreath at once (no second pop this session)")

	# --- D: pravi dodir na pilulu ---
	var w0 := int(_gs.get("wallet_coins"))
	await _tap_touch(_screen(badge, badge.pill_center()))
	var gain := int(_gs.get("wallet_coins")) - w0
	if gain != MeadowTrophyDomain.COINS:
		_fail("D: a touch on Claim pays %d, got %d (hovered %s)" % [MeadowTrophyDomain.COINS, gain, str(root.gui_get_hovered_control())])
	if badge.claimable or badge.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		_fail("D: claimed wreath no longer takes touches")
	# Stanje, ne vrijeme (#115): odskok claima (0,28 s) je gotov kad bedž više ne animira (pilula ode
	# na kraju tweena) — rok 5 s, ne 0,8 s.
	await SmokeWait.until(func() -> bool: return not badge.is_animating(), 5.0)
	if not badge.visible:
		_fail("D: the wreath stays after the claim")
	if absf(badge.size.y - badge.wreath_h()) > 1.0:
		_fail("D: the pill is gone (size %s, wreath %.0f)" % [str(badge.size), badge.wreath_h()])
	if _reasons().has(TROPHY):
		_fail("D: trophy reason off after the claim")
	await _expect_dot(false, "D: claimed")
	await _capture("trofej_2_poslije")
	var w1 := int(_gs.get("wallet_coins"))
	await _tap_touch(_screen(badge, badge.size * 0.5))
	await _wait(0.3)
	if int(_gs.get("wallet_coins")) != w1:
		_fail("D: a second touch pays nothing")
	var saved: Dictionary = JSON.parse_string(str(_gs.call("_build_save_text")))
	if not (saved.get("meadow_trophies", {}) as Dictionary).has(SID):
		_fail("D: the claim is in the save")
	_stage.call("close_season_field", false)
	await _wait(0.5)
	if bool(_stage.call("has_badge")):
		_fail("D: card dot off after the claim")

	# --- E: Reduce motion — Frost Orchard, ulaz bez odskoka ---
	_gs.set("reduce_motion", true)
	_grow("frost_orchard", "frost_snowdrop")
	_gs.call("set_active_season", "frost_orchard")
	_stage.call("open_season_field", "frost_orchard", false)
	await _wait(1.2)
	if badge.visible:
		_fail("E: Frost Orchard is not full yet")
	(_gs.get("crystal_stash_domain").grown as Dictionary)["frost_snowdrop"] = 1
	_field().call("refresh_growth")
	# Stanje, ne vrijeme (#115): ulaz s Reduce motion traje 0,25 s — jedan dug frejm ga cijelog
	# preskoči. „Ulaz je bio" = pop_in ostavio tween (_fx_tween; prepare_pop ga obriše). Skala se gleda
	# od okidača (prepare_pop postavi početnu skalu sinhrono) i svaki frejm do kraja ulaza. Rok 10 s.
	var ent := {"popped": false, "max_scale": 0.0, "bad": -1.0}
	var watch_entry := func() -> bool:
		if badge.get("_fx_tween") != null:
			ent["popped"] = true
		if badge.visible and badge.season_id == "frost_orchard":
			ent["max_scale"] = maxf(float(ent["max_scale"]), badge.scale.x)
			if absf(badge.scale.x - 1.0) > 0.001 and float(ent["bad"]) < 0.0:
				ent["bad"] = badge.scale.x
		return bool(ent["popped"]) and not badge.is_animating() and badge.visible and badge.season_id == "frost_orchard"
	await SmokeWait.until(watch_entry, 10.0)
	var popped := bool(ent["popped"])
	if float(ent["bad"]) >= 0.0:
		_fail("E: Reduce motion — the wreath only fades in (scale %.3f)" % float(ent["bad"]))
	if not popped or not badge.visible or badge.season_id != "frost_orchard":
		_fail("E: Frost Orchard wreath appears (popped %s, visible %s, season %s)" % [popped, badge.visible, badge.season_id])
	_gs.set("reduce_motion", false)
	_finish()


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("meadow_trophy_smoke OK")
	quit(0)

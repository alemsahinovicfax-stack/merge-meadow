extends SceneTree

## Dev (integracija build 24): Home sa SVIM novim stvarima builda 23 + 24 odjednom — pločice Gift
## (niz dana, G2) i Goals (G1), Pip drži poklon (G4), vijenac (D3), naljepnica „This week“ ispod korpe
## (E3), tačke na tabovima: Home (season ready § 8.8 + pokloni), Arena (C3), Shop (novi izgledi,
## kozmetika 2) — plus uvećana traka tabova i kartica spremne sezone (Frost) s tačkom i porukom.
## Provjera: dugmad / oznake Homea (i tagline sezone § 8.6 iznad vijenca D3) se ne preklapaju, sve je unutar stranice, tri tačke na tabovima
## gore, tačka na kartici spremne sezone gori. Ispis „OVERLAP …" / „FAIL …" i izlaz 1.
## BEZ --headless (treba pravo crtanje), prozor van ekrana, bez zvuka, save na kopiji (APPDATA):
##   godot --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 --resolution 506x900
##         --path game -s res://scripts/dev/build24_home_capture.gd
## PNG u $MM_OUT/<MM_TAG>_<stanje>.png (ili %TEMP%/mm_build24_home).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SID := "country_bloom"
const NEXT := "frost_orchard"
const ZOOM := 2.0

var _out := ""
var _tag := ""
var _gs: Node
var _hub: Node
var _home: Node
var _stage: Node
var _field: Control
var _bad := 0


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("%s_%s.png" % [_tag, shot]))
	print("captured ", shot, " viewport ", root.get_visible_rect().size)


## Uvećanje oko pravougaonika (platno ZOOM×), za sitne tačke na tabovima.
func _shot_zoom(shot: String, around: Rect2) -> void:
	var keep := root.canvas_transform
	var v := root.get_visible_rect().size * 0.5
	root.canvas_transform = Transform2D(0.0, Vector2(ZOOM, ZOOM), 0.0, v - around.get_center() * ZOOM)
	await process_frame
	await _shot(shot)
	root.canvas_transform = keep
	await process_frame


func _fail(msg: String) -> void:
	_bad += 1
	print("FAIL ", _tag, " ", msg)


func _find(name: String) -> Control:
	return _home.find_child(name, true, false) as Control


## Dugmad i oznake Homea koje ne smiju preći jedna preko druge.
func _chrome() -> Dictionary:
	var out := {
		"Gift": _find("GiftChest"),
		"Goals": _home.get("goals_button"),
		"Basket": _find("BasketButton"),
		"Boosts": _find("UpgradesButton"),
		"Looks": _home.get("wardrobe_button"),
		"Play": _home.call("get_play_button"),
		"Endless": _find("EndlessPlayButton"),
		"Seasons": _find("SeasonsRowButton"),
		"Trophy": _home.get("meadow_trophy"),
		"Title": _find("SeasonTitle"),
		"ThisWeek": _home.get("week_sticker"),
		"Tagline": _stage.call("tagline_node"),
	}
	var bubble: Variant = _field.call("pip_gift_bubble") if _field.has_method("pip_gift_bubble") else null
	if bubble is Control:
		out["PipGift"] = bubble
	return out


func _check_overlaps(label: String) -> Dictionary:
	var items := _chrome()
	var rects := {}
	var page: Rect2 = root.get_visible_rect()
	for k in items:
		var c: Variant = items[k]
		if c is Control and is_instance_valid(c) and (c as Control).is_visible_in_tree():
			var r := (c as Control).get_global_rect()
			rects[k] = r
			if not page.grow(1.0).encloses(r):
				_fail("%s: %s %s is cut by the page edge %s" % [label, k, r, page])
	print("%s %s visible: %s" % [_tag, label, ", ".join(PackedStringArray(rects.keys()))])
	var keys: Array = rects.keys()
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var a: Rect2 = rects[keys[i]]
			var b: Rect2 = rects[keys[j]]
			var hit := a.intersection(b)
			if hit.size.x > 2.0 and hit.size.y > 2.0:
				# Pip šeta: oblačić preko dugmeta je samo napomena (pozicija zavisi od trenutka).
				var soft: bool = str(keys[i]) == "PipGift" or str(keys[j]) == "PipGift"
				print("%s %s %s: %s %s × %s %s" % ["NOTE" if soft else "OVERLAP", _tag, label, keys[i], a, keys[j], b])
				if not soft:
					_bad += 1
	return rects


func _tabs() -> Array:
	return _hub.get("_tabs") as Array


func _check_tab_dots() -> Rect2:
	var tabs := _tabs()
	var want := {MetaHubPages.MAIN: "Home", MetaHubPages.ARENA: "Arena", MetaHubPages.SHOP: "Shop"}
	var bar := Rect2()
	for i in tabs.size():
		var t: Control = tabs[i]
		bar = t.get_global_rect() if i == 0 else bar.merge(t.get_global_rect())
		var on := bool(t.call("is_badge_dot_on"))
		print("%s tab %d dot %s" % [_tag, i, on])
		if want.has(i) and not on:
			_fail("tab %s should show its dot" % want[i])
	return bar


func _fixed_goals() -> void:
	_gs.call("ensure_daily_goals")
	var dg: Object = _gs.get("daily_goals")
	var goals: Array = dg.get("goals")
	goals.clear()
	for e in [["runs", 2, 2], ["run_coins", 80, 35], ["merge", 8, 0]]:
		goals.append({"k": str(e[0]), "t": int(e[1]), "p": int(e[2]), "c": false})
	dg.set("bonus_claimed", false)


func _grow_all(sid: String) -> void:
	var grown: Dictionary = _gs.get("crystal_stash_domain").grown
	for tp in (_gs.call("get_season_def", sid) as Object).get("seed_type_ids"):
		grown[str(tp)] = 1


func _hold_pip() -> void:
	_field.call("_restart_wander")
	_field.call("_stop_wander")
	await _wait(0.1)


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_environment("TEMP").path_join("mm_build24_home")
	DirAccess.make_dir_recursive_absolute(_out)
	_tag = OS.get_environment("MM_TAG")
	if _tag.is_empty():
		_tag = "%dx%d" % [root.size.x, root.size.y]
	_gs = root.get_node("GameState")
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", SID)
	_gs.call("mark_tutorial_complete")
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.set("seed_unlock_index", SeedUnlockConfig.chain_size() - 1)
	# G2: sanduk čeka (dan 3 niza). G4: Pip danas drži mali poklon.
	_gs.set("last_daily_chest_day", "")
	var gift: Object = _gs.get("daily_gift")
	gift.call("reset")
	gift.set("step", 2)
	gift.set("last_seen_day", str(_gs.call("today_key")))
	# G1: jedan zadatak gotov (nagrada čeka). C3: dovoljno sjemena za spajanje u Areni.
	(_gs.get("daily_goals") as Object).call("reset")
	_fixed_goals()
	_gs.set("seed_bag", {"clover": 32, "daisy": 20, "buttercup": 8})
	# E3: sjemenka sedmice (danas). Kozmetika 2: novi izgledi nisu viđeni u Shopu.
	var ws: Object = _gs.get("weekly_seed")
	ws.set("active", true)
	ws.set("debug_date", "")
	(_gs.get("cosmetics") as Object).set("looks_seen", 0)
	# § 8.8: Frost spreman — coini ≥ cijene i ★3 Country Blooma ≥ uslova; tačka još nije viđena.
	var next_def: Object = _gs.call("get_season_def", NEXT)
	var star3 := str((_gs.get("seasons_domain") as Object).call("star3_type_id_for_season", SID))
	_gs.set("garden_crystal_stash", {star3: int(next_def.get("t3_flowers_required"))})
	_gs.set("wallet_coins", int(next_def.get("coins_cost")) + 240)
	(_gs.get("season_ready") as Object).call("reset")
	# D3: livada puna → vijenac čeka claim.
	_grow_all(SID)

	_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
	await _wait(2.5)
	_hub = current_scene
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_home = host.get_node("Page_%d" % MetaHubPages.MAIN)
	_stage = _home.get_node("%SeasonStage")
	_field = _stage.get_node("%SeasonField") as Control
	_home.call("refresh_for_meta_hub")
	_stage.call("close_season_field", false)
	await _wait(0.3)
	_stage.call("show_season", SID, false)
	await _wait(0.2)
	_stage.call("open_season_field", SID, false)
	await _wait(1.6)
	_field.call("sync_pip_gift")
	await _hold_pip()
	_hub.call("_refresh_tab_badges")
	await _wait(1.4)
	var reasons: Array = load("res://scripts/ui/home_news.gd").call("reasons")
	print("%s reasons %s" % [_tag, str(reasons)])
	for want in ["season_ready", "pip_gift", "goals"]:
		if not reasons.has(want):
			_fail("Home dot reasons should include %s" % want)
	var st: Variant = _home.get("week_sticker")
	if not (st is Control and (st as Control).is_visible_in_tree()):
		_fail("This week sticker should be visible on the open field")
	var rects := _check_overlaps("home_all")
	var bar := _check_tab_dots()
	await _shot("1_home_all")
	await _shot_zoom("2_tabbar_zoom", bar)
	# Gornji desni ugao (Boosts, korpa, „This week") uvećan.
	if rects.has("ThisWeek"):
		var corner: Rect2 = rects["ThisWeek"]
		for k in ["Basket", "Boosts"]:
			if rects.has(k):
				corner = corner.merge(rects[k])
		await _shot_zoom("3_this_week_zoom", corner.grow(24.0))

	# Kartica spremne sezone (polje zatvoreno): tačka u uglu + poruka „… is ready to unlock!".
	_stage.call("close_season_field", false)
	await _wait(0.4)
	_stage.call("show_season", NEXT, false)
	await _wait(1.6)
	if not bool(_stage.call("_ready_dot_on", NEXT)):
		_fail("the ready season card (%s) should show its dot while it is in view" % NEXT)
	_check_overlaps("season_card")
	await _shot("4_season_ready_card")

	if _bad > 0:
		print("build24_home_capture FAILED: %d" % _bad)
		quit(1)
		return
	print("build24_home_capture OK")
	quit(0)

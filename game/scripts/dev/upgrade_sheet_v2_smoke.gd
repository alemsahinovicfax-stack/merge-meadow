extends SceneTree

## FIX-TEL-8e (2026-12-09) — sheet boostova v2 (UpgradeCard + UpgradePriceButton):
##  1. tri kartice iz koda (MagnetRow / LootBoostRow / TwinRow), bez duplikata iz scene, imena
##     za testove (%MagnetButton, %LootBoostTitle …) rade; svaka ima ikonu, opis, 4 tačke, efekat;
##  2. stanja dugmeta: can (Magnet), fali coin (Loot), fali cvijet (Twin), max (sve 4 tačke);
##     „Need …" red samo kad fali; disk cijene = boja rariteta cvijeta, dugme NIJE po tieru;
##  3. pravi dodir (InputEventScreenTouch kroz viewport) na dugme koje može → kupuje (level +1,
##     troši cvijeće i coine, kratko „Done"); dodir na sivo dugme ne kupuje;
##  3b. build 24 #17: Reduce motion → kupovina bez leta (tačka se odmah upali); bez Reduce motion
##     pravi dodir na Loot → 3 cvjetića plaćene vrste + 1 coin polete od cijene do tačke Lv3
##     (0,45 s + razmak 0,05 s), tačka se upali tek kad stignu i „popne" 1 → 1,2 → 1; dugme i
##     nivo rade kao i prije (Done, +1, troši cijenu).
##  6. U3b: tap na karticu VAN cijene otvara pregled traka (BoostTrackSheet, sezona polja), ništa ne
##     kupuje; cijena i dalje kupuje JEDNIM tapom (imena čvorova ostaju).
##  7. U3b krug 8: „x" u zaglavlju (%UpgradesCloseButton) je iznad kartica i pravi dodir zatvara sheet;
##     kupljeno lice cijene je „✓ Lv N" kao u Shopu.
## Build 23 (#115): čeka STANJE — sheet do kraja klizanja (SheetSlide ide najviše 1/30 s po frejmu,
## pa na sporom laptopu traje duže od „0,5 s"), a „Done" (0,4 s) se gleda odmah poslije dodira.
## Headless: godot --headless --path game -s res://scripts/dev/upgrade_sheet_v2_smoke.gd

const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const SID := "country_bloom"

var _backup := ""
var _fails := 0
var _gs: Node


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_fails += 1
	push_error("upgrade_sheet_v2_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _tap(ctrl: Control) -> void:
	var p := ctrl.get_global_rect().get_center()
	if ctrl.has_method("button_rect"):
		p = ctrl.get_global_transform() * (ctrl.call("button_rect") as Rect2).get_center()
	_touch(p, true)
	await _frames(2)
	_touch(p, false)
	await _frames(3)


## Dodir bez čekanja: pritisak i puštanje u istom frejmu; kupovina je sinhrona, pa se stanje
## dugmeta („Done" traje 0,4 s) provjerava odmah — 5 sporih frejmova bi ga preskočilo.
func _tap_now(ctrl: Control) -> void:
	var p := ctrl.get_global_rect().get_center()
	if ctrl.has_method("button_rect"):
		p = ctrl.get_global_transform() * (ctrl.call("button_rect") as Rect2).get_center()
	_touch(p, true)
	_touch(p, false)


func _set_levels(magnet: int, loot: int, twin: int, auto_merge: int = 0) -> void:
	_gs.set("magnet_level", magnet)
	_gs.set("multiplier_level", loot)
	var row: Dictionary = _gs.call("_upgrade_row", SID)
	row["magnet"] = magnet
	row["loot"] = loot
	row["twin"] = twin
	row["automerge"] = auto_merge


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", true)
	_gs.call("set_active_season", SID)
	if change_scene_to_file("res://scenes/main_menu.tscn") != OK:
		_fail("main_menu load failed")
		_done()
		return
	await _frames(12)
	var home := current_scene as Control
	var stage: Node = home.get_node("%SeasonStage")
	if not bool(stage.call("open_season_field")):
		_fail("open Bloom field failed")
	for _w in 240:
		if bool(stage.call("is_field_transitioning")):
			await create_timer(0.02).timeout
		else:
			break
	await _frames(2)

	# Magnet Lv1 može (drugi ★2 ×10 + 250), Loot Lv2 fali coin (★3 ×2 + 500), Twin Lv0 fali cvijet.
	var f0 := str(_gs.call("season_flower_by_slot", SID, 0))
	var f1 := str(_gs.call("season_flower_by_slot", SID, 1))
	var f3 := str(_gs.call("season_flower_by_slot", SID, 2))
	_gs.set("garden_crystal_stash", {f1: 12, f3: 4, f0: 2})
	_gs.set("wallet_coins", 300)
	_set_levels(1, 2, 0)
	home.call("_open_upgrades_sheet")
	var sheet := home.get("upgrades_panel") as Control
	await _frames(2)
	await SmokeWait.until(func() -> bool: return sheet == null or not SheetSlide.is_running_on(sheet), 10.0)
	await _frames(2)

	# 1. Struktura. Build 22: četvrta kartica Auto Merge.
	var cards := home.get_node("%UpgradesVBox/Cards") as Control
	if cards.get_child_count() != 4:
		_fail("Cards should hold exactly 4 boost cards, got %d" % cards.get_child_count())
	var names := ["MagnetRow", "LootBoostRow", "TwinRow", "AutoMergeRow"]
	for i in mini(4, cards.get_child_count()):
		var card := cards.get_child(i)
		if card.name != names[i]:
			_fail("card %d should be %s, got %s" % [i, names[i], card.name])
		for part in ["BoostIcon", "Desc", "LevelPips", "Effect"]:
			if card.find_child(part, true, false) == null:
				_fail("%s missing %s" % [card.name, part])
		if (card.call("effect_text") as String).is_empty():
			_fail("%s has no effect text" % card.name)
		var desc := card.find_child("Desc", true, false) as Label
		if desc == null or desc.text.is_empty():
			_fail("%s needs a one-line description" % card.name)
		if card.find_child("BoostIcon", true, false) == null:
			_fail("%s needs a boost icon" % card.name)
	for path in ["%MagnetButton", "%LootBoostButton", "%TwinButton", "%AutoMergeButton", "%MagnetTitle", "%LootBoostTitle", "%TwinTitle", "%AutoMergeTitle"]:
		var n := home.get_node_or_null(path) as Control
		if n == null or not n.is_visible_in_tree():
			_fail("%s should exist and be visible" % path)
	var magnet_btn := home.get_node("%MagnetButton") as Control
	var loot_btn := home.get_node("%LootBoostButton") as Control
	var twin_btn := home.get_node("%TwinButton") as Control
	var auto_btn := home.get_node("%AutoMergeButton") as Control
	var panel := home.get_node("%UpgradesPanel") as Control
	for b in [magnet_btn, loot_btn, twin_btn, auto_btn]:
		if not panel.get_global_rect().grow(1.0).encloses(b.get_global_rect()):
			_fail("%s should sit inside the sheet" % b.name)
	if magnet_btn.get_global_rect().size.x < 280.0 or magnet_btn.get_global_rect().size.y < 132.0:
		_fail("price button touch area too small: %s" % str(magnet_btn.size))

	# 2. Stanja.
	var magnet_card: Node = home.call("get_upgrade_card", "magnet")
	if str(magnet_btn.get("state")) != "can" or str(magnet_btn.get("label")) != "×10":
		_fail("Magnet Lv1 should be 'can' ×10, got %s %s" % [magnet_btn.get("state"), magnet_btn.get("label")])
	if bool(magnet_btn.call("has_hint")):
		_fail("buyable Magnet must not show a Need hint")
	if int(magnet_btn.get("flower_rarity")) != int(_gs.call("get_seed_rarity", f1)):
		_fail("price disc must use the cost flower's rarity")
	if str(magnet_card.call("level_text")) != "Lv 1 / 4":
		_fail("Magnet level text should be 'Lv 1 / 4', got %s" % magnet_card.call("level_text"))
	if str(magnet_card.get("effect_next")).is_empty():
		_fail("Magnet should show a next value")
	if str(loot_btn.get("state")) != "short" or int(loot_btn.get("need_coins")) != 200 or int(loot_btn.get("need_flowers")) != 0:
		_fail("Loot Lv2 should be short 200 coins, got %s f%d c%d" % [loot_btn.get("state"), loot_btn.get("need_flowers"), loot_btn.get("need_coins")])
	if str(loot_btn.call("hint_text")).find("200 coins") < 0:
		_fail("Loot hint should say 200 coins, got '%s'" % loot_btn.call("hint_text"))
	if str(twin_btn.get("state")) != "short" or int(twin_btn.get("need_flowers")) != 3 or int(twin_btn.get("need_coins")) != 0:
		_fail("Twin Lv0 should be short 3 flowers, got %s f%d c%d" % [twin_btn.get("state"), twin_btn.get("need_flowers"), twin_btn.get("need_coins")])
	if str(auto_btn.get("state")) != "short" or int(auto_btn.get("need_flowers")) != 3 or int(auto_btn.get("need_coins")) != 0:
		_fail("Auto Merge Lv0 should be short 3 flowers, got %s f%d c%d" % [auto_btn.get("state"), auto_btn.get("need_flowers"), auto_btn.get("need_coins")])
	var auto_card: Node = home.call("get_upgrade_card", "automerge")
	if str(auto_card.call("effect_text")).find("Off") < 0 or str(auto_card.call("effect_text")).find("8s") < 0:
		_fail("Auto Merge Lv0 effect should read Off → 8s, got '%s'" % auto_card.call("effect_text"))
	# Krug 8: zatvaranje je krug u zaglavlju (kao Shop) — iznad prve kartice, ne preko nijedne.
	var close_btn := home.get_node("%UpgradesCloseButton") as Control
	var close_r := close_btn.get_global_rect()
	if not close_btn.is_visible_in_tree() or close_r.size.x < 96.0 or close_r.size.y < 96.0:
		_fail("Close X should be a visible 96+ px target, got %s" % close_r)
	for k in ["magnet", "loot", "twin", "automerge"]:
		var c := home.call("get_upgrade_card", k) as Control
		if c != null and close_r.intersects(c.get_global_rect()):
			_fail("Close X overlaps the %s card" % k)
	var first := home.call("get_upgrade_card", "magnet") as Control
	if first != null and close_r.end.y > first.get_global_rect().position.y:
		_fail("Close X should sit in the header above the cards")
	# Boja dugmeta ne prati tier: PriceButton nema „tone"; disk Loot (★3) i Twin (★2) po raritetu.
	if loot_btn.get("tone") != null:
		_fail("price button must not carry a tier tone")
	if int(loot_btn.get("flower_rarity")) != int(_gs.call("get_seed_rarity", f3)):
		_fail("Loot disc should use %s rarity" % f3)

	# 3. Dodir na sivo dugme ne kupuje.
	var twin_lv := int(_gs.call("get_upgrade_level", "twin", SID))
	await _tap(twin_btn)
	if int(_gs.call("get_upgrade_level", "twin", SID)) != twin_lv:
		_fail("tap on a short Twin button must not buy")
	# Dodir na Magnet kupuje.
	var coins0 := int(_gs.get("wallet_coins"))
	_tap_now(magnet_btn)
	if int(_gs.call("get_upgrade_level", "magnet", SID)) != 2:
		_fail("finger tap on Magnet should buy Lv2, level %d" % int(_gs.call("get_upgrade_level", "magnet", SID)))
	if int(_gs.get("wallet_coins")) != coins0 - 250:
		_fail("Magnet buy should spend 250 coins, wallet %d" % int(_gs.get("wallet_coins")))
	if int((_gs.get("garden_crystal_stash") as Dictionary).get(f1, 0)) != 2:
		_fail("Magnet buy should spend 10 of %s" % f1)
	if str(magnet_btn.get("state")) != "done":
		_fail("just bought: Magnet button should flash Done, got %s" % magnet_btn.get("state"))
	if int(magnet_card.get("flights_played")) != 0 or bool(magnet_card.call("is_flying")):
		_fail("Reduce motion: buying must not fly flowers (flights %d)" % int(magnet_card.get("flights_played")))
	await SmokeWait.until(func() -> bool: return str(magnet_btn.get("state")) != "done", 5.0)
	if str(magnet_btn.get("state")) == "done":
		_fail("Done flash should end")
	await _check_buy_flight(home, loot_btn, f3)

	# Max: sve 4 tačke, dugme Max (ne može se tapnuti), efekat bez „poslije".
	_set_levels(4, 4, 4, 4)
	home.call("_refresh_field_upgrades")
	await _frames(2)
	for b in [magnet_btn, loot_btn, twin_btn, auto_btn]:
		if str(b.get("state")) != "max" or str(b.get("label")) != "Max" or not bool(b.get("disabled")):
			_fail("%s at Lv4 should be a disabled Max button" % b.name)
	if not str(magnet_card.get("effect_next")).is_empty():
		_fail("max Magnet should not show a next value")
	if str(magnet_card.call("level_text")) != "Lv 4 / 4":
		_fail("max level text wrong: %s" % magnet_card.call("level_text"))
	home.call("_close_upgrades_sheet")

	# 4. KeptNote ostaje: Frost, ★3 tačno koliko čuva sljedeća sezona (Lantern) → napomena se vidi.
	var unlocked: Array = _gs.get("unlocked_seasons")
	if not unlocked.has("frost_orchard"):
		unlocked.append("frost_orchard")
	var frost_flower := str(_gs.call("star3_type_id_for_season", "frost_orchard"))
	stage.call("close_season_field")
	for _c in 60:
		await create_timer(0.02).timeout
		if not bool(stage.call("is_field_transitioning")):
			break
	if not bool(stage.call("open_season_field", "frost_orchard")):
		_fail("could not open the Frost field")
	for _o in 60:
		await create_timer(0.02).timeout
		if not bool(stage.call("is_field_transitioning")):
			break
	var need := int(_gs.call("upgrade_flower_reserve", frost_flower))
	_gs.set("garden_crystal_stash", {frost_flower: need})
	_gs.set("wallet_coins", 500)
	(_gs.get("season_upgrades") as Dictionary)["frost_orchard"] = {"magnet": 2, "loot": 2, "twin": 2}
	_gs.call("apply_active_upgrade_levels")
	home.call("_open_upgrades_sheet")
	await _frames(4)
	var note := str(home.call("get_upgrade_kept_note"))
	if need < 2:
		_fail("Frost ★3 should be kept for Lantern (reserve %d)" % need)
	if note.find("Lantern") < 0:
		_fail("KeptNote should name Lantern, got '%s' (reserve %d)" % [note, need])
	var note_lab := home.get_node("%UpgradesVBox/TitleGap").get_node_or_null("KeptNote") as Control
	if (note_lab == null or not note_lab.is_visible_in_tree()):
		_fail("KeptNote label should be visible in the sheet")
	home.call("_close_upgrades_sheet")

	# 5. FPS b24: skriven sheet se ne osvježava (sync_field_backdrop polja), otvaranje ga osvježi.
	(_gs.get("season_upgrades") as Dictionary)["frost_orchard"] = {"magnet": 3, "loot": 2, "twin": 2}
	_gs.call("apply_active_upgrade_levels")
	home.call("sync_field_backdrop")
	home.call("_open_upgrades_sheet")
	await _frames(2)
	var frost_magnet: Node = home.call("get_upgrade_card", "magnet")
	if str(frost_magnet.call("level_text")) != "Lv 3 / 4":
		_fail("opening the sheet should show the level set while it was hidden, got %s" % frost_magnet.call("level_text"))
	var title := home.get("upgrades_title") as Label
	var frost_def: SeasonDef = _gs.call("get_season_def", "frost_orchard")
	if title == null or title.text != frost_def.display_name:
		_fail("sheet title should name Frost Orchard, got '%s'" % (title.text if title else "<none>"))
	home.call("_close_upgrades_sheet")

	# 6. U3b: tap van cijene = pregled; cijena = jedan tap.
	var rich := {}
	for lv in UiCamp.UP_LEVELS:
		rich[str(_gs.call("upgrade_flower_type", "frost_orchard", lv))] = 99
	_gs.set("garden_crystal_stash", rich)
	_gs.set("wallet_coins", 100000)
	home.call("_open_upgrades_sheet")
	# #115: tap tek kad sheet stane (SheetSlide 1/30 s po frejmu; 0,5 s je pod teretom usred klizanja).
	var sheet6 := home.get("upgrades_panel") as Control
	await _frames(2)
	await SmokeWait.until(func() -> bool: return sheet6 == null or not SheetSlide.is_running_on(sheet6), 10.0)
	await _frames(2)
	var mcard := home.call("get_upgrade_card", "magnet") as Control
	var lv_before := int(_gs.call("get_upgrade_level", "magnet", "frost_orchard"))
	await _tap(mcard.get("title") as Control)
	var preview := home.call("get_boost_preview") as Control
	if preview == null:
		_fail("a tap on the card (not the price) should open the track preview")
	else:
		for _p in 120:
			if preview.is_open():
				break
			await create_timer(0.02).timeout
		if not preview.is_open() or preview.track != "magnet" or preview.season_id() != "frost_orchard":
			_fail("preview: open %s, track %s, season %s" % [preview.is_open(), preview.track, preview.season_id()])
		if int(_gs.call("get_upgrade_level", "magnet", "frost_orchard")) != lv_before:
			_fail("opening the preview must not buy")
		preview.close(false)
		await _frames(3)
	# #115: kupovina je sinhrona, a lice „Lv N" traje bljesak od 0,4 s — čita se odmah poslije tapa
	# (pritisak i puštanje u istom frejmu); 5 sporih frejmova bi ga preskočilo („Max").
	var mbtn := home.get_node("%MagnetButton") as Control
	_tap_now(mbtn)
	var bought_label := str(mbtn.get("label"))
	await _frames(3)
	if int(_gs.call("get_upgrade_level", "magnet", "frost_orchard")) != lv_before + 1:
		_fail("the Home price still buys with one tap (Lv %d → %d)" % [lv_before, int(_gs.call("get_upgrade_level", "magnet", "frost_orchard"))])
	if preview != null and preview.is_open():
		_fail("a price tap must not open the preview")
	if not bought_label.begins_with("Lv "):
		_fail("krug 8: the bought face should read Lv N like the Shop, got '%s'" % bought_label)

	# 7. Krug 8: pravi dodir na „x" u zaglavlju zatvara sheet (isto kao Close prije).
	await create_timer(0.6).timeout
	var overlay := home.get_node("%UpgradesOverlay") as Control
	await _tap(home.get_node("%UpgradesCloseButton") as Control)
	for _w in 60:
		if not overlay.visible:
			break
		await create_timer(0.02).timeout
	if overlay.visible:
		_fail("a finger tap on the header X should close the Boosts sheet")
	home.call("_close_upgrades_sheet")
	_done()


## 3b · let cvjetića pri kupovini (Loot Lv2 → Lv3: ★3 ×2 → 3 cvjetića + 1 coin).
func _check_buy_flight(home: Node, loot_btn: Control, f3: String) -> void:
	_gs.set("reduce_motion", false)
	_gs.set("wallet_coins", 600)
	home.call("_refresh_field_upgrades")
	await _frames(2)
	var card: Node = home.call("get_upgrade_card", "loot")
	if str(loot_btn.get("state")) != "can":
		_fail("setup: Loot Lv2 should be buyable, got %s" % loot_btn.get("state"))
	var stash0 := int((_gs.get("garden_crystal_stash") as Dictionary).get(f3, 0))
	# Stanje, ne vrijeme (#115): dodir u istom frejmu, pa „Done" (0,4 s) i početak leta odmah.
	_tap_now(loot_btn)
	if int(_gs.call("get_upgrade_level", "loot", SID)) != 3:
		_fail("finger tap on Loot should buy Lv3, level %d" % int(_gs.call("get_upgrade_level", "loot", SID)))
	if int((_gs.get("garden_crystal_stash") as Dictionary).get(f3, 0)) != stash0 - 2 or int(_gs.get("wallet_coins")) != 100:
		_fail("Loot Lv3 should cost ★3 ×2 + 500 coins")
	if int(card.get("flights_played")) != 1:
		_fail("buying should fly flowers once, flights %d" % int(card.get("flights_played")))
	if int(card.get("last_flight_pieces")) != 4:
		_fail("Loot ×2 should fly 3 flowers + 1 coin, sent %d" % int(card.get("last_flight_pieces")))
	if str(loot_btn.get("state")) != "done":
		_fail("button should still flash Done during the flight, got %s" % loot_btn.get("state"))
	var scatter: Node2D = card.get("_scatter")
	var want_tex: Texture2D = CampPlantDraw.cropped_texture(f3, 3)
	var saw_flower := false
	var lit_early := false
	# Stanje, ne vrijeme (#115): trajanje leta se mjeri u vremenu IGRE (zbir delta — isto što dobijaju
	# tweenovi leta), a ne u pravim ms: frejm od 300–400 ms je sam rušio „+400 ms". Pop tačke (0,2 s)
	# se čita u trenutku kad zadnji komad stigne (naš handler ide poslije kartičinog), jer jedan
	# spor frejm pređe cijeli pop i uzorak po frejmu bi vidio samo 1.
	var seen := {"min_pop": 1.0}
	var on_arrived := func(_tag: Variant, _index: int, last: bool) -> void:
		if last and not bool(card.call("is_flying")):
			seen["min_pop"] = minf(float(seen["min_pop"]), float(card.get("_pop")))
	if scatter != null:
		scatter.connect("piece_arrived", on_arrived)
	var t := 0.0
	var dt := 0.0
	var arrived := -1.0
	var arrived_dt := 0.0
	var hard_end := Time.get_ticks_msec() + 20000
	while true:
		if scatter != null:
			for c in scatter.get_children():
				var spr := c as Sprite2D
				if spr != null and spr.visible and spr.texture == want_tex:
					saw_flower = true
		if bool(card.call("is_flying")):
			# Tačka Lv3 (indeks 2) se ne pali dok let ne stigne.
			if int(card.get("_fly_index")) != 2:
				lit_early = true
		elif arrived < 0.0:
			arrived = t
			arrived_dt = dt
		if arrived >= 0.0:
			seen["min_pop"] = minf(float(seen["min_pop"]), float(card.get("_pop")))
		if t >= 1.5 or Time.get_ticks_msec() > hard_end:
			break
		await process_frame
		dt = root.get_process_delta_time()
		t += dt
	if scatter != null and scatter.is_connected("piece_arrived", on_arrived):
		scatter.disconnect("piece_arrived", on_arrived)
	var min_pop := float(seen["min_pop"])
	if not saw_flower:
		_fail("the paid ★3 flower (%s) should fly from the price" % f3)
	if lit_early:
		_fail("flight should target the Lv3 dot")
	var want_ms := int(float(card.get_script().call("flight_time", 2)) * 1000.0)
	var arrived_ms := int(arrived * 1000.0)
	# Viđeno u frejmu k: stiglo je između t(k) − delta(k) i t(k) (vrijeme igre).
	if arrived < 0.0:
		_fail("flight never arrived")
	elif arrived_ms < want_ms - 120 or int((arrived - arrived_dt) * 1000.0) > want_ms + 400:
		_fail("flight took %d ms, want about %d (0.45 s + 0.05 s stagger)" % [arrived_ms, want_ms])
	if min_pop > 0.6 or int(card.get("_pop_index")) != 2 or absf(float(card.get("_pop_amp")) - 0.2) > 1e-3:
		_fail("Lv3 dot should pop 1 → 1.2 → 1 when the flight lands (pop %.2f, index %d)" % [min_pop, int(card.get("_pop_index"))])
	if scatter != null and int(scatter.call("active_pieces")) != 0:
		_fail("flight pieces should be released, %d live" % int(scatter.call("active_pieces")))
	if str(card.call("level_text")) != "Lv 3 / 4":
		_fail("Loot card should read Lv 3 / 4 after the flight, got %s" % card.call("level_text"))
	_gs.set("reduce_motion", true)


func _done() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _fails == 0:
		print("upgrade_sheet_v2_smoke OK")
	quit(_fails)

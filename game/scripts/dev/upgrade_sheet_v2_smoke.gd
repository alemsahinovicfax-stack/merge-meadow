extends SceneTree

## FIX-TEL-8e (2026-12-09) — sheet boostova v2 (UpgradeCard + UpgradePriceButton):
##  1. tri kartice iz koda (MagnetRow / LootBoostRow / TwinRow), bez duplikata iz scene, imena
##     za testove (%MagnetButton, %LootBoostTitle …) rade; svaka ima ikonu, opis, 4 tačke, efekat;
##  2. stanja dugmeta: can (Magnet), fali coin (Loot), fali cvijet (Twin), max (sve 4 tačke);
##     „Need …" red samo kad fali; disk cijene = boja rariteta cvijeta, dugme NIJE po tieru;
##  3. pravi dodir (InputEventScreenTouch kroz viewport) na dugme koje može → kupuje (level +1,
##     troši cvijeće i coine, kratko „Done"); dodir na sivo dugme ne kupuje.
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
	# Close ispod zadnje kartice, ne preko nje (sheet je viši za 4. karticu).
	var close_btn := home.get_node("%UpgradesCloseButton") as Control
	if close_btn.get_global_rect().position.y < auto_btn.get_global_rect().end.y:
		_fail("Close button overlaps the Auto Merge card")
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
	await SmokeWait.until(func() -> bool: return str(magnet_btn.get("state")) != "done", 5.0)
	if str(magnet_btn.get("state")) == "done":
		_fail("Done flash should end")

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
	_done()


func _done() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _fails == 0:
		print("upgrade_sheet_v2_smoke OK")
	quit(_fails)

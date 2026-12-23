extends SceneTree

## FIX-TEL-9e — Camp čuva cvijeće koje traže SLJEDEĆI leveli boostova (Magnet, Loot Boost, Twin
## Seeds) sezone sheeta, kao ★3 za sljedeću sezonu: katanac + „Kept · N / M", držanje Trade staje
## na granici, ispod granice roza traka „Magnet needs N more of these", tap prodaje dalje. Sezona +
## boost se sabiraju i imenuju zajedno. Sjeme se ne zaključava. Postojeća rezerva sezone ostaje ista
## (camp_hold_floor_smoke).
## Build 21 (P10): rezerva boostova važi za SVE otključane sezone (ne samo sezonu sheeta); čip
## rezerve stoji u KeptGrid (Not recommended to sell), a višak iste vrste u CrystalGrid.
## Build 22 (P11-C): Camp pokazuje samo cvijeće aktivne sezone — rezerva druge sezone se vidi u
## Campu te sezone (i dalje čuvana).

const SID := "country_bloom"

var _backup: String = ""
var _interval: float = 0.1
var _gs: Node
var _camp: Control
var _bar: Node
var _button: Node
var _grid: GridContainer


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	push_error("camp_boost_reserve_smoke: %s" % msg)
	CampSmokeUtil.restore_save(self, _backup)
	quit(1)


func _hold(ticks: int) -> void:
	_button.call("_tick_repeat", float(_button.get("auto_repeat_delay")))
	for _i in ticks:
		_button.call("_tick_repeat", _interval)
	await process_frame


func _count(type_id: String) -> int:
	return int((_gs.get("garden_crystal_stash") as Dictionary).get(type_id, 0))


func _flower(slot: int) -> String:
	return str(_gs.call("season_flower_by_slot", SID, slot))


func _set_upgrades(magnet: int, loot: int, twin: int) -> void:
	_gs.set("magnet_level", magnet)
	_gs.set("multiplier_level", loot)
	var row: Dictionary = _gs.call("_upgrade_row", SID)
	row["magnet"] = magnet
	row["loot"] = loot
	row["twin"] = twin
	# Build 22: Auto Merge na max (ne čuva ništa) — ovaj test mjeri Magnet / Loot / Twin;
	# rezervu za Auto Merge provjerava test/unit/test_auto_merge.gd.
	row["automerge"] = 4


## Čip rezerve kad postoji (bedž „Kept"), inače čip viška.
func _chip(type_id: String) -> Node:
	var kept := _camp.get("kept_grid") as GridContainer
	for grid in [kept, _grid]:
		for child in (grid as GridContainer).get_children():
			if str(child.call("get_type_id")) == type_id:
				return child
	return null


func _order(kept: bool = false) -> Array[String]:
	var out: Array[String] = []
	var grid := (_camp.get("kept_grid") as GridContainer) if kept else _grid
	for child in grid.get_children():
		out.append(str(child.call("get_type_id")))
	return out


## Novo stanje: stash + nivoi, Flowers tab, rebuild, odabir `select`.
func _setup(stash: Dictionary, levels: Array, select: String) -> void:
	_gs.set("garden_crystal_stash", stash.duplicate())
	_set_upgrades(int(levels[0]), int(levels[1]), int(levels[2]))
	_camp.call("_on_tab_pressed", UiCamp.TAB_FLOWERS)
	_camp.set("_force_default_crystal_select", true)
	_camp.call("_refresh_crystal_card")
	if not select.is_empty():
		# Kao igrač: tap na čip rezerve (skoči na višak iste vrste kad ga ima).
		if int(_gs.call("flower_extra", select)) > 0:
			_camp.call("_on_crystal_chip_pressed", select)
		else:
			_camp.call("_on_kept_chip_pressed", select)
	await process_frame
	await process_frame


func _expect_warn(text: String, state: String = UiCamp.TRADE_WARN) -> bool:
	if str(_bar.call("get_state")) != state:
		_fail("expected bar state %s, got %s (text '%s')" % [state, str(_bar.call("get_state")), str(_bar.call("get_warning_text"))])
		return false
	if str(_bar.call("get_warning_text")) != text:
		_fail("warning text: expected '%s', got '%s'" % [text, str(_bar.call("get_warning_text"))])
		return false
	return true


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	CampSmokeUtil.camp_without_arena_jump()
	_gs = get_root().get_node_or_null("GameState")
	if _gs == null:
		_fail("GameState missing")
		return
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", SID)
	_gs.set("home_season_field_open", false)
	_gs.set("wallet_coins", 0)
	var err := change_scene_to_file("res://scenes/camp/camp_scene.tscn")
	if err != OK:
		_fail("camp load failed %d" % err)
		return
	for _i in 12:
		await process_frame
	_camp = current_scene as Control
	_button = _camp.get_node_or_null("%ExchangeButton")
	_bar = _camp.get_node_or_null("%ExchangeBar")
	_grid = _camp.get_node_or_null("%CrystalGrid") as GridContainer
	if _button == null or _bar == null or _grid == null:
		_fail("Trade nodes missing")
		return
	_interval = 1.0 / float(_button.get("auto_repeat_rate"))
	var tulip := _flower(0)
	var sunflower := _flower(1)
	var pumpkin := _flower(2)
	var req := SeasonCatalog.get_def("frost_orchard").t3_flowers_required
	if tulip != "tulip" or sunflower != "sunflower" or pumpkin != "pumpkin":
		_fail("Country Bloom slots changed: %s / %s / %s" % [tulip, sunflower, pumpkin])
		return

	# --- GameState: koliko boostovi traže po vrsti ---
	_set_upgrades(0, 1, 0)
	if int(_gs.call("upgrade_boost_reserve", tulip, SID)) != 10:
		_fail("tulip: Magnet L0 (5) + Twin L0 (5) = 10, got %d" % int(_gs.call("upgrade_boost_reserve", tulip, SID)))
		return
	if int(_gs.call("upgrade_boost_reserve", sunflower, SID)) != 10:
		_fail("sunflower: Loot L1 = 10")
		return
	if int(_gs.call("upgrade_boost_reserve", pumpkin, SID)) != 0:
		_fail("pumpkin: no boost needs ★3 at levels 0/1/0")
		return
	var needs: Array = _gs.call("upgrade_boost_needs", tulip, SID)
	if needs.size() != 2 or str(needs[0].track) != "magnet" or str(needs[1].track) != "twin":
		_fail("tulip needs must list magnet then twin, got %s" % str(needs))
		return

	# --- 1. Jedan boost: Barn Tulip za Magnet (Twin na L1 traži Sunfence) ---
	await _setup({"clover": 2, tulip: 3, sunflower: 14, pumpkin: 2}, [0, 1, 1], tulip)
	var chip := _chip(tulip)
	if chip == null or not chip.call("is_reserved"):
		_fail("tulip needed by Magnet must be locked")
		return
	if chip.call("get_badge_text") != "Kept · 3 / 5":
		_fail("tulip badge: expected 'Kept · 3 / 5', got '%s'" % chip.call("get_badge_text"))
		return
	if chip.call("get_badge_label_width") < 100.0:
		_fail("badge label must be readable (was collapsed to the padlock), width=%.0f" % chip.call("get_badge_label_width"))
		return
	if not _expect_warn("Magnet needs 2 more of these"):
		return
	if str(_button.call("get_title")) != "Trade":
		_fail("warn keeps the Trade title, got %s" % str(_button.call("get_title")))
		return
	# Build 21 (P10): gore samo višak (Clover; Sunfence 14 < Loot L1 + Twin L1 = 20), dole rezerva:
	# boost-rezervisani, pa sezonom rezervisani zadnji.
	var order := _order()
	if order != ["clover"]:
		_fail("Recommended to sell must be [clover], got %s" % str(order))
		return
	var kept_order := _order(true)
	if kept_order != [tulip, sunflower, pumpkin]:
		_fail("Not recommended to sell must be boost → season, got %s" % str(kept_order))
		return

	# Tap ispod granice i dalje prodaje 1 (svjestan izbor, kao kod sezone).
	CampSmokeUtil.press_hold(_button)
	await process_frame
	_button.call("end_press")
	await process_frame
	if _count(tulip) != 2:
		_fail("tap below the boost floor must still sell 1, tulip=%d" % _count(tulip))
		return
	if not _expect_warn("Magnet needs 3 more of these"):
		return

	# --- 2b. Build 22 (izmjena 5): držanje s viška jedne vrste ide na SLJEDEĆI višak (Sunfence),
	# ne staje na rezervi iste vrste dok drugog viška ima ---
	await _setup({tulip: 8, sunflower: 30}, [0, 1, 1], tulip)
	CampSmokeUtil.press_hold(_button)
	await process_frame
	await _hold(10)
	_button.call("end_press")
	await process_frame
	if _count(tulip) != 5 or _count(sunflower) >= 30:
		_fail("hold on tulip extra must move on to the Sunfence extra, tulip=%d sunflower=%d" % [_count(tulip), _count(sunflower)])
		return
	if str(_camp.get("_selected_crystal_type")) != sunflower or bool(_camp.get("_selected_crystal_kept")):
		_fail("after the tulip extra the selection is the Sunfence EXTRA chip, got %s / %s" % [
			str(_camp.get("_selected_crystal_type")), str(_camp.get("_selected_crystal_kept"))])
		return

	# --- 2. Držanje staje na granici boosta (nema drugog viška) ---
	await _setup({tulip: 8, sunflower: 2}, [0, 1, 1], tulip)
	CampSmokeUtil.press_hold(_button)
	await process_frame
	await _hold(10)
	if _count(tulip) != 5:
		_fail("hold must stop at the Magnet floor (5), tulip=%d" % _count(tulip))
		return
	if not _expect_warn("Hold stopped · Magnet keeps 5", UiCamp.TRADE_HOLD_STOP):
		return
	_button.call("end_press")
	await process_frame
	if _chip(tulip).call("get_badge_text") != "Kept · 5 / 5":
		_fail("at the floor badge must read 'Kept · 5 / 5', got '%s'" % _chip(tulip).call("get_badge_text"))
		return

	# --- 3. Dva boosta: ime „Magnet & Twin Seeds", množina ---
	await _setup({tulip: 4, sunflower: 30}, [0, 1, 0], tulip)
	if _chip(tulip).call("get_badge_text") != "Kept · 4 / 10":
		_fail("two boosts sum (5 + 5): badge '%s'" % _chip(tulip).call("get_badge_text"))
		return
	if not _expect_warn("Magnet & Twin Seeds need 6 more of these"):
		return

	# --- 4. Sva tri: „Boosts" ---
	await _setup({tulip: 4, sunflower: 2}, [0, 0, 0], tulip)
	if not _expect_warn("Boosts need 11 more of these"):
		return
	var sun_chip := _chip(sunflower)
	if sun_chip != null and sun_chip.call("is_reserved"):
		_fail("sunflower is not needed by any boost at levels 0/0/0")
		return
	await _setup({tulip: 20}, [0, 0, 0], tulip)
	CampSmokeUtil.press_hold(_button)
	await process_frame
	await _hold(10)
	if _count(tulip) != 15:
		_fail("three boosts keep 15 tulips, got %d" % _count(tulip))
		return
	if not _expect_warn("Hold stopped · Boosts keep 15", UiCamp.TRADE_HOLD_STOP):
		return
	_button.call("end_press")
	await process_frame

	# --- 5. Sezona + boost: Harvest Pumpkin za Frost Orchard i Magnet L2 (2) ---
	await _setup({pumpkin: req}, [2, 1, 0], pumpkin)
	chip = _chip(pumpkin)
	if chip.call("get_badge_text") != "Kept · %d / %d" % [req, req + 2]:
		_fail("season + Magnet badge: expected 'Kept · %d / %d', got '%s'" % [req, req + 2, chip.call("get_badge_text")])
		return
	if not _expect_warn("Frost Orchard & Magnet need 2 more of these"):
		return
	# Sezona + dva boosta (Magnet L2 = 2, Loot L3 = 5) → „Frost Orchard & Boosts".
	await _setup({pumpkin: req + 3}, [2, 3, 0], pumpkin)
	if not _expect_warn("Frost Orchard & Boosts need 4 more of these"):
		return
	if _chip(pumpkin).call("get_badge_text") != "Kept · %d / %d" % [req + 3, req + 7]:
		_fail("season + two boosts badge '%s'" % _chip(pumpkin).call("get_badge_text"))
		return
	# Hold staje na zbiru.
	await _setup({pumpkin: req + 10}, [2, 3, 0], pumpkin)
	CampSmokeUtil.press_hold(_button)
	await process_frame
	await _hold(10)
	if _count(pumpkin) != req + 7:
		_fail("hold must stop at season + boosts (%d), pumpkin=%d" % [req + 7, _count(pumpkin)])
		return
	if not _expect_warn("Hold stopped · Frost Orchard & Boosts keep %d" % (req + 7), UiCamp.TRADE_HOLD_STOP):
		return
	_button.call("end_press")
	await process_frame
	# Samo sezona (nijedan boost ne traži ★3): stari tekst ostaje.
	await _setup({pumpkin: req - 1}, [0, 1, 0], pumpkin)
	if not _expect_warn("Frost Orchard needs 1 more of these"):
		return

	# --- 6. Max nivo i kupovina pomjeraju granicu ---
	await _setup({pumpkin: 50, tulip: 9}, [4, 4, 4], tulip)
	if _chip(tulip).call("is_reserved"):
		_fail("all boosts maxed → tulip not reserved")
		return
	if _chip(pumpkin).call("get_badge_text") != "Kept · %d / %d" % [req, req]:
		_fail("maxed boosts add nothing to the season floor, got '%s'" % _chip(pumpkin).call("get_badge_text"))
		return
	await _setup({tulip: 9, sunflower: 9}, [0, 4, 4], tulip)
	if _chip(tulip).call("get_badge_text") != "Kept · 5 / 5":
		_fail("magnet L0 alone keeps 5 tulips, got '%s'" % _chip(tulip).call("get_badge_text"))
		return
	# „Kupljen" Magnet L1 → tulip slobodan, Sunfence (L1 = 10) zaključan; grid se sam obnovi.
	_set_upgrades(1, 4, 4)
	_camp.call("_refresh_crystal_card")
	await process_frame
	if _chip(tulip).call("is_reserved") or not _chip(sunflower).call("is_reserved"):
		_fail("after Magnet L1 the floor must move from tulip to sunflower")
		return
	if _chip(sunflower).call("get_badge_text") != "Kept · 9 / 10":
		_fail("sunflower after Magnet L1: '%s'" % _chip(sunflower).call("get_badge_text"))
		return

	# --- 7. Sjeme se nikad ne zaključava ---
	_set_upgrades(0, 0, 0)
	_gs.set("seed_bag", {tulip: 3, sunflower: 2})
	_camp.call("_on_tab_pressed", UiCamp.TAB_SEEDS)
	_camp.set("_force_default_trade_select", true)
	_camp.call("_refresh_garden_card")
	await process_frame
	var seed_grid := _camp.get_node("%SeedBagGrid") as GridContainer
	for child in seed_grid.get_children():
		if bool(child.call("is_reserved")):
			_fail("seed chips are never locked (%s)" % str(child.call("get_type_id")))
			return
	if str(_bar.call("get_state")) == UiCamp.TRADE_WARN:
		_fail("seed trade never warns")
		return

	# --- 8. Build 21 (P10): rezerva boostova SVIH otključanih sezona (odluka vlasnika) ---
	# Frost Orchard otključan: Winter Camellia (Frost Magnet L0) i Barn Tulip (Country) oboje čuvani,
	# bez obzira koje je polje otvoreno. P11-C: svaki se vidi u Campu svoje sezone.
	_gs.set("garden_crystal_stash", {tulip: 3, "winter_camellia": 2})
	(_gs.get("seasons_domain").get("unlocked") as Array).append("frost_orchard")
	_camp.call("_on_tab_pressed", UiCamp.TAB_FLOWERS)
	_camp.call("_refresh_crystal_card")
	await process_frame
	if _chip(tulip) == null or not _chip(tulip).call("is_reserved"):
		_fail("Country Bloom Camp keeps Barn Tulip")
		return
	if _chip("winter_camellia") != null:
		_fail("P11-C: Country Bloom Camp must not show Frost Orchard flowers")
		return
	_gs.call("set_active_season", "frost_orchard")
	_camp.call("_refresh_crystal_card")
	await process_frame
	var camellia := _chip("winter_camellia")
	if camellia == null or not camellia.call("is_reserved") or _chip(tulip) != null:
		_fail("all unlocked seasons: Frost Orchard Camp keeps Winter Camellia (and shows no Country Bloom flower)")
		return
	_gs.call("set_active_season", SID)
	# Zaključana sezona ne čuva ništa.
	(_gs.get("seasons_domain").get("unlocked") as Array).erase("frost_orchard")
	_camp.call("_refresh_crystal_card")
	await process_frame
	if int(_gs.call("flower_kept", "winter_camellia")) != 0:
		_fail("locked Frost Orchard must not keep Winter Camellia")
		return

	print("camp_boost_reserve_smoke OK")
	CampSmokeUtil.restore_save(self, _backup)
	quit(0)

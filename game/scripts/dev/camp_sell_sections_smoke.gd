extends SceneTree

## Build 21 (P10 / 10b + g4) — Camp Flowers u dvije sekcije, Seeds sa zaglavljem, crvene tačke,
## Sell all extra. Build 22 (izmjene 5–7): rezerva GORE, višak DOLE; višak vrste potrošen → sljedeći
## višak (3b), rezerva tek kad viška nema; „Sell all“ + „+N“ s ikonom coina; Seeds tekst kraći.
## Stanja iz camp-sell-cd-brief §7:
##  1. flowers_split — vrsta u obje sekcije (pumpkin ×10 gore, Kept 40 / 40 dole), samo gore
##     (daisy), samo dole (tulip, Magnet); zaglavlja, „+N coins", redoslijed bez preklapanja;
##  2. flowers_jump — tap na donji čip dok gore ima viška → izbor gore, čip skoči (Reduce motion: bez);
##  3. flowers_reserve_sell — višak potrošen → izbor na čip rezerve, holdstop / warn kao ranije;
##  4. flowers_nothing_extra — gore „Nothing extra right now.", dugme skriveno, dole pun;
##  5. flowers_no_reserve — sve sezone i boostovi gotovi → samo gornja sekcija;
##  6. seeds_header — Seeds jedno zaglavlje „Not recommended to sell";
##  7. seeds_active_dot — tačka + svjetlucanje na tabu Flowers, tačka na Campu u footeru;
##     otvoren Flowers gasi obje; samo NOVI višak pali ponovo; Reduce motion = tačka bez pokreta;
##  8. sell_all_confirm / sell_all_done — modal, Cancel / scrim ne prodaju; Sell prodaje sav višak,
##     rezerva i Seeds ostaju, izbor na prvom čipu rezerve.

const SID := "country_bloom"
const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")

var _backup := ""
var _fails := 0
var _gs: Node
var _hub: Node
var _camp: Node
var _req := 40


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_fails += 1
	push_error("camp_sell_sections_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _set_levels(season_id: String, magnet: int, loot: int, twin: int) -> void:
	if season_id == str(_gs.get("active_season_id")):
		_gs.set("magnet_level", magnet)
		_gs.set("multiplier_level", loot)
	var row: Dictionary = _gs.call("_upgrade_row", season_id)
	row["magnet"] = magnet
	row["loot"] = loot
	row["twin"] = twin
	# Build 22: Auto Merge na max (ne čuva ništa) — test mjeri Magnet / Loot / Twin; Auto Merge u
	# rezervi: test/unit/test_auto_merge.gd, test_flower_extra.gd.
	row["automerge"] = 4


func _state() -> Dictionary:
	return _camp.call("sections_state")


func _camp_tab() -> Node:
	return (_hub.get("_tabs") as Array)[MetaHubPages.CAMP]


## Novi stash na Flowers tabu (kao igrač koji otvori Camp na Flowers).
func _flowers(stash: Dictionary, seeds: Dictionary = {}) -> void:
	_gs.set("garden_crystal_stash", stash.duplicate())
	_gs.set("seed_bag", seeds.duplicate())
	_camp.call("_on_tab_pressed", UiCamp.TAB_FLOWERS)
	_camp.call("refresh_for_meta_hub")
	await _frames(4)


func _rect(c: Control) -> Rect2:
	return c.get_global_rect()


## Vidljivi čvorovi liste idu odozgo nadole bez preklapanja.
func _check_order(label: String, nodes: Array) -> void:
	var last_bottom := -INF
	for n in nodes:
		var c := n as Control
		if c == null or not c.is_visible_in_tree():
			continue
		var r := _rect(c)
		if r.position.y < last_bottom - 0.5:
			_fail("%s: %s overlaps the node above (top %.0f < %.0f)" % [label, c.name, r.position.y, last_bottom])
		last_bottom = r.end.y


func _check_head_fits(head: Node, label: String) -> void:
	var title := head.find_child("HeadTitle", true, false) as Label
	var sub := head.find_child("HeadSub", true, false) as Label
	if title == null or sub == null:
		_fail("%s: header labels missing" % label)
		return
	var f := title.get_theme_font("font")
	var w := f.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x
	if w > title.size.x + 1.0:
		_fail("%s: title '%s' is clipped (%.0f > %.0f)" % [label, title.text, w, title.size.x])
	var btn := head.call("sell_all_button") as Control
	if btn != null and btn.is_visible_in_tree():
		if _rect(title).end.x > _rect(btn).position.x + 0.5 or _rect(sub).end.x > _rect(btn).position.x + 0.5:
			_fail("%s: header text runs under Sell all extra" % label)
		if btn.size.y < 120.0 - 0.5:
			_fail("%s: Sell all extra must be at least 120 px tall, got %.0f" % [label, btn.size.y])
	if (head as Control).size.y < float(UiCamp.HEAD_MIN_H) - 0.5:
		_fail("%s: header shorter than %d" % [label, UiCamp.HEAD_MIN_H])


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	CampSmokeUtil.camp_without_arena_jump()
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.call("set_active_season", SID)
	_gs.set("home_season_field_open", false)
	_gs.set("wallet_coins", 100)
	_gs.set("garden_crystal_stash", {})
	_set_levels(SID, 0, 1, 1)
	(_gs.get("flower_extra_domain") as Object).set("seen", {})
	_req = SeasonCatalog.get_def("frost_orchard").t3_flowers_required
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		_done()
		return
	await _frames(20)
	_hub = current_scene
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _frames(10)
	var pager: Node = _hub.get_node("RootVBox/SwipePager")
	_camp = (pager.call("get_pages_host") as Node).get_node_or_null("Page_%d" % MetaHubPages.CAMP)
	if _camp == null or not _camp.has_method("sections_state"):
		_fail("camp page missing")
		_done()
		return
	var tulip := str(_gs.call("season_flower_by_slot", SID, 0))
	var pumpkin := str(_gs.call("season_flower_by_slot", SID, 2))
	var extra_head: Node = _camp.call("section_head", UiCamp.HEAD_EXTRA)
	var kept_head: Node = _camp.call("section_head", UiCamp.HEAD_KEPT)
	var seeds_head: Node = _camp.call("section_head", UiCamp.HEAD_SEEDS)
	var crystal_grid := _camp.get("crystal_grid") as Control
	var kept_grid := _camp.get("kept_grid") as Control
	var split := _camp.get("_kept_split") as Control
	var empty_line := _camp.get("_extra_empty") as Control
	var flowers_tab: Node = _camp.get("flowers_tab")

	# --- 1. flowers_split ---
	await _flowers({pumpkin: _req + 10, "daisy": 4, tulip: 3})
	var s := _state()
	if s.extra != [[pumpkin, 10], ["daisy", 4]]:
		_fail("split: Recommended must be [pumpkin ×10, daisy ×4], got %s" % str(s.extra))
	var kept_ids: Array = []
	for k in s.kept:
		kept_ids.append(k[0])
	if kept_ids != [tulip, pumpkin]:
		_fail("split: Not recommended must be [tulip (boost), pumpkin (season)], got %s" % str(s.kept))
	for k in s.kept:
		if k[0] == pumpkin and (k[1] != _req or k[2] != "Kept · %d / %d" % [_req, _req] or k[3] != "for Frost Orchard"):
			_fail("split: kept pumpkin must read %d · 'Kept · %d / %d' · 'for Frost Orchard', got %s" % [_req, _req, _req, str(k)])
		if k[0] == tulip and (k[1] != 3 or k[2] != "Kept · 3 / 5" or k[3] != "for Magnet"):
			_fail("split: kept tulip must read 3 · 'Kept · 3 / 5' · 'for Magnet', got %s" % str(k))
	if not s.extra_head or not s.kept_head or s.seeds_head or s.extra_empty:
		_fail("split: both flower headers on, seeds header and empty line off: %s" % str(s))
	var coins := 10 * int(_gs.call("crystal_exchange_coins_for_type", pumpkin)) + 4 * int(_gs.call("crystal_exchange_coins_for_type", "daisy"))
	if not s.sell_all or s.sell_all_sub != "+%s" % UiChrome.format_count(coins):
		_fail("split: Sell all must show '+%d' (coin icon, no word), got %s / '%s'" % [coins, str(s.sell_all), s.sell_all_sub])
	var sell_btn: Node = extra_head.call("sell_all_button")
	var sub_icon: TextureRect = sell_btn.call("get_sub_icon") if sell_btn != null else null
	if sell_btn == null or str(sell_btn.call("get_title")) != "Sell all" or sub_icon == null or not sub_icon.is_visible_in_tree() or sub_icon.texture == null:
		_fail("split: Sell all button = 'Sell all' + '+N' + visible coin icon")
	if str(extra_head.call("get_title")) != UiCamp.S_EXTRA_TITLE or str(kept_head.call("get_title")) != UiCamp.S_KEPT_TITLE:
		_fail("split: header titles wrong")
	if str(flowers_tab.call("get_count_text")) != "3":
		_fail("split: Flowers tab counts kinds once (3), got %s" % str(flowers_tab.call("get_count_text")))
	if s.selected != pumpkin or s.selected_kept:
		_fail("split: default selection is the first extra chip (pumpkin, bottom section), got %s / %s" % [s.selected, str(s.selected_kept)])
	_check_order("split", [kept_head, kept_grid, split, extra_head, crystal_grid])
	_check_head_fits(extra_head, "extra header")
	_check_head_fits(kept_head, "kept header")
	if s.flowers_dot:
		_fail("split: opening Flowers marks the extra seen — no dot on the open tab")

	# --- 2. flowers_jump ---
	_camp.call("_on_kept_chip_pressed", "daisy")  # daisy nije dole: nema efekta
	_camp.call("_on_crystal_chip_pressed", "daisy")
	await _frames(2)
	_camp.call("_on_kept_chip_pressed", pumpkin)
	await _frames(1)
	s = _state()
	if s.selected != pumpkin or s.selected_kept:
		_fail("jump: tap on kept pumpkin while extra exists must select the TOP chip, got %s / %s" % [s.selected, str(s.selected_kept)])
	await _wait(UiCamp.T_JUMP_SCROLL + 0.05)
	var top_chip: Node = _camp.call("flower_chip", pumpkin, false)
	var kept_chip: Node = _camp.call("flower_chip", pumpkin, true)
	if top_chip == null or not bool(top_chip.call("is_selected")) or bool(kept_chip.call("is_selected")):
		_fail("jump: the top chip carries the selection ring, the kept one does not")
	# Build 22: brojač skokova umjesto „skače li baš sad“ (pod opterećenjem skok zna završiti
	# prije provjere — build 21 P13). Čeka se do 3 s na početak, pa do 3 s na kraj.
	var jumped := false
	var t0 := Time.get_ticks_msec()
	while top_chip != null and Time.get_ticks_msec() - t0 < 3000:
		if int(top_chip.get("jump_count")) >= 1:
			jumped = true
			break
		await _frames(1)
	if not jumped:
		_fail("jump: the top chip must pop + flash")
	t0 = Time.get_ticks_msec()
	while top_chip != null and bool(top_chip.call("is_jumping")) and Time.get_ticks_msec() - t0 < 3000:
		await _frames(1)
	if top_chip != null and bool(top_chip.call("is_jumping")):
		_fail("jump: pop must end after %.2f s" % UiCamp.T_JUMP)
	# Kept tulip (bez viška): tap ga bira dole.
	_camp.call("_on_kept_chip_pressed", tulip)
	await _frames(1)
	s = _state()
	if s.selected != tulip or not s.selected_kept:
		_fail("jump: kept-only tulip is selected in place, got %s / %s" % [s.selected, str(s.selected_kept)])
	# Reduce motion: izbor skače, bez popa.
	_gs.set("reduce_motion", true)
	var jumps_before := int(top_chip.get("jump_count")) if top_chip != null else 0
	_camp.call("_on_kept_chip_pressed", pumpkin)
	await _frames(2)
	if top_chip != null and (bool(top_chip.call("is_jumping")) or int(top_chip.get("jump_count")) != jumps_before):
		_fail("jump: Reduce motion has no pop")
	if str(_state().selected) != pumpkin or bool(_state().selected_kept):
		_fail("jump: Reduce motion still moves the selection up")
	_gs.set("reduce_motion", false)

	# --- 3. flowers_reserve_sell: višak potrošen → rezerva, isto upozorenje kao ranije ---
	await _flowers({pumpkin: _req + 1})
	var button := _camp.get_node("%ExchangeButton")
	var bar := _camp.get_node("%ExchangeBar")
	s = _state()
	if s.selected != pumpkin or s.selected_kept or str(bar.call("get_state")) != UiCamp.TRADE_IDLE:
		_fail("reserve_sell: starts on the top pumpkin, idle bar, got %s / %s / %s" % [s.selected, str(s.selected_kept), str(bar.call("get_state"))])
	CampSmokeUtil.press_hold(button)
	await _frames(1)
	button.call("end_press")
	await _frames(3)
	s = _state()
	if int((_gs.get("garden_crystal_stash") as Dictionary).get(pumpkin, 0)) != _req:
		_fail("reserve_sell: one tap sells the 1 extra")
	if s.selected != pumpkin or not s.selected_kept:
		_fail("reserve_sell: after the extra is gone the selection moves to the kept chip, got %s / %s" % [s.selected, str(s.selected_kept)])
	if not s.extra.is_empty() or not s.extra_empty or s.sell_all:
		_fail("reserve_sell: top section is empty ('Nothing extra right now.', no Sell all), got %s" % str(s))
	CampSmokeUtil.press_hold(button)
	await _frames(1)
	button.call("end_press")
	await _frames(3)
	if str(bar.call("get_state")) != UiCamp.TRADE_WARN or str(bar.call("get_warning_text")) != "Frost Orchard needs 1 more of these":
		_fail("reserve_sell: selling the reserve keeps the pink warning, got %s / '%s'" % [str(bar.call("get_state")), str(bar.call("get_warning_text"))])

	# --- 3b. build 22: višak vrste potrošen → SLJEDEĆI višak (dolje), ne rezerva iste vrste ---
	await _flowers({pumpkin: _req + 1, "daisy": 3})
	_camp.call("_on_crystal_chip_pressed", pumpkin)
	await _frames(1)
	CampSmokeUtil.press_hold(button)
	await _frames(1)
	button.call("end_press")
	await _frames(3)
	s = _state()
	if s.selected != "daisy" or s.selected_kept:
		_fail("next_extra: pumpkin extra gone → selection moves to the next EXTRA chip (daisy), got %s / %s" % [s.selected, str(s.selected_kept)])
	for _i in 3:
		CampSmokeUtil.press_hold(button)
		await _frames(1)
		button.call("end_press")
		await _frames(3)
	s = _state()
	if int((_gs.get("garden_crystal_stash") as Dictionary).get("daisy", 0)) != 0 or not s.extra.is_empty():
		_fail("next_extra: three taps sell the 3 daisies, got %s" % str(s))
	if s.selected != pumpkin or not s.selected_kept:
		_fail("next_extra: no extra left → selection on the first kept chip (top), got %s / %s" % [s.selected, str(s.selected_kept)])

	# --- 4. flowers_nothing_extra ---
	await _flowers({pumpkin: 12, tulip: 4})
	s = _state()
	if not s.extra.is_empty() or not s.extra_empty or s.sell_all or not s.extra_head or not s.kept_head or s.kept.size() != 2:
		_fail("nothing_extra: header + empty line on top, Sell all hidden, 2 kept chips, got %s" % str(s))
	if s.selected != tulip or not s.selected_kept:
		_fail("nothing_extra: default selection is the first kept chip, got %s / %s" % [s.selected, str(s.selected_kept)])
	_check_order("nothing_extra", [kept_head, kept_grid, split, extra_head, empty_line])
	if bool(_gs.call("has_new_flower_extra")):
		_fail("nothing_extra: kept flowers never light the dot")

	# --- 5. flowers_no_reserve: kraj sezona + boostovi na maxu ---
	var unlocked: Array = (_gs.get("seasons_domain") as Object).get("unlocked")
	var unlocked_before := unlocked.duplicate()
	for id in ["frost_orchard", "lantern_meadow", "amber_canopy"]:
		if not unlocked.has(id):
			unlocked.append(id)
	for id in unlocked:
		_set_levels(str(id), 4, 4, 4)
	await _flowers({pumpkin: 9, "daisy": 3})
	s = _state()
	if s.extra.size() != 2 or not s.kept.is_empty() or s.kept_head or split.visible:
		_fail("no_reserve: only the top section, got %s" % str(s))
	unlocked.clear()
	unlocked.append_array(unlocked_before)
	_set_levels(SID, 0, 1, 1)

	# --- 6. seeds_header ---
	_gs.set("seed_bag", {"clover": 3, "daisy": 2})
	_gs.set("garden_crystal_stash", {})
	_camp.call("_on_tab_pressed", UiCamp.TAB_SEEDS)
	_camp.call("refresh_for_meta_hub")
	await _frames(4)
	s = _state()
	if not s.seeds_head or s.extra_head or s.kept_head:
		_fail("seeds_header: only the seeds header shows, got %s" % str(s))
	if str(seeds_head.call("get_title")) != UiCamp.S_KEPT_TITLE or str(seeds_head.call("get_sub")) != UiCamp.S_SEEDS_SUB:
		_fail("seeds_header: title / sub wrong ('%s' / '%s')" % [seeds_head.call("get_title"), seeds_head.call("get_sub")])
	if seeds_head.call("sell_all_button") != null:
		_fail("seeds_header: Seeds never get a Sell all button")
	_check_order("seeds", [seeds_head, _camp.get("seed_bag_grid")])
	_check_head_fits(seeds_head, "seeds header")

	# --- 7. seeds_active_dot + footer dot ---
	(_gs.get("flower_extra_domain") as Object).set("seen", {})
	_gs.set("garden_crystal_stash", {"daisy": 3, pumpkin: 5})
	_camp.call("refresh_for_meta_hub")
	_hub.call("refresh_top_bar")
	await _frames(3)
	if not bool(flowers_tab.call("is_notify_on")) or not bool(flowers_tab.call("is_shimmer_on")):
		_fail("active_dot: Flowers tab must show the dot + shimmer on the Seeds tab")
	var dot_r: Rect2 = flowers_tab.call("notify_dot_rect")
	var tab_r := Rect2(Vector2.ZERO, (flowers_tab as Control).size)
	if not is_equal_approx(dot_r.size.x, float(UiCamp.TAB_DOT)) or dot_r.end.x <= tab_r.end.x or dot_r.position.y >= 0.0:
		_fail("active_dot: tab dot must be %d px and overhang the top-right corner, got %s" % [UiCamp.TAB_DOT, str(dot_r)])
	if not bool(_camp_tab().call("is_badge_dot_on")):
		_fail("active_dot: footer Camp tile must carry the red dot")
	var fd: Rect2 = _camp_tab().call("badge_dot_rect")
	if not is_equal_approx(fd.size.x, float(UiCamp.FOOTER_DOT)):
		_fail("footer dot must be %d px, got %s" % [UiCamp.FOOTER_DOT, str(fd)])
	var journal: Node = (_hub.get("_tabs") as Array)[MetaHubPages.COLLECTION]
	var jb := journal.get("_badge") as Control
	if jb != null and jb.visible:
		var jc := jb.position + jb.size * 0.5
		var fc := fd.position + fd.size * 0.5
		if absf(jc.y - fc.y) > 1.0:
			_fail("footer dot center must line up with the Journal pill (y %.1f vs %.1f)" % [fc.y, jc.y])
	# Reduce motion: tačka ostaje, pojas i disanje ne.
	_gs.set("reduce_motion", true)
	_camp.call("refresh_for_meta_hub")
	await _frames(2)
	if not bool(flowers_tab.call("is_notify_on")) or bool(flowers_tab.call("is_shimmer_on")):
		_fail("active_dot: Reduce motion keeps the dot, drops shimmer + breathing")
	_gs.set("reduce_motion", false)
	_camp.call("refresh_for_meta_hub")
	# Otvoren Flowers = vidio višak: obje tačke se gase.
	_camp.call("_on_tab_pressed", UiCamp.TAB_FLOWERS)
	_hub.call("refresh_top_bar")
	await _frames(3)
	if bool(flowers_tab.call("is_notify_on")) or bool(_camp_tab().call("is_badge_dot_on")):
		_fail("active_dot: opening Flowers clears both dots")
	# Samo NOVI višak pali ponovo.
	_camp.call("_on_tab_pressed", UiCamp.TAB_SEEDS)
	_gs.set("garden_crystal_stash", {"daisy": 3, pumpkin: 6})
	_camp.call("refresh_for_meta_hub")
	_hub.call("refresh_top_bar")
	await _frames(2)
	if bool(flowers_tab.call("is_notify_on")):
		_fail("active_dot: one more kept pumpkin (below the floor) is not new extra")
	_gs.set("garden_crystal_stash", {"daisy": 4, pumpkin: 6})
	_camp.call("refresh_for_meta_hub")
	_hub.call("refresh_top_bar")
	await _frames(2)
	if not bool(flowers_tab.call("is_notify_on")) or not bool(_camp_tab().call("is_badge_dot_on")):
		_fail("active_dot: one more daisy is new extra — both dots back")
	# Footer tačka se vidi i s Home ekrana.
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	_hub.call("refresh_top_bar")
	await _frames(4)
	if not bool(_camp_tab().call("is_badge_dot_on")):
		_fail("active_dot: the footer dot shows from Home too")
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _frames(6)

	# --- 8. sell_all_confirm / sell_all_done ---
	await _flowers({pumpkin: _req + 10, "daisy": 4, tulip: 3}, {"clover": 5})
	var coins_before := int(_gs.get("wallet_coins"))
	_camp.call("open_sell_all_confirm")
	await _frames(3)
	var modal := _camp.call("sell_all_modal") as Node
	if modal == null or not bool(_camp.call("is_sell_all_open")):
		_fail("confirm: Sell all extra opens the confirmation")
	else:
		var line := modal.find_child("SellAllLine", true, false) as Label
		var amount := modal.find_child("Amount", true, false) as Label
		if line == null or line.text != "14 flowers · 2 kinds":
			_fail("confirm: line must read '14 flowers · 2 kinds', got '%s'" % (line.text if line else ""))
		if amount == null or amount.text != "+%s" % UiChrome.format_count(coins):
			_fail("confirm: amount must read '+%d', got '%s'" % [coins, amount.text if amount else ""])
		_camp.call("cancel_sell_all")
		# Stanje, ne vrijeme (#115): modal se gasi tweenom (0,16 s) pa tek onda visible = false; tajmer
		# ide prije tweena u istom frejmu, pa 0,4 s na dugom frejmu promaši kraj. Čekaj zatvaranje.
		await SmokeWait.until(func() -> bool: return not bool(_camp.call("is_sell_all_open")), 5.0)
		if bool(_camp.call("is_sell_all_open")) or int(_gs.get("wallet_coins")) != coins_before:
			_fail("confirm: Cancel closes and sells nothing")
		_camp.call("open_sell_all_confirm")
		await _wait(0.4)
		modal.emit_signal("scrim_tapped")
		await _wait(0.4)
		if int(_gs.get("wallet_coins")) != coins_before or int((_gs.get("garden_crystal_stash") as Dictionary).get("daisy", 0)) != 4:
			_fail("confirm: a scrim tap sells nothing")
	_camp.call("open_sell_all_confirm")
	await _wait(0.4)
	var res: Dictionary = _camp.call("confirm_sell_all")
	# Stanje, ne vrijeme (#115): isto zatvaranje modala kao kod Cancel — čekaj ga, ne 0,4 s.
	await SmokeWait.until(func() -> bool: return not bool(_camp.call("is_sell_all_open")), 5.0)
	var stash: Dictionary = _gs.get("garden_crystal_stash")
	if int(res.get("coins", 0)) != coins or int(_gs.get("wallet_coins")) != coins_before + coins:
		_fail("done: Sell adds %d coins, got %s (wallet %d)" % [coins, str(res), int(_gs.get("wallet_coins"))])
	if int(stash.get(pumpkin, 0)) != _req or int(stash.get(tulip, 0)) != 3 or stash.has("daisy"):
		_fail("done: reserve stays (pumpkin %d, tulip 3), daisy sold, got %s" % [_req, str(stash)])
	if (_gs.get("seed_bag") as Dictionary) != {"clover": 5}:
		_fail("done: Seeds are never sold")
	s = _state()
	if not s.extra.is_empty() or not s.extra_empty or s.sell_all or s.kept.size() != 2:
		_fail("done: top section empty, kept untouched, got %s" % str(s))
	if s.selected != tulip or not s.selected_kept:
		_fail("done: selection goes to the first kept chip, got %s / %s" % [s.selected, str(s.selected_kept)])
	if bool(_camp.call("is_sell_all_open")):
		_fail("done: the modal closes after Sell")

	_done()


func _done() -> void:
	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	if _fails > 0:
		push_error("camp_sell_sections_smoke: %d failure(s)" % _fails)
		quit(1)
		return
	print("camp_sell_sections_smoke OK")
	quit(0)

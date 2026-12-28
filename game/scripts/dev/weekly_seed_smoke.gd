extends SceneTree

## Build 24 · E3 — sjemenka sedmice u PRAVOM hubu (meta_hub.tscn), PRAVI InputEventScreenTouch /
## ScreenDrag kroz viewport (dizajn-sljedeci-talas § 8.4):
##   1. Home: naljepnica „This week“ ispod korpe (u KEEPOUT zoni), ikona = sjemenka sedmice sezone;
##      tap prstom → oblačić „Seed of the week: <ime>. … 150 coins.“ (cijeli na ekranu)
##   2. Korpa: pločica sjemenke sedmice nosi bedž „Week“, ostale ne
##   3. Arena: dvije T2 sjemenke sedmice spojene prstom → T3 → +150, „Weekly bloom! +150“; drugi T3
##      iste sedmice ne daje ništa
##   4. Home poslije: mint kvačica, oblačić „Weekly bloom done!“
##   5. Journal: red sjemenke sedmice ima bedž „This week“, ostali redovi sezone ne
##   6. Dev sat (sljedeći ponedjeljak) → druga vrsta, kvačica nestaje
## Pokretanje: godot --headless --path game -s res://scripts/dev/weekly_seed_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SID := "country_bloom"
const DAY := "2027-02-09"
const NEXT_WEEK := "2027-02-15"

var _backup := ""
var _failed := false
var _gs: Node
var _hub: Node
var _home: Node
var _arena: Node
var _next_id := 31000
var _week_type := ""


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("weekly_seed_smoke: %s" % msg)
	print("weekly_seed_smoke FAIL: %s" % msg)


func _check(ok: bool, msg: String) -> bool:
	if not ok:
		_fail(msg)
	return ok


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _drag(from: Vector2, to: Vector2, steps: int = 14) -> void:
	var prev := from
	for i in range(1, steps + 1):
		var p := from.lerp(to, float(i) / float(steps))
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = p
		ev.relative = p - prev
		ev.velocity = (p - prev) * 60.0
		root.push_input(ev, true)
		prev = p
		await process_frame


func _tap(pos: Vector2) -> void:
	_touch(pos, true)
	await _frames(2)
	_touch(pos, false)
	await _frames(3)


func _page(idx: int) -> Node:
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	return host.get_node_or_null("Page_%d" % idx)


func _quit() -> void:
	var ws: Object = _gs.get("weekly_seed")
	if ws != null:
		ws.set("debug_date", "")
	paused = false
	CampSmokeUtil.restore_save(self, _backup)
	_gs.call("load_player_save")
	if _failed:
		print("weekly_seed_smoke FAILED")
		quit(1)
		return
	print("weekly_seed_smoke OK")
	quit(0)


func _run() -> void:
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	# Dev „leftover test bag“ (prvi ulazak u Arenu) vraća otključavanje na 4 i puni vreću — ne ovdje.
	_gs.set("_debug_leftover_bag_applied", true)
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", SID)
	_gs.set("seed_unlock_index", SeedUnlockConfig.chain_size() - 1)
	(_gs.call("_upgrade_row", SID) as Dictionary)["automerge"] = 0
	_gs.set("loadout_type_id", "")
	_gs.set("wallet_coins", 0)
	var ws: Object = _gs.get("weekly_seed")
	ws.set("active", true)
	ws.set("debug_date", DAY)
	ws.set("week", "")
	ws.set("bloomed", false)
	_week_type = str(_gs.call("weekly_seed_for", SID))
	if not _check(not _week_type.is_empty(), "Country Bloom has a seed of the week on %s" % DAY):
		_quit()
		return
	print("weekly_seed_smoke: seed of the week %s → %s" % [DAY, _week_type])
	# Sve vrste sezone uhvaćene: korpa ih nudi, Journal ih prikazuje.
	var discovered: Dictionary = {}
	for t in SeedCatalog.types_for_season(SID):
		_gs.call("record_seed_pickup_lifetime", t, 1)
		discovered[t] = true
	# Journal: otkriveni redovi (zaključan red ne nosi bedž — ime je skriveno).
	_gs.set("discovered_blooms", discovered)
	_gs.set("seed_bag", {"clover": 8, _week_type: 8})

	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		_quit()
		return
	await _frames(16)
	_hub = get_nodes_in_group("meta_hub")[0]
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(6)
	_home = _page(MetaHubPages.MAIN)
	var stage: Node = _home.get_node("%SeasonStage")
	if not _check(bool(stage.call("open_season_field", SID, false)), "open the Country Bloom field"):
		_quit()
		return
	for _w in 240:
		if bool(stage.call("is_field_transitioning")):
			await create_timer(0.02).timeout
		else:
			break
	await _frames(4)

	await _case_home_sticker()
	await _case_basket_tile()
	await _case_arena_bloom()
	await _case_home_done()
	await _case_journal_badge()
	await _case_dev_clock()
	_quit()


## Bez tipova WeeklySeedSticker / SeedTile: zavise od autoloada, pa ih `-s` skripta ne smije
## imenovati (greske-katalog #108).
func _sticker() -> Control:
	return _home.get("week_sticker") as Control


func _bubble_text() -> String:
	var b: Node = _home.get("_week_bubble")
	return str(b.call("get_text")) if b != null else ""


func _case_home_sticker() -> void:
	var st := _sticker()
	if not _check(st != null, "1: Home has the This week sticker"):
		return
	_check(st.is_visible_in_tree(), "1: sticker is visible on the open field")
	_check(str(st.get("type_id")) == _week_type, "1: sticker shows the seed of the week (%s, want %s)" % [st.get("type_id"), _week_type])
	_check(not bool(st.get("done")), "1: no check before the weekly bloom")
	# Pod korpom, u zoni koju livada (cvijeće, Pip) ne dira.
	var basket := _home.get("field_basket") as Control
	var r := Rect2(st.position, st.size)
	_check(r.position.y >= basket.position.y + basket.size.y and absf(r.position.x - basket.position.x) < 0.5,
		"1: sticker sits right under the basket (%s, basket %s)" % [str(r), str(Rect2(basket.position, basket.size))])
	var inside := false
	for zone in UiHomeField.KEEPOUT:
		if Rect2(zone).encloses(r):
			inside = true
	_check(inside, "1: sticker is inside a KEEPOUT zone (meadow never puts flowers or Pip there)")
	await _tap(st.get_global_rect().get_center())
	var text := _bubble_text()
	var name := str(_gs.call("get_seed_display_name", _week_type))
	_check(text.begins_with("Seed of the week: %s." % name) and text.find("150 coins") >= 0,
		"1: finger tap opens the seed-of-the-week bubble, got '%s'" % text)
	var bubble := _home.get("_week_bubble") as Control
	var vp := root.get_visible_rect()
	var br := bubble.get_global_rect()
	_check(vp.encloses(br), "1: bubble is fully on screen (%s in %s)" % [str(br), str(vp)])
	_check(text.find("left") < 0 and text.find(":0") < 0, "1: no countdown in the bubble")
	print("weekly_seed_smoke: Home sticker %s, bubble '%s'" % [str(r), text.replace("\n", " / ")])


func _case_basket_tile() -> void:
	_home.call("_open_basket_picker")
	await create_timer(0.45).timeout
	var list := _home.get_node("%PickerList") as Node
	var found := false
	for c in list.get_children():
		if not c.has_method("set_week"):
			continue
		var tid := str(c.get("type_id"))
		if tid == _week_type:
			found = true
			_check(bool(c.get("week")), "2: basket tile of %s shows the Week badge" % _week_type)
		else:
			_check(not bool(c.get("week")), "2: %s tile has no Week badge" % tid)
	_check(found, "2: basket picker lists the seed of the week")
	_home.call("_close_basket_picker")
	await create_timer(0.45).timeout


func _spawn(entries: Array) -> Array:
	var data: Array = []
	for e in entries:
		_next_id += 1
		data.append({"chip_id": _next_id, "type_id": str(e[0]), "tier": int(e[1])})
	_arena.call("_start_session_if_needed")
	var chips: Array = _arena.call("_spawn_poured_chips", data)
	for i in chips.size():
		var chip: Node = chips[i]
		var b: Rect2 = _arena.call("_playfield_bounds")
		chip.call("set_center", b.position + b.size * (entries[i][2] as Vector2))
		_arena.call("_sync_chip_pos", chip)
	return chips


## Prst vuče `a` na `b` i pušta: pravi spoj kroz viewport.
func _merge_by_finger(a: Control, b: Control) -> void:
	var p0 := a.get_global_rect().get_center()
	var p1 := b.get_global_rect().get_center()
	_touch(p0, true)
	await _frames(1)
	await _drag(p0, p1)
	_touch(p1, false)
	await _frames(4)


func _case_arena_bloom() -> void:
	_hub.call("go_to_page", MetaHubPages.ARENA, false)
	await _frames(14)
	_arena = _page(MetaHubPages.ARENA)
	if not _check(_arena != null and _arena.has_method("get_weekly_bloom_text"), "3: Arena page in the hub"):
		return
	# _deferred_boot čeka 2 frejma (Auto Merge čvor nastaje tamo).
	for _i in 30:
		if _arena.call("get_auto_merge") != null:
			break
		await process_frame
	await _frames(4)
	var pest: Node = _arena.get("_pest")
	if pest != null:
		pest.set_process(false)
	_arena.call("_clear_field_chips")
	_arena.set("_session_open", false)
	_arena.call("_clear_combo")
	await _frames(2)
	var coins0 := int(_gs.get("wallet_coins"))
	var c := _spawn([[_week_type, 2, Vector2(0.25, 0.45)], [_week_type, 2, Vector2(0.7, 0.45)], ["clover", 1, Vector2(0.5, 0.8)]])
	var before := _field_dump()
	await _merge_by_finger(c[0], c[1])
	_check(int(_arena.get("weekly_blooms")) == 1, "3: T3 of the seed of the week counts one weekly bloom (%d; field before %s, after %s)" % [int(_arena.get("weekly_blooms")), before, _field_dump()])
	_check(bool(_gs.call("weekly_bloom_done")), "3: weekly bloom is recorded")
	var gained := int(_gs.get("wallet_coins")) - coins0
	_check(gained == 150, "3: +150 coins for the weekly bloom (got +%d)" % gained)
	var toast := str(_arena.call("get_weekly_bloom_text"))
	_check(toast == "Weekly bloom! +150", "3: toast 'Weekly bloom! +150', got '%s'" % toast)
	# Zadnji T3 runde je često baš sjemenka sedmice: naljepnica ne smije biti ispod „Round over“ pilula.
	_arena.call("_show_round_end")
	await _frames(14)
	var bloom_rects := _pill_rects(_arena.get("_bloom_toast"))
	var round_rects := _pill_rects(_arena.call("get_round_end_toast"))
	_check(bloom_rects.size() == 1 and round_rects.size() == 2, "3: one bloom pill and two round-end pills (%d / %d)" % [bloom_rects.size(), round_rects.size()])
	for br in bloom_rects:
		for rr in round_rects:
			_check(not (br as Rect2).intersects(rr as Rect2), "3: Weekly bloom pill %s overlaps a round-end pill %s" % [br, rr])
	(_arena.call("get_round_end_toast") as Node).call("clear")
	# Drugi T3 iste sedmice: ništa.
	await _frames(30)
	_arena.call("_clear_combo")
	var coins1 := int(_gs.get("wallet_coins"))
	var d := _spawn([[_week_type, 2, Vector2(0.25, 0.3)], [_week_type, 2, Vector2(0.7, 0.3)]])
	await _merge_by_finger(d[0], d[1])
	_check(int(_arena.get("weekly_blooms")) == 1, "3: a second T3 in the same week gives nothing (%d)" % int(_arena.get("weekly_blooms")))
	_check(int(_gs.get("wallet_coins")) == coins1, "3: no coins for the second T3 (+%d)" % (int(_gs.get("wallet_coins")) - coins1))
	print("weekly_seed_smoke: Arena bloom +%d, toast '%s'" % [gained, toast])
	_arena.call("_clear_field_chips")
	_arena.set("_session_open", false)
	# Runda zaključa tabove (meta_hub.set_nav_locked); kraj testa runde = otključaj kao kraj runde.
	_gs.set("seed_bag", {})
	_hub.call("set_nav_locked", false)
	await _frames(2)


func _pill_rects(toast: Variant) -> Array:
	var out: Array = []
	if toast == null or not is_instance_valid(toast):
		return out
	for p in (toast as Node).get_children():
		if p is Control and not (p as Node).is_queued_for_deletion() and (p as Control).modulate.a > 0.01:
			out.append((p as Control).get_global_rect())
	return out


func _field_dump() -> String:
	var parts: Array = []
	for raw in _arena.get("_chips"):
		var chip := raw as Control
		if is_instance_valid(chip):
			parts.append("%s%d@%s g%s" % [str(chip.get("type_id")), int(chip.get("tier")), str(Vector2i(chip.call("get_center"))), str(Vector2i(chip.get_global_rect().get_center()))])
	return "[%s] t3 %d" % [", ".join(parts), int(_arena.get("_session_t3")) if "_session_t3" in _arena else -1]


func _case_home_done() -> void:
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(8)
	_check(int(_hub.call("current_page_index")) == MetaHubPages.MAIN, "4: back on Home after the round")
	var st := _sticker()
	_check(bool(st.get("done")), "4: sticker shows the mint check after the weekly bloom")
	await _tap(st.get_global_rect().get_center())
	var text := _bubble_text()
	_check(text.begins_with("Weekly bloom done!"), "4: bubble after the bloom, got '%s'" % text)


func _case_journal_badge() -> void:
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	await _frames(4)
	var journal := _page(MetaHubPages.COLLECTION)
	var t0 := Time.get_ticks_msec()
	while bool(journal.get("_building")) and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	await _frames(4)
	var rows: Array = []
	_collect_rows(journal.get_node("%List"), rows)
	var seen := 0
	for r in rows:
		var t := str(r.call("get_type_id"))
		if SeedCatalog.season_id_for(t) != SID:
			continue
		seen += 1
		var badge := r.get("_week_badge") as Control
		var on := badge != null and badge.visible
		if t == _week_type:
			_check(on, "5: Journal row of %s shows This week" % t)
			if on:
				var name_lab := r.get("_name") as Control
				_check(name_lab.get_global_rect().end.x <= badge.get_global_rect().position.x + 0.5,
					"5: name and badge do not overlap")
				# Build 24 pregled #6: bedž je naljepnica u gornjem desnom uglu reda (kao NEW), pa ime
				# sjemenke sedmice nije skraćeno („Harvest Pu…“).
				var lab := name_lab as Label
				var natural := UiStage.text_w(UiStage.font(900, UiJournal.NAME_FONT), UiJournal.NAME_FONT, lab.text)
				_check(lab.custom_minimum_size.x >= natural - 0.5,
					"5: the name of the seed of the week is not shortened (%.0f of %.0f px)" % [lab.custom_minimum_size.x, natural])
				var rr := (r as Control).get_global_rect()
				var br := badge.get_global_rect()
				_check(br.end.x <= rr.end.x + 0.5 and br.position.y < rr.position.y and br.end.y > rr.position.y,
					"5: This week sits on the top-right corner of the row (badge %s, row %s)" % [str(br), str(rr)])
		else:
			_check(not on, "5: Journal row of %s has no This week badge" % t)
	_check(seen >= 6, "5: all Country Bloom rows were built (%d)" % seen)


func _collect_rows(n: Node, out: Array) -> void:
	for child in n.get_children():
		if child.has_method("is_t3_claim_waiting"):
			out.append(child)
		else:
			_collect_rows(child, out)


func _case_dev_clock() -> void:
	(_gs.get("weekly_seed") as Object).set("debug_date", NEXT_WEEK)
	var next := str(_gs.call("weekly_seed_for", SID))
	_check(not next.is_empty() and next != _week_type, "6: next Monday picks another seed (%s → %s)" % [_week_type, next])
	_check(not bool(_gs.call("weekly_bloom_done")), "6: the new week starts without the check")
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(6)
	_home.call("_refresh_basket_card")
	await _frames(2)
	var st := _sticker()
	_check(str(st.get("type_id")) == next and not bool(st.get("done")), "6: Home sticker follows the new week (%s, done %s)" % [st.get("type_id"), st.get("done")])
	print("weekly_seed_smoke: next week %s → %s" % [NEXT_WEEK, next])

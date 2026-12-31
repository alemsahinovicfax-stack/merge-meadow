extends SceneTree

## Bench (U1 · Shop › Seasons, plan-ugradnje § 6.4): pravi hub, headless (bez prozora — pravilo vlasnika
## 2026-12-29), mjeri main thread po frejmu (Time između frejmova; headless nema GPU, pa je ovo CPU
## dio: skripte, _draw, raspored). Grupe (MM_ONLY, zarezom; svaka u svom procesu je najčišće):
##   swipe_on / swipe_off — Home: swipe kroz sve sezone (besplatne pa Premium), prvi pogled na
##       sezonu = prvo crtanje livade na kartici. on = pripremljeno crtanje (U1), off = bez pripreme
##       (SeasonBackdrop.prep_enabled = false, ponašanje prije U1).
##   seasons_list — Shop › Seasons: mirovanje, skrol kroz listu (fokus se seli), mirovanje dole.
##   season_popup — pop-up sezone u fokusu (pripremljen): frejm tapa, rast, mirovanje otvoren, zatvaranje.
##   popup_cold   — pop-up sezone koja NIJE pripremljena (rezerva u frejmu tapa) — zašto prewarm.
##   blossom      — u otvorenom pop-upu tap na čipove (pretapanje boje + bina T1 → T3).
## Izlaz: redovi "SUM <grupa> <mjera>=<ms> …" (redesign-bench.ps1 ih ispiše), na kraju
## "REDESIGN BENCH CHECK OK". MM_OUT=<csv> doda redove u CSV. MM_REPS (default 3), MM_RM=1 Reduce motion.
##   .\scripts\redesign-bench.ps1 -Check -Script res://scripts/dev/redesign_real_seasons_bench.gd `
##       -Groups "swipe_off","swipe_on","swipe_on","swipe_off","seasons_list,season_popup,popup_cold,blossom"

const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const HUB := "res://scenes/meta/meta_hub.tscn"

var _gs: Node
var _hub: Node
var _host: Node
var _only: PackedStringArray
var _reps := 3
var _rows: Array = []
var _backup := ""


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _wants(g: String) -> bool:
	return _only.is_empty() or _only.has(g)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _idle(sec: float) -> void:
	var end := Time.get_ticks_usec() + int(sec * 1000000.0)
	while Time.get_ticks_usec() < end:
		await process_frame


## Frejmovi `sec` sekundi (step se zove prije svakog frejma s t u s); ms po frejmu.
func _sample(sec: float, step: Callable = Callable()) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var start := Time.get_ticks_usec()
	var prev := start
	while Time.get_ticks_usec() - start < int(sec * 1000000.0):
		if step.is_valid():
			step.call(float(Time.get_ticks_usec() - start) / 1000000.0)
		await process_frame
		var now := Time.get_ticks_usec()
		out.append(float(now - prev) / 1000.0)
		prev = now
	return out


## Prvih n frejmova poslije poziva `act` (frejm tapa / swipea je prvi).
func _after(act: Callable, n: int) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var prev := Time.get_ticks_usec()
	act.call()
	for _i in n:
		await process_frame
		var now := Time.get_ticks_usec()
		out.append(float(now - prev) / 1000.0)
		prev = now
	return out


static func _med(a: PackedFloat64Array) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return s[s.size() / 2]


static func _max(a: PackedFloat64Array) -> float:
	var m := 0.0
	for v in a:
		m = maxf(m, v)
	return m


func _sum(group: String, values: Dictionary) -> void:
	var parts: Array[String] = []
	for k in values:
		parts.append("%s=%.2f" % [k, float(values[k])])
	print("SUM %s %s" % [group, " ".join(parts)])
	_rows.append([group, values])


func _run() -> void:
	var only := OS.get_environment("MM_ONLY").strip_edges()
	_only = only.split(",", false) if not only.is_empty() else PackedStringArray()
	if not OS.get_environment("MM_REPS").is_empty():
		_reps = maxi(1, int(OS.get_environment("MM_REPS")))
	Engine.max_fps = 0
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", OS.get_environment("MM_RM") == "1")
	_gs.set("wallet_coins", 12500)
	MonetizationConfig.iap_override = 0
	# Sve besplatne otključane, dvije plaćene tvoje: Home ima oba taba, Shop sva stanja.
	var dom: Object = _gs.get("seasons_domain")
	for def in SeasonCatalog.free_defs_sorted():
		if not (dom.get("unlocked") as Array).has(def.id) and not bool(_gs.call("is_test_locked_season", def.id)):
			(dom.get("unlocked") as Array).append(def.id)
	_gs.call("grant_paid_season", "moonlit_warren")
	_gs.call("set_active_season", SeasonCatalog.free_defs_sorted()[0].id)
	root.size = Vector2i(1080, 2400)
	_gs.call("_apply_tall_screen")
	if change_scene_to_file(HUB) != OK:
		_end(false, "hub load failed")
		return
	if await SmokeWait.hub_page(MetaHubPages.MAIN) == null:
		_end(false, "hub did not load")
		return
	_hub = get_nodes_in_group("meta_hub")[0]
	_host = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	await _idle(2.0)
	print("redesign_real_seasons_bench: groups %s, reps %d, RM %s" % [str(_only), _reps, _gs.get("reduce_motion")])
	if _wants("swipe_on"):
		await _swipe(true)
	if _wants("swipe_off"):
		await _swipe(false)
	if _wants("seasons_list") or _wants("season_popup") or _wants("popup_cold") or _wants("blossom"):
		await _shop_cases()
	_write_csv()
	_end(true, "")


func _end(ok: bool, why: String) -> void:
	SeasonBackdrop.prep_enabled = true
	MonetizationConfig.iap_override = -1
	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	if ok:
		print("REDESIGN BENCH CHECK OK")
		quit(0)
	else:
		print("REDESIGN BENCH CHECK FAIL: %s" % why)
		quit(1)


# --- Home swipe (A/B pripreme crtanja livade) ---


func _swipe(prep: bool) -> void:
	var group := "swipe_on" if prep else "swipe_off"
	SeasonBackdrop.prep_enabled = prep
	SeasonBackdrop.reset_prep_stats()
	var stage: Node = _host.get_node("Page_%d" % MetaHubPages.MAIN).get_node("%SeasonStage")
	var firsts := PackedFloat64Array()
	var all := PackedFloat64Array()
	for tab in ["free", "premium"]:
		if tab != str(stage.call("current_tab")):
			if (stage.call("tab_ids", tab) as Array).is_empty():
				continue
			stage.call("_on_tab_pressed", tab)
			await _idle(1.6)
		var ids: Array = stage.call("tab_ids", tab)
		# Na početak taba (bez mjerenja), pa swipe po swipe desno.
		while (ids.find(str(stage.call("viewed_id")))) > 0:
			stage.call("_page_by", -1)
			await _idle(0.9)
		for _i in ids.size() - 1:
			# Igrač gleda karticu: Home u miru pripremi susjede (0,8 s pa komadi po 0,05 s).
			await _idle(1.6)
			var f := await _after(func() -> void: stage.call("_page_by", 1), 30)
			firsts.append(_max(f.slice(0, 4)))
			all.append_array(f)
	var st := SeasonBackdrop.prep_stats()
	_sum(group, {"first_max": _max(firsts), "first_med": _med(firsts), "frame_med": _med(all),
		"frame_max": _max(all), "swipes": firsts.size(), "draw_hit": st["hit"], "draw_miss": st["miss"],
		"prep_step_max_ms": float(st["max_step_usec"]) / 1000.0})
	SeasonBackdrop.prep_enabled = true


# --- Shop › Seasons ---


func _shop_cases() -> void:
	# A/B: MM_RS_HIDE=0 = lista ispod pop-upa skrivena preko `visible` (stari put, katalog #339).
	# Skripta se učita tek sad (prevođenje prije autoloada, katalog #46).
	var sheet_script := load("res://scripts/ui/shop/season_sheet.gd") as GDScript
	sheet_script.set("rs_hide", OS.get_environment("MM_RS_HIDE") != "0")
	print("BENCH rs_hide=%s" % sheet_script.get("rs_hide"))
	_hub.call("go_to_page", MetaHubPages.SHOP, false)
	await SmokeWait.until(func() -> bool: return _host.get_node_or_null("Page_%d" % MetaHubPages.SHOP) != null, 90.0)
	var shop: Node = _host.get_node("Page_%d" % MetaHubPages.SHOP)
	shop.call("get_season_card", "season_pack_coral_tide")
	shop.call("select_tab", "seasons", false)
	var page := shop.call("page_node", "seasons") as ScrollContainer
	await SmokeWait.until(func() -> bool:
		var sh := page.call("get_sheet") as Node
		return sh != null and bool(sh.call("is_prepared", str(page.call("focused_season")))), 60.0)
	await _idle(1.0)
	for rep in _reps:
		if _wants("seasons_list"):
			await _list(page, rep)
		if _wants("season_popup"):
			await _popup(page, rep)
		if _wants("blossom"):
			await _blossom(page, rep)
		if _wants("popup_cold"):
			await _cold(page, rep)


func _list(page: ScrollContainer, rep: int) -> void:
	page.scroll_vertical = 0
	await _idle(0.8)
	var idle_top := await _sample(2.0)
	var span := float(page.get_v_scroll_bar().max_value)
	var scroll := await _sample(2.4, func(t: float) -> void:
		page.scroll_vertical = int(span * clampf(t / 2.0, 0.0, 1.0)))
	await _idle(0.6)
	var idle_bottom := await _sample(2.0)
	var amb := page.call("get_ambient") as Node
	_sum("seasons_list", {"rep": rep, "idle_med": _med(idle_top), "idle_max": _max(idle_top),
		"scroll_med": _med(scroll), "scroll_max": _max(scroll), "bottom_med": _med(idle_bottom),
		"ambient": int(amb.call("particle_count")) if amb != null else 0})
	page.scroll_vertical = 0
	await _idle(0.8)


func _open_focused(page: ScrollContainer) -> Dictionary:
	var sheet := page.call("get_sheet") as Control
	var card := page.call("card_for_season", str(page.call("focused_season"))) as Control
	var tap := await _after(func() -> void: card.emit_signal("card_tapped"), 1)
	var grow := await _sample(0.75)
	return {"sheet": sheet, "tap": tap[0], "grow_med": _med(grow), "grow_max": _max(grow)}


func _popup(page: ScrollContainer, rep: int) -> void:
	var o := await _open_focused(page)
	var sheet := o["sheet"] as Control
	await _idle(1.6)
	var idle := await _sample(2.0)
	var close := await _after(func() -> void: sheet.call("close", true), 1)
	var shrink := await _sample(0.6)
	_sum("season_popup", {"rep": rep, "tap": o["tap"], "grow_med": o["grow_med"], "grow_max": o["grow_max"],
		"open_idle_med": _med(idle), "open_idle_max": _max(idle), "close_tap": close[0],
		"close_max": _max(shrink)})
	await _idle(0.8)


func _blossom(page: ScrollContainer, rep: int) -> void:
	var o := await _open_focused(page)
	var sheet := o["sheet"] as Control
	await _idle(1.6)
	var def: Object = sheet.get("def")
	var swaps := PackedFloat64Array()
	var taps := PackedFloat64Array()
	for r in def.get("roster"):
		var chip := sheet.call("get_chip", str(r.get("id", ""))) as Control
		if chip == null:
			continue
		var t := await _after(func() -> void: chip.emit_signal("clicked"), 1)
		taps.append(t[0])
		swaps.append_array(await _sample(0.9))
	var tier := await _after(func() -> void: (sheet.call("get_tier_button", 1) as Control).emit_signal("clicked"), 1)
	_sum("blossom", {"rep": rep, "chip_tap_max": _max(taps), "swap_med": _med(swaps), "swap_max": _max(swaps),
		"tier_tap": tier[0]})
	sheet.call("close", false)
	await _idle(0.8)


## Sezona koja nije u fokusu ni pripremljena: pop-up je pripremi u frejmu tapa (rezerva).
func _cold(page: ScrollContainer, rep: int) -> void:
	var sheet := page.call("get_sheet") as Control
	var focus := str(page.call("focused_season"))
	var cards: Array = page.call("cards")
	var other: Control = null
	for i in range(cards.size() - 1, -1, -1):
		var c := cards[i] as Control
		var sid := str(c.get("season_id"))
		if sid != focus and not bool(sheet.call("is_prepared", sid)):
			other = c
			break
	if other == null:
		return
	var tap := await _after(func() -> void: page.call("_on_open_requested", str(other.get("season_id")), other), 1)
	var grow := await _sample(0.75)
	_sum("popup_cold", {"rep": rep, "tap": tap[0], "grow_max": _max(grow)})
	sheet.call("close", false)
	await _idle(1.2)


func _write_csv() -> void:
	var path := OS.get_environment("MM_OUT")
	if path.is_empty() or _rows.is_empty():
		return
	var exists := FileAccess.file_exists(path)
	var f := FileAccess.open(path, FileAccess.READ_WRITE if exists else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	for r in _rows:
		var d: Dictionary = r[1]
		for k in d:
			f.store_line("%s,%s,%s,%.3f" % [OS.get_environment("MM_TAG"), r[0], k, float(d[k])])
	f.close()

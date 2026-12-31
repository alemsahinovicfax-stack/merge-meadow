extends SceneTree

## U3a (plan-ugradnje § 6.6a; spec shop-boosters § 2; fps-budzet-godot § 9 pravila 10, 14, 15, 16):
## Merge Hint sheet u pravom hubu.
##  1. Hub start (Home): sheet nije u stablu i nije izgrađen (pravilo 15), ni poslije mirovanja huba.
##  2. Ulaz u Shop: hub_prewarm_step izgradi sheet i nacrta ga ispod pokrova, dio po dio (pravila 14,
##     16); poslije: zatvoren, sakriven, z vraćen, petlja stoji (`_process` i svijet ugašeni).
##  3. Boosters: redoslijed sekcija i kartica kao u BoosterCatalog (prazna sekcija se ne crta).
##  4. Pravi prst (TouchDrive) na karticu van dugmeta: sheet se otvori, u frejmu tapa se ništa ne gradi,
##     `ui_open`; petlja ide (koraci 1 → 2 → 3) i tiha je (nijedan zvuk za 5 s).
##  5. Dugme sheeta = dugme kartice: isto stanje; malo coina → oblačić iznad dugmeta sheeta; dovoljno
##     → potvrda na oba, pa „Yours" na oba i sitni tekst „On automatically whenever you hold a seed."
##  6. X (pravi prst) zatvori, petlja stane; izlazak iz Shopa s otvorenim sheetom ga zatvori.
##  7. Reduce motion: 3 mirne slike, smjena svake 2,4 s (Timer), `_process` ugašen, bez zvuka.
##   godot --headless --audio-driver Dummy --path game -s res://scripts/dev/shop_booster_sheet_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const ShopProbe := preload("res://scripts/dev/shop_probes/shop_probe.gd")
const BoostersProbe := preload("res://scripts/dev/shop_probes/boosters_probe.gd")
## Komadi pripreme koji su cijeli jedan poziv riga (muncher_rig.gd / ui_pip.gd, niko ne dira).
const RIG_PIECES := ["sheet:_b_muncher", "sheet:_b_pip"]
const CATALOG := "res://scripts/economy/booster_catalog.gd"
const SKU := "booster_merge_hint"
const S_OWNED_FINE := "On automatically whenever you hold a seed."

var _backup := ""
var _failed := false
var _gs: Node
var _am: Node
var _hub: Node
var _shop: Control
var _steps_seen: Array[int] = []


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("shop_booster_sheet_smoke: %s" % msg)
	print("shop_booster_sheet_smoke FAIL: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _clear_sounds() -> void:
	(_am.get("_last_ms") as Dictionary).clear()


func _sounds() -> Array:
	return (_am.get("_last_ms") as Dictionary).keys()


func _go(index: int) -> void:
	_hub.call("go_to_page", index, false)
	await _frames(3)


func _run() -> void:
	_gs = root.get_node("GameState")
	_am = root.get_node("AudioManager")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("merge_hint_owned", false)
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		return _finish()
	await _frames(16)
	_hub = get_nodes_in_group("meta_hub")[0]
	var t0 := Time.get_ticks_msec()
	while (_hub.get("_pages_loaded") as Array).has(false) and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	var pager := _hub.get_node("RootVBox/SwipePager") as SwipePager
	_shop = pager.get_pages_host().get_node("Page_%d" % MetaHubPages.SHOP) as Control
	if _shop == null or not _shop.has_method("get_page"):
		_fail("setup: Shop page not loaded")
		return _finish()
	await _check_not_built_at_hub_start()
	await _check_built_on_entry()
	_check_layout()
	await _check_open_by_finger()
	await _check_buy_parity()
	await _check_close()
	await _check_reduce_motion()
	_finish()


# --- 1 ---


func _check_not_built_at_hub_start() -> void:
	await _go(MetaHubPages.MAIN)
	# Hub miran na Homeu: priprema stranica radi (lista Shopa), sheet ne.
	await _wait(6.0)
	var page := _shop.call("get_page", "boosters") as Node
	var sheet := page.call("hint_sheet") as Control
	if sheet == null:
		_fail("Merge Hint card (and its sheet object) should exist after the Shop list is built")
		return
	if bool(sheet.call("is_built")) or sheet.get_parent() != null:
		_fail("rule 15: the sheet must not be built or hosted before the player enters the Shop")


# --- 2 ---


func _check_built_on_entry() -> void:
	_hub.call("reset_prewarm_stats")
	await _go(MetaHubPages.SHOP)
	var t0 := Time.get_ticks_msec()
	while not BoostersProbe.is_hint_sheet_ready(_shop) and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	var sheet := BoostersProbe.hint_sheet(_shop) as Control
	if not BoostersProbe.is_hint_sheet_ready(_shop):
		_fail("sheet should be built and first drawn after entering the Shop (prewarm)")
		return
	var stats: Dictionary = _hub.call("prewarm_stats")
	print("shop_booster_sheet_smoke: prewarm_stats %s" % str(stats))
	var slow: Dictionary = (_shop.call("get_page", "boosters") as Node).call("prewarm_slowest")
	print("shop_booster_sheet_smoke: boosters pieces (ms) %s" % str(slow))
	# Pravilo 12: komad Boosters pripreme ≤ 2,5 ms (granica smokea 8 ms: laptop pod opterećenjem;
	# tačne brojke daje bench). Izuzetak: gradnja riga Munchera / Pipa je jedan poziv u njihovim
	# fajlovima (build u _ready, ne dira se) — 2,5–8 ms na laptopu; granica 20 hvata samo regresiju
	# (izvještaj u3a § Za UZ: Muncher i Pip u pripremi).
	for k in slow:
		var limit := 20.0 if str(k) in RIG_PIECES else 8.0
		if float(slow[k]) > limit:
			_fail("prewarm piece %s took %.1f ms (budget 2.5, smoke limit %.0f)" % [str(k), float(slow[k]), limit])
	if bool(sheet.call("is_open")) or sheet.visible:
		_fail("after the predraw the sheet must be closed and hidden")
	if bool(_hub.call("is_drawing_under_cover", sheet)):
		_fail("predraw must give the cover back")
	if sheet.z_index != int(_shop.get("SHEET_Z")):
		_fail("sheet z should be back to SHEET_Z, got %d" % sheet.z_index)
	var stage := sheet.get("stage") as Control
	if bool(stage.call("is_running")) or stage.is_processing():
		_fail("rule 10: the loop must stand while the sheet is closed")
	var world := stage.get_node_or_null("World")
	if world == null or world.process_mode != Node.PROCESS_MODE_DISABLED:
		_fail("closed sheet: the stage world should be PROCESS_MODE_DISABLED")


# --- 3 ---


func _check_layout() -> void:
	ShopProbe.select_tab(_shop, "boosters", false)
	var order := BoostersProbe.layout_order(_shop)
	var cat := load(CATALOG) as Script
	var want: Array[String] = []
	for sec_id in cat.call("section_ids"):
		var rows: Array[String] = []
		for r in cat.call("rows_in", sec_id):
			if order.has(str(r["id"])):
				rows.append(str(r["id"]))
		if rows.is_empty():
			if order.has("section:%s" % sec_id):
				_fail("empty section %s must not be drawn" % sec_id)
			continue
		want.append("section:%s" % sec_id)
		want.append_array(rows)
	if ",".join(order) != ",".join(want):
		_fail("Boosters order %s, want %s" % [str(order), str(want)])
	if not order.has("merge_hint") or order.find("section:arena") != 0:
		_fail("Boosters should start with Arena helpers › Merge Hint, got %s" % str(order))
	# Getter školjke vraća Control (ShopBoosterCard, ShopLootCard, kartice traka iz U3b), ne null.
	if _shop.call("get_booster_card", "merge_hint") == null:
		_fail("shop.get_booster_card('merge_hint') returned null")
	if order.has("loot_burst"):
		var loot: Variant = _shop.call("get_booster_card", "loot_burst")
		if loot == null or not (loot as Object).has_method("get_loot_target"):
			_fail("shop.get_booster_card('loot_burst') should return the Loot Burst card, got %s" % str(loot))
	else:
		_fail("fresh save: Loot Burst should be offered (Frost Orchard still locked)")


# --- 4 ---


func _on_step(i: int) -> void:
	if i >= 0 and not _steps_seen.has(i):
		_steps_seen.append(i)


func _check_open_by_finger() -> void:
	var page := _shop.call("get_page", "boosters") as Node
	var sheet := BoostersProbe.hint_sheet(_shop) as Control
	var card := BoostersProbe.card(_shop, "merge_hint") as Control
	await _frames(4)
	if (page.get("_sheet_steps") as Array).size() != 0:
		_fail("sheet build steps left before the tap")
	var stage := sheet.get("stage") as Node
	stage.connect("step_changed", _on_step)
	_clear_sounds()
	var at := card.get_global_rect().position + Vector2(260, 160)
	await TouchDrive.tap(self, at)
	await _wait(0.6)
	if not bool(sheet.call("is_open")):
		_fail("a finger tap on the Merge Hint card (off the button) should open the sheet")
		return
	if not _sounds().has("ui_open"):
		_fail("opening the sheet should play ui_open, got %s" % str(_sounds()))
	if not bool(stage.call("is_running")) or not (stage as Node).is_processing():
		_fail("the loop should run while the sheet is open")
	_check_covered_rows(page, sheet, true)
	_clear_sounds()
	await _wait(5.2)
	var heard := _sounds()
	if not heard.is_empty():
		_fail("the preview must be silent (B1 A), heard %s" % str(heard))
	_steps_seen.sort()
	if _steps_seen != [0, 1, 2]:
		_fail("steps should follow the loop 1 → 2 → 3, saw %s" % str(_steps_seen))
	if int(sheet.call("active_step")) != int(stage.call("current_step")):
		_fail("step pills should follow the stage")


## Pravilo 5 kroz posrednika `under`: redovi liste ispod panela se ne crtaju (alfa 0) dok je sheet
## otvoren do kraja; red koji viri iznad panela (kroz providan veo) se crta; poslije zatvaranja sve 1.
func _check_covered_rows(page: Node, sheet: Control, open: bool) -> void:
	var top := (sheet.get("panel") as Control).get_global_rect().position.y
	var content := page.get("content") as Control
	var hidden := 0
	for row in content.get_children():
		var c := row as Control
		if c == null or not c.visible:
			continue
		var below := c.get_global_rect().position.y >= top - 0.5
		if open and below and c.modulate.a > 0.01:
			_fail("open sheet: row %s is fully under the panel but still drawn" % c.name)
		if (not open or not below) and c.modulate.a < 0.99:
			_fail("row %s should be drawn (open %s, under the panel %s), alpha %.2f" % [c.name, str(open), str(below), c.modulate.a])
		if c.modulate.a < 0.01:
			hidden += 1
	if open and int(page.call("covered_rows")) != hidden:
		_fail("covered_rows() %d != rows at alpha 0 (%d)" % [int(page.call("covered_rows")), hidden])
	print("shop_booster_sheet_smoke: rows under the open sheet %d (open %s)" % [hidden, str(open)])


# --- 5 ---


func _check_buy_parity() -> void:
	var sheet := BoostersProbe.hint_sheet(_shop) as Control
	var card := BoostersProbe.card(_shop, "merge_hint")
	var sbuy := sheet.get("buy_card") as Node
	var iap := root.get_node("IAPManager")
	var price := int(iap.call("get_coin_price", SKU))
	_gs.set("wallet_coins", 0)
	ShopProbe.refresh(_shop)
	await _frames(2)
	if ShopProbe.card_state(card) != str(sbuy.call("get_state")):
		_fail("sheet button %s != card button %s" % [sbuy.call("get_state"), ShopProbe.card_state(card)])
	var btn := ShopProbe.buy_control(sbuy)
	await TouchDrive.tap(self, btn.get_global_rect().get_center())
	await _frames(3)
	var need := ShopProbe.need_text(_shop)
	if need.is_empty():
		_fail("short on coins: the sheet button should show the need bubble")
	else:
		var bubble := (_shop.get("_flow") as Object).get("need_bubble") as Control
		if bubble == null or not bubble.visible or bubble.get_global_rect().end.y > btn.get_global_rect().position.y + 1.0:
			_fail("need bubble should sit above the sheet button")
	_gs.set("wallet_coins", price + 50)
	ShopProbe.refresh(_shop)
	await _frames(2)
	await TouchDrive.tap(self, btn.get_global_rect().get_center())
	await _frames(3)
	if str(sbuy.call("get_state")) != "coins.confirm" or ShopProbe.card_state(card) != "coins.confirm":
		_fail("first tap should confirm on both buttons, sheet %s card %s" % [sbuy.call("get_state"), ShopProbe.card_state(card)])
	await TouchDrive.tap(self, btn.get_global_rect().get_center())
	await _wait(0.5)
	if not bool(_gs.get("merge_hint_owned")):
		_fail("second tap should buy Merge Hint for coins")
	if str(sbuy.call("get_state")) != "owned" or ShopProbe.card_state(card) != "owned":
		_fail("bought: both buttons should be Yours, sheet %s card %s" % [sbuy.call("get_state"), ShopProbe.card_state(card)])
	if str(sheet.call("fine_text")) != S_OWNED_FINE:
		_fail("bought: fine text should say it is on automatically")


# --- 6 ---


func _check_close() -> void:
	var sheet := BoostersProbe.hint_sheet(_shop) as Control
	var stage := sheet.get("stage") as Node
	var x := sheet.get("close_button") as Control
	await TouchDrive.tap(self, x.get_global_rect().get_center())
	await _wait(0.6)
	if bool(sheet.call("is_open")):
		_fail("X should close the sheet")
	if bool(stage.call("is_running")) or stage.is_processing():
		_fail("closed sheet: the loop must stop")
	_check_covered_rows(_shop.call("get_page", "boosters") as Node, sheet, false)
	BoostersProbe.open_hint_sheet(_shop)
	await _wait(0.5)
	await _go(MetaHubPages.MAIN)
	await _frames(3)
	if bool(sheet.call("is_open")) or bool(stage.call("is_running")):
		_fail("leaving the Shop should close the sheet and stop the loop")
	await _go(MetaHubPages.SHOP)
	await _frames(4)


# --- 7 ---


func _check_reduce_motion() -> void:
	_gs.set("reduce_motion", true)
	ShopProbe.select_tab(_shop, "boosters", false)
	var sheet := BoostersProbe.hint_sheet(_shop) as Control
	var stage := sheet.get("stage") as Node
	BoostersProbe.open_hint_sheet(_shop)
	await _wait(0.5)
	_clear_sounds()
	if not bool(stage.call("is_rm")) or stage.is_processing():
		_fail("Reduce motion: stills with _process off")
	var first := int(stage.call("rm_shot"))
	await _wait(2.6)
	var second := int(stage.call("rm_shot"))
	await _wait(2.4)
	var third := int(stage.call("rm_shot"))
	if first != 0 or second != 1 or third != 2:
		_fail("Reduce motion: shots 0 → 1 → 2 every 2.4 s, got %d %d %d" % [first, second, third])
	if stage.is_processing():
		_fail("Reduce motion: _process must stay off between shots")
	var world := stage.get_node_or_null("World")
	if world != null and world.process_mode != Node.PROCESS_MODE_DISABLED:
		_fail("Reduce motion: the world should stand between shots (one draw per shot)")
	if not _sounds().is_empty():
		_fail("Reduce motion: no sound, heard %s" % str(_sounds()))
	sheet.call("close", false)
	_gs.set("reduce_motion", false)
	await _frames(3)


func _finish() -> void:
	if _gs != null:
		_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("shop_booster_sheet_smoke FAILED")
		quit(1)
		return
	print("shop_booster_sheet_smoke OK")
	quit(0)

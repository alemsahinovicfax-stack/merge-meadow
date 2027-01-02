extends SceneTree

## FIX-TEL-8e (2026-12-09) — sheet „Basket seed" v2:
##  1. podnaslov kratko kaže pravilo (FIX-TEL-9g: sjeme iz korpe pada 20 % češće u runovima sezone,
##     ostaje do Clear); pločica na polju „+20%";
##  2. pločica po vrsti: ploča crteža u boji rariteta (UiPalette), bez zvjezdica, BEZ „N in bag" (9g);
##     samo izabrana ima čip „+20%";
##  3. pravi dodir (InputEventScreenTouch) na pločicu → izbor, sheet se zatvara; ponovo otvoren:
##     izabrana pločica je „chosen" (ink rub, ne zlatna); korpa na polju nosi boju rariteta;
##  4. Clear prazni korpu (okvir korpe na polju neutralan); prazno stanje = kartica BasketEmpty
##     preko pune širine i sivi Clear.
## Headless: godot --headless --path game -s res://scripts/dev/basket_picker_v2_smoke.gd

const SID := "country_bloom"
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")

var _backup := ""
var _fails := 0
var _gs: Node


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_fails += 1
	push_error("basket_picker_v2_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _same(a: Color, b: Color) -> bool:
	return a.is_equal_approx(Color(b.r, b.g, b.b, a.a))


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _tap(ctrl: Control) -> void:
	var p := ctrl.get_global_rect().get_center()
	_touch(p, true)
	await _frames(2)
	_touch(p, false)
	await _frames(3)


## Stanje, ne vrijeme (#115): ulazak sheeta (SheetSlide) korača najviše 1/30 s po frejmu, pa na
## sporom frejmu traje mnogo duže od 0,45 s — pravi dodir na pločicu koja još klizi promaši dugme.
## Čekaj kraj klizanja, pa još 2 frejma za raspored.
func _wait_sheet_in(panel: Control) -> void:
	await SmokeWait.until(func() -> bool: return panel == null or not SheetSlide.is_running_on(panel), 10.0)
	await _frames(2)


func _tile(list: Node, type_id: String) -> Control:
	for c in list.get_children():
		if str(c.get("type_id")) == type_id:
			return c as Control
	return null


func _basket_frame_bg(home: Node) -> Color:
	var frame := home.get_node("%BasketButton").find_child("Frame", true, false) as Panel
	var sb := frame.get_theme_stylebox("panel") as StyleBoxFlat if frame else null
	return sb.bg_color if sb else Color.BLACK


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", true)
	_gs.call("set_active_season", SID)
	_gs.set("seed_unlock_index", 1)
	_gs.set("lifetime_seeds_collected", {})
	_gs.set("loadout_type_id", "")
	_gs.set("seed_bag", {"clover": 7})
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
	var overlay := home.get_node("%BasketPickerOverlay") as Control
	var list := home.get_node("%PickerList") as Node
	var clear_btn := home.get_node("%PickerClearButton") as Control
	var picker_panel := home.get_node("%PickerPanel") as Control

	# 4a. Prazno: ništa uhvaćeno ove sezone.
	home.call("_open_basket_picker")
	await create_timer(0.45).timeout
	if list.get_child_count() != 1 or list.get_child(0).name != "BasketEmpty":
		_fail("empty basket should show one BasketEmpty card, got %d children" % list.get_child_count())
	else:
		var empty := list.get_child(0) as Control
		var panel := home.get_node("%PickerPanel") as Control
		if empty.size.x < 1000.0:
			_fail("BasketEmpty should span the sheet width, got %s" % str(empty.size))
		if panel.size.y > float(UiHomeField.SHEET_BASKET_H) + 1.0:
			_fail("empty state stretched the sheet to %s" % str(panel.size.y))
	if str(clear_btn.get("kind")) != "disabled":
		_fail("Clear should be disabled with an empty basket")
	# 1. Podnaslov (i pločica na polju) — isti bonus kao u kodu runa.
	if UiHomeField.LOADOUT_SEED_BONUS_PCT != roundi(float(_gs.get("LOADOUT_SEED_BONUS")) * 100.0):
		_fail("UiHomeField.LOADOUT_SEED_BONUS_PCT must match GameState.LOADOUT_SEED_BONUS")
	if UiHomeField.basket_label("chosen") != "+20%":
		_fail("chosen basket tile should read '+20%%', got '%s'" % UiHomeField.basket_label("chosen"))
	var sub := str(home.call("picker_subtitle_text"))
	if sub.find("20%") < 0 or sub.find("Country Bloom") < 0 or sub.find("clear") < 0:
		_fail("subtitle should state the +20%% rule for Country Bloom and clearing, got '%s'" % sub)
	if sub.find("2×") >= 0 or sub.find("10%") >= 0 or sub.length() > 110:
		_fail("subtitle should be short and carry only the 20%% rule, got '%s'" % sub)
	home.call("_close_basket_picker")
	await _frames(2)

	# 2. Pločice: clover (r1) i daisy (r1) uhvaćeni i otključani.
	for id in ["clover", "daisy"]:
		_gs.call("record_seed_pickup_lifetime", id, 1)
	home.call("_open_basket_picker")
	await _wait_sheet_in(picker_panel)
	if list.get_child_count() != 2:
		_fail("picker should list 2 caught seeds, got %d" % list.get_child_count())
	for c in list.get_children():
		var t := str(c.get("label_text"))
		if t.find("★") >= 0 or t.find("☆") >= 0:
			_fail("tile label must not carry stars: %s" % t)
		var r := int(c.get("rarity"))
		if r != int(_gs.call("get_seed_rarity", str(c.get("type_id")))):
			_fail("%s tile rarity %d does not match the species" % [c.get("type_id"), r])
		var plate := UiPopups.seed_frame(false, r)
		if not _same(plate.bg_color, UiPalette.rarity_bg_color(r)):
			_fail("tile plate must use UiPalette.rarity_bg_color(%d)" % r)
		if "count" in c:
			_fail("%s tile must not carry a bag count (FIX-TEL-9g)" % c.get("type_id"))
		if not str(c.call("bonus_text")).is_empty():
			_fail("%s tile is not chosen and must not show the bonus chip" % c.get("type_id"))
	var daisy := _tile(list, "daisy")
	if daisy == null:
		_fail("daisy tile missing")

	# 3. Dodir bira.
	if daisy != null:
		await _tap(daisy)
	if str(_gs.call("get_loadout_type")) != "daisy":
		_fail("finger tap on Daisy should pick it, loadout '%s'" % _gs.call("get_loadout_type"))
	await create_timer(0.45).timeout
	if overlay.visible:
		_fail("picking a seed should close the sheet")
	var want := UiPalette.rarity_bg_color(int(_gs.call("get_seed_rarity", "daisy")))
	if not _same(_basket_frame_bg(home), want):
		_fail("field basket frame should take Daisy's rarity color, got %s" % _basket_frame_bg(home))
	# 9g: „+20%" mora stati u pilulu korpe na polju (sa zrakom), ne od ruba do ruba.
	var fb := home.get("field_basket") as Control
	if fb != null:
		var lab := fb.get_node("Label") as Label
		var pill := fb.get_node("BonusPill") as Control
		var px := lab.get_theme_font_size("font_size")
		var tw := lab.get_theme_font("font").get_string_size(lab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if lab.text != "+20%" or not pill.visible or tw > pill.size.x - 20.0:
			_fail("field basket pill should fit '+20%%' with air: text '%s' %.0f px in pill %.0f" % [lab.text, tw, pill.size.x])
	home.call("_open_basket_picker")
	await _wait_sheet_in(picker_panel)
	daisy = _tile(list, "daisy")
	if daisy == null or not bool(daisy.call("is_chosen")):
		_fail("reopened picker should mark Daisy as chosen")
	elif str(daisy.call("bonus_text")) != "+20%":
		_fail("chosen Daisy tile should show the '+20%%' chip, got '%s'" % daisy.call("bonus_text"))
	var clover := _tile(list, "clover")
	if clover != null and not str(clover.call("bonus_text")).is_empty():
		_fail("unchosen Clover tile must not show the bonus chip")
	var chosen_sb := UiPopups.seed_tile("chosen")
	if not _same(chosen_sb.border_color, UiPopups.OUTLINE) or chosen_sb.border_width_top < 5:
		_fail("chosen tile should have a thick ink border")
	if _same(chosen_sb.bg_color, UiPalette.RARITY_BG_3) or _same(chosen_sb.bg_color, UiPalette.GOLD):
		_fail("chosen tile must not be gold")
	if str(clear_btn.get("kind")) == "disabled":
		_fail("Clear should be active with a seed in the basket")

	# 4b. Clear.
	await _tap(clear_btn)
	await create_timer(0.45).timeout
	if not str(_gs.call("get_loadout_type")).is_empty():
		_fail("Clear should empty the basket")
	if overlay.visible:
		_fail("Clear should close the sheet")
	if not _same(_basket_frame_bg(home), UiPalette.TIER_FRAME_BG):
		_fail("empty field basket frame should be neutral, got %s" % _basket_frame_bg(home))
	_done()


func _done() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _fails == 0:
		print("basket_picker_v2_smoke OK")
	quit(_fails)

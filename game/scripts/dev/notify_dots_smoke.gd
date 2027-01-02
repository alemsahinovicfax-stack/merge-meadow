extends SceneTree

## Build 22 P7 — jedna tačka za cijelu igru + tačka na Basketu + poruka iznad Pipa:
##  1. Home (polje Country Bloom): Gift, Upgrades, Looks, Basket nose NotifyDot; svaka je crvena,
##     Ø 36, rub 4, viri 10 px gore desno od svoje pločice, diše i ima pojas;
##  2. Basket: korpa s Clover (r1) + uhvaćen Tulip (r2) koji još nije viđen u korpi → tačka;
##     otvoren picker → viđeno → tačka nestaje (i ostaje u saveu); novi Pumpkin (r3) → tačka opet;
##     prazna korpa nikad nema tačku; Pumpkin u korpi (najveći raritet) → nema tačke;
##  3. footer (Camp tačka, Journal brojač u boji tačke, isto sidro), Ormar (meni kategorija: roza
##     tačka NEW kao u Shop › Looksu — redizajn 2027-01, mirna tačka bez disanja);
##  4. Reduce motion iz Settingsa (UiSettings.apply) smiri sve tačke odmah, i vrati ih;
##  5. tap na zaključan Endless: poruka je iznad Pipa (efektivni z) i ispod sheetova.
## Headless: godot --headless --path game -s res://scripts/dev/notify_dots_smoke.gd

const SID := "country_bloom"
## Skripte koje zavise od autoloada (GameState, SceneRouter) — load() u runtimeu, ne tip u ovoj skripti.
const HUB_TAB := "res://scripts/ui/hub_tab.gd"
const SETTINGS := "res://scripts/visual/ui_settings.gd"

var _backup := ""
var _fails := 0
var _gs: Node


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_fails += 1
	push_error("notify_dots_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Tačka mora biti zajednička NotifyDot, upaljena, po pravilu u odnosu na svoj element.
func _check_dot(what: String, dot: NotifyDot, want_on: bool = true) -> void:
	if dot == null:
		_fail("%s: no NotifyDot" % what)
		return
	if dot.is_on() != want_on:
		_fail("%s: dot on=%s, want %s" % [what, dot.is_on(), want_on])
		return
	if not want_on:
		return
	if not dot.is_visible_in_tree():
		_fail("%s: dot is on but not visible in tree" % what)
	var host := dot.host_rect()
	var r := dot.dot_rect_in_parent()
	if not is_equal_approx(r.size.x, float(NotifyDot.SIZE)) or not is_equal_approx(r.size.y, float(NotifyDot.SIZE)):
		_fail("%s: dot must be %d px, got %s" % [what, NotifyDot.SIZE, str(r.size)])
	if not is_equal_approx(r.end.x, host.end.x + float(NotifyDot.OVERHANG)):
		_fail("%s: dot right edge %.1f, want host right %.1f + %d" % [what, r.end.x, host.end.x, NotifyDot.OVERHANG])
	if not is_equal_approx(r.position.y, host.position.y - float(NotifyDot.OVERHANG)):
		_fail("%s: dot top %.1f, want host top %.1f − %d" % [what, r.position.y, host.position.y, NotifyDot.OVERHANG])
	var mat := dot.material as ShaderMaterial
	if mat == null:
		_fail("%s: dot has no shader" % what)
		return
	var col: Color = mat.get_shader_parameter("dot_color")
	if not col.is_equal_approx(NotifyDot.RED):
		_fail("%s: dot color %s, want %s" % [what, col.to_html(), NotifyDot.RED.to_html()])
	if not is_equal_approx(float(mat.get_shader_parameter("ring_w")), float(NotifyDot.RING_W)):
		_fail("%s: ring width" % what)
	if not dot.is_moving():
		_fail("%s: dot should breathe without Reduce motion" % what)
	if dot.is_processing() or dot.is_physics_processing():
		_fail("%s: dot must not tick on the CPU (shader only)" % what)


## Efektivni z (zbir z_index uz roditelje dok je z relativan).
func _eff_z(ci: CanvasItem) -> int:
	var z := 0
	var cur: Node = ci
	while cur != null and cur is CanvasItem:
		var c := cur as CanvasItem
		z += c.z_index
		if not c.z_as_relative:
			break
		cur = cur.get_parent()
	return z


## Najveći efektivni z Pipa kad stoji ispred svih cvjetova (PIP_Z_FRONT) — sa svim dijelovima rig-a.
func _pip_max_z(pip: CanvasItem, z_front: int) -> int:
	var base := _eff_z(pip) - pip.z_index + z_front
	var best := base
	var stack: Array[Node] = [pip]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
			if c is CanvasItem and (c as CanvasItem).z_as_relative:
				var rel := _eff_z(c as CanvasItem) - _eff_z(pip)
				best = maxi(best, base + rel)
	return best


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_gs.set("last_daily_chest_day", "")
	_gs.call("set_active_season", SID)
	_gs.set("seed_unlock_index", 5)
	_gs.set("lifetime_seeds_collected", {"clover": 3, "tulip": 1})
	_gs.set("basket_seen", {})
	_gs.set("loadout_type_id", "clover")
	_gs.call("_add_coins", 50000)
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
	home.call("_refresh_chest_card")
	home.call("_refresh_upgrades_button")
	home.call("_refresh_basket_card")
	var looks := home.get("wardrobe_button") as Control
	if looks != null:
		looks.call("set_dot", true)
	# Uslov „može se kupiti" (resursi Campa) nije tema ovog testa — tačka se pali direktno.
	var upg0 := home.get("upgrades_button") as Control
	if upg0 != null:
		upg0.call("set_levels", 1, 0, 0, true)
	await _frames(3)

	# --- 1. Home pločice ---
	var gift := home.get("gift_chest") as Control
	var upg := home.get("upgrades_button") as Control
	var basket := home.get("field_basket") as Control
	_check_dot("gift", gift.call("notify_dot") if gift else null)
	_check_dot("upgrades", upg.call("notify_dot") if upg else null)
	_check_dot("looks", looks.call("notify_dot") if looks else null)
	_check_dot("basket", basket.call("notify_dot") if basket else null)
	for d in [gift, upg, looks, basket]:
		var nd: NotifyDot = (d as Object).call("notify_dot") if d != null else null
		if nd != null and not nd.has_shimmer():
			_fail("%s: tile dot should carry the shimmer band" % (d as Node).name)
	# Tačka na desnoj koloni ne smije izaći van ekrana (1080).
	for d in [upg, basket, looks]:
		if d == null:
			continue
		var nd: NotifyDot = (d as Object).call("notify_dot")
		var c := nd.dot_center_global()
		var vw := float(root.get_visible_rect().size.x)
		if c.x + float(NotifyDot.SIZE) * 0.5 * (1.0 + NotifyDot.BREATH) > vw + 0.5:
			_fail("%s: dot leaves the screen (center x %.1f, screen %.0f)" % [(d as Node).name, c.x, vw])

	# --- 2. Basket ---
	if not bool(_gs.call("has_better_basket_seed", SID)):
		_fail("basket: Tulip (r2) caught and unseen with Clover in the basket → dot")
	home.call("_open_basket_picker")
	await create_timer(0.45).timeout
	if bool(basket.call("is_dot_visible")):
		_fail("basket: opening the picker marks Tulip seen → no dot")
	if not bool((_gs.get("basket_seen") as Dictionary).get("tulip", false)):
		_fail("basket: Tulip should be in basket_seen")
	var saved: Dictionary = _gs.call("_build_save_dict") if _gs.has_method("_build_save_dict") else {}
	if not saved.is_empty() and not saved.has("basket_seen"):
		_fail("basket: basket_seen missing from the save dict")
	home.call("_close_basket_picker")
	await _frames(2)
	_gs.set("lifetime_seeds_collected", {"clover": 3, "tulip": 1, "pumpkin": 1})
	home.call("_refresh_basket_card")
	await _frames(1)
	if not bool(basket.call("is_dot_visible")):
		_fail("basket: newly caught Pumpkin (r3) → dot again")
	_gs.set("loadout_type_id", "pumpkin")
	home.call("_refresh_basket_card")
	await _frames(1)
	if bool(basket.call("is_dot_visible")):
		_fail("basket: Pumpkin in the basket is the top rarity → no dot")
	_gs.set("loadout_type_id", "")
	home.call("_refresh_basket_card")
	await _frames(1)
	if bool(basket.call("is_dot_visible")):
		_fail("basket: empty basket never shows the dot (it has the attention ring)")
	_gs.set("loadout_type_id", "clover")
	_gs.set("basket_seen", {"tulip": true})
	home.call("_refresh_basket_card")
	await _frames(1)

	# --- 3. footer + Ormar (sami čvorovi) ---
	var holder := Control.new()
	holder.size = Vector2(1080, 1920)
	root.add_child(holder)
	var tab := (load(HUB_TAB) as GDScript).new() as Control
	tab.size = Vector2(UiChrome.TAB_SLOT_W, UiChrome.FOOTER_CONTENT_H)
	holder.add_child(tab)
	tab.call("set_badge_dot", true)
	await _frames(2)
	var tab_dot: NotifyDot = tab.call("badge_dot")
	_check_dot("footer tab", tab_dot)
	var badge := tab.get_node("Badge") as PanelContainer
	tab.call("set_badge_count", 3)
	await _frames(2)
	var bsb := badge.get_theme_stylebox("panel") as StyleBoxFlat
	if bsb == null or not bsb.bg_color.is_equal_approx(NotifyDot.RED) or bsb.border_width_top != NotifyDot.RING_W:
		_fail("Journal counter should use the dot's red + ring 4")
	# Build 22 P12: brojač pobjeđuje tačku (tačka se ne crta), ali tab svjetluca isto kao tačka.
	if bool(tab.call("is_badge_dot_on")) or not tab_dot.is_band_only():
		_fail("footer: the counter wins over the dot (no dot drawn next to the counter)")
	if not bool(tab.call("is_shimmering")) or not tab_dot.has_shimmer():
		_fail("footer: a tab with a counter shimmers like the dot (P12)")
	if tab_dot.get_index() > badge.get_index():
		_fail("footer: the band runs under the counter, the counter stays on top")
	var tile := tab.get_node("Tile") as Control
	var dot_c := NotifyDot.dot_center(tile.size) + tile.position
	var pill_c := badge.position + badge.size * 0.5
	if absf(pill_c.y - dot_c.y) > 1.0 or absf(badge.get_rect().end.x - (tile.get_rect().end.x + float(NotifyDot.OVERHANG))) > 1.0:
		_fail("Journal counter should share the dot anchor (center y %.1f vs %.1f)" % [pill_c.y, dot_c.y])
	tab.call("set_badge_count", 0)
	tab.call("set_badge_dot", true)
	var rail := (load("res://scripts/ui/shop/looks_rail.gd") as GDScript).new() as Control
	rail.set("show_filter", false)
	rail.size = Vector2(1032, 171)
	holder.add_child(rail)
	rail.call("set_slots", _rules().call("categories"))
	rail.call("set_dot", "meadow_bg", true)
	await _frames(2)
	if not bool(rail.call("has_dot", "meadow_bg")) or bool(rail.call("has_dot", "pip_skin")):
		_fail("wardrobe menu: NEW dot only on the category with something new")

	# --- 4. Reduce motion iz Settingsa djeluje odmah na sve tačke ---
	var all_dots: Array[NotifyDot] = []
	for host in [gift, upg, looks, basket]:
		all_dots.append((host as Object).call("notify_dot") as NotifyDot)
	all_dots.append(tab_dot)
	var ui_settings := load(SETTINGS) as GDScript
	var v: Dictionary = ui_settings.call("load_settings")
	v["reduce_motion"] = true
	ui_settings.call("apply", v)
	await _frames(1)
	for nd in all_dots:
		if nd.is_on() and nd.is_moving():
			_fail("Reduce motion: %s should stand still" % nd.get_parent().name)
		if float((nd.material as ShaderMaterial).get_shader_parameter("motion")) != 0.0:
			_fail("Reduce motion: %s shader motion must be 0" % nd.get_parent().name)
	v["reduce_motion"] = false
	ui_settings.call("apply", v)
	await _frames(1)
	for nd in all_dots:
		if nd.is_on() and not nd.is_moving():
			_fail("Reduce motion off: %s should breathe again" % nd.get_parent().name)
	holder.queue_free()

	# --- 5. zaključan Endless: poruka iznad Pipa ---
	if bool(home.call("is_endless_unlocked_here")):
		_fail("toast: Endless should be locked on a fresh S1 save")
	home.call("_on_endless_play_pressed")
	await _frames(3)
	var toast := home.find_child("FieldToast", true, false) as CanvasItem
	var pip := home.find_child("MeadowPip", true, false) as CanvasItem
	if toast == null or not toast.visible:
		_fail("toast: locked Endless tap should show the field toast")
	elif pip == null:
		_fail("toast: MeadowPip not found")
	else:
		var z_front := 20
		var field := pip.get_parent()
		if field != null and field.get_script() != null and "PIP_Z_FRONT" in field:
			z_front = int(field.get("PIP_Z_FRONT"))
		var tz := _eff_z(toast)
		var pz := _pip_max_z(pip, z_front)
		if tz <= pz:
			_fail("toast: message z %d must be above Pip (max z %d)" % [tz, pz])
		var sheet := home.get_node("%BasketPickerOverlay") as CanvasItem
		if tz >= _eff_z(sheet):
			_fail("toast: message z %d must stay under the sheets (%d)" % [tz, _eff_z(sheet)])
		print("notify_dots_smoke: toast z %d · Pip max z %d · sheet z %d" % [tz, pz, _eff_z(sheet)])
	_done()


func _done() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _fails == 0:
		print("notify_dots_smoke OK")
	quit(_fails)


## WardrobeRules / WardrobeTrail koriste GameState: -s skripta ih ne smije imenovati (#250) — load u runtimeu.
func _rules() -> GDScript:
	return load("res://scripts/ui/wardrobe/wardrobe_rules.gd") as GDScript


func _trail() -> GDScript:
	return load("res://scripts/ui/wardrobe/wardrobe_trail.gd") as GDScript

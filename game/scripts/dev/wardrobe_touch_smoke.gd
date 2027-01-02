extends SceneTree

## Ormar, redizajn 2027-01 (garderoba-plan § 5): PRAVI prst (TouchDrive: InputEventScreenTouch /
## ScreenDrag kroz viewport) u pravom hubu, na polju Country Bloom:
##   1. tap na pločicu „Looks" otvara Ormar;
##   2. uspravno povlačenje koje krene na kartici skrola mrežu i NE oblači (dugme okida na puštanje);
##   3. tap prstom na karticu obuče odmah (Wearing, Pip na bini);
##   4. tap na pilulu „Meadow" mijenja kategoriju; „Hold to compare" drži dok je prst dolje;
##   5. Trail: tap na red uključi ukras, drugi tap ga isključi;
##   6. povlačenje zaglavlja nadolje > 160 px zatvara; tap na veo (iznad sheeta) zatvara;
##   7. dok je Ormar otvoren, swipe preko mreže ne mijenja stranicu huba.
##   godot --headless --audio-driver Dummy --path game -s res://scripts/dev/wardrobe_touch_smoke.gd
## Bez statičkih tipova za klase koje vide GameState (-s skripta se kompajlira prije autoloada).

const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const OWNED_PIPS: Array[String] = ["pip_blossom", "pip_sky", "pip_frost", "pip_lantern", "pip_acorn", "pip_honey"]

var _failed := false
var _backup := ""
var _gs: Node
var _hub: Node
var _home: Control
var _stage: Control
var _w: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("wardrobe_touch_smoke: " + msg)
	print("wardrobe_touch_smoke FAIL: " + msg)


func _center(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _run() -> void:
	TouchDrive.reset()
	_gs = get_root().get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	var cos: Object = _gs.get("cosmetics")
	var owned := {"meadow_sunset": true, "meadow_lavender": true, "trail_paper_lanterns": true, "trail_windmill": true}
	for id in OWNED_PIPS:
		owned[id] = true
	cos.set("owned", owned)
	cos.set("equipped", {})
	cos.set("wardrobe_seen", 99)
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		_finish()
		return
	await TouchDrive.frames(self, 14)
	_hub = get_nodes_in_group("meta_hub")[0]
	_hub.call("go_to_page", MetaHubPages.MAIN, false)
	await TouchDrive.frames(self, 10)
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_home = host.get_node("Page_%d" % MetaHubPages.MAIN) as Control
	_stage = _home.get_node("%SeasonStage") as Control
	if not bool(_stage.call("open_season_field")):
		_fail("could not open the season field")
		_finish()
		return
	await SmokeWait.until(func() -> bool: return not bool(_stage.call("is_field_transitioning")), 20.0)
	await TouchDrive.wait(self, 2.0)
	_w = _home.get("wardrobe_sheet") as Node
	# Telefon: dodir ide kroz Input (Godot doda emulirani miš, kao na Androidu) — pločica „Looks" sluša
	# samo miš (FieldWardrobeButton), baš kao na telefonu. Bez toga bi test prošao pored stvarnog puta.
	TouchDrive.phone = TouchDrive.phone_supported(self)
	print("wardrobe_touch_smoke: phone path %s" % TouchDrive.phone)
	if not TouchDrive.phone:
		_fail("this Godot process does not deliver Input touch events (phone path)")
		_finish()
		return

	# 1 — pločica Looks
	var btn := _home.get("wardrobe_button") as Control
	await TouchDrive.tap(self, _center(btn))
	await SmokeWait.until(func() -> bool: return bool(_w.call("is_open")), 10.0)
	await TouchDrive.wait(self, 0.6)
	if not bool(_w.call("is_open")):
		_fail("1: finger tap on Looks did not open the Wardrobe")
		_finish()
		return
	if str(_w.call("current_slot")) != "pip_skin":
		_fail("1: opens on Pip, got %s" % _w.call("current_slot"))

	# 2 — skrol prstom preko kartice ne oblači
	var grid := _w.call("grid_scroll") as ScrollContainer
	var card := _w.call("get_card", "pip_sky") as Control
	var from := _center(card)
	from.y = minf(from.y, grid.get_global_rect().end.y - 40.0)
	# MM_TOUCH_SWIPE_STEPS: manje koraka = brži prst = veća inercija (A/B za #532; zadano kao TouchDrive).
	var steps_env := OS.get_environment("MM_TOUCH_SWIPE_STEPS")
	var steps := int(steps_env) if steps_env.is_valid_int() else TouchDrive.DRAG_STEPS
	# = TouchDrive.swipe, s ispisom brzine inercije u trenutku puštanja.
	await TouchDrive.drag(self, from, from + Vector2(0, -360), steps)
	var ts := grid.get_node_or_null("TouchScroller")
	var fling := float(ts.get("_fling")) if ts != null else 0.0
	var at_release := grid.scroll_vertical
	await TouchDrive.wait(self, TouchDrive.SETTLE_SEC)
	var at_settle := grid.scroll_vertical
	# Inercija može trajati duže od SETTLE_SEC (pravi renderer pod opterećenjem): sačekaj da mreža stane (#532).
	if not await TouchDrive.settle(self, grid):
		_fail("2: the grid kept moving after the swipe (scroll %d)" % grid.scroll_vertical)
	print("wardrobe_touch_smoke: 2: fling %d px/s, scroll %d at release, %d after SETTLE_SEC, %d when still (max %d, %d steps)"
		% [int(fling), at_release, at_settle, grid.scroll_vertical,
		int(grid.get_v_scroll_bar().max_value - grid.get_v_scroll_bar().page), steps])
	if grid.scroll_vertical <= 0:
		_fail("2: finger drag should scroll the grid (scroll %d)" % grid.scroll_vertical)
	if str(_gs.call("get_equipped_cosmetic", "pip_skin")) != "":
		_fail("2: a scroll that starts on a card must not wear it")
	if int(_hub.call("current_page_index")) != MetaHubPages.MAIN:
		_fail("2: the hub page moved under the Wardrobe")

	# 3 — tap prstom = obuci. Ovdje se testira tap, a ne gdje je inercija stala: ako je brz prst odnio mrežu
	# tako da nijedna posjedovana kartica nije cijela u kadru, jedna se dovede u kadar (#532).
	var target := _owned_in_view(grid)
	if target == null:
		var first: Control = null
		for c in _w.call("get_cards"):
			if str((c as Control).get("item_id")) in OWNED_PIPS:
				first = c as Control
				break
		if first != null:
			var before := grid.scroll_vertical
			await TouchDrive.bring_into_view(self, grid, first, 60.0)
			target = _owned_in_view(grid)
			print("wardrobe_touch_smoke: 3: no owned card in view after the swipe (scroll %d), brought %s in (scroll %d)"
				% [before, first.get("item_id"), grid.scroll_vertical])
	if target == null:
		_fail("3: no fully visible card after the scroll")
	else:
		var iid := str(target.get("item_id"))
		await TouchDrive.tap(self, _center(target))
		await TouchDrive.frames(self, 3)
		if str(_gs.call("get_equipped_cosmetic", "pip_skin")) != iid:
			_fail("3: finger tap should wear %s, worn %s" % [iid, _gs.call("get_equipped_cosmetic", "pip_skin")])
		if not bool(target.get("worn")):
			_fail("3: the card should say Wearing")
		if str((_w.call("stage_texts") as PackedStringArray)[0]) != CosmeticCatalog.get_title(iid):
			_fail("3: the stage should show %s" % iid)

	# 7 — vodoravni swipe preko mreže ne mijenja stranicu huba
	await TouchDrive.swipe(self, grid.get_global_rect().get_center(), Vector2(-520, 0))
	if int(_hub.call("current_page_index")) != MetaHubPages.MAIN or not bool(_w.call("is_open")):
		_fail("7: a sideways swipe over the Wardrobe changed the hub page")

	# 4 — pilula Meadow, Hold to compare
	var rail: Node = _w.call("rail")
	await TouchDrive.tap(self, _center(rail.call("get_pill", "meadow_bg") as Control))
	await TouchDrive.frames(self, 3)
	if str(_w.call("current_slot")) != "meadow_bg":
		_fail("4: finger tap on the Meadow pill should switch, got %s" % _w.call("current_slot"))
	var lav := _w.call("get_card", "meadow_lavender") as Control
	if lav != null:
		await TouchDrive.tap(self, _center(lav))
		await TouchDrive.frames(self, 3)
	var compare := _w.call("compare_button") as Control
	if compare == null or not compare.is_visible_in_tree():
		_fail("4: Hold to compare should show on a tinted meadow")
	else:
		TouchDrive.press(self, _center(compare))
		await TouchDrive.frames(self, 3)
		if not bool(compare.call("is_down")):
			_fail("4: Hold to compare should hold while the finger is down")
		TouchDrive.release(self, _center(compare))
		await TouchDrive.frames(self, 3)
		if bool(compare.call("is_down")):
			_fail("4: Hold to compare should let go with the finger")

	# 5 — Trail redovi
	await TouchDrive.tap(self, _center(rail.call("get_pill", "trail") as Control))
	await TouchDrive.frames(self, 3)
	var row := _w.call("trail_row", "trail_windmill") as Control
	if row == null:
		_fail("5: Windmill row missing")
	else:
		await TouchDrive.tap(self, _center(row))
		await TouchDrive.frames(self, 3)
		if not bool(row.get("on")) or not _trail().call("is_on", "trail_windmill"):
			_fail("5: finger tap should switch Windmill on")
		await TouchDrive.tap(self, _center(row))
		await TouchDrive.frames(self, 3)
		if bool(row.get("on")) or _trail().call("is_on", "trail_windmill"):
			_fail("5: second tap should switch Windmill off")

	# 6 — povlačenje zaglavlja zatvara; tap na veo zatvara
	var head := (_w.get("sheet") as Node).get("head") as Control
	var h0 := _center(head)
	await TouchDrive.drag(self, h0, h0 + Vector2(0, 320))
	await TouchDrive.wait(self, 0.6)
	if bool(_w.call("is_open")):
		_fail("6: dragging the head down 320 px should close the Wardrobe")
	await TouchDrive.tap(self, _center(btn))
	await SmokeWait.until(func() -> bool: return bool(_w.call("is_open")), 10.0)
	await TouchDrive.wait(self, 0.6)
	var sheet_top := (_w.call("sheet_node") as Control).get_global_rect().position.y
	var veil_y := sheet_top - UiWardrobe.TOP_GAP * 0.5
	await TouchDrive.tap(self, Vector2(300.0, veil_y))
	await TouchDrive.wait(self, 0.6)
	if bool(_w.call("is_open")):
		_fail("6: a tap on the veil above the sheet should close the Wardrobe")
	print("wardrobe_touch_smoke: %d touch events sent" % TouchDrive.sent)
	_finish()


## Prva posjedovana kartica cijela u kadru mreže (bez 60 px ruba), ili null.
func _owned_in_view(grid: ScrollContainer) -> Control:
	for c in _w.call("get_cards"):
		var cc := c as Control
		if str(cc.get("item_id")) in OWNED_PIPS and TouchDrive.in_view(grid, cc, 60.0):
			return cc
	return null


func _finish() -> void:
	if _stage != null and _stage.has_method("close_season_field"):
		_stage.call("close_season_field", false)
	await TouchDrive.frames(self, 2)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("wardrobe_touch_smoke FAILED")
		quit(1)
		return
	print("wardrobe_touch_smoke OK")
	quit(0)


## WardrobeRules / WardrobeTrail koriste GameState: -s skripta ih ne smije imenovati (#250) — load u runtimeu.
func _rules() -> GDScript:
	return load("res://scripts/ui/wardrobe/wardrobe_rules.gd") as GDScript


func _trail() -> GDScript:
	return load("res://scripts/ui/wardrobe/wardrobe_trail.gd") as GDScript

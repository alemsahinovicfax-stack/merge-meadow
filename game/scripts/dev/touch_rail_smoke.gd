extends SceneTree

## U0b (plan-ugradnje § 6.2): vodoravna traka (TouchScroller.attach_rail), radnja na puštanje
## (HubPressable.action_on_release, O2) i pomoćnik TouchDrive — PRAVI InputEventScreenTouch /
## ScreenDrag kroz pravi hub (SwipePager, stranice). Journal (stranica 1) se zamijeni probnom
## stranicom: uspravna lista (TouchScroller.attach) sa trakom kartica u sebi, i dva dugmeta van liste.
##   1. TouchDrive šalje prave događaje (brojač, InputEventScreenTouch stiže do _input);
##   2. tap na karticu u traci → tačno jedan klik, na puštanje; zvuk tek na puštanje (u listi);
##   3. vodoravno povlačenje po traci skrola traku, ne hub; kartica pod prstom ne klikne;
##   4. krajevi trake: povlačenje dalje NE postaje swipe huba (ni lijevo ni desno);
##   5. uspravno povlačenje koje krene na traci skrola listu oko nje, traka stoji;
##   6. bacanje (fling) po traci: traka ide dalje i poslije puštanja (inercija);
##   7. action_on_release van liste: zvuk na pritisak, radnja na puštanje; prst sklizne s dugmeta
##      (> TAP_SLOP) → bez radnje; swipe huba koji krene s dugmeta → bez radnje, hub ode na stranicu;
##   8. kontrola: vodoravno povlačenje van trake (prazan dio liste) mijenja stranicu huba;
##      staro dugme (action_on_release = false) i dalje klikne na pritisak (kao do sada);
##   9. telefon (Input.parse_input_event + emulirani miš), ako ga ovaj proces isporuči: tap na
##      karticu u traci = jedan klik;
##  10. N-41: lista odskrolana tako da traka ode iznad nje — vodoravno povlačenje preko tog mjesta
##      mijenja stranicu huba, a traka stoji; stranica pod pokrovom huba (ugašena, na mjestu
##      trenutne) sa čvorom u block_hub_swipe ne blokira swipe.
##   godot --headless --audio-driver Dummy --path game -s res://scripts/dev/touch_rail_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
## TouchScroller i HubPressable zovu autoload SceneRouter: u `-s` skripti se ne smiju kompajlirati
## prije autoloada (greske-katalog #21) — učitavaju se u _run.
const TOUCH_SCROLLER := "res://scripts/ui/touch_scroller.gd"
const HUB_PRESSABLE := "res://scripts/ui/hub_pressable.gd"
const CARD := Vector2(260, 200)
const CARDS := 12

var _backup := ""
var _gs: Node
var _am: Node
var _hub: Node
var _pager: SwipePager
var _failed := false
var _list: ScrollContainer
var _rail: ScrollContainer
var _ts: GDScript
var _hp: GDScript
var _cards: Array[Control] = []
var _release_card: Control
var _out_btn: Control
var _old_btn: Control
var _clicks: Dictionary = {}
var _sounds: Array[String] = []
var _was_enabled := true


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("touch_rail_smoke: %s" % msg)
	print("touch_rail_smoke FAIL: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _page() -> int:
	return _pager.current_page


func _clicks_of(b: Control) -> int:
	return int(_clicks.get(b.get_instance_id(), 0))


func _total_clicks() -> int:
	var n := 0
	for k in _clicks:
		n += int(_clicks[k])
	return n


func _watch(b: Control) -> void:
	b.connect("clicked", func() -> void: _clicks[b.get_instance_id()] = _clicks_of(b) + 1)


func _reset_counts() -> void:
	_clicks.clear()
	_sounds.clear()
	(_am.get("_last_ms") as Dictionary).clear()


func _card(label: String) -> Control:
	var b: Control = _hp.new()
	b.name = label
	b.custom_minimum_size = CARD
	var bg := ColorRect.new()
	bg.color = Color(0.9, 0.85, 0.7)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(bg)
	return b


## Probna površina na trenutnoj stranici huba: dugmad gore (van liste), lista ispod s trakom.
func _build(page: Control) -> void:
	var area := Control.new()
	area.name = "RailProbe"
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(area)
	var w := page.size.x
	var h := page.size.y
	if w < 10.0 or h < 10.0:
		_fail("setup: probe page has no size (%s)" % page.size)
	# Dugme za radnju na puštanje desno: swipe huba ulijevo s njega mora završiti u pageru.
	_out_btn = _card("OutRelease")
	_out_btn.set("action_on_release", true)
	_out_btn.position = Vector2(w - 60 - CARD.x, 120)
	_out_btn.size = CARD
	area.add_child(_out_btn)
	_old_btn = _card("OutOld")
	_old_btn.position = Vector2(60, 120)
	_old_btn.size = CARD
	area.add_child(_old_btn)
	_list = ScrollContainer.new()
	_list.name = "ProbeList"
	_list.position = Vector2(0, 400)
	_list.size = Vector2(w, h - 400)
	_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	area.add_child(_list)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(w, 0)
	_list.add_child(col)
	var top := Control.new()
	top.custom_minimum_size = Vector2(w, 300)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	_rail = ScrollContainer.new()
	_rail.name = "ProbeRail"
	_rail.custom_minimum_size = Vector2(w, CARD.y)
	col.add_child(_rail)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_rail.add_child(row)
	for i in CARDS:
		var c := _card("Card%d" % i)
		row.add_child(c)
		_cards.append(c)
	_release_card = _cards[1]
	_release_card.set("action_on_release", true)
	var bottom := Control.new()
	bottom.custom_minimum_size = Vector2(w, 2400)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bottom)
	_ts.call("attach", _list)
	_ts.call("attach_rail", _rail)
	for b in _cards:
		_watch(b)
	_watch(_out_btn)
	_watch(_old_btn)


func _rail_point(x: float) -> Vector2:
	return Vector2(x, _rail.get_global_rect().get_center().y)


func _rail_max() -> int:
	var bar := _rail.get_h_scroll_bar()
	return int(bar.max_value - bar.page)


func _await_page(index: int, sec: float = 2.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		if _page() == index and not _pager.is_moving():
			return true
		await process_frame
	return _page() == index


## Povlačenje korak po korak; vraća najveći pomak huba (u stranicama) od `page` tokom geste.
func _drag_watch(from: Vector2, to: Vector2, page: int, steps: int = 10, hold_sec: float = 0.0) -> float:
	var worst := 0.0
	TouchDrive.press(self, from)
	await process_frame
	for i in range(1, steps + 1):
		TouchDrive.move(self, from.lerp(to, float(i) / float(steps)))
		await process_frame
		worst = maxf(worst, absf(_pager.get_scroll_page() - float(page)))
	if hold_sec > 0.0:
		await TouchDrive.wait(self, hold_sec)
	TouchDrive.release(self, to)
	await process_frame
	worst = maxf(worst, absf(_pager.get_scroll_page() - float(page)))
	return worst


func _home(main: int) -> void:
	_hub.call("go_to_page", main, false)
	await _frames(4)
	_list.scroll_vertical = 0
	_rail.scroll_horizontal = 0
	await _frames(3)


func _run() -> void:
	_gs = root.get_node("GameState")
	_am = root.get_node("AudioManager")
	_ts = load(TOUCH_SCROLLER)
	_hp = load(HUB_PRESSABLE)
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	_was_enabled = bool(_am.get("enabled"))
	_am.set("enabled", true)
	_am.played.connect(func(id: String) -> void: _sounds.append(id))
	TouchDrive.reset()
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		return _finish()
	await _frames(16)
	_hub = get_nodes_in_group("meta_hub")[0]
	_pager = _hub.get_node("RootVBox/SwipePager") as SwipePager
	# Probna stranica umjesto Journala (indeks 1): swipe huba ima smisla u oba smjera, a Home ima
	# karticu sezone u grupi block_hub_swipe (kontrolni swipe tamo nikad ne krene).
	var main := MetaHubPages.COLLECTION
	var host: Control = _pager.get_pages_host()
	var t0 := Time.get_ticks_msec()
	while host.get_node_or_null("Page_%d" % main) == null and Time.get_ticks_msec() - t0 < 10000:
		await process_frame
	var real := host.get_node_or_null("Page_%d" % main)
	if real == null:
		_fail("setup: Journal page did not load")
		return _finish()
	host.remove_child(real)
	real.queue_free()
	var page := Control.new()
	page.name = "Page_%d" % main
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(page)
	host.move_child(page, main)
	_pager.notify_pages_changed()
	_hub.call("go_to_page", main, false)
	await _frames(6)
	_build(page)
	await _frames(6)
	if _rail_max() < 1200:
		_fail("setup: rail is too short to scroll (%d)" % _rail_max())
		return _finish()
	if not _rail.is_in_group(SwipePager.BLOCK_HUB_SWIPE_GROUP):
		_fail("attach_rail must put the rail in block_hub_swipe")
	var ts := _rail.get_node_or_null("TouchScroller")
	if ts == null or not bool(ts.call("is_rail")):
		_fail("attach_rail must add a horizontal TouchScroller")
	if _rail.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		_fail("a rail scrolls only horizontally")

	# 1 · TouchDrive: pravi događaji, prst gore na kraju
	var sent0 := TouchDrive.sent
	await TouchDrive.tap(self, Vector2(10, 10))
	if TouchDrive.sent - sent0 != 2 or TouchDrive.is_down():
		_fail("TouchDrive.tap should send press + release (sent %d)" % (TouchDrive.sent - sent0))

	# 2 · tap na karticu u traci: jedan klik, na puštanje; zvuk na puštanje
	_reset_counts()
	var c0 := _cards[0].get_global_rect().get_center()
	TouchDrive.press(self, c0)
	await _frames(2)
	if _clicks_of(_cards[0]) != 0:
		_fail("a card in a rail must not click on press")
	TouchDrive.release(self, c0)
	await _frames(2)
	if _clicks_of(_cards[0]) != 1:
		_fail("tap on a rail card gave %d clicks, expected 1" % _clicks_of(_cards[0]))
	_reset_counts()
	var c1 := _release_card.get_global_rect().get_center()
	TouchDrive.press(self, c1)
	await _frames(2)
	if _sounds.has("ui_tap") or _clicks_of(_release_card) != 0:
		_fail("action_on_release in a list: no sound and no action on press (sounds %s)" % str(_sounds))
	TouchDrive.release(self, c1)
	await _frames(2)
	if _clicks_of(_release_card) != 1 or _sounds.count("ui_tap") != 1:
		_fail("action_on_release in a list: one action + one sound on release (clicks %d, sounds %s)" % [_clicks_of(_release_card), str(_sounds)])

	# 3 · vodoravno po traci: skrola traku, ne hub, bez klika
	await _home(main)
	_reset_counts()
	var start := _cards[2].get_global_rect().get_center()
	var moved := await _drag_watch(start, start + Vector2(-500, 0), main, 10, 0.15)
	await _frames(4)
	if _rail.scroll_horizontal < 380:
		_fail("horizontal drag on the rail should scroll it (scroll %d)" % _rail.scroll_horizontal)
	if _page() != main or moved > 0.001:
		_fail("horizontal drag on the rail moved the hub (page %d, moved %.3f pages)" % [_page(), moved])
	if _total_clicks() != 0:
		_fail("drag on the rail also clicked a card")

	# 4 · krajevi trake ne postaju swipe huba
	_rail.scroll_horizontal = _rail_max()
	await _frames(3)
	moved = await _drag_watch(_rail_point(900), _rail_point(300), main)
	await TouchDrive.wait(self, TouchDrive.SETTLE_SEC)
	if _page() != main or moved > 0.001:
		_fail("drag past the rail's right end moved the hub (page %d, moved %.3f)" % [_page(), moved])
	if _rail.scroll_horizontal < _rail_max() - 2:
		_fail("rail left its end (%d / %d)" % [_rail.scroll_horizontal, _rail_max()])
	_rail.scroll_horizontal = 0
	await _frames(3)
	moved = await _drag_watch(_rail_point(180), _rail_point(780), main)
	await TouchDrive.wait(self, TouchDrive.SETTLE_SEC)
	if _page() != main or moved > 0.001:
		_fail("drag past the rail's left end moved the hub (page %d, moved %.3f)" % [_page(), moved])
	if _total_clicks() != 0:
		_fail("drags at the rail ends clicked a card")

	# 5 · uspravno s trake skrola listu oko nje
	await _home(main)
	_reset_counts()
	var vstart := _cards[1].get_global_rect().get_center()
	await TouchDrive.swipe(self, vstart, Vector2(0, -420))
	if _list.scroll_vertical < 250:
		_fail("vertical drag that starts on the rail should scroll the list (scroll %d)" % _list.scroll_vertical)
	if _rail.scroll_horizontal != 0:
		_fail("vertical drag moved the rail (%d)" % _rail.scroll_horizontal)
	if _total_clicks() != 0:
		_fail("vertical drag clicked a card")

	# 6 · bacanje: traka ide dalje poslije puštanja
	await _home(main)
	await TouchDrive.fling(self, _rail_point(900), _rail_point(600))
	var at_release := _rail.scroll_horizontal
	await TouchDrive.wait(self, 0.4)
	if _rail.scroll_horizontal <= at_release + 20:
		_fail("fling on the rail should keep moving after release (%d → %d)" % [at_release, _rail.scroll_horizontal])
	if _page() != main:
		_fail("fling on the rail swiped the hub")
	await TouchDrive.wait(self, 1.0)

	# 7 · action_on_release van liste
	await _home(main)
	_reset_counts()
	var oc := _out_btn.get_global_rect().get_center()
	TouchDrive.press(self, oc)
	await _frames(2)
	if _sounds.count("ui_tap") != 1:
		_fail("action_on_release outside a list: sound on press (sounds %s)" % str(_sounds))
	if _clicks_of(_out_btn) != 0:
		_fail("action_on_release: no action on press")
	TouchDrive.release(self, oc)
	await _frames(2)
	if _clicks_of(_out_btn) != 1:
		_fail("action_on_release: one action on release (got %d)" % _clicks_of(_out_btn))
	if _sounds.count("ui_tap") != 1:
		_fail("action_on_release: no second sound on release (sounds %s)" % str(_sounds))
	# prst sklizne s dugmeta (uspravno, ne swipe huba) → bez radnje
	_reset_counts()
	await TouchDrive.drag(self, oc, oc + Vector2(0, CARD.y), 6)
	await _frames(3)
	if _clicks_of(_out_btn) != 0:
		_fail("finger slid off an action_on_release button and it still fired")
	# swipe huba s dugmeta → hub ode, bez radnje
	_reset_counts()
	await TouchDrive.swipe(self, oc, Vector2(-620, 0))
	if not await _await_page(main + 1):
		_fail("control: hub swipe that starts on a button should change the page (page %d)" % _page())
	if _clicks_of(_out_btn) != 0:
		_fail("hub swipe from an action_on_release button fired it")

	# 8 · kontrola: van trake swipe huba radi; staro dugme klikne na pritisak
	await _home(main)
	var lr := _list.get_global_rect()
	var empty := Vector2(lr.position.x + lr.size.x * 0.8, _rail.get_global_rect().end.y + 300)
	await TouchDrive.swipe(self, empty, Vector2(-620, 0))
	if not await _await_page(main + 1):
		_fail("control: horizontal drag off the rail should swipe the hub (page %d)" % _page())
	await _home(main)
	_reset_counts()
	var od := _old_btn.get_global_rect().get_center()
	TouchDrive.press(self, od)
	await _frames(2)
	if _clicks_of(_old_btn) != 1:
		_fail("default HubPressable must still click on touch press (got %d)" % _clicks_of(_old_btn))
	TouchDrive.release(self, od)
	await _frames(2)
	if _clicks_of(_old_btn) != 1:
		_fail("default HubPressable clicked again on release")

	# 10 · N-41: traka van vidnog dijela liste i stranica pod pokrovom ne hvataju swipe huba
	await _home(main)
	_list.scroll_vertical = 560
	await _frames(3)
	var rr := _rail.get_global_rect()
	if rr.end.y > _list.get_global_rect().position.y:
		_fail("setup: the rail should sit above the scrolled list (rail %s, list %s)" % [rr, _list.get_global_rect()])
	# Između dva dugmeta, desno: swipe od 620 px ulijevo mora završiti u pageru (katalog #313).
	var gap_x := _out_btn.get_global_rect().position.x - 40.0
	var over := Vector2(gap_x, rr.get_center().y)
	if _old_btn.get_global_rect().has_point(over) or _out_btn.get_global_rect().has_point(over):
		_fail("setup: the point above the list lands on a button (%s)" % over)
	if _pager.should_block_hub_swipe_at(over):
		_fail("a rail scrolled out of its list still blocks the hub swipe at %s" % over)
	_reset_counts()
	await TouchDrive.swipe(self, over, Vector2(-620, 0))
	if not await _await_page(main + 1):
		_fail("horizontal drag over a rail scrolled out of its list should swipe the hub (page %d)" % _page())
	if _rail.scroll_horizontal != 0:
		_fail("a rail scrolled out of its list took the drag (scroll %d)" % _rail.scroll_horizontal)
	if _total_clicks() != 0:
		_fail("drag over the hidden rail clicked something")
	# stranica pod pokrovom: Home (ugašen, van ekrana) sa čvorom u block_hub_swipe preko cijele stranice
	await _home(main)
	var home := _pager.get_pages_host().get_node_or_null("Page_%d" % MetaHubPages.MAIN) as Control
	if home == null:
		_fail("setup: Home page missing")
	else:
		var blocker := Control.new()
		blocker.name = "CoverBlocker"
		blocker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		blocker.size = home.size
		blocker.add_to_group(SwipePager.BLOCK_HUB_SWIPE_GROUP)
		home.add_child(blocker)
		var lr2 := _list.get_global_rect()
		var spot := Vector2(lr2.position.x + lr2.size.x * 0.8, _rail.get_global_rect().end.y + 300)
		_hub.call("draw_under_cover", home, true)
		await _frames(1)
		if not blocker.get_global_rect().has_point(spot):
			_fail("setup: the covered page should sit where the current one is (%s, spot %s)" % [blocker.get_global_rect(), spot])
		elif _pager.should_block_hub_swipe_at(spot):
			_fail("a page under the hub cover (process off) blocks the hub swipe")
		await TouchDrive.swipe(self, spot, Vector2(-620, 0))
		if not await _await_page(main + 1):
			_fail("hub swipe while a page draws under the cover should change the page (page %d)" % _page())
		_hub.call("draw_under_cover", home, false)
		blocker.free()

	# 9 · telefon: emulirani miš + dodir
	await _home(main)
	if TouchDrive.phone_supported(self):
		TouchDrive.phone = true
		_reset_counts()
		await TouchDrive.tap(self, _cards[0].get_global_rect().get_center())
		await _frames(2)
		if _clicks_of(_cards[0]) != 1:
			_fail("phone tap on a rail card gave %d clicks, expected 1" % _clicks_of(_cards[0]))
		_reset_counts()
		await TouchDrive.tap(self, _out_btn.get_global_rect().get_center())
		await _frames(2)
		if _clicks_of(_out_btn) != 1:
			_fail("phone tap on an action_on_release button gave %d clicks" % _clicks_of(_out_btn))
		_reset_counts()
		await TouchDrive.drag(self, _cards[3].get_global_rect().get_center(), _cards[3].get_global_rect().get_center() + Vector2(-400, 0), 10, 0.15)
		await _frames(4)
		if _rail.scroll_horizontal < 300 or _page() != main or _total_clicks() != 0:
			_fail("phone drag on the rail: scroll %d, page %d, clicks %d" % [_rail.scroll_horizontal, _page(), _total_clicks()])
		TouchDrive.phone = false
		print("touch_rail_smoke: phone path checked")
	else:
		print("touch_rail_smoke: phone path not delivered by this process (viewport path only)")
	_finish()


func _finish() -> void:
	TouchDrive.reset()
	if _am != null:
		_am.set("enabled", _was_enabled)
	_gs.set("reduce_motion", false)
	var t0 := Time.get_ticks_msec()
	while BackgroundLoad.in_progress() > 0 and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("touch_rail_smoke FAILED")
		quit(1)
		return
	print("touch_rail_smoke OK")
	quit(0)

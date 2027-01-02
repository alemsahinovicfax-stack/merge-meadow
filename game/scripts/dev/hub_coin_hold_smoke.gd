extends SceneTree
## #362 (U0b, hub): brojač novčića u zaglavlju ne skoči na novčanik dok novčići još lete (berba,
## Collect N u Journalu). Novčanik je već upisan; let je samo prikaz.
##   1. refresh_top_bar() i ulaz u drugu stranicu usred leta (show_harvest_from) pokažu stanje minus
##      ono što leti;
##   2. swipe koji se vrati na istu stranicu (pravi dodir, ispod praga) ne osvježi ni zaglavlje ni
##      stranicu (Shop: nijedan refresh_shop());
##   3. Settings otvoren i zatvoren bez promjene brojeva (Home) ne dira brojač — ni dok prvi cvjetovi
##      Collect N lete bez knjigovodstva huba (dvostruki tap na zupčanik: X je na njegovom mjestu);
##      Settings koji promijeni novčanik (Dev dugmad) osvježi zaglavlje;
##   4. kad novčići slete, brojač odbroji do novčanika.
##   godot --headless --audio-driver Dummy --path game -s res://scripts/dev/hub_coin_hold_smoke.gd
## Bez statičkih tipova za klase koje vide GameState (-s skripta se kompajlira prije autoloada).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
## Novčići vise u zraku dok smoke radi korake 1–3 (pravi let traje ~1 s).
const HOLD_SEC := 8.0
const FLY_COINS := 40


## Broji `call_group("meta_hub", "refresh_top_bar")` — Shop ga zove na kraju svakog refresh_shop().
class ChromeCounter:
	extends Node

	var calls: int = 0

	func _ready() -> void:
		add_to_group("meta_hub")

	func refresh_top_bar() -> void:
		calls += 1


var _backup := ""
var _gs: Node
var _hub: Node
var _pager: SwipePager
var _failed := false
var _base := 0


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("hub_coin_hold_smoke: %s" % msg)
	print("hub_coin_hold_smoke FAIL: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _until(cond: Callable, max_sec: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not bool(cond.call()):
		if Time.get_ticks_msec() - t0 > int(max_sec * 1000.0):
			return false
		await process_frame
	return true


func _coins() -> Dictionary:
	return _hub.call("coin_count_state") as Dictionary


func _air() -> int:
	return int((_hub.get("_harvest_air") as Dictionary)["coin"])


func _wallet() -> int:
	return int(_gs.get("wallet_coins"))


## Brojač mora čekati novčiće u zraku: cilj = novčanik − ono što još leti.
func _expect_held(step: String) -> void:
	var want := _wallet() - _air()
	var got := int(_coins()["target"])
	if got != want:
		_fail("%s: coin counter jumped to %d (wallet %d, %d still in the air, want %d)" % [step, got, _wallet(), _air(), want])


func _open_settings() -> Control:
	_hub.call("_on_settings_pressed")
	var settings := _hub.get("_settings") as Control
	if settings == null:
		_fail("setup: Settings did not open")
	return settings


func _close_settings(settings: Control) -> void:
	if settings == null:
		return
	settings.call("close")
	if not await _until(func() -> bool: return not settings.visible, 4.0):
		_fail("setup: Settings did not close")
	await _frames(2)


func _run() -> void:
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	UiActivity.reset()
	TouchDrive.reset()
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		return _finish()
	await _frames(16)
	_hub = get_nodes_in_group("meta_hub")[0]
	_pager = _hub.get_node("RootVBox/SwipePager") as SwipePager
	var t0 := Time.get_ticks_msec()
	while (_hub.get("_pages_loaded") as Array).has(false) and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	if (_hub.get("_pages_loaded") as Array).has(false):
		_fail("setup: hub pages did not load in 20 s")
		return _finish()
	var main := MetaHubPages.MAIN
	var shop := MetaHubPages.SHOP
	_hub.call("go_to_page", main, false)
	await _wait(0.6)
	_hub.call("refresh_top_bar")
	await _until(func() -> bool: return not bool(_coins()["counting"]), 3.0)
	_base = _wallet()
	if int(_coins()["shown"]) != _base:
		_fail("setup: counter shows %d, wallet %d" % [int(_coins()["shown"]), _base])

	# 1 · let: novčanik je već upisan, novčići vise HOLD_SEC u zraku
	var burst: Object = _hub.call("get_harvest_burst")
	if burst == null:
		burst = _hub.call("_ensure_harvest_burst")
	var hold0: float = burst.get("hold_time")
	burst.set("hold_time", HOLD_SEC)
	_gs.set("wallet_coins", _base + FLY_COINS)
	_hub.call("show_harvest_from", root.get_visible_rect().size * 0.5, FLY_COINS)
	burst.set("hold_time", hold0)
	if _air() != FLY_COINS or int(_coins()["target"]) != _base:
		_fail("setup: show_harvest_from should hold the counter at %d (air %d, target %d)" % [_base, _air(), int(_coins()["target"])])
	_hub.call("refresh_top_bar")
	_expect_held("refresh_top_bar during the flight")
	var counter := ChromeCounter.new()
	root.add_child(counter)
	_hub.call("go_to_page", shop, false)
	_expect_held("entering the Shop during the flight")
	await _wait(0.4)

	# 2 · swipe koji se vrati (ispod praga, zadnji pomak bez brzine) — isti indeks, bez osvježavanja
	var size := root.get_visible_rect().size
	var from := Vector2(-1, -1)
	for y in range(500, int(size.y) - 300, 100):
		var p := Vector2(size.x * 0.5, float(y))
		if not _pager.should_block_hub_swipe_at(p):
			from = p
			break
	if from.x < 0.0:
		_fail("setup: no spot on the Shop where the hub swipe is free")
	else:
		counter.calls = 0
		var changed: Array = []
		var on_changed := func(i: int) -> void: changed.append(i)
		_pager.page_changed.connect(on_changed)
		var to := from + Vector2(-size.x * 0.09, 0.0)
		TouchDrive.press(self, from)
		await process_frame
		for i in range(1, 9):
			TouchDrive.move(self, from.lerp(to, float(i) / 8.0))
			await process_frame
		# Prst stane: zadnji pomak bez pomaka — pager ne vidi brzinu, vrati se na stranicu.
		await _wait(0.05)
		TouchDrive.move(self, to)
		await process_frame
		TouchDrive.release(self, to)
		await _wait(0.6)
		_pager.page_changed.disconnect(on_changed)
		if changed != [shop]:
			_fail("setup: the short swipe should snap back to the Shop (page_changed %s, page %d)" % [str(changed), int(_hub.call("current_page_index"))])
		_expect_held("a swipe that snaps back to the same page")
		if counter.calls != 0:
			_fail("a swipe that snaps back to the Shop ran refresh_shop() %d times (want 0: same page, same visit)" % counter.calls)
	counter.queue_free()
	_hub.call("go_to_page", main, false)
	await _wait(0.4)
	_expect_held("back on Home during the flight")

	# 3 · Settings (na Homeu: njegov refresh ne zove refresh_top_bar; Shop i Camp ga zovu, pa tamo
	# vrijedi korak 1): bez promjene ne dira brojač — ni kad prvi cvjetovi Collect N lete bez
	# knjigovodstva huba (novčanik je veći, hub to ne zna)
	_gs.set("wallet_coins", _wallet() + 30)
	var shown_before := int(_coins()["target"])
	var settings := _open_settings()
	await _wait(0.05)
	await _close_settings(settings)
	if int(_coins()["target"]) != shown_before:
		_fail("Settings opened and closed with no change moved the coin counter %d → %d (coins still flying)" % [shown_before, int(_coins()["target"])])
	settings = _open_settings()
	await _wait(0.5)
	_gs.set("wallet_coins", _wallet() + 5)
	await _close_settings(settings)
	_expect_held("Settings that changed the wallet (Dev buttons)")
	if _air() == 0:
		_fail("setup: the coins landed before step 3 ended (hold %.1f s too short for this machine)" % HOLD_SEC)

	# 4 · novčići slete: brojač odbroji do novčanika
	if not await _until(func() -> bool: return _air() == 0, HOLD_SEC + 8.0):
		_fail("coins still in the air %.0f s after the flight" % (HOLD_SEC + 8.0))
	await _until(func() -> bool: return not bool(_coins()["counting"]), 3.0)
	if int(_coins()["shown"]) != _wallet():
		_fail("after the coins landed the counter shows %d, wallet %d" % [int(_coins()["shown"]), _wallet()])
	_finish()


func _finish() -> void:
	if _gs != null:
		_gs.set("wallet_coins", _base)
		_gs.set("reduce_motion", false)
	UiActivity.reset()
	TouchDrive.reset()
	var t0 := Time.get_ticks_msec()
	while BackgroundLoad.in_progress() > 0 and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("hub_coin_hold_smoke FAILED")
		quit(1)
		return
	print("hub_coin_hold_smoke OK")
	quit(0)

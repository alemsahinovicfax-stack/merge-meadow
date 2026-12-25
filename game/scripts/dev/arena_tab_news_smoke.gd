extends SceneTree

## Build 23 (C3) — tačka na tabu Arena (docs/06-production/build-23/male-stavke.md § C3), pravi hub:
##  1. 49 sjemenki za spajanje u aktivnoj sezoni → bez tačke;
##  2. 50 → tačka diše i svjetluca (pojas) kao tab Home (P12); sjeme druge sezone se ne broji;
##  3. pravi dodir (InputEventScreenTouch) na tab Arena otvara Arenu; tačka gori i dok je igrač tu;
##  4. tap na vreću u Areni uzme sjeme u rundu → u vreći < 50 → tačka se ugasi (hub 1 × u s);
##  5. Reduce motion: tačka stoji.
## Pokretanje: godot --headless --audio-driver Dummy --path game -s res://scripts/dev/arena_tab_news_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
## arena_news.gd se učitava u _run (load): preload u -s skripti kompajlira GameState prije autoloada.
const NEWS_PATH := "res://scripts/ui/arena_news.gd"
var _news: GDScript

var _backup := ""
var _failed := false
var _gs: Node
var _hub: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("arena_tab_news_smoke: %s" % msg)


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _arena_tab() -> Node:
	return (_hub.get("_tabs") as Array)[MetaHubPages.ARENA]


## Tačka taba Arena: 1 / 0, ili -1 dok hub i tabovi nisu spremni (bez greške u korutini).
func _dot_state() -> int:
	if _hub == null or not is_instance_valid(_hub):
		return -1
	var tabs: Variant = _hub.get("_tabs")
	if not (tabs is Array) or (tabs as Array).size() <= MetaHubPages.ARENA:
		return -1
	return 1 if bool((tabs as Array)[MetaHubPages.ARENA].call("is_badge_dot_on")) else 0


## Hub osvježava tačke jednom u sekundi — čeka da tačka dođe u stanje `want`.
## Stanje, ne vrijeme (#115): stranice se grade u pozadini i frejm traje do 300 ms, pa 3 s pravog
## vremena nije dosta; rok 15 s je gornja granica, ne očekivano trajanje.
func _expect_dot(want: bool, label: String) -> void:
	var want_state := 1 if want else 0
	if await SmokeWait.until(func() -> bool: return _dot_state() == want_state, 15.0):
		return
	_fail("%s: Arena tab dot should be %s (mergeable %d, bag %s)" % [label, "on" if want else "off",
		int(_news.call("mergeable")), str(_gs.get("seed_bag"))])


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


func _run() -> void:
	_gs = root.get_node("GameState")
	_news = load(NEWS_PATH)
	await process_frame
	_gs.set("save_async_enabled", false)
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	(_gs.get("seasons_domain").get("unlocked") as Array).append("frost_orchard")
	_gs.call("set_active_season", "country_bloom")
	_gs.call("mark_tutorial_complete")
	_gs.set("seed_bag", {"clover": 30, "tulip": 19})
	_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
	await _wait(2.5)
	_hub = current_scene

	# 1 · 49 za spajanje.
	if bool(_news.call("any")):
		_fail("49 seeds to merge should not light the Arena tab")
	await _expect_dot(false, "49 seeds")

	# 2 · 50 → tačka + pojas; druga sezona se ne broji.
	_gs.set("seed_bag", {"clover": 30, "tulip": 20})
	await _expect_dot(true, "50 seeds")
	var dot: NotifyDot = _arena_tab().call("badge_dot")
	if dot == null or not dot.has_shimmer() or not dot.is_moving():
		_fail("Arena tab dot should breathe and shimmer like the Home tab (P12)")
	var frost := ""
	for type_id in SeedCatalog.types_for_season("frost_orchard"):
		frost = str(type_id)
		break
	_gs.set("seed_bag", {"clover": 30, "tulip": 10, frost: 80})
	await _expect_dot(false, "another season's seeds")

	# 3 · pravi dodir na tab Arena; tačka gori i u Areni.
	_gs.set("seed_bag", {"clover": 30, "tulip": 30})
	await _expect_dot(true, "60 seeds")
	var tab := _arena_tab() as Control
	var at := tab.get_global_rect().get_center()
	_touch(at, true)
	await _wait(0.08)
	_touch(at, false)
	# Stanje, ne vrijeme (#115): prelaz stranice na sporom frejmu traje duže od 1,2 s.
	await SmokeWait.until(func() -> bool: return int(_hub.call("current_page_index")) == MetaHubPages.ARENA, 10.0)
	if int(_hub.call("current_page_index")) != MetaHubPages.ARENA:
		_fail("a finger tap on the Arena tab should open the Arena (page %d)" % int(_hub.call("current_page_index")))
		_finish()
		return
	await _expect_dot(true, "on the Arena page")

	# 4 · Arena uzme sjeme u rundu → < 50 → tačka se gasi.
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	# Stanje, ne vrijeme (#115): stranica Arene se gradi u pozadini (pod punim CPU-om i 20+ s) —
	# ručna petlja od 8 s → SmokeWait s velikim rokom, provjera ispod ostaje.
	await SmokeWait.until(func() -> bool:
		var p := host.get_node_or_null("Page_%d" % MetaHubPages.ARENA)
		return p != null and p.has_method("_on_bag_clicked"), 60.0)
	var arena: Node = host.get_node_or_null("Page_%d" % MetaHubPages.ARENA)
	if arena == null or not arena.has_method("_on_bag_clicked"):
		_fail("Arena page did not load")
		_finish()
		return
	await _wait(0.5)
	# Vreća tek sad (Arena pri otvaranju vrati čipove stare runde u vreću): 52 → sipanje uzme ≥ 3.
	_gs.set("seed_bag", {"clover": 26, "tulip": 26})
	await _expect_dot(true, "52 seeds before pouring")
	arena.call("_on_bag_clicked")
	await _wait(0.3)
	var left := int(_news.call("mergeable"))
	if left >= 50:
		_fail("the round should take seeds from the bag (still %d to merge, bag %s)" % [left, str(_gs.get("seed_bag"))])
	await _expect_dot(false, "after pouring into the round")

	# 5 · Reduce motion: tačka stoji.
	_gs.set("seed_bag", {"clover": 40, "tulip": 40})
	await _expect_dot(true, "seeds back")
	var ui_settings := load("res://scripts/visual/ui_settings.gd") as GDScript
	var v: Dictionary = ui_settings.call("load_settings")
	v["reduce_motion"] = true
	ui_settings.call("apply", v)
	await _wait(0.2)
	dot = _arena_tab().call("badge_dot")
	if dot.is_moving():
		_fail("Reduce motion: the Arena tab dot should stand still")
	v["reduce_motion"] = false
	ui_settings.call("apply", v)
	_finish()


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("arena_tab_news_smoke FAILED")
		quit(1)
		return
	print("arena_tab_news_smoke OK")
	quit(0)

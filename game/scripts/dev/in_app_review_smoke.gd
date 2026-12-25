extends SceneTree

## Build 23 K1: Googleov prozor za ocjenu poslije nagrade na Level Pathu (InAppReview + lažni
## plugin PlayInAppReview, pravi hub, pravi put i pravi popup nagrade).
##  1. Bez plugina: Claim nagrade ne radi ništa.
##  2. Claim nagrade 5 (tap na sanduk → popup → Claim) → prozor zatražen tačno jednom, tek kad
##     coini slete (ne odmah), na hubu; analitika review_prompt_shown {m: reward}.
##  3. Druga nagrada isti dan → ne (60 dana); stanje preživi „ponovno pokretanje" (cfg).
##  4. Poraz u zadnjem runu → ne; prvi dan igranja → ne.
##  5. Kamen 25 (pređena sezona) → {m: season}; runda u Areni (zaključan hub) → čeka kraj runde.
## Testovi čekaju stanje (do roka), ne fiksno vrijeme — greske-katalog #95, #115.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const FakeReview := preload("res://scripts/dev/fake_play_review.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const STATE := "user://in_app_review_smoke.cfg"
const SEASON := "country_bloom"
const DAY := 86400

var _backup := ""
var _failed := false
var _gs: Node
var _rv: Node
var _fake: Node
var _events: Array = []
var _asked: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("in_app_review_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Čeka dok `cond` ne vrati true (najviše `sec` sekundi pravog vremena).
func _until(cond: Callable, sec: float) -> bool:
	return await SmokeWait.until(cond, sec)


func _domain() -> Object:
	return _gs.get("level_path_domain")


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_rv = root.get_node_or_null("InAppReview")
	if _rv == null:
		_fail("InAppReview autoload missing (project.godot)")
		_quit()
		return
	if bool(_rv.call("has_backend")):
		_fail("desktop must have no PlayInAppReview singleton")
	if FileAccess.file_exists(STATE):
		DirAccess.remove_absolute(STATE)
	_rv.set("state_path", STATE)
	_rv.call("reload_state")
	_rv.set("track", func(name: String, props: Dictionary) -> void: _events.append([name, props]))
	_rv.connect("review_requested", func(kind: String) -> void: _asked.append(kind))
	_fake = FakeReview.new()
	root.add_child(_fake)

	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("first_launch_unix", int(Time.get_unix_time_from_system()) - 3 * DAY)
	_gs.set("last_failed", false)
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", SEASON)
	_gs.set("level_path_hop", {})
	_domain().call("reset")
	_domain().call("set_level", SEASON, 7)

	var popup = await _open_path()
	if popup == null:
		_quit()
		return

	# 1) Bez plugina ništa.
	await _claim(popup, 5)
	await _frames(4)
	if str(_rv.call("pending_kind")) != "" or not _asked.is_empty():
		_fail("1: without the plugin nothing may wait or ask")
	_rv.call("set_backend", _fake)

	# 2) Claim → prozor kad coini slete.
	_domain().call("set_level", SEASON, 11)
	await _claim(popup, 10)
	if int(_fake.get("requests")) != 0:
		_fail("2: the card must wait for the coins to land, not open on Claim")
	if str(_rv.call("pending_kind")) != "reward":
		_fail("2: Claim must queue a 'reward' moment (skip: %s)" % str(_rv.get("last_skip")))
	if not await _until(func() -> bool: return int(_fake.get("requests")) >= 1, 15.0):
		_fail("2: Play was never asked after Claim (skip: %s)" % str(_rv.get("last_skip")))
	if _asked != ["reward"]:
		_fail("2: asked %s, want [reward]" % str(_asked))
	if _events != [["review_prompt_shown", {"m": "reward"}]]:
		_fail("2: analytics %s" % str(_events))
	_fake.call("finish", 0)
	await _frames(10)
	if int(_fake.get("requests")) != 1:
		_fail("2: asked %d times, want once" % int(_fake.get("requests")))

	# 3) Druga nagrada isti dan → ne; stanje u cfg.
	_domain().call("set_level", SEASON, 16)
	await _claim(popup, 15)
	if str(_rv.get("last_skip")) != "cooldown":
		_fail("3: second reward the same day must skip (cooldown), got '%s'" % str(_rv.get("last_skip")))
	_rv.set("last_ask_unix", 0)
	_rv.call("reload_state")
	if int(_rv.get("last_ask_unix")) <= 0:
		_fail("3: the ask must be saved in %s" % STATE)
	_rv.set("last_ask_unix", 0)

	# 4) Poraz / prvi dan → ne.
	_gs.set("last_failed", true)
	_domain().call("set_level", SEASON, 21)
	await _claim(popup, 20)
	if str(_rv.get("last_skip")) != "defeat":
		_fail("4: after a defeat it must not ask, got '%s'" % str(_rv.get("last_skip")))
	_gs.set("last_failed", false)
	_gs.set("first_launch_unix", int(Time.get_unix_time_from_system()) - 60)
	_rv.call("note_moment", "reward")
	if str(_rv.get("last_skip")) != "first_day":
		_fail("4: first day of play must not ask, got '%s'" % str(_rv.get("last_skip")))
	_gs.set("first_launch_unix", int(Time.get_unix_time_from_system()) - 3 * DAY)
	if int(_fake.get("requests")) != 1:
		_fail("4: no new ask expected, got %d" % int(_fake.get("requests")))

	# 5) Sezona pređena (kamen 25) dok je hub zaključan rundom u Areni → čeka, pa {m: season}.
	var hub: Node = get_first_node_in_group("meta_hub")
	hub.call("set_nav_locked", true)
	_domain().call("set_level", SEASON, 26)
	await _claim(popup, 25)
	if str(_rv.call("pending_kind")) != "season":
		_fail("5: reward 25 must queue a 'season' moment (skip: %s)" % str(_rv.get("last_skip")))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int((float(_rv.get("MOMENT_DELAY_SEC")) + 1.5) * 1000.0):
		await process_frame
	if int(_fake.get("requests")) != 1:
		_fail("5: must wait while the Arena round locks the hub")
	hub.call("set_nav_locked", false)
	if not await _until(func() -> bool: return int(_fake.get("requests")) >= 2, 10.0):
		_fail("5: must ask once the round is over (skip: %s)" % str(_rv.get("last_skip")))
	if _asked != ["reward", "season"]:
		_fail("5: asked %s" % str(_asked))
	_fake.call("finish", 0)
	_quit()


## Otvori hub → polje sezone → put; vrati popup nagrade.
func _open_path() -> Variant:
	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		_fail("hub load failed")
		return null
	# Stranice huba se učitavaju u pozadini (pod punim CPU-om i 40+ s): čeka stranicu, ne frejmove.
	var home: Node = await SmokeWait.hub_page(MetaHubPages.MAIN)
	if home == null:
		_fail("hub did not load")
		return null
	var hub: Node = get_nodes_in_group("meta_hub")[0]
	hub.call("go_to_page", MetaHubPages.MAIN, false)
	await _frames(8)
	var stage: Node = home.get_node("%SeasonStage")
	stage.call("show_season", SEASON, false)
	await _frames(2)
	if not bool(stage.call("open_season_field", SEASON, false)):
		_fail("field did not open")
		return null
	await _frames(4)
	stage.call("_on_play_pressed")
	if not await _until(func() -> bool:
			return bool(stage.call("is_level_path_open")) and not bool(stage.call("is_path_transitioning")), 10.0):
		_fail("path did not open")
		return null
	var path = stage.get("level_path")
	path.tap_reward(5)
	if not await _until(func() -> bool: return path.get_popup().is_open(), 5.0):
		_fail("ready reward 5 should open the popup")
		return null
	return path.get_popup()


## Claim nagrade n kroz pravi popup (otvori ga ako nije otvoren), pa sačekaj da let završi.
func _claim(popup, n: int) -> void:
	if not popup.is_open() or int(popup.get("n")) != n:
		if not await _until(func() -> bool: return not popup.is_busy(), 5.0):
			_fail("popup still busy before reward %d" % n)
		popup.open_for(SEASON, n)
		if not await _until(func() -> bool: return popup.is_open(), 5.0):
			_fail("popup for reward %d did not open" % n)
			return
	var coins := int(_gs.get("wallet_coins"))
	popup.claim()
	if int(_gs.get("wallet_coins")) <= coins:
		_fail("Claim %d gave no coins" % n)


func _quit() -> void:
	if _rv != null:
		_rv.call("set_backend", null)
		_rv.set("track", Callable())
		_rv.set("state_path", "user://in_app_review.cfg")
		_rv.call("reload_state")
	if FileAccess.file_exists(STATE):
		DirAccess.remove_absolute(STATE)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("in_app_review_smoke FAILED")
		quit(1)
		return
	print("in_app_review_smoke OK")
	quit(0)

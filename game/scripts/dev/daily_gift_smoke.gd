extends SceneTree

## Build 23 · G2 / G3 / G4 — dnevni pokloni na pravom hubu, pravim dodirom (InputEventScreenTouch):
##  G2 · 1. pločica Gift (spremna) → prozor „Daily gift" s trakom od 7 dana na danu niza, coini i
##          sjeme po DailyGiftDomain.LADDER, sjeme aktivne sezone; niz pomjeren za jedan;
##       2. drugi tap → „Tomorrow: Day N+1" (bez „Back in Nh"), traka i dalje na današnjem danu;
##       3. 7. dan → 150 C i rijetko (★2 / ★3) sjeme; sljedeći dan niza je opet 1.
## Plan: docs/06-production/build-23/G2-G4-dnevni-pokloni.md.
## Pokretanje: godot --headless --path game -s res://scripts/dev/daily_gift_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SEASON := "country_bloom"

var _backup := ""
var _failed := false
var _gs: Node
var _menu: Node
var _stage: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("daily_gift_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


## Pravi dodir prstom: pritisak i puštanje na istoj tački (kao telefon).
func _touch(pos: Vector2) -> void:
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.pressed = true
	down.position = pos
	root.push_input(down, true)
	await _frames(2)
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = pos
	root.push_input(up, true)
	await _frames(2)


func _wallet() -> int:
	return int(_gs.get("wallet_coins"))


func _bag_total() -> int:
	var n := 0
	var bag: Dictionary = _gs.get("seed_bag")
	for k in bag:
		n += int(bag[k])
	return n


## Sjeme koje je poraslo od `before` (vrsta → koliko).
func _bag_gain(before: Dictionary) -> Dictionary:
	var out := {}
	var bag: Dictionary = _gs.get("seed_bag")
	for k in bag:
		var d := int(bag[k]) - int(before.get(k, 0))
		if d > 0:
			out[str(k)] = d
	return out


func _close_gift() -> void:
	var modal: Variant = _menu.get("reward_overlay")
	if modal != null and bool(modal.call("is_open")):
		modal.call("close", false)
	await _frames(4)


func _open_field() -> void:
	change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	await _wait(2.5)
	var hub: Node = current_scene
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_menu = host.get_node("Page_%d" % MetaHubPages.MAIN)
	_stage = _menu.get_node("%SeasonStage")
	_gs.call("set_active_season", SEASON)
	_stage.call("show_season", SEASON, false)
	await _wait(0.4)
	_stage.call("open_season_field", SEASON, false)
	await _wait(1.5)


func _run() -> void:
	_gs = root.get_node("GameState")
	await process_frame
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("last_daily_chest_day", "")
	_gs.set("wallet_coins", 1000)
	var gift_domain: Variant = _gs.get("daily_gift")
	gift_domain.call("reset")
	gift_domain.set("step", 2)
	await _open_field()
	await _part_chest(gift_domain)
	_done()


# --- G2 · niz dana na pločici Gift ---

func _part_chest(gift_domain: Variant) -> void:
	var gift: Control = _menu.get("gift_chest")
	if gift == null or not gift.is_visible_in_tree():
		_fail("G2: the Gift tile should be visible on the open field")
		return
	if str(gift.call("chest_state")) != "ready":
		_fail("G2: the chest should be ready (got %s)" % gift.call("chest_state"))
	var want: Dictionary = DailyGiftDomain.ladder_reward(2)
	var coins0 := _wallet()
	var bag0: Dictionary = (_gs.get("seed_bag") as Dictionary).duplicate()
	await _frames(10)
	await _touch(gift.get_global_rect().get_center())
	await _wait(1.0)
	if str(_gs.get("last_daily_chest_day")) != str(_gs.call("today_key")):
		_fail("G2: a finger tap on the ready chest should open today's gift")
		return
	if _wallet() - coins0 != int(want.coins):
		_fail("G2: day 3 should pay %d coins, got %d" % [int(want.coins), _wallet() - coins0])
	var gain := _bag_gain(bag0)
	if gain.size() != 1 or int(gain.values()[0]) != int(want.seeds):
		_fail("G2: day 3 should add %d seeds of one type, got %s" % [int(want.seeds), gain])
	elif str(_gs.call("season_of_type", str(gain.keys()[0]))) != SEASON:
		_fail("G2: gift seeds should belong to the active season (%s)" % gain.keys()[0])
	if not bool(_menu.call("is_gift_open")):
		_fail("G2: the gift window should open")
	if int(_menu.call("get_gift_streak_day")) != 3:
		_fail("G2: the 7-day strip should highlight day 3 (got %d)" % int(_menu.call("get_gift_streak_day")))
	if int(gift_domain.get("step")) != 3:
		_fail("G2: the streak should move to day 4 (step %d)" % int(gift_domain.get("step")))
	await _close_gift()

	# 2 — već uzet: „Tomorrow: Day 4", bez odbrojavanja.
	await _touch(gift.get_global_rect().get_center())
	await _wait(0.6)
	var text := str(_menu.call("get_gift_text"))
	if not text.contains("Tomorrow: Day 4"):
		_fail("G2: an opened chest should say 'Tomorrow: Day 4' (got '%s')" % text)
	if text.contains("Back in"):
		_fail("G2: no countdown in the gift window (got '%s')" % text)
	if int(_menu.call("get_gift_streak_day")) != 3:
		_fail("G2: the strip in the 'tomorrow' window shows today's day 3")
	await _close_gift()

	# 3 — 7. dan: 150 C i rijetko sjeme (vrste sezone otključane), pa opet dan 1.
	_gs.set("seed_unlock_index", 4)
	gift_domain.set("step", 6)
	_gs.set("last_daily_chest_day", "")
	_menu.call("_refresh_chest_card")
	await _frames(6)
	coins0 = _wallet()
	bag0 = (_gs.get("seed_bag") as Dictionary).duplicate()
	await _touch(gift.get_global_rect().get_center())
	await _wait(1.0)
	if _wallet() - coins0 != int(DailyGiftDomain.ladder_reward(6).coins):
		_fail("G2: day 7 should pay %d coins (got %d)" % [int(DailyGiftDomain.ladder_reward(6).coins), _wallet() - coins0])
	gain = _bag_gain(bag0)
	for t in gain:
		if int(_gs.call("get_seed_rarity", str(t))) < 2:
			_fail("G2: day 7 seeds should be a rare type, got %s" % t)
	if int(_menu.call("get_gift_streak_day")) != 7:
		_fail("G2: the strip should highlight day 7")
	if int(gift_domain.get("step")) != 0:
		_fail("G2: after day 7 the next gift is day 1 (step %d)" % int(gift_domain.get("step")))
	await _close_gift()
	print("daily_gift_smoke: G2 chest day 3 → day 4 tomorrow, day 7 rare → day 1")


func _done() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("daily_gift_smoke FAILED")
		quit(1)
		return
	print("daily_gift_smoke OK")
	quit(0)

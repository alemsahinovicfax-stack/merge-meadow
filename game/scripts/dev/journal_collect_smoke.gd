extends SceneTree

## U4-b (Journal redizajn, spec § 7, plan-ugradnje § 6.7): „Collect N" na traci sezone, PRAVI
## InputEventScreenTouch kroz viewport.
##   1. stranica aktivne sezone s 3 ★3 nagrade: traka nudi „Collect N" sa zbirom;
##   2. tap: sve 3 nagrade u novčanik ODJEDNOM i JEDNIM saveom (`.bak` poslije jednog savea = stanje
##      prije tapa; N saveova bi ostavilo međustanje), `collect_all` jednom, bez `seed_pick` / `gift`;
##      kartice odmah bez pilule, traka bez dugmeta;
##   3. novčići lete kao berba (hubov ScatterBurst): najviše 24 u zraku, brojač u zaglavlju ne skoči
##      pri tapu nego odbroji do novčanika kad slete, svaki komad „otkuca";
##   4. drugi tap na isto mjesto ne plaća;
##   5. Reduce motion: novi krug s 3 nagrade — jedan novčić po cvijetu, isti novčanik, jedan save.
##   godot --headless --path game -s res://scripts/dev/journal_collect_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const SAVE_PATH := "user://player_save.json"
const BAK_PATH := "user://player_save.json.bak"

var _backup := ""
var _gs: Node
var _hub: Node
var _journal: Node
var _album: Node
var _heard: Array[String] = []
var _arrived := 0


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	push_error("journal_collect_smoke: %s" % msg)
	print("journal_collect_smoke FAIL: %s" % msg)
	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	quit(1)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	root.push_input(ev, true)


## Pritisak i puštanje u istom frejmu (dugme okida na puštanje, sinhrono): provjera odmah poslije.
func _tap_now(pos: Vector2) -> void:
	_touch(pos, true)
	_touch(pos, false)


func _page() -> Node:
	return _album.call("current_page")


func _collect_button() -> Control:
	return (_page().call("bar") as Node).call("collect_button") as Control


func _coins_shown() -> String:
	var coins_label: Label = _hub.get("coins_label")
	return coins_label.text.replace(",", "").replace(".", "").replace(" ", "")


func _json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}


## Tri ★3 vrste aktivne sezone (i jedna T2 bez nagrade).
func _season_ids() -> Array:
	var ids: Array = []
	for id in SeedCatalog.types_for_season(str(_gs.get("active_season_id"))):
		ids.append(str(id))
	return ids


func _arm(ids: Array) -> void:
	var found := {}
	var kept := {}
	for i in ids.size():
		found[ids[i]] = true
		kept[ids[i]] = 3 if i < 3 else 2
	_gs.set("discovered_blooms", found)
	_gs.set("collection_kept_tiers", kept)
	_gs.set("journal_t3_claimed", {})
	_gs.set("collection_journal_pending", {})
	_gs.set("garden_crystal_stash", {})


func _run() -> void:
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	var ids := _season_ids()
	if ids.size() < 4:
		return _fail("the active season needs at least 4 flowers (got %d)" % ids.size())
	_arm(ids)
	_gs.set("wallet_coins", 100)
	var want := 0
	for i in 3:
		want += int(_gs.call("journal_t3_reward", ids[i]))

	if change_scene_to_file("res://scenes/meta/meta_hub.tscn") != OK:
		return _fail("hub load failed")
	await _frames(2)
	if await SmokeWait.hub_page(MetaHubPages.MAIN) == null:
		return _fail("hub never loaded")
	_hub = get_nodes_in_group("meta_hub")[0]
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	_journal = await SmokeWait.hub_page(MetaHubPages.COLLECTION, 60.0)
	if _journal == null:
		return _fail("Journal page never loaded")
	_album = _journal.call("album")
	if not await SmokeWait.until(func() -> bool: return not bool(_journal.call("is_building")), 30.0):
		return _fail("the Journal page is still building after 30 s")
	await _frames(6)
	var sid := str(_gs.get("active_season_id"))
	if str(_album.call("current_season_id")) != sid:
		return _fail("entry should open the active season with rewards (%s), got %s" % [sid, str(_album.call("current_season_id"))])

	# 1 · traka nudi Collect N sa zbirom
	var btn := _collect_button()
	if btn == null or not btn.is_visible_in_tree():
		return _fail("the season bar should offer Collect N")
	if str(btn.get("text")) != "Collect %d" % want:
		return _fail("the button should read 'Collect %d' (got '%s')" % [want, str(btn.get("text"))])

	# 2 · tap: jedan save, sve nagrade, collect_all jednom
	_gs.call("save_player_save")
	var before := _coins_shown()
	_heard.clear()
	root.get_node("AudioManager").connect("played", func(id: String) -> void: _heard.append(id))
	# Rasipanje huba pripremi sama priprema Journala (korak „cover" → prewarm_reward_burst); priprema ide
	# i dok je Journal na ekranu, pa se čeka nju, ne prvi frejm poslije gradnje stranice.
	if not await SmokeWait.until(func() -> bool: return _hub.call("get_harvest_burst") != null, 15.0):
		return _fail("the Journal prewarm should get the hub harvest burst ready")
	var burst: ScatterBurst = _hub.call("get_harvest_burst")
	burst.piece_arrived.connect(func(_tag: Variant, _i: int, _last: bool) -> void: _arrived += 1)
	var at := btn.get_global_rect().get_center()
	_tap_now(at)
	if int(_gs.get("wallet_coins")) != 100 + want:
		return _fail("Collect N should pay all three at once (wallet %d, want %d)" % [int(_gs.get("wallet_coins")), 100 + want])
	var live := _json(SAVE_PATH)
	var bak := _json(BAK_PATH)
	var live_claimed: Dictionary = live.get("journal_t3_claimed", {})
	var bak_claimed: Dictionary = bak.get("journal_t3_claimed", {})
	for i in 3:
		if not bool(live_claimed.get(ids[i], false)):
			return _fail("the save should hold the claim of %s" % ids[i])
		if bak_claimed.has(ids[i]):
			return _fail("one save only: the backup should be the state before the tap (it has %s)" % ids[i])
	if int(bak.get("wallet_coins", -1)) != 100:
		return _fail("one save only: the backup wallet should be 100 (got %d)" % int(bak.get("wallet_coins", -1)))
	if _heard.count("collect_all") != 1 or _heard.has("gift") or _heard.has("seed_pick"):
		return _fail("Collect N is heard once (collect_all), not as N claims (heard %s)" % str(_heard))
	for c in _page().call("cards"):
		if bool(c.call("is_t3_claim_waiting")):
			return _fail("after Collect N no card should still wait (%s)" % str(c.call("get_type_id")))
	await _frames(2)
	if btn.is_visible_in_tree():
		return _fail("after Collect N the bar should drop the button")
	if _coins_shown() != before:
		return _fail("the header must not jump at the tap ('%s' → '%s')" % [before, _coins_shown()])

	# 3 · let: ≤ 24 u zraku, brojač odbroji do novčanika, „tik" po komadu
	var max_air := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 10000:
		max_air = maxi(max_air, burst.active_pieces())
		if _coins_shown() == str(100 + want) and burst.active_pieces() == 0:
			break
		await process_frame
	if max_air <= 0 or max_air > 24:
		return _fail("coins should fly like the harvest, at most 24 in the air (max %d)" % max_air)
	if _coins_shown() != str(100 + want):
		return _fail("the header should reach the wallet after the flight ('%s', want %d)" % [_coins_shown(), 100 + want])
	if not _heard.has("reward_tick"):
		return _fail("each landing coin should tick like the harvest (heard %s)" % str(_heard))

	# 4 · drugi tap ne plaća
	_tap_now(at)
	await _frames(2)
	if int(_gs.get("wallet_coins")) != 100 + want:
		return _fail("a second tap must not pay again (wallet %d)" % int(_gs.get("wallet_coins")))

	# 5 · Reduce motion: novi krug, jedan novčić po cvijetu
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _frames(6)
	_gs.set("reduce_motion", true)
	_arm(ids)
	_gs.set("wallet_coins", 100)
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	if not await SmokeWait.until(func() -> bool:
		var b := _collect_button()
		return b != null and b.is_visible_in_tree() and not bool(_journal.call("is_building")), 20.0):
		return _fail("Reduce motion: the bar should offer Collect N again")
	await _frames(4)
	_gs.call("save_player_save")
	_heard.clear()
	_arrived = 0
	_tap_now(_collect_button().get_global_rect().get_center())
	if int(_gs.get("wallet_coins")) != 100 + want:
		return _fail("Reduce motion: Collect N should still pay (wallet %d)" % int(_gs.get("wallet_coins")))
	if (_json(BAK_PATH).get("journal_t3_claimed", {}) as Dictionary).size() != 0:
		return _fail("Reduce motion: still one save")
	await SmokeWait.until(func() -> bool: return _arrived >= 3 and burst.active_pieces() == 0, 6.0)
	if _arrived != 3:
		return _fail("Reduce motion: one coin per flower (3), got %d" % _arrived)
	await SmokeWait.until(func() -> bool: return _coins_shown() == str(100 + want), 5.0)
	if _coins_shown() != str(100 + want):
		return _fail("Reduce motion: the header should reach the wallet ('%s')" % _coins_shown())

	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	print("journal_collect_smoke OK (Collect %d, max %d coins in the air)" % [want, max_air])
	quit(0)

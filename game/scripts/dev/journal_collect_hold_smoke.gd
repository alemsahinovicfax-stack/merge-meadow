extends SceneTree

## #374 (Journal „Collect N", rupa iz #362): brojač coina u zaglavlju za vrijeme leta N ≥ 3 cvjetova.
## Stari let: prvi cvjetovi lete bez knjigovodstva huba, a zadnji tek poslije (N − 1) × 90 ms javi cijeli
## zbir. Ako se u tom razmaku brojač osvježi (refresh_top_bar: promjena stranice, Settings, sletio coin
## drugog claima), pokaže pun novčanik, pa padne za zbir i opet raste.
## Ovdje: tap na „Collect N" (PRAVI InputEventScreenTouch), pa refresh_top_bar() SVAKI frejm dok let
## traje. Provjere, normalno i uz Reduce motion:
##   1. brojač (prikaz i cilj) nikad ispod stanja prije tapa;
##   2. brojač nikad ne pada (ni prikaz ni cilj) — bez skoka gore pa dolje;
##   3. nikad iznad novčanika;
##   4. na kraju tačno novčanik, ništa u zraku (`_harvest_air`), nijedan komad u letu;
##   5. najviše 24 novčića u zraku (stari let: 5 × 4 + 6 = 26 sa 6 cvjetova).
##   godot --headless --path game -s res://scripts/dev/journal_collect_hold_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const WALLET := 100

var _backup := ""
var _gs: Node
var _hub: Node
var _journal: Node
var _album: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	push_error("journal_collect_hold_smoke: %s" % msg)
	print("journal_collect_hold_smoke FAIL: %s" % msg)
	if _gs != null:
		_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	quit(1)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _tap_now(pos: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 0
		ev.position = pos
		ev.pressed = pressed
		root.push_input(ev, true)


func _collect_button() -> Control:
	var page: Node = _album.call("current_page")
	return (page.call("bar") as Node).call("collect_button") as Control


func _count() -> Dictionary:
	return _hub.call("coin_count_state")


func _air() -> int:
	return int((_hub.get("_harvest_air") as Dictionary)["coin"])


## Prvih `n` vrsta aktivne sezone na ★3 s nagradom, ostale ★2 (stranica nije „Complete").
func _arm(ids: Array, n: int) -> void:
	var found := {}
	var kept := {}
	for i in ids.size():
		found[ids[i]] = true
		kept[ids[i]] = 3 if i < n else 2
	_gs.set("discovered_blooms", found)
	_gs.set("collection_kept_tiers", kept)
	_gs.set("journal_t3_claimed", {})
	_gs.set("collection_journal_pending", {})
	_gs.set("garden_crystal_stash", {})
	_gs.set("wallet_coins", WALLET)


## Jedan krug: tap, refresh svaki frejm, praćenje brojača do kraja leta. Vraća "" ili opis greške.
func _round(label: String, want: int, burst: ScatterBurst) -> String:
	var btn := _collect_button()
	if btn == null or not btn.is_visible_in_tree():
		return "%s: the season bar should offer Collect N" % label
	var start := int(_count()["shown"])
	if start != WALLET:
		return "%s: the header should show the wallet before the tap (%d, want %d)" % [label, start, WALLET]
	var wallet := WALLET + want
	var prev_shown := start
	var prev_target := int(_count()["target"])
	var lo := start
	var hi := start
	var drops: Array[String] = []
	var max_air := 0
	var frames := 0
	_tap_now(btn.get_global_rect().get_center())
	if int(_gs.get("wallet_coins")) != wallet:
		return "%s: Collect N should pay %d at once (wallet %d)" % [label, want, int(_gs.get("wallet_coins"))]
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 12000:
		# Isto što rade promjena stranice, zatvaranje Settings i sletanje tuđeg claima (#362).
		_hub.call("refresh_top_bar")
		var c := _count()
		var shown := int(c["shown"])
		var target := int(c["target"])
		lo = mini(lo, mini(shown, target))
		hi = maxi(hi, maxi(shown, target))
		if shown < prev_shown or target < prev_target:
			if drops.size() < 4:
				drops.append("f%d %d→%d (target %d→%d, air %d)" % [frames, prev_shown, shown, prev_target, target, _air()])
		prev_shown = shown
		prev_target = target
		max_air = maxi(max_air, burst.active_pieces())
		frames += 1
		if frames > 30 and shown == wallet and target == wallet and _air() == 0 and burst.active_pieces() == 0:
			break
		await process_frame
	var c := _count()
	print("journal_collect_hold_smoke: %s Collect %d, %d frames, counter %d..%d, max %d coins in the air, drops %s" % [
		label, want, frames, lo, hi, max_air, str(drops)])
	if lo < start:
		return "%s: the counter went below the state before the tap (%d < %d)" % [label, lo, start]
	if not drops.is_empty():
		return "%s: the counter must not go down during the flight: %s" % [label, ", ".join(drops)]
	if hi > wallet:
		return "%s: the counter went above the wallet (%d > %d)" % [label, hi, wallet]
	if int(c["shown"]) != wallet or int(c["target"]) != wallet:
		return "%s: after the flight the counter should be the wallet %d (shown %d, target %d)" % [label, wallet, int(c["shown"]), int(c["target"])]
	if _air() != 0 or burst.active_pieces() != 0:
		return "%s: nothing should stay in the air (air %d, pieces %d)" % [label, _air(), burst.active_pieces()]
	if max_air > 24:
		return "%s: at most 24 coins in the air (max %d)" % [label, max_air]
	return ""


func _run() -> void:
	_gs = root.get_node("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", false)
	var ids: Array = []
	for id in SeedCatalog.types_for_season(str(_gs.get("active_season_id"))):
		ids.append(str(id))
	if ids.size() < 4:
		return _fail("the active season needs at least 4 flowers (got %d)" % ids.size())
	var n := clampi(ids.size() - 1, 3, 6)
	var want := 0
	for i in n:
		want += int(_gs.call("journal_t3_reward", ids[i]))
	_arm(ids, n)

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
	if not await SmokeWait.until(func() -> bool: return _hub.call("get_harvest_burst") != null, 15.0):
		return _fail("the Journal prewarm should get the hub harvest burst ready")
	var burst: ScatterBurst = _hub.call("get_harvest_burst")
	await _frames(6)

	# Oba kruga se vrte i kad prvi padne (A/B sa starim letom pokaže i Reduce motion).
	var errs: Array[String] = []
	var err := await _round("normal (%d flowers)" % n, want, burst)
	if not err.is_empty():
		errs.append(err)
		# Pad usred leta: sačekaj da sve sleti prije novog kruga.
		await SmokeWait.until(func() -> bool: return burst.active_pieces() == 0 and _air() == 0, 10.0)

	# Reduce motion: novi krug (brojač skače umjesto brojanja, jedan novčić po cvijetu).
	_hub.call("go_to_page", MetaHubPages.CAMP, false)
	await _frames(6)
	_gs.set("reduce_motion", true)
	_arm(ids, n)
	_hub.call("refresh_top_bar")
	_hub.call("go_to_page", MetaHubPages.COLLECTION, false)
	if not await SmokeWait.until(func() -> bool:
		var b := _collect_button()
		return b != null and b.is_visible_in_tree() and not bool(_journal.call("is_building")), 20.0):
		return _fail("Reduce motion: the bar should offer Collect N again")
	await _frames(4)
	err = await _round("reduce motion (%d flowers)" % n, want, burst)
	if not err.is_empty():
		errs.append(err)
	if not errs.is_empty():
		return _fail(" | ".join(errs))

	_gs.set("reduce_motion", false)
	CampSmokeUtil.restore_save(self, _backup)
	print("journal_collect_hold_smoke OK (%d flowers, Collect %d)" % [n, want])
	quit(0)

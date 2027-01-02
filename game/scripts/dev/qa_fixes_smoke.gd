extends SceneTree

## QA kritičar, sljedeći build (docs/06-production/sljedeci-build/qa-kriticar.md) — popravke koje traže pravi hub
## ili run:
##  Q-12  Home otvoren preko ponoći: pločica Gift se upali sama (bez povratka u aplikaciju).
##  Q-09  Ormar: svaki tab je bar prirodne širine (tekst + razmak), red i dalje puni širinu.
##  Q-04  Ormar se zatvori kad igrač ode s Homea (tab bar); ono što se kupi / obuče u Shopu ostaje obučeno;
##        izgled obučen izvana dok je Ormar otvoren se ne pregazi zatvaranjem; izbor iz Ormara ostaje.
##  Q-13  Ormar otvoren → aplikacija u pozadinu (APPLICATION_PAUSED): izbor obučen i snimljen na disk odmah.
##  Q-06  run: pop-upovi (pauza) iznad svega u HUD-u (Pip na traci napretka ispod zatamnjenja).
##  Q-07  pauza bez ičeg skupljenog: bez prazne kutije „If you quit".
##  Q-05  run: APPLICATION_FOCUS_OUT (zavjesa, poziv) pauzira run i odbrojavanje; na desktopu (prozor van ekrana
##        nema fokus) ne.
## Headless: godot --headless --path game -s res://scripts/dev/qa_fixes_smoke.gd

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const HUB := "res://scenes/meta/meta_hub.tscn"
const RUN := "res://scenes/run/run_scene.tscn"
const SID := "country_bloom"
const SAVE := "user://player_save.json"
const S_RUNNING := 0
const S_PAUSED := 2
const S_COUNTDOWN := 3

var _backup := ""
var _fails := 0
var _gs: Node


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	_fails += 1
	push_error("qa_fixes_smoke: %s" % msg)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _hub() -> Node:
	return current_scene


func _home() -> Node:
	return _hub().find_child("Page_%d" % MetaHubPages.MAIN, true, false)


func _go_page(i: int) -> void:
	_hub().call("go_to_page", i, false)
	await create_timer(0.8).timeout


func _skin() -> String:
	return str(_gs.call("get_equipped_cosmetic", "pip_skin"))


func _disk_skin() -> String:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not (parsed is Dictionary):
		return "?"
	var eq: Variant = (parsed as Dictionary).get("equipped_cosmetics", {})
	return str((eq as Dictionary).get("pip_skin", "")) if eq is Dictionary else "?"


func _wardrobe() -> Control:
	return _home().get("wardrobe_sheet") as Control


func _open_wardrobe() -> void:
	_home().call("_open_wardrobe")
	await create_timer(0.6).timeout
	if not bool(_home().call("is_wardrobe_open")):
		_fail("Wardrobe did not open")


func _close_wardrobe() -> void:
	_home().call("_close_wardrobe", false)
	await create_timer(0.6).timeout


## z kakav Godot crta: zbir z_index uz roditelje dok je z_as_relative.
func _abs_z(ci: CanvasItem) -> int:
	var z := 0
	var n: Node = ci
	while n is CanvasItem:
		z += (n as CanvasItem).z_index
		if not (n as CanvasItem).z_as_relative:
			break
		n = n.get_parent()
	return z


func _max_z_outside(node: Node, skip: Array) -> Array:
	var best := [-1000, ""]
	for c in node.get_children():
		if skip.has(c):
			continue
		if c is CanvasItem and (c as CanvasItem).visible:
			var z := _abs_z(c as CanvasItem)
			if z > int(best[0]):
				best = [z, str(c.get_path())]
		var sub := _max_z_outside(c, skip)
		if int(sub[0]) > int(best[0]):
			best = sub
	return best


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	_gs = root.get_node("GameState")
	_gs.set("save_async_enabled", false)
	_gs.set("tutorial_complete", true)
	_gs.set("reduce_motion", true)
	_gs.call("set_active_season", SID)
	var cos: Object = _gs.get("cosmetics")
	var owned: Dictionary = cos.get("owned")
	for id in ["pip_frost", "pip_blossom", "pip_sky"]:
		owned[id] = true
	(cos.get("equipped") as Dictionary).erase("pip_skin")

	change_scene_to_file(HUB)
	await create_timer(3.0).timeout
	if int(_hub().call("current_page_index")) != MetaHubPages.MAIN:
		await _go_page(MetaHubPages.MAIN)
	var home := _home()
	home.get_node("%SeasonStage").call("open_season_field", SID, false)
	await create_timer(0.8).timeout
	if not bool(_gs.get("home_season_field_open")):
		_fail("season field did not open")

	# Q-12: poklon uzet danas, pa ponoć (dan se promijeni) dok je Home otvoren.
	_gs.set("last_daily_chest_day", str(_gs.call("_today_key")))
	home.call("_refresh_chest_card")
	await _frames(2)
	if bool(home.call("is_gift_claimable")):
		_fail("Q-12 setup: gift claimed today should not be claimable")
	_gs.set("last_daily_chest_day", "2000-01-01")
	await create_timer(1.4).timeout
	if not bool(home.call("is_gift_claimable")):
		_fail("Q-12: Gift tile should light up on a new day while Home stays open")

	# Q-09: meni kategorija Ormara (redizajn 2027-01: LooksRail kao u Shop › Looksu) stane u red,
	# nijedna pilula ne dodiruje ivicu i nijedna nije uža od svog teksta.
	await _open_wardrobe()
	var rail := _wardrobe().call("rail") as Control
	if not bool(rail.call("pills_fit")):
		_fail("Q-09: Wardrobe menu pills should fit in one row")
	var row_end := 0.0
	for t in _wardrobe().call("get_tabs"):
		var pill := t as Control
		row_end = maxf(row_end, pill.get_global_rect().end.x)
		if pill.size.x + 0.5 < pill.get_combined_minimum_size().x:
			_fail("Q-09: pill %s %.0f px is narrower than it needs" % [pill.name, pill.size.x])
	if row_end > rail.get_global_rect().end.x + 0.5:
		_fail("Q-09: the last pill pokes out of the menu (%.0f > %.0f)" % [row_end, rail.get_global_rect().end.x])
	print("Q-09 pills: %d, row ends %.0f of %.0f" % [(_wardrobe().call("get_tabs") as Array).size(), row_end, rail.get_global_rect().end.x])

	# Q-04 a: Ormar otvoren → Shop tab → Ormar zatvoren; Shop obuče Frost; Home → Frost ostaje.
	await _go_page(MetaHubPages.SHOP)
	if bool(home.call("is_wardrobe_open")):
		_fail("Q-04: Wardrobe should close when the player leaves Home")
	_gs.call("equip_cosmetic", "pip_frost")
	await _go_page(MetaHubPages.MAIN)
	if bool(home.call("is_wardrobe_open")):
		_fail("Q-04: Wardrobe should still be closed back on Home")
	if _skin() != "pip_frost":
		_fail("Q-04: Frost worn in the Shop should stay on, skin %s" % _skin())
	await _open_wardrobe()
	await _close_wardrobe()
	if _skin() != "pip_frost":
		_fail("Q-04: reopening and closing the Wardrobe must keep Frost, skin %s" % _skin())

	# Q-04 b: izgled obučen izvana dok je Ormar otvoren (cosmetics_changed) se ne pregazi zatvaranjem.
	await _open_wardrobe()
	_gs.call("equip_cosmetic", "pip_blossom")
	await _frames(3)
	if str((_wardrobe().get("pending") as Dictionary).get("pip_skin", "")) != "pip_blossom":
		_fail("Q-04: open Wardrobe should follow an outside equip (pending)")
	await _close_wardrobe()
	if _skin() != "pip_blossom":
		_fail("Q-04: closing must not take off what was worn meanwhile, skin %s" % _skin())

	# Q-04 c: izbor u Ormaru, pa odlazak s Homea → izbor ostaje obučen.
	await _open_wardrobe()
	_wardrobe().call("pick", "pip_skin", "pip_sky")
	await _go_page(MetaHubPages.CAMP)
	if bool(home.call("is_wardrobe_open")):
		_fail("Q-04: Wardrobe should close when the player leaves Home (Camp)")
	if _skin() != "pip_sky":
		_fail("Q-04: the Wardrobe choice should be worn after leaving Home, skin %s" % _skin())
	await _go_page(MetaHubPages.MAIN)

	# Q-13: Ormar otvoren, izbor, aplikacija u pozadinu → obučeno i na disku; Ormar ostaje otvoren.
	await _open_wardrobe()
	_wardrobe().call("pick", "pip_skin", "pip_frost")
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _frames(3)
	if _skin() != "pip_frost":
		_fail("Q-13: the choice should be worn on APPLICATION_PAUSED, skin %s" % _skin())
	if _disk_skin() != "pip_frost":
		_fail("Q-13: the choice should be saved to disk on APPLICATION_PAUSED, disk %s" % _disk_skin())
	if not bool(home.call("is_wardrobe_open")):
		_fail("Q-13: the Wardrobe stays open while the app is in the background")
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_wardrobe().call("pick", "pip_skin", "pip_sky")
	await _close_wardrobe()
	if _skin() != "pip_sky":
		_fail("Q-13: after resume the Wardrobe still applies on close, skin %s" % _skin())

	# Run: Q-06, Q-07, Q-05.
	_gs.call("begin_campaign_run")
	change_scene_to_file(RUN)
	var run: Node = null
	for _i in 600:
		await process_frame
		if current_scene != null and current_scene.has_method("start_run") and bool(current_scene.get("_world_ready")):
			run = current_scene
			break
	if run == null:
		_fail("run scene did not start")
		_finish()
		return
	var player: Node = run.get_node("Player")
	var hit := Callable(run, "_on_player_hit_obstacle")
	if player.is_connected("hit_obstacle", hit):
		player.disconnect("hit_obstacle", hit)
	for _i in 300:
		if int(run.get("_state")) == S_RUNNING:
			break
		await process_frame
	run.set("coin_count", 0)
	(run.get("seeds_by_type") as Dictionary).clear()
	run.call("_on_pause_pressed")
	await create_timer(0.5).timeout
	if int(run.get("_state")) != S_PAUSED:
		_fail("run did not pause")
	var pause := run.get("pause_overlay") as Control
	# Q-07
	if pause.find_child("RewardTray", true, false) != null:
		_fail("Q-07: pause with nothing collected should not show an empty tray")
	# Q-06
	var popup_root := run.get("_popup_root") as Control
	var hud: Node = run.get_node("HUD")
	var best := _max_z_outside(hud, [popup_root])
	var pz := _abs_z(popup_root)
	print("Q-06 popup z %d, highest HUD item below: %d %s" % [pz, int(best[0]), best[1]])
	if int(best[0]) >= pz:
		_fail("Q-06: %s (z %d) draws above the pause scrim (z %d)" % [best[1], int(best[0]), pz])
	# Q-07, s plijenom: kutija je tu.
	run.set("coin_count", 4)
	run.call("_fill_pause")
	await _frames(2)
	if pause.find_child("RewardTray", true, false) == null:
		_fail("Q-07: pause with coins should still show the tray")
	run.call("_on_keep_running")
	await _frames(3)
	if int(run.get("_state")) != S_COUNTDOWN:
		_fail("Keep running should start the countdown (state %d)" % int(run.get("_state")))
	# Q-05: desktop (pause_on_focus_out false) — bez pauze; telefon — pauza i u odbrojavanju i u trci.
	run.set("pause_on_focus_out", false)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(2)
	if int(run.get("_state")) == S_PAUSED:
		_fail("Q-05: desktop focus out must not pause")
	run.set("pause_on_focus_out", true)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(2)
	if int(run.get("_state")) != S_PAUSED:
		_fail("Q-05: focus out in the countdown should pause (state %d)" % int(run.get("_state")))
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	run.call("_on_keep_running")
	for _i in 400:
		if int(run.get("_state")) == S_RUNNING:
			break
		await process_frame
	if int(run.get("_state")) != S_RUNNING:
		_fail("countdown did not return to the run (state %d)" % int(run.get("_state")))
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(2)
	if int(run.get("_state")) != S_PAUSED:
		_fail("Q-05: focus out mid-run should pause (state %d)" % int(run.get("_state")))
	_finish()


func _finish() -> void:
	CampSmokeUtil.restore_save(self, _backup)
	if _fails == 0:
		print("qa_fixes_smoke OK")
		quit(0)
	else:
		print("qa_fixes_smoke FAIL (%d)" % _fails)
		quit(1)

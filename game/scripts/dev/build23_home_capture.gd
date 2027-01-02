extends SceneTree

## Dev (integracija build 23): Home sa SVIM novim stvarima odjednom — pločice Gift (niz dana) i Goals
## (G1) s tačkama, Pip drži poklon (G4), vijenac pune livade (D3), tačka na Areni (C3) — plus Gift
## prozor (traka niza), Goals modal i Ember Fen polje (E1). Uz slike provjeri da se dugmad Homea ne
## preklapaju (ispis „OVERLAP …" i izlaz 1).
## BEZ --headless (treba pravo crtanje), prozor van ekrana, bez zvuka, save na kopiji (APPDATA):
##   godot --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 --resolution 506x900
##         --path game -s res://scripts/dev/build23_home_capture.gd
## PNG u $MM_OUT/<MM_TAG>_<stanje>.png (ili %TEMP%/mm_build23_home).

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")
const SID := "country_bloom"
const EMBER := "ember_fen"

var _out := ""
var _tag := ""
var _gs: Node
var _hub: Node
var _home: Node
var _stage: Node
var _field: Control
var _overlaps := 0


func _initialize() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _shot(shot: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join("%s_%s.png" % [_tag, shot]))
	print("captured ", shot, " viewport ", root.get_visible_rect().size)


func _find(name: String) -> Control:
	return _home.find_child(name, true, false) as Control


## Dugmad i oznake Homea koje ne smiju preći jedna preko druge.
func _chrome() -> Dictionary:
	var out := {
		"Gift": _find("GiftChest"),
		"Goals": _home.get("goals_button"),
		"Basket": _find("BasketButton"),
		"Boosts": _find("UpgradesButton"),
		"Looks": _home.get("wardrobe_button"),
		"Play": _home.call("get_play_button"),
		"Endless": _find("EndlessPlayButton"),
		"Seasons": _find("SeasonsRowButton"),
		"Trophy": _home.get("meadow_trophy"),
		"Title": _find("SeasonTitle"),
	}
	var bubble: Variant = _field.call("pip_gift_bubble") if _field.has_method("pip_gift_bubble") else null
	if bubble is Control:
		out["PipGift"] = bubble
	return out


func _check_overlaps(label: String) -> void:
	var items := _chrome()
	var rects := {}
	for k in items:
		var c: Control = items[k]
		if c != null and is_instance_valid(c) and c.is_visible_in_tree():
			rects[k] = c.get_global_rect()
	print("%s %s visible: %s" % [_tag, label, ", ".join(PackedStringArray(rects.keys()))])
	var keys: Array = rects.keys()
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var a: Rect2 = rects[keys[i]]
			var b: Rect2 = rects[keys[j]]
			var hit := a.intersection(b)
			if hit.size.x > 2.0 and hit.size.y > 2.0:
				# Pip šeta: oblačić preko dugmeta je samo napomena (pozicija zavisi od trenutka).
				var soft: bool = str(keys[i]) == "PipGift" or str(keys[j]) == "PipGift"
				print("%s %s %s: %s %s × %s %s" % ["NOTE" if soft else "OVERLAP", _tag, label, keys[i], a, keys[j], b])
				if not soft:
					_overlaps += 1


func _fixed_goals() -> void:
	_gs.call("ensure_daily_goals")
	var dg: Object = _gs.get("daily_goals")
	var goals: Array = dg.get("goals")
	goals.clear()
	for e in [["runs", 2, 2], ["run_coins", 80, 35], ["merge", 8, 0]]:
		goals.append({"k": str(e[0]), "t": int(e[1]), "p": int(e[2]), "c": false})
	dg.set("bonus_claimed", false)


func _grow_all(sid: String) -> void:
	var grown: Dictionary = _gs.get("crystal_stash_domain").grown
	for tp in (_gs.call("get_season_def", sid) as Object).get("seed_type_ids"):
		grown[str(tp)] = 1


func _hold_pip() -> void:
	_field.call("_restart_wander")
	_field.call("_stop_wander")
	await _wait(0.1)


func _open_field(sid: String) -> void:
	_stage.call("close_season_field", false)
	await _wait(0.3)
	_stage.call("show_season", sid, false)
	await _wait(0.2)
	_stage.call("open_season_field", sid, false)
	await _wait(1.6)


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	if _out.is_empty():
		_out = OS.get_environment("TEMP").path_join("mm_build23_home")
	DirAccess.make_dir_recursive_absolute(_out)
	_tag = OS.get_environment("MM_TAG")
	if _tag.is_empty():
		_tag = "%dx%d" % [root.size.x, root.size.y]
	_gs = root.get_node("GameState")
	_gs.set("reduce_motion", false)
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.call("set_active_season", SID)
	_gs.call("mark_tutorial_complete")
	(_gs.get("tutorial") as Object).set("merged", true)
	_gs.set("wallet_coins", 1240)
	# G2: sanduk čeka (dan 3 niza). G4: Pip danas drži mali poklon.
	_gs.set("last_daily_chest_day", "")
	var gift: Object = _gs.get("daily_gift")
	gift.call("reset")
	gift.set("step", 2)
	gift.set("last_seen_day", str(_gs.call("today_key")))
	# G1: jedan zadatak gotov (nagrada čeka). C3: dovoljno sjemena za spajanje u Areni.
	(_gs.get("daily_goals") as Object).call("reset")
	_fixed_goals()
	_gs.set("seed_bag", {"clover": 32, "daisy": 20, "buttercup": 8})
	# D3: livada puna → vijenac čeka claim. E1: Ember Fen kupljen (za drugu sliku).
	_gs.set("garden_crystal_stash", {})
	_grow_all(SID)
	var unlocked: Array = _gs.get("unlocked_seasons")
	if not unlocked.has(EMBER):
		unlocked.append(EMBER)
	_gs.set("unlocked_seasons", unlocked)
	_gs.call("grant_paid_season", EMBER)
	_grow_all(EMBER)

	_gs.call("go_to_meta_hub", MetaHubPages.MAIN)
	await _wait(2.5)
	_hub = current_scene
	var host: Node = _hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_home = host.get_node("Page_%d" % MetaHubPages.MAIN)
	_stage = _home.get_node("%SeasonStage")
	_field = _stage.get_node("%SeasonField") as Control
	_home.call("refresh_for_meta_hub")
	await _open_field(SID)
	_field.call("sync_pip_gift")
	await _hold_pip()
	_hub.call("_refresh_tab_badges")
	await _wait(1.4)
	print("%s reasons %s" % [_tag, str(load("res://scripts/ui/home_news.gd").call("reasons"))])
	_check_overlaps("home_all")
	await _shot("1_home_all")

	# Gift prozor s trakom niza (G2).
	_home.call("_on_daily_chest_pressed")
	await _wait(1.0)
	await _shot("2_gift_streak")
	var modal: Variant = _home.get("reward_overlay")
	if modal != null and bool(modal.call("is_open")):
		modal.call("close", false)
	await _wait(0.4)

	# Goals modal (G1).
	_home.call("_open_daily_goals")
	await _wait(1.0)
	await _shot("3_goals_modal")
	_home.call("close_daily_goals", false)
	await _wait(0.4)

	# Ember Fen polje (E1) s vijencem (D3).
	_gs.call("set_active_season", EMBER)
	await _open_field(EMBER)
	_home.call("refresh_for_meta_hub")
	await _hold_pip()
	await _wait(1.0)
	_check_overlaps("ember_fen")
	await _shot("4_ember_fen")

	if _overlaps > 0:
		print("build23_home_capture FAILED: %d overlaps" % _overlaps)
		quit(1)
		return
	print("build23_home_capture OK")
	quit(0)

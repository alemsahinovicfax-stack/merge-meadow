extends SceneTree

## Build 21 · g6 — Ormar u pravoj igri (headless). Redizajn 2027-01: Ormar pokazuje samo tvoje stvari;
## ono što nemaš je jedna kartica „+N more in the Shop" na kraju mreže. Tap na nju → Ormar se zatvori,
## Shop · Looks se otvori na istoj kategoriji (Pip, pa Meadow), zaglavlje kategorije vidljivo u skrolu.
## I obrnuto: link „Wardrobe" u Looksu otvara Ormar na kategoriji Looksa.
## Bez statičkih tipova za klase koje vide GameState (-s skripta se kompajlira prije autoloada).

const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")

var _failed: bool = false
var _backup := ""
var _gs: Node
var _home: Control
var _stage: Control
var _w: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("wardrobe_shop_link_smoke: " + msg)


func _settle(frames: int = 6) -> void:
	for _i in frames:
		await process_frame


func _run() -> void:
	_gs = get_root().get_node_or_null("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	var err := change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	if err != OK:
		_fail("hub load failed")
		_finish()
		return
	await _settle(14)
	var hub := get_nodes_in_group("meta_hub")[0] as Control
	hub.call("go_to_page", 2, false)
	await _settle(10)
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_home = host.get_node("Page_2") as Control
	_stage = _home.get_node("%SeasonStage") as Control
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {})
	cos.set("equipped", {})
	if not bool(_stage.call("open_season_field")):
		_fail("could not open the season field")
		_finish()
		return
	await _settle(2)
	await SmokeWait.until(func() -> bool: return not bool(_stage.call("is_field_transitioning")), 20.0)
	await _settle(4)
	_w = _home.get("wardrobe_sheet") as Node
	if _w == null:
		_fail("WardrobeSheet missing on MainMenu")
		_finish()
		return
	await _check_shop_locked(hub)
	_finish()


func _finish() -> void:
	if _stage != null and _stage.has_method("close_season_field"):
		_stage.call("close_season_field", false)
	await _settle(2)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("wardrobe_shop_link_smoke FAILED")
		quit(1)
		return
	print("wardrobe_shop_link_smoke OK")
	quit(0)


func _looks(hub: Control) -> Node:
	if int(hub.call("current_page_index")) != 0:
		return null
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var shop := host.get_node_or_null("Page_0")
	if shop == null:
		return null
	var pages: Variant = shop.get("_pages")
	if not (pages is Dictionary):
		return null
	return (pages as Dictionary).get("looks") as Node


## Shop (stranica 0) je otvoren, Looks je na kategoriji `slot` i njeno zaglavlje je u skrolu.
func _shop_shows_slot(hub: Control, slot: String) -> bool:
	var looks := _looks(hub)
	if looks == null or str(looks.get("_category")) != slot:
		return false
	var heads: Variant = looks.get("_slot_headers")
	var head := (heads as Dictionary).get(slot) as Control if heads is Dictionary else null
	return head != null and (looks as Control).get_global_rect().intersects(head.get_global_rect())


# g6 — „+N more in the Shop" vodi u Shop › Looks na istu kategoriju
func _check_shop_locked(hub: Control) -> void:
	var asked: Array = []
	_w.connect("shop_requested", func(slot_id: String, item_id: String) -> void: asked.append([slot_id, item_id]))
	for slot in ["pip_skin", "meadow_bg"]:
		asked.clear()
		_home.call("_open_wardrobe", slot)
		await SmokeWait.until(func() -> bool: return bool(_w.call("is_open")), 10.0)
		await _settle(3)
		if _w.call("get_card", "pip_blossom") != null:
			_fail("g6: unowned Blossom must not be a card in the Wardrobe")
		var more := _w.call("more_card") as Control
		if more == null:
			_fail("g6 %s: no \"+N more in the Shop\" card" % slot)
			return
		var missing := int(_rules().call("shop_count", _rules().call("listed_items", slot), {}))
		if int(more.get("count")) != missing:
			_fail("g6 %s: card says +%d, Shop has %d" % [slot, int(more.get("count")), missing])
		more.call("simulate_tap")
		# Stanje, ne vrijeme (#115): Shop stranica se može još učitavati.
		await SmokeWait.until(func() -> bool: return _shop_shows_slot(hub, slot) and not bool(_w.call("is_open")), 30.0)
		if asked != [[slot, ""]]:
			_fail("g6 %s: asked for %s" % [slot, str(asked)])
		if bool(_w.call("is_open")):
			_fail("g6: the wardrobe should close on the way to the Shop")
		if int(hub.call("current_page_index")) != 0:
			_fail("g6: Shop page not open (page %d)" % int(hub.call("current_page_index")))
		elif not _shop_shows_slot(hub, slot):
			_fail("g6: Shop Looks is not on %s" % slot)
		# Nazad: link „Wardrobe" u Looksu otvara Ormar na istoj kategoriji.
		var looks := _looks(hub)
		if looks != null and looks.has_method("_on_wardrobe_link"):
			looks.call("_on_wardrobe_link")
			await SmokeWait.until(func() -> bool: return bool(_w.call("is_open")), 20.0)
			await _settle(3)
			if str(_w.call("current_slot")) != slot:
				_fail("g6: Looks → Wardrobe should open on %s, got %s (open %s, field %s, transitioning %s)" % [
					slot, _w.call("current_slot"), _w.call("is_open"), _gs.get("home_season_field_open"),
					_stage.call("is_field_transitioning")])
			_w.call("close", false)
			await _settle(3)
		hub.call("go_to_page", 2, false)
		await _settle(4)
		if not bool(_gs.get("home_season_field_open")):
			_stage.call("open_season_field")
			await SmokeWait.until(func() -> bool: return not bool(_stage.call("is_field_transitioning")), 20.0)
	print("wardrobe_shop_link_smoke: g6 +N more → Shop Looks (pip, meadow) and back")


## WardrobeRules / WardrobeTrail koriste GameState: -s skripta ih ne smije imenovati (#250) — load u runtimeu.
func _rules() -> GDScript:
	return load("res://scripts/ui/wardrobe/wardrobe_rules.gd") as GDScript


func _trail() -> GDScript:
	return load("res://scripts/ui/wardrobe/wardrobe_trail.gd") as GDScript

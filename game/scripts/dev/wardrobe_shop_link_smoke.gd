extends SceneTree

## Build 21 · g6 — Ormar u pravoj igri (headless): nekupljen Blossom (coini) pod velom prima tap →
## Ormar se zatvori, Shop · Looks skrola na Blossom karticu (vidljiva u skrolu). Sir Pip (Premium)
## pokriva premium_pip_smoke.
## Od 2026-12-31 (Pip je jedini pratilac): ovo je dio bivšeg companion_picker_smoke koji važi za Pipa.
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


## Shop (stranica 0) je otvoren i Looks skrol pokazuje Blossom karticu.
func _shop_shows_blossom(hub: Control) -> bool:
	if int(hub.call("current_page_index")) != 0:
		return false
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	var shop := host.get_node_or_null("Page_0")
	if shop == null:
		return false
	var cards: Variant = shop.get("_cosmetic_cards")
	var pages: Variant = shop.get("_pages")
	if not (cards is Dictionary) or not (pages is Dictionary):
		return false
	var target := (cards as Dictionary).get("pip_blossom") as Control
	var scroll := (pages as Dictionary).get("looks") as Control
	return target != null and scroll != null and scroll.get_global_rect().intersects(target.get_global_rect())


# g6 — nekupljen skin za coine vodi u Shop na svoju karticu
func _check_shop_locked(hub: Control) -> void:
	var asked: Array = []
	_w.connect("shop_requested", func(slot_id: String, item_id: String) -> void: asked.append([slot_id, item_id]))
	_w.call("open", "", false)
	_w.call("select_slot", "pip_skin")
	await _settle(3)
	var card := _w.call("get_card", "pip_blossom") as Control
	if card == null:
		_fail("g6: Blossom card missing")
		return
	if str(card.get("state")) != UiWardrobe.CARD_NONE or not bool(card.get("enabled")):
		_fail("g6: unowned Blossom should be veiled and tappable")
	card.call("simulate_tap")
	# Stanje, ne vrijeme (#115): Shop stranica se može još učitavati — čeka se da skrol stigne do kartice.
	await SmokeWait.until(func() -> bool: return _shop_shows_blossom(hub) and not bool(_w.call("is_open")), 30.0)
	if asked != [["pip_skin", "pip_blossom"]]:
		_fail("g6: Blossom asked for %s" % str(asked))
	if bool(_w.call("is_open")):
		_fail("g6: the wardrobe should close on the way to the Shop")
	if int(hub.call("current_page_index")) != 0:
		_fail("g6: Shop page not open (page %d)" % int(hub.call("current_page_index")))
	elif not _shop_shows_blossom(hub):
		_fail("g6: Shop did not scroll to Blossom")
	hub.call("go_to_page", 2, false)
	await _settle(4)
	print("wardrobe_shop_link_smoke: g6 Blossom → Shop card")

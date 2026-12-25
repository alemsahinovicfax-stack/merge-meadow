extends SceneTree

## Build 21 · g1 + g6 — Ormar u pravoj igri (headless):
##  g1. Pip | Mochi u redu naslova (desno od „Wardrobe", iznad podnaslova, u širini sheeta);
##      Camp Lv < 2: Mochi zaključan, tap → hint u podnaslovu, aktivni ostaje Pip;
##      Lv ≥ 2: „new" tačka na Mochiju, tap → aktivni = mochi (spremljeno), tačka se gasi,
##      poruka u podnaslovu pa nazad poslije 3 s; tap na Pip → nazad; dugačak hint stane.
##  T15. Vodič: kad je Mochi otključan, prvo otvaranje Ormara pokaže jednu karticu na Mochiju
##      (lekcija wardrobe_mochi), samo jednom.
##  g6. Nekupljen Blossom (coini) pod velom prima tap → Ormar se zatvori, Shop · Looks skrola
##      na Blossom karticu (vidljiva u skrolu). Sir Pip i dalje vodi u Shop.
## Bez statičkih tipova za klase koje vide GameState (-s skripta se kompajlira prije autoloada).
## Build 23 (#115): prelaz polja, lekcija vodiča i skrol Shopa se čekaju kao STANJE (Shop stranica
## se pod opterećenjem učitava duže od „1,2 s", a vodič tika na 0,25 s huba).

const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")
const PAGE_W := 1080.0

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
	push_error("companion_picker_smoke: " + msg)


func _settle(frames: int = 6) -> void:
	for _i in frames:
		await process_frame


func _run() -> void:
	_gs = get_root().get_node_or_null("GameState")
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	_gs.set("magnet_level", 0)
	_gs.set("multiplier_level", 0)
	var comp: Object = _gs.get("companions")
	comp.set("active_id", "pip")
	comp.set("mochi_unlock_seen", false)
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
	await _check_picker()
	await _check_guide()
	await _check_shop_locked(hub)
	_finish()


func _finish() -> void:
	if _stage != null and _stage.has_method("close_season_field"):
		_stage.call("close_season_field", false)
	await _settle(2)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		print("companion_picker_smoke FAILED")
		quit(1)
		return
	print("companion_picker_smoke OK")
	quit(0)


func _pill(id: String) -> Control:
	return _w.call("runner_pill", id) as Control


func _sub() -> String:
	return str(_w.call("sub_text"))


# g1 — ko trči
func _check_picker() -> void:
	_w.call("open", "", false)
	await _settle(3)
	var pip := _pill("pip")
	var mochi := _pill("mochi")
	if pip == null or mochi == null:
		_fail("g1: Pip / Mochi pills missing")
		return
	var title := _w.get("_title") as Label
	var sub := _w.get("_sub") as Label
	for p in [pip, mochi]:
		var r := (p as Control).get_global_rect()
		var sheet := (_w.call("sheet_node") as Control).get_global_rect()
		if r.end.x > sheet.end.x - 23.0 or r.position.y < sheet.position.y:
			_fail("g1: pill %s outside the sheet (%s in %s)" % [p.name, r, sheet])
		if r.end.y > sub.get_global_rect().position.y:
			_fail("g1: pill %s overlaps the subtitle (%.0f > %.0f)" % [p.name, r.end.y, sub.get_global_rect().position.y])
		if r.intersects(title.get_global_rect().grow(-1.0)) and title.get_global_rect().size.x > 0.0:
			var tw := UiHomeV3.text_w(900, UiWardrobe.TITLE_PX, UiWardrobe.TITLE)
			if r.position.x < title.get_global_rect().position.x + tw:
				_fail("g1: pill %s overlaps the title" % p.name)
	for id in ["pip", "mochi"]:
		var pl := _pill(id)
		var need := float(pl.call("width_for", id))
		if need > pl.size.x + 0.5:
			_fail("g1: '%s' does not fit its pill (%.0f > %.0f)" % [id, need, pl.size.x])
	if absf(pip.size.x - mochi.size.x) > 0.5:
		_fail("g1: both pills should be the same width")
	if not bool(pip.get("active")) or bool(mochi.get("active")):
		_fail("g1: Pip should be the active runner at start")
	if not bool(mochi.get("locked")) or bool(mochi.get("dot")):
		_fail("g1: Mochi should be locked with no dot at Camp Lv 0")
	# zaključan Mochi → hint, Pip ostaje
	mochi.call("simulate_tap")
	await _settle(2)
	var hint := str(_gs.call("format_mochi_unlock_hint"))
	if _sub() != hint:
		_fail("g1: locked Mochi should show the unlock hint, sub '%s'" % _sub())
	if UiHomeV3.text_w(800, UiWardrobe.SUB_PX, hint) > float(UiWardrobe.STAGE.x):
		_fail("g1: unlock hint is wider than the sheet")
	if str(_gs.call("get_active_companion_id")) != "pip":
		_fail("g1: locked Mochi must not become the runner")
	await SmokeWait.until(func() -> bool: return _sub() == UiWardrobe.SUB, UiWardrobe.RUNNER_MSG_SEC + 5.0)
	if _sub() != UiWardrobe.SUB:
		_fail("g1: subtitle should come back after %.1f s (is '%s')" % [UiWardrobe.RUNNER_MSG_SEC, _sub()])
	_w.call("close", false)
	await _settle(3)
	# Camp Lv 2 → otključan, tačka
	_gs.set("magnet_level", 1)
	_gs.set("multiplier_level", 1)
	_w.call("open", "", false)
	await _settle(3)
	if bool(mochi.get("locked")) or not bool(mochi.get("dot")):
		_fail("g1: Mochi should be unlocked with a new dot at Camp Lv 2")
	mochi.call("simulate_tap")
	await _settle(2)
	if str(_gs.call("get_active_companion_id")) != "mochi":
		_fail("g1: tap on Mochi should make Mochi the runner")
	if not bool(mochi.get("active")) or bool(pip.get("active")):
		_fail("g1: Mochi pill should be active")
	if bool(mochi.get("dot")) or not bool((_gs.get("companions") as Object).get("mochi_unlock_seen")):
		_fail("g1: tap on Mochi should clear the new dot")
	if not _sub().contains("Mochi"):
		_fail("g1: picking Mochi should say so in the subtitle ('%s')" % _sub())
	var saved := FileAccess.get_file_as_string("user://player_save.json")
	if not saved.contains("\"mochi\""):
		_fail("g1: Mochi choice not in the save")
	pip.call("simulate_tap")
	await _settle(2)
	if str(_gs.call("get_active_companion_id")) != "pip" or not bool(pip.get("active")):
		_fail("g1: tap on Pip should bring Pip back")
	_w.call("close", false)
	await _settle(3)
	print("companion_picker_smoke: g1 Pip | Mochi in the Wardrobe")


# T15 — kartica vodiča na Mochiju (vodič je u -s testovima ugašen; ovdje ga uključimo)
func _check_guide() -> void:
	var guide := load("res://scripts/ui/guide/guide.gd") as GDScript
	var seen: Array = (_gs.get("tutorial") as Object).get("guide_seen")
	seen.erase("wardrobe_mochi")
	guide.set("force_enabled", 1)
	_w.call("open", "", false)
	var found: Array = [null]
	await SmokeWait.until(func() -> bool:
		var a: Variant = guide.get("active")
		if a != null and is_instance_valid(a) and str((a as Control).get("id")) == "wardrobe_mochi":
			found[0] = a
		return found[0] != null, 15.0)
	var got: Control = found[0]
	if got == null:
		_fail("T15: wardrobe_mochi lesson did not start")
	else:
		await _settle(4)
		var steps: Array = got.get("steps")
		var target: Callable = (steps[0] as Dictionary).get("target")
		var want: Rect2 = (guide.call("rect_of", _pill("mochi")) as Rect2).grow(8.0)
		var r: Rect2 = target.call()
		if steps.size() != 1 or not r.is_equal_approx(want):
			_fail("T15: one card on the Mochi pill (rect %s, want %s)" % [r, want])
		got.call("press_next")
		await _settle(3)
	_w.call("close", false)
	await _settle(3)
	if bool(_gs.call("guide_should_show", "wardrobe_mochi")):
		_fail("T15: lesson should be marked seen")
	guide.set("force_enabled", -1)
	print("companion_picker_smoke: T15 Mochi card in the Wardrobe")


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
	else:
		var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
		var shop := host.get_node_or_null("Page_0")
		var cards: Dictionary = shop.get("_cosmetic_cards") if shop != null else {}
		var target := cards.get("pip_blossom") as Control
		var pages: Dictionary = shop.get("_pages") if shop != null else {}
		var scroll := pages.get("looks") as Control
		if target == null or scroll == null:
			_fail("g6: Blossom card or Looks scroll missing in the Shop")
		elif not scroll.get_global_rect().intersects(target.get_global_rect()):
			_fail("g6: Shop did not scroll to Blossom (%s vs %s)" % [target.get_global_rect(), scroll.get_global_rect()])
	hub.call("go_to_page", 2, false)
	await _settle(4)
	print("companion_picker_smoke: g6 Blossom → Shop card")

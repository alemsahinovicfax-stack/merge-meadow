## Ormar, redizajn 2027-01 (garderoba-plan § 3.4, § 5): tap na karticu obuče ODMAH (apply_wardrobe sa svim
## slotovima, save „uskoro"), zatvaranje ništa ne mijenja, nema zaključanih kartica, osnovna stvar skida
## izgled, izgled obučen negdje drugo dok je Ormar otvoren se vidi (Q-04), pauza snima odmah (Q-13),
## link iz Shop › Looksa otvara istu kategoriju. Zamjenjuje stari „zatvaranje = snimanje".
extends "res://test/unit/game_state_test_base.gd"

const SKIN := "pip_sky"
const OTHER := "pip_blossom"

var _owned_before: Dictionary = {}
var _equipped_before: Dictionary = {}
var _seen_before: int = 0
var _ws: WardrobeSheet


func before_each() -> void:
	super.before_each()
	var cos: Object = _gs.cosmetics
	_owned_before = (cos.get("owned") as Dictionary).duplicate()
	_equipped_before = (cos.get("equipped") as Dictionary).duplicate()
	_seen_before = int(cos.get("wardrobe_seen"))
	var owned: Dictionary = cos.get("owned")
	owned[SKIN] = true
	owned[OTHER] = true
	(cos.get("equipped") as Dictionary).erase("pip_skin")
	var host := Control.new()
	host.size = Vector2(1080.0, 1633.0)
	add_child_autofree(host)
	_ws = WardrobeSheet.new()
	host.add_child(_ws)


func after_each() -> void:
	if _ws != null and _ws.is_open():
		_ws.close(false)
	_gs._save_soon_pending = false
	var cos: Object = _gs.cosmetics
	cos.set("owned", _owned_before)
	cos.set("equipped", _equipped_before)
	cos.set("wardrobe_seen", _seen_before)
	super.after_each()


func _disk_skin() -> String:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLAYER_SAVE_PATH))
	if not (parsed is Dictionary):
		return "?"
	var eq: Variant = (parsed as Dictionary).get("equipped_cosmetics", {})
	return str((eq as Dictionary).get("pip_skin", "")) if eq is Dictionary else "?"


func test_tap_wears_at_once() -> void:
	_ws.open("country_bloom", false, "pip_skin")
	assert_true(_ws.is_open())
	var card := _ws.get_card(SKIN)
	assert_not_null(card, "owned skin has a card")
	card.wear_tapped.emit(SKIN)
	assert_eq(_gs.get_equipped_cosmetic("pip_skin"), SKIN, "worn right away, not on close")
	assert_true(card.worn)
	assert_false(_ws.get_card("").worn, "Classic Pip is no longer worn")
	assert_eq(_ws.changed_slots(), ["pip_skin"])
	assert_true(_gs._save_soon_pending, "save is scheduled (F3), not written in the tap frame")
	assert_string_contains(_ws.last_toast(), CosmeticCatalog.get_title(SKIN))
	assert_eq(_ws.stage_texts()[0], CosmeticCatalog.get_title(SKIN), "the stage shows what is worn")


func test_close_changes_nothing_and_reports_the_change() -> void:
	_ws.open("country_bloom", false, "pip_skin")
	_ws.pick("pip_skin", SKIN)
	watch_signals(_ws)
	_ws.close(false)
	assert_false(_ws.is_open())
	assert_eq(_gs.get_equipped_cosmetic("pip_skin"), SKIN, "closing keeps the look")
	assert_signal_emitted_with_parameters(_ws, "close_finished", [["pip_skin"]])


func test_close_without_a_tap_changes_nothing() -> void:
	_ws.open("country_bloom", false)
	watch_signals(_ws)
	_ws.close(false)
	assert_signal_emitted_with_parameters(_ws, "close_finished", [[]])
	assert_eq(_gs.get_equipped_cosmetic("pip_skin"), "")


func test_no_locked_cards_only_a_shop_link() -> void:
	_ws.open("country_bloom", false, "pip_skin")
	for card in _ws.get_cards():
		assert_true(card.is_default() or _gs.owns_cosmetic(card.item_id), "%s is yours" % card.item_id)
	var items := WardrobeRules.listed_items("pip_skin")
	var more := _ws.more_card()
	var missing := WardrobeRules.shop_count(items, _gs.cosmetics.owned)
	if missing > 0:
		assert_not_null(more, "what you don't own is one Shop card")
		assert_eq(more.count, missing)
	else:
		assert_null(more)


func test_shop_card_asks_for_the_same_category() -> void:
	_ws.open("country_bloom", false, "pip_skin")
	var more := _ws.more_card()
	if more == null:
		pass_test("everything is owned on this catalog")
		return
	watch_signals(_ws)
	more.shop_tapped.emit(more.slot_id)
	assert_signal_emitted_with_parameters(_ws, "shop_requested", ["pip_skin", ""])


func test_default_card_takes_the_look_off() -> void:
	_gs.apply_wardrobe({"pip_skin": SKIN})
	_ws.open("country_bloom", false, "pip_skin")
	_ws.pick("pip_skin", "")
	assert_eq(_gs.get_equipped_cosmetic("pip_skin"), "")
	assert_true(_ws.get_card("").worn)


func test_same_card_again_changes_nothing() -> void:
	_gs.apply_wardrobe({"pip_skin": SKIN})
	_ws.open("country_bloom", false, "pip_skin")
	_ws.pick("pip_skin", SKIN)
	assert_eq(_ws.changed_slots(), [], "tap on what is worn only hops")


func test_worn_elsewhere_while_open_shows_up() -> void:
	_ws.open("country_bloom", false, "pip_skin")
	_gs.apply_wardrobe({"pip_skin": OTHER})
	assert_true(_ws.get_card(OTHER).worn, "Q-04: the Wardrobe follows GameState")
	assert_eq(_ws.stage_texts()[0], CosmeticCatalog.get_title(OTHER))


func test_pause_writes_the_look_at_once() -> void:
	_gs.save_player_save()
	_ws.open("country_bloom", false, "pip_skin")
	_ws.pick("pip_skin", SKIN)
	assert_eq(_disk_skin(), "", "nothing written in the tap frame")
	_ws.notification(NOTIFICATION_APPLICATION_PAUSED)
	assert_eq(_disk_skin(), SKIN, "Android pause writes it at once (Q-13)")


func test_shop_link_category_and_menu() -> void:
	_ws.open("country_bloom", false, "journal_frame")
	assert_eq(_ws.current_slot(), "journal_frame")
	assert_eq(_ws.rail().active_slot(), "journal_frame")
	assert_eq(_ws.stage_kind(), "album")
	_ws.select_slot("meadow_bg")
	assert_eq(_ws.current_slot(), "meadow_bg")
	assert_eq(_ws.stage_kind(), "meadow")
	assert_eq(_ws.get_tabs().size(), WardrobeRules.categories().size(), "one pill per category")


func test_new_tag_stays_until_close() -> void:
	var fresh := ""
	for it in CosmeticCatalog.items_in_slot("pip_skin"):
		if CosmeticCatalog.get_new_since(str(it.get("id", ""))) > 0:
			fresh = str(it.get("id", ""))
			break
	if fresh.is_empty():
		pass_test("no item with new_since in this catalog")
		return
	(_gs.cosmetics.get("owned") as Dictionary)[fresh] = true
	_gs.cosmetics.set("wardrobe_seen", 0)
	_ws.open("country_bloom", false)
	assert_eq(_ws.current_slot(), "pip_skin", "opens on the category with NEW")
	assert_true(_ws.get_card(fresh).is_new)
	_ws.pick("pip_skin", fresh)
	assert_true(_ws.get_card(fresh).is_new, "NEW stays during the visit")
	_ws.close(false)
	assert_false(_gs.cosmetics.is_new(fresh), "closing marks it seen")


func test_layout_follows_the_page_height() -> void:
	for h in [1633.0, 2113.0]:
		(_ws.get_parent() as Control).size = Vector2(1080.0, h)
		await get_tree().process_frame
		_ws.open("country_bloom", false, "pip_skin")
		var panel := _ws.sheet_node()
		var top := panel.get_global_rect().position.y - (_ws.get_parent() as Control).get_global_rect().position.y
		assert_almost_eq(top, UiWardrobe.TOP_GAP, 1.0, "page %d: sheet starts 24 under the page top" % h)
		assert_true(_ws.grid_scroll().get_global_rect().end.y <= (_ws.get_parent() as Control).get_global_rect().end.y + 1.0,
			"page %d: the grid ends on the page" % h)
		_ws.close(false)


func test_only_the_last_toast_stays() -> void:
	_ws.open("country_bloom", false, "pip_skin")
	_ws.pick("pip_skin", SKIN)
	_ws.pick("pip_skin", OTHER)
	var pills := 0
	for c in _ws.toast().get_children():
		if c is Control and (c as Control).visible and not c.is_queued_for_deletion():
			pills += 1
	assert_eq(pills, 1, "a second tap replaces the toast (two would stack behind the nav bar)")
	assert_string_contains(_ws.last_toast(), CosmeticCatalog.get_title(OTHER))


## Tap u Ormaru oblači odmah (#503): skriven rig koji prati obučeno (Level Path, Camp…) gradi novi skin tek
## kad se opet vidi, a vidljiv (Pip na polju ispod Ormara) čim atlas stigne s niti — ne u frejmu tapa.
func test_hidden_pip_builds_the_new_skin_when_shown() -> void:
	var hidden_host := Control.new()
	hidden_host.visible = false
	add_child_autofree(hidden_host)
	var hidden := UiPip.new()
	hidden.follow_equipped = true
	hidden_host.add_child(hidden)
	var shown := UiPip.new()
	shown.follow_equipped = true
	add_child_autofree(shown)
	await get_tree().process_frame
	var before := hidden.skin
	var keep: Array[String] = [before]
	UiPip.release_atlases_except(keep)
	_gs.apply_wardrobe({"pip_skin": SKIN})
	var want := UiPip.equipped_skin_key()
	assert_ne(want, before, "the test changes the skin")
	assert_eq(shown.skin, before, "no atlas yet: the visible rig keeps the old skin in the tap frame")
	assert_eq(hidden.skin, before, "a hidden rig waits")
	await _until(func() -> bool: return shown.skin == want)
	assert_eq(shown.skin, want, "the visible rig switches once the atlas is ready")
	assert_eq(hidden.skin, before, "the hidden rig still waits")
	hidden_host.visible = true
	await _until(func() -> bool: return hidden.skin == want)
	assert_eq(hidden.skin, want, "shown again: the new skin is built")


## Čeka uslov najviše `msec` (atlas na niti; poslije ATLAS_WAIT_MSEC ga UiPip napravi na glavnom threadu).
func _until(done: Callable, msec: int = 4000) -> void:
	var end := Time.get_ticks_msec() + msec
	while not done.call() and Time.get_ticks_msec() < end:
		await get_tree().process_frame

## Ormar, redizajn 2027-01 · Trail (garderoba-plan § 3.5): red po ukrasu s prekidačem, više uključenih
## odjednom kroz API trail-decor-v2 (GameState.set_trail_enabled / get_enabled_trail_ids /
## trail_enabled_changed). Broj uključenih je isti na pilulici, bini i u zaglavlju; ukras koji nije tvoj se
## ne uključuje; sezonski ukras kaže u kojoj sezoni se vidi. Bez API-ja (prije spajanja) šav radi kao slot
## s jednom stvari. API se ovdje mijenja lažnim (WardrobeTrail.api), pa test ne zavisi od te grane.
extends "res://test/unit/game_state_test_base.gd"

const A := "trail_flower_arch"
const B := "trail_paper_lanterns"
const C := "trail_windmill"


class TrailApi extends RefCounted:
	signal trail_enabled_changed(ids: Array)
	var on: Array[String] = []
	var seasons: Dictionary = {}

	func set_trail_enabled(id: String, v: bool) -> bool:
		if v == on.has(id) or not GameState.owns_cosmetic(id):
			return false
		if v:
			on.append(id)
		else:
			on.erase(id)
		trail_enabled_changed.emit(on.duplicate())
		return true

	func get_enabled_trail_ids() -> Array[String]:
		return on.duplicate()

	func is_trail_enabled(id: String) -> bool:
		return on.has(id)

	func trail_season_of(id: String) -> String:
		return str(seasons.get(id, ""))


var _rm_before := false
var _owned_before: Dictionary = {}
var _equipped_before: Dictionary = {}
var _api: TrailApi
var _ws: WardrobeSheet


func before_each() -> void:
	super.before_each()
	var cos: Object = _gs.cosmetics
	_owned_before = (cos.get("owned") as Dictionary).duplicate()
	_equipped_before = (cos.get("equipped") as Dictionary).duplicate()
	var owned: Dictionary = cos.get("owned")
	for id in CosmeticCatalog.items_in_slot("trail"):
		owned.erase(str(id.get("id", "")))
	owned[A] = true
	owned[B] = true
	owned[C] = true
	(cos.get("equipped") as Dictionary).erase("trail")
	_api = TrailApi.new()
	_rm_before = bool(_gs.get("reduce_motion"))
	_gs.set("reduce_motion", false)


func after_each() -> void:
	if _ws != null and _ws.is_open():
		_ws.close(false)
	WardrobeTrail.api = null
	_gs.set("reduce_motion", _rm_before)
	_gs._save_soon_pending = false
	var cos: Object = _gs.cosmetics
	cos.set("owned", _owned_before)
	cos.set("equipped", _equipped_before)
	super.after_each()


func _open(with_api: bool) -> void:
	if with_api:
		WardrobeTrail.api = _api
	var host := Control.new()
	host.size = Vector2(1080.0, 2113.0)
	add_child_autofree(host)
	_ws = WardrobeSheet.new()
	host.add_child(_ws)
	_ws.open("country_bloom", false, "trail")


func _counts() -> Array:
	return [_ws.rail().get_count("trail"), _ws.stage_texts()[1], _ws.section_texts()[2]]


func test_one_row_per_owned_decor_with_a_toggle() -> void:
	_open(true)
	assert_eq(_ws.stage_kind(), "trail")
	var ids: Array[String] = []
	for row in _ws.trail_rows():
		ids.append(row.item_id)
		assert_false(row.on)
	assert_eq(ids, [A, B, C] as Array[String], "catalog order, only yours")
	assert_eq(_counts(), [0, "No decor on", "0 of 3 on"])


func test_several_on_at_once_and_the_count_matches_everywhere() -> void:
	_open(true)
	_ws.trail_row(A).toggled_to.emit(A, true)
	_ws.trail_row(C).toggled_to.emit(C, true)
	assert_eq(_api.on, [A, C] as Array[String], "both stay on")
	assert_true(_ws.trail_row(A).on and _ws.trail_row(C).on)
	assert_false(_ws.trail_row(B).on)
	assert_eq(_counts(), [2, "2 on", "2 of 3 on"], "pill, stage chip and header agree")
	assert_true([A, C].has(_ws.shown_decor()), "the stage shows one of the decor that are on")
	assert_string_contains(_ws.last_toast(), "2 on")
	_ws.toggle_trail(A, false)
	assert_eq(_api.on, [C] as Array[String])
	assert_eq(_counts(), [1, "1 on", "1 of 3 on"])
	assert_eq(_ws.shown_decor(), C)


func test_stage_mixes_the_decor_in_random_order_without_repeats() -> void:
	_open(true)
	for id in [A, B, C]:
		_ws.toggle_trail(id, true)
	var seen: Array[String] = [_ws.shown_decor()]
	for i in 8:
		_ws.call("_next_decor")
		assert_ne(_ws.shown_decor(), seen[-1], "never the same decor twice in a row")
		seen.append(_ws.shown_decor())
	for id in [A, B, C]:
		assert_true(seen.has(id), "%s comes up in the mix" % id)


func test_reduce_motion_keeps_the_stage_still() -> void:
	_gs.set("reduce_motion", true)
	_open(true)
	for id in [A, B, C]:
		_ws.toggle_trail(id, true)
	assert_false(_ws.trail_cycling(), "Reduce motion: the stage does not switch decor by itself")
	assert_eq(_ws.shown_decor(), C, "the decor just turned on stays on the stage")
	_ws.toggle_trail(C, false)
	assert_eq(_ws.shown_decor(), A, "then the first one that is on")
	assert_false(_ws.trail_cycling())
	_gs.set("reduce_motion", false)
	_ws.toggle_trail(C, true)
	assert_true(_ws.trail_cycling(), "without Reduce motion the stage mixes the decor that are on")


func test_decor_that_is_not_yours_does_not_turn_on() -> void:
	_open(true)
	(_gs.cosmetics.get("owned") as Dictionary).erase(B)
	_ws.toggle_trail(B, true)
	assert_eq(_api.on, [] as Array[String])
	assert_eq(_ws.changed_slots(), [])


func test_change_from_elsewhere_shows_up() -> void:
	_open(true)
	_api.set_trail_enabled(B, true)
	assert_true(_ws.trail_row(B).on, "trail_enabled_changed refreshes the rows")
	assert_eq(_ws.rail().get_count("trail"), 1)


func test_seasonal_decor_says_where_it_shows() -> void:
	var def := SeasonCatalog.get_def("frost_orchard")
	if def == null:
		pass_test("no Frost Orchard in this catalog")
		return
	_api.seasons[A] = "frost_orchard"
	_open(true)
	_ws.toggle_trail(A, true)
	assert_eq(_ws.trail_row(A).state_text(), "On · %s runs" % def.display_name)
	assert_eq(_ws.trail_row(B).state_text(), "Off")


func test_seam_without_the_api_works_like_one_slot() -> void:
	if GameState.has_method("set_trail_enabled"):
		pass_test("trail-decor-v2 is merged: the real API is covered by its own tests")
		return
	_open(false)
	assert_false(WardrobeTrail.multi())
	_ws.toggle_trail(A, true)
	assert_eq(_gs.get_equipped_cosmetic("trail"), A)
	_ws.toggle_trail(B, true)
	assert_eq(_gs.get_equipped_cosmetic("trail"), B, "one slot: the new one replaces")
	assert_false(_ws.trail_row(A).on)
	assert_eq(_ws.rail().get_count("trail"), 1)
	_ws.toggle_trail(B, false)
	assert_eq(_gs.get_equipped_cosmetic("trail"), "")
	assert_eq(_counts(), [0, "No decor on", "0 of 3 on"])

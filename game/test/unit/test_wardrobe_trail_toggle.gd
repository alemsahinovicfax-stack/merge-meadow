## Ormar, redizajn 2027-01 · Trail (garderoba-plan § 3.5): red po ukrasu s prekidačem, više uključenih
## odjednom kroz pravi API Trail v2 (GameState.set_trail_enabled / get_enabled_trail_ids / is_trail_enabled /
## trail_season_of). Broj uključenih je isti na pilulici, bini i u zaglavlju; ukras koji nije tvoj se ne
## uključuje; sezonski ukras kaže u kojoj sezoni se vidi; tap na drugu kategoriju ne gasi uključene ukrase;
## izbačeni ukrasi (cosmetics.json → retired) se u Ormaru ne vide.
extends "res://test/unit/game_state_test_base.gd"

const A := "trail_flower_arch"
const B := "trail_paper_lanterns"
const C := "trail_windmill"
## Sezonski ukras Frost Orcharda (Trail v2).
const FROST := "trail_iceberg"
const SKIN := "pip_blossom"

var _rm_before := false
var _owned_before: Dictionary = {}
var _equipped_before: Dictionary = {}
var _trail_before: Array[String] = []
var _ws: WardrobeSheet


func before_each() -> void:
	super.before_each()
	var cos: Object = _gs.cosmetics
	_owned_before = (cos.get("owned") as Dictionary).duplicate()
	_equipped_before = (cos.get("equipped") as Dictionary).duplicate()
	_trail_before = (cos.get("trail_on") as Array[String]).duplicate()
	var owned: Dictionary = cos.get("owned")
	for id in CosmeticCatalog.items_in_slot("trail"):
		owned.erase(str(id.get("id", "")))
	owned[A] = true
	owned[B] = true
	owned[C] = true
	(cos.get("equipped") as Dictionary).erase("trail")
	cos.set("trail_on", [] as Array[String])
	_rm_before = bool(_gs.get("reduce_motion"))
	_gs.set("reduce_motion", false)


func after_each() -> void:
	if _ws != null and _ws.is_open():
		_ws.close(false)
	_gs.set("reduce_motion", _rm_before)
	_gs._save_soon_pending = false
	var cos: Object = _gs.cosmetics
	cos.set("owned", _owned_before)
	cos.set("equipped", _equipped_before)
	cos.set("trail_on", _trail_before)
	super.after_each()


func _open() -> void:
	var host := Control.new()
	host.size = Vector2(1080.0, 2113.0)
	add_child_autofree(host)
	_ws = WardrobeSheet.new()
	host.add_child(_ws)
	_ws.open("country_bloom", false, "trail")


func _counts() -> Array:
	return [_ws.rail().get_count("trail"), _ws.stage_texts()[1], _ws.section_texts()[2]]


func _row_ids() -> Array[String]:
	var ids: Array[String] = []
	for row in _ws.trail_rows():
		ids.append(row.item_id)
	return ids


func test_one_row_per_owned_decor_with_a_toggle() -> void:
	_open()
	assert_eq(_ws.stage_kind(), "trail")
	for row in _ws.trail_rows():
		assert_false(row.on)
	assert_eq(_row_ids(), [A, B, C] as Array[String], "catalog order, only yours")
	assert_eq(_counts(), [0, "No decor on", "0 of 3 on"])


func test_several_on_at_once_and_the_count_matches_everywhere() -> void:
	_open()
	_ws.trail_row(A).toggled_to.emit(A, true)
	_ws.trail_row(C).toggled_to.emit(C, true)
	assert_eq(_gs.get_enabled_trail_ids(), [A, C] as Array[String], "both stay on")
	assert_true(_ws.trail_row(A).on and _ws.trail_row(C).on)
	assert_false(_ws.trail_row(B).on)
	assert_eq(_counts(), [2, "2 on", "2 of 3 on"], "pill, stage chip and header agree")
	assert_true([A, C].has(_ws.shown_decor()), "the stage shows one of the decor that are on")
	assert_string_contains(_ws.last_toast(), "2 on")
	assert_true(_gs._save_soon_pending, "a toggle saves soon (F3), not in the tap frame")
	_ws.toggle_trail(A, false)
	assert_eq(_gs.get_enabled_trail_ids(), [C] as Array[String])
	assert_eq(_counts(), [1, "1 on", "1 of 3 on"])
	assert_eq(_ws.shown_decor(), C)


func test_stage_mixes_the_decor_in_random_order_without_repeats() -> void:
	_open()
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
	_open()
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
	_open()
	(_gs.cosmetics.get("owned") as Dictionary).erase(B)
	_ws.toggle_trail(B, true)
	assert_eq(_gs.get_enabled_trail_ids(), [] as Array[String])
	assert_eq(_ws.changed_slots(), [])


## Isti prekidač iz Shop › Looksa (multi-wear Trail) dok je Ormar otvoren.
func test_change_from_elsewhere_shows_up() -> void:
	_open()
	assert_true(_gs.set_trail_enabled(B, true))
	assert_true(_ws.trail_row(B).on, "cosmetics_changed refreshes the rows")
	assert_eq(_ws.rail().get_count("trail"), 1)
	assert_eq(_ws.shown_decor(), B)


## Tap na karticu druge kategorije ide kroz apply_wardrobe sa svim slotovima (i trail = zadnji uključeni):
## uključeni ukrasi ostaju svi.
func test_wearing_another_look_keeps_every_decor_on() -> void:
	(_gs.cosmetics.get("owned") as Dictionary)[SKIN] = true
	_open()
	_ws.toggle_trail(A, true)
	_ws.toggle_trail(C, true)
	_ws.select_slot("pip_skin")
	_ws.pick("pip_skin", SKIN)
	assert_eq(_gs.get_equipped_cosmetic("pip_skin"), SKIN)
	assert_eq(_gs.get_enabled_trail_ids(), [A, C] as Array[String], "both decor stay on")
	_ws.select_slot("trail")
	assert_eq(_counts(), [2, "2 on", "2 of 3 on"])


func test_seasonal_decor_says_where_it_shows() -> void:
	var season := CosmeticCatalog.get_item_season(FROST)
	var def := SeasonCatalog.get_def(season)
	if season.is_empty() or def == null:
		pass_test("no seasonal decor in this catalog")
		return
	(_gs.cosmetics.get("owned") as Dictionary)[FROST] = true
	_open()
	assert_true(_row_ids().has(FROST), "an owned seasonal decor has a row")
	_ws.toggle_trail(FROST, true)
	assert_eq(_ws.trail_row(FROST).state_text(), "On · %s runs" % def.display_name)
	assert_eq(_ws.trail_row(B).state_text(), "Off")


## Trail v2: Mushroom Rings i Bunting Flags su izbačeni (povrat coina pri učitavanju). Ni stari save koji
## ih još ima u `owned` ne daje im red.
func test_retired_decor_has_no_row() -> void:
	var retired: Array[String] = []
	for r in CosmeticCatalog.retired():
		retired.append(str((r as Dictionary).get("id", "")))
		(_gs.cosmetics.get("owned") as Dictionary)[retired[-1]] = true
	_open()
	for id in retired:
		assert_false(_row_ids().has(id), "%s is retired" % id)
	assert_eq(_row_ids(), [A, B, C] as Array[String])

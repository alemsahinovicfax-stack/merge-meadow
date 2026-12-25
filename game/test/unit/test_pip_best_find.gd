extends GutTest

## Build 24 · § 12.5 (D7): najbolji nalaz runa (pip_best_find.gd) — rijetkost, pa broj, pa ime;
## GameState ga zapamti kad plijen uđe u vreću; host Pipa na polju ga drži u skupljenim šapama.

const PipBestFind := preload("res://scripts/ui/pip_best_find.gd")
const FieldPipScript := preload("res://scripts/ui/season_field_pip.gd")


## Dvije vrste iste rijetkosti i jedna rjeđa (iz pravog kataloga).
func _types() -> Dictionary:
	var by_rarity := {}
	for t in SeedCatalog.all_type_ids():
		var r := SeedCatalog.rarity(t)
		if not by_rarity.has(r):
			by_rarity[r] = []
		(by_rarity[r] as Array).append(t)
	var low := 99
	var high := -1
	for r in by_rarity:
		if (by_rarity[r] as Array).size() >= 2:
			low = mini(low, int(r))
		high = maxi(high, int(r))
	return {"a": by_rarity[low][0], "b": by_rarity[low][1], "rare": by_rarity[high][0], "low": low, "high": high}


func test_empty_loot_holds_nothing() -> void:
	assert_eq(PipBestFind.pick({}), {}, "no loot")
	var t := _types()
	assert_eq(PipBestFind.pick({t.a: 0, t.b: -2}), {}, "zero / negative counts are not loot")
	assert_eq(PipBestFind.bubble_text({}), "")


func test_rarest_wins_over_count() -> void:
	var t := _types()
	assert_gt(int(t.high), int(t.low), "catalog has two rarities")
	var got := PipBestFind.pick({t.a: 40, t.rare: 1, t.b: 12})
	assert_eq(str(got.type_id), str(t.rare), "rarest seed, even ×1")
	assert_eq(int(got.count), 1)
	assert_eq(int(got.rarity), int(t.high))


func test_same_rarity_most_pieces_wins() -> void:
	var t := _types()
	var got := PipBestFind.pick({t.a: 3, t.b: 7})
	assert_eq(str(got.type_id), str(t.b))
	assert_eq(int(got.count), 7)
	got = PipBestFind.pick({t.a: 9, t.b: 7})
	assert_eq(str(got.type_id), str(t.a))


func test_tie_breaks_by_name_then_id() -> void:
	var t := _types()
	var names := {t.a: "Zinnia", t.b: "Aster"}
	var got := PipBestFind.pick({t.a: 4, t.b: 4}, func(id: String) -> String: return str(names.get(id, id)))
	assert_eq(str(got.type_id), str(t.b), "same rarity and count → name A–Z")
	names = {t.a: "Same", t.b: "Same"}
	got = PipBestFind.pick({t.b: 4, t.a: 4}, func(id: String) -> String: return str(names.get(id, id)))
	assert_eq(str(got.type_id), str(t.a) if str(t.a) < str(t.b) else str(t.b), "then id")


func test_bubble_text() -> void:
	var find := {"type_id": "barn_tulip", "count": 3, "rarity": 1}
	assert_eq(PipBestFind.bubble_text(find, func(_id: String) -> String: return "Barn Tulip"), "Best find: Barn Tulip ×3")
	var t := _types()
	var real := PipBestFind.bubble_text({"type_id": t.a, "count": 2, "rarity": t.low})
	assert_true(real.begins_with("Best find: ") and real.ends_with(" ×2"), real)
	assert_false(real.contains("_"), "display name, not the id: %s" % real)


func test_deposit_remembers_best_find() -> void:
	var gs := get_tree().root.get_node("GameState")
	var t := _types()
	var bag_before: Dictionary = (gs.get("last_seed_bag") as Dictionary).duplicate()
	gs.set("last_seed_bag", {t.a: 5, t.rare: 2})
	gs.call("deposit_loot_to_camp")
	var find: Dictionary = gs.get("pip_best_find")
	assert_eq(str(find.get("type_id", "")), str(t.rare), "rarest seed of the run")
	assert_eq(int(find.get("count", 0)), 2)
	assert_eq((gs.get("last_seed_bag") as Dictionary).size(), 0, "loot went into the bag")
	gs.call("take_seeds_from_bag", str(t.a), 5)
	gs.call("take_seeds_from_bag", str(t.rare), 2)
	# Run bez sjemena (npr. pao odmah) → ništa, i stari nalaz se ne drži.
	gs.call("deposit_loot_to_camp")
	assert_eq(gs.get("pip_best_find"), {}, "loot without seeds → nothing")
	gs.set("last_seed_bag", bag_before)


# --- host Pipa na polju (pravi rig) ---

func _host() -> Control:
	var host: Control = FieldPipScript.new()
	add_child_autofree(host)
	var t0 := Time.get_ticks_msec()
	while host.get("actor") == null and Time.get_ticks_msec() - t0 < 8000:
		await get_tree().process_frame
	return host


func test_host_holds_seed_in_paws() -> void:
	var gs := get_tree().root.get_node("GameState")
	var rm_before := bool(gs.get("reduce_motion"))
	gs.set("reduce_motion", false)
	var host := await _host()
	assert_not_null(host.get("actor"), "field Pip rig ready")
	if host.get("actor") == null:
		gs.set("reduce_motion", rm_before)
		return
	var t := _types()
	var actor: UiPip = host.get("actor")
	var arm := actor.nodes["arm_L"] as Node2D
	var rest: Array = arm.get_meta("rest")
	host.call("set_pose", "idle", false)
	host.call("hold_seed", str(t.rare))
	await get_tree().process_frame
	assert_eq(str(host.call("held_seed_type")), str(t.rare), "Pip holds the seed")
	var seed_node: Node2D = host.call("held_seed_node")
	assert_not_null(seed_node)
	assert_eq(seed_node.get_parent(), actor.nodes["body"], "seed moves with the body")
	assert_true(seed_node.z_index > int((actor.nodes["head"] as Node2D).z_index), "seed over the chin")
	assert_true(seed_node.z_index < arm.z_index, "paws in front of the seed")
	assert_ne(arm.rotation_degrees, float(rest[1]), "paws cupped")
	# Sjeme je u kutiji Pipa (između stopala i glave).
	var p := host.get_global_transform().affine_inverse() * seed_node.get_global_transform().origin
	assert_true(p.x > host.size.x * 0.3 and p.x < host.size.x * 0.7, "seed centred: %s" % p)
	assert_true(p.y > host.size.y * 0.4 and p.y < host.size.y * 0.9, "seed at chest height: %s" % p)
	# Nova poza / klip (tap) ga spremi i spusti šape.
	host.call("play_reaction", "tap_giggle")
	assert_eq(str(host.call("held_seed_type")), "", "tap reaction: seed put away")
	assert_almost_eq(arm.rotation_degrees, float(rest[1]), 0.01, "paws back at rest")
	host.call("set_pose", "idle", false)
	host.call("hold_seed", str(t.a))
	host.call("drop_seed", true)
	assert_eq(str(host.call("held_seed_type")), "", "drop: held at once")
	gs.set("reduce_motion", rm_before)


func test_reduce_motion_drop_is_instant() -> void:
	var gs := get_tree().root.get_node("GameState")
	var rm_before := bool(gs.get("reduce_motion"))
	gs.set("reduce_motion", true)
	var host := await _host()
	if host.get("actor") == null:
		gs.set("reduce_motion", rm_before)
		fail_test("field Pip rig not ready")
		return
	var t := _types()
	host.call("set_pose", "idle", false)
	host.call("hold_seed", str(t.a))
	assert_eq(str(host.call("held_seed_type")), str(t.a), "RM: Pip still holds the seed (static)")
	host.call("drop_seed", true)
	var seed_node: Node2D = host.call("held_seed_node")
	assert_false(seed_node.visible, "RM: no shrink, gone at once")
	gs.set("reduce_motion", rm_before)

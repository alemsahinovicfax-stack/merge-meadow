extends GutTest

## FPS b24 krug 5 (greske-katalog #200): UiPip.set_view vraća već sagrađen pogled umjesto nove
## gradnje. Vraćen pogled mora biti isti kao tek sagrađen (dijelovi, okviri, playeri), a čuvani
## pogledi se oslobode sa rigom i kad se promijeni skin ili Reduce motion.


func _rig(skin_key: String = "classic", v: String = "front") -> UiPip:
	var pip := UiPip.new()
	pip.follow_equipped = false
	pip.skin = skin_key
	pip.view = v
	add_child_autofree(pip)
	return pip


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


var _auto_name := RegEx.create_from_string("@(\\w+)@\\d+")


## Sve što se crta ili svira, po putanji u stablu rig-a (auto imena bez broja instance).
func _snap(pip: UiPip) -> Array:
	var out: Array = [pip.scale, pip.view]
	_walk(pip, pip, out)
	return out


func _walk(root: Node, n: Node, out: Array) -> void:
	for c in n.get_children():
		var row: Array = [_auto_name.sub(str(root.get_path_to(c)), "@$1", true), c.get_class()]
		if c is Node2D:
			var d := c as Node2D
			row.append_array([d.position, d.rotation_degrees, d.scale, d.visible, d.modulate, d.z_index, d.z_as_relative])
		if c is Sprite2D:
			var s := c as Sprite2D
			row.append_array([s.texture, s.offset, s.centered])
		if c is AnimationPlayer:
			var p := c as AnimationPlayer
			var on := not str(p.current_animation).is_empty()
			row.append_array([p.is_playing(), str(p.current_animation), p.current_animation_position if on else -1.0, p.speed_scale, p.process_mode])
		if c is Timer:
			var t := c as Timer
			row.append_array([t.is_stopped(), t.process_mode])
		out.append(row)
		_walk(root, c, out)


func _first_diff(a: Array, b: Array) -> String:
	if a.size() != b.size():
		return "size %d vs %d" % [a.size(), b.size()]
	for i in a.size():
		if str(a[i]) != str(b[i]):
			return "%s\n vs %s" % [str(a[i]), str(b[i])]
	return ""


func test_switching_back_reuses_the_built_view() -> void:
	var pip := _rig()
	pip.set_loop("idle")
	var front_body := pip.body
	var kids := pip.get_child_count()
	pip.set_view("side")
	var side_body := pip.body
	assert_ne(side_body, front_body, "first side view is built")
	pip.set_view("front")
	assert_eq(pip.body, front_body, "front comes back without a rebuild")
	assert_eq(pip.get_child_count(), kids, "only one view is in the tree")
	assert_false(side_body.is_inside_tree(), "side waits outside the tree")
	var outside := 0
	for id in pip.nodes:
		if not (pip.nodes[id] as Node).is_inside_tree():
			outside += 1
	assert_eq(outside, 0, "nodes / sprites belong to the shown view")
	assert_true((pip.sprites.values()[0] as Node).is_inside_tree())
	pip.set_view("side")
	assert_eq(pip.body, side_body, "side comes back too")
	assert_eq(str(pip.body.current_animation), "idle", "the clip carries over as before")


func _kept_matches_fresh(skin_key: String) -> void:
	var a := _rig(skin_key)
	a.set_loop("idle")
	await get_tree().process_frame
	# Klip s rekvizitom i promjenom okvira, pa hod i nazad.
	a.play("cb_butterfly")
	a.body.advance(1.0)
	a.set_view("side")
	a.set_loop("hop")
	a.body.advance(0.4)
	a.set_view("front")
	a.set_loop("idle")
	var b := _rig(skin_key)
	b.set_loop("hop")
	b.set_loop("idle")
	assert_eq(_first_diff(_snap(a), _snap(b)), "", "%s: kept front == fresh front" % skin_key)
	for p: AnimationPlayer in [a.body, b.body]:
		p.advance(0.37)
	for p: AnimationPlayer in [a.skin_layer, b.skin_layer]:
		if p != null:
			p.advance(0.37)
	assert_eq(_first_diff(_snap(a), _snap(b)), "", "%s: same pose after 0.37 s of idle" % skin_key)


func test_kept_view_matches_a_fresh_build_classic() -> void:
	await _kept_matches_fresh("classic")


func test_kept_view_matches_a_fresh_build_knight() -> void:
	# Sir Pip: vlastiti čvorovi (ogrtač) i sloj skina.
	await _kept_matches_fresh("knight")


func test_kept_views_are_freed_with_the_rig() -> void:
	var before := _orphans()
	var pip := UiPip.new()
	pip.follow_equipped = false
	add_child(pip)
	pip.set_view("side")
	pip.set_view("front")
	assert_gt(_orphans(), before, "the side view waits outside the tree")
	pip.free()
	assert_eq(_orphans(), before, "freeing the rig frees the kept view")


func test_skin_change_drops_kept_views() -> void:
	var before := _orphans()
	var pip := _rig()
	pip.set_view("side")
	pip.set_view("front")
	pip.set_skin("blossom")
	assert_eq(_orphans(), before, "kept views of the old skin are freed")
	var body := pip.body
	pip.set_view("side")
	assert_ne(pip.body, body)
	assert_eq(pip.skin, "blossom")


func test_reduce_motion_change_rebuilds_the_kept_view() -> void:
	var gs := get_tree().root.get_node("GameState")
	var rm_before := bool(gs.get("reduce_motion"))
	gs.set("reduce_motion", false)
	var pip := _rig()
	var front_body := pip.body
	pip.set_view("side")
	gs.set("reduce_motion", true)
	pip.set_view("front")
	assert_ne(pip.body, front_body, "library differs → front is built again")
	assert_true(bool(pip.get("_lib_rm")))
	gs.set("reduce_motion", rm_before)


func test_kept_view_of_a_hidden_rig_stays_paused() -> void:
	var pip := _rig()
	pip.set_loop("idle")
	pip.set_view("side")
	pip.visible = false
	await get_tree().process_frame
	pip.set_view("front")
	assert_eq(pip.body.process_mode, Node.PROCESS_MODE_DISABLED, "kept view comes back paused")
	pip.visible = true
	assert_eq(pip.body.process_mode, Node.PROCESS_MODE_INHERIT)

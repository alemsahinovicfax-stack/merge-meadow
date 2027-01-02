## Review N-10: bake čipova Arene. Domaćin izađe iz stabla i vrati se usred bakea, pa ensure()
## pokrene novi bake: stari baker se ukloni (ne peče uporedo s novim i ne spušta mu zastavicu).
## Headless nema frame_post_draw, pa bake ovdje ne završi: test broji bakere i viewporte.
## Statični keš se vraća poslije svakog testa; save se ne dira.
extends GutTest

var _cache_was: Dictionary = {}
var _baking_was: bool = false


func before_each() -> void:
	_cache_was = ArenaChipBake._cache
	_baking_was = ArenaChipBake._baking
	ArenaChipBake._cache = {}
	ArenaChipBake._baking = false


func after_each() -> void:
	ArenaChipBake._cache = _cache_was
	ArenaChipBake._baking = _baking_was


## Frejmovi procesa (wait_frames u GUT-u broji fizikalne, a bake čeka process_frame).
func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


## Bakeri pod domaćinom koji još rade (nisu u redu za brisanje).
func _bakers(host: Node) -> Array:
	var out: Array = []
	for c in host.get_children():
		if c is ArenaChipBake and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _viewports(bakers: Array) -> int:
	var n := 0
	for b: Node in bakers:
		for c in b.get_children():
			if c is SubViewport:
				n += 1
	return n


func test_baker_back_in_the_tree_yields_to_the_new_bake() -> void:
	var host: Node = add_child_autofree(Node.new())
	ArenaChipBake.ensure(host)
	assert_eq(_bakers(host).size(), 1, "one baker")
	remove_child(host)
	assert_false(ArenaChipBake._baking, "flag drops when the baker leaves the tree")
	add_child(host)
	ArenaChipBake.ensure(host)
	assert_eq(_bakers(host).size(), 2, "ensure after re-entry starts a new bake")
	await _frames(4)
	var left := _bakers(host)
	assert_eq(left.size(), 1, "the old baker stepped aside")
	assert_eq(_viewports(left), 1, "only one bake viewport")
	assert_true(ArenaChipBake._baking, "the new bake is still running")
	ArenaChipBake.ensure(host)
	assert_eq(_bakers(host).size(), 1, "ensure while baking starts nothing")


func test_old_baker_outside_the_tree_keeps_the_new_bake_flag() -> void:
	var old_host: Node = add_child_autofree(Node.new())
	ArenaChipBake.ensure(old_host)
	remove_child(old_host)
	var new_host: Node = add_child_autofree(Node.new())
	ArenaChipBake.ensure(new_host)
	assert_eq(_bakers(new_host).size(), 1, "new bake under the new host")
	await _frames(4)
	assert_true(ArenaChipBake._baking, "old baker resuming outside the tree leaves the flag alone")
	assert_eq(_bakers(old_host).size(), 0, "the old baker removed itself")
	ArenaChipBake.ensure(new_host)
	assert_eq(_bakers(new_host).size(), 1, "no third baker")


func test_host_leaving_mid_bake_lets_ensure_start_again() -> void:
	var host: Node = add_child_autofree(Node.new())
	ArenaChipBake.ensure(host)
	await _frames(3)
	assert_eq(_viewports(_bakers(host)), 1, "bake viewport made")
	remove_child(host)
	assert_false(ArenaChipBake._baking, "flag drops (hub closed mid-bake)")
	add_child(host)
	await _frames(2)
	assert_false(ArenaChipBake._baking, "baker back in the tree without ensure does not raise the flag")
	ArenaChipBake.ensure(host)
	assert_true(ArenaChipBake._baking, "ensure starts again")

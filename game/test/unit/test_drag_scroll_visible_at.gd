## Review N-41: DragScroll.visible_at — tačka mora biti i u vidljivom dijelu roditelja koji odsijeca
## (ScrollContainer, clip_contents), kao kad GUI bira kontrolu pod prstom. TouchScroller._begin i
## SwipePager.should_block_hub_swipe_at je koriste, pa traka odskrolana van liste ne hvata dodir.
extends GutTest

const DRAG_SCROLL := preload("res://scripts/ui/drag_scroll.gd")


func _box(parent: Node, pos: Vector2, size: Vector2, clip: bool = false) -> Control:
	var c := Control.new()
	c.position = pos
	c.size = size
	c.clip_contents = clip
	parent.add_child(c)
	return c


func test_point_outside_the_control_is_false() -> void:
	var root := _box(self, Vector2.ZERO, Vector2(400, 400))
	autofree(root)
	var c := _box(root, Vector2(10, 10), Vector2(50, 50))
	assert_true(DRAG_SCROLL.visible_at(c, Vector2(30, 30)), "inside")
	assert_false(DRAG_SCROLL.visible_at(c, Vector2(80, 30)), "outside")
	assert_false(DRAG_SCROLL.visible_at(null, Vector2(30, 30)), "null control")


func test_clip_contents_parent_cuts_the_child() -> void:
	var root := _box(self, Vector2.ZERO, Vector2(600, 600))
	autofree(root)
	var clip := _box(root, Vector2(0, 0), Vector2(100, 100), true)
	var child := _box(clip, Vector2(150, 0), Vector2(50, 50))
	assert_false(DRAG_SCROLL.visible_at(child, Vector2(170, 20)), "child drawn outside a clipping parent")
	clip.clip_contents = false
	assert_true(DRAG_SCROLL.visible_at(child, Vector2(170, 20)), "same child, parent does not clip")


func test_rail_scrolled_out_of_its_list() -> void:
	var root := _box(self, Vector2.ZERO, Vector2(600, 1200))
	autofree(root)
	var list := ScrollContainer.new()
	list.position = Vector2(0, 400)
	list.size = Vector2(500, 300)
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(list)
	var content := Control.new()
	content.custom_minimum_size = Vector2(500, 1400)
	list.add_child(content)
	var rail := _box(content, Vector2(0, 100), Vector2(500, 120))
	await wait_frames(2)
	var on_rail := rail.get_global_rect().get_center()
	assert_true(DRAG_SCROLL.visible_at(rail, on_rail), "rail inside the visible part of the list")
	list.scroll_vertical = 300
	await wait_frames(2)
	on_rail = rail.get_global_rect().get_center()
	assert_true(on_rail.y < list.get_global_rect().position.y, "setup: the rail sits above the list now")
	assert_false(DRAG_SCROLL.visible_at(rail, on_rail), "rail scrolled out of its list")
	# ScrollContainer odsijeca i kad mu neko ugasi clip_contents.
	list.clip_contents = false
	assert_false(DRAG_SCROLL.visible_at(rail, on_rail), "ScrollContainer still counts as clipping")


func test_top_level_and_canvas_layer_stop_the_walk() -> void:
	var root := _box(self, Vector2.ZERO, Vector2(600, 600))
	autofree(root)
	var clip := _box(root, Vector2(0, 0), Vector2(100, 100), true)
	var free_child := _box(clip, Vector2(150, 0), Vector2(50, 50))
	free_child.top_level = true
	free_child.global_position = Vector2(150, 0)
	assert_true(DRAG_SCROLL.visible_at(free_child, Vector2(170, 20)), "top_level is not clipped by its parent")
	var layer := CanvasLayer.new()
	clip.add_child(layer)
	var on_layer := _box(layer, Vector2(300, 300), Vector2(50, 50))
	assert_true(DRAG_SCROLL.visible_at(on_layer, Vector2(320, 320)), "a CanvasLayer is not clipped by a Control above it")

extends GutTest

## FPS b24 krug 4 (greske-katalog #192, #193): skriven oblačić s poklonom i skriven Pip rig ne rade
## (zatvoreno polje, skriven Level Path, pregled u Ormaru), a kad se opet vide, nastave gdje su stali.


func _rig(parent: Node = null) -> UiPip:
	var pip := UiPip.new()
	pip.follow_equipped = false
	if parent == null:
		add_child_autofree(pip)
	else:
		parent.add_child(pip)
	pip.set_loop("idle")
	return pip


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


func _parts(pip: UiPip) -> Array:
	var out: Array = []
	for p: Node in [pip.skin_layer, pip.body, pip.overlay, pip.get_node_or_null("IdleDetail")]:
		if p != null:
			out.append(p)
	return out


func test_hidden_rig_stops_and_resumes_at_the_same_phase() -> void:
	var pip := _rig()
	await _frames(2)
	assert_eq(pip.body.process_mode, Node.PROCESS_MODE_INHERIT, "visible rig runs")
	pip.visible = false
	await _frames(1)
	for p: Node in _parts(pip):
		assert_eq(p.process_mode, Node.PROCESS_MODE_DISABLED, "%s stops while hidden" % p.name)
	var at := pip.body.current_animation_position
	await _frames(4)
	assert_eq(pip.body.current_animation_position, at, "idle loop holds its phase while hidden")
	assert_eq(str(pip.body.current_animation), "idle")
	pip.visible = true
	for p: Node in _parts(pip):
		assert_eq(p.process_mode, Node.PROCESS_MODE_INHERIT, "%s runs again at once" % p.name)
	await _frames(3)
	assert_ne(pip.body.current_animation_position, at, "loop continues after showing")


func test_hidden_parent_stops_the_rig_too() -> void:
	var holder := Node2D.new()
	add_child_autofree(holder)
	var pip := _rig(holder)
	await _frames(2)
	holder.visible = false
	await _frames(1)
	assert_eq(pip.body.process_mode, Node.PROCESS_MODE_DISABLED, "parent hidden → rig stops")
	holder.visible = true
	assert_eq(pip.body.process_mode, Node.PROCESS_MODE_INHERIT)


func test_rig_hidden_from_the_start_never_runs() -> void:
	var holder := Node2D.new()
	holder.visible = false
	add_child_autofree(holder)
	var pip := _rig(holder)
	await _frames(1)
	assert_eq(pip.body.process_mode, Node.PROCESS_MODE_DISABLED)


func test_one_shot_finishes_before_the_pause() -> void:
	var pip := _rig()
	await _frames(2)
	watch_signals(pip.body)
	pip.play("binky")
	await _frames(1)
	assert_eq(str(pip.body.current_animation), "binky")
	pip.visible = false
	await _frames(1)
	assert_signal_emitted(pip.body, "animation_finished", "binky ends before the pause")
	var args: Variant = get_signal_parameters(pip.body, "animation_finished")
	assert_eq(str(args[0]) if args is Array and not (args as Array).is_empty() else "", "binky")
	assert_eq(str(pip.body.current_animation), "idle", "back in the loop, so showing does not replay the clip")
	pip.visible = true
	await _frames(2)
	assert_eq(str(pip.body.current_animation), "idle")


func test_clip_played_while_hidden_ends_at_frame_end() -> void:
	var pip := _rig()
	pip.visible = false
	await _frames(2)
	watch_signals(pip.body)
	pip.play_then_pose("binky", "idle")
	await _frames(1)
	assert_signal_emitted(pip.body, "animation_finished", "clip done as if it had played hidden")
	assert_true(pip.still, "play_then_pose reached its pose")


func test_rebuild_while_hidden_keeps_the_pause() -> void:
	var pip := _rig()
	pip.visible = false
	await _frames(1)
	pip.set_view("side")
	assert_eq(pip.body.process_mode, Node.PROCESS_MODE_DISABLED, "new players of a hidden rig start stopped")
	pip.visible = true
	assert_eq(pip.body.process_mode, Node.PROCESS_MODE_INHERIT)


func test_gift_bubble_in_a_hidden_field_does_not_process() -> void:
	var field := Control.new()
	field.visible = false
	add_child_autofree(field)
	var host := Control.new()
	field.add_child(host)
	var bubble := PipGiftBubble.new()
	bubble.set_kind(PipGiftBubble.KIND_DAILY)
	host.add_child(bubble)
	await _frames(1)
	assert_true(bubble.visible, "the bubble itself is shown (a gift is waiting)")
	assert_false(bubble.is_processing(), "but the field is closed, so no sway")
	field.visible = true
	assert_true(bubble.is_processing(), "field open → sways")
	field.visible = false
	assert_false(bubble.is_processing())

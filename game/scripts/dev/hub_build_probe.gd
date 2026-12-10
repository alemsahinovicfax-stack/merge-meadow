extends SceneTree

## FIX-TEL-6c: koliko traje gradnja huba poslije runa i šta u njoj košta (laptop, prozor).
## Run scena 3 s, pa hub (Camp kao početna) — svaki korak posebno: load scene, instantiate,
## add_child (+ _ready), i load + instantiate svake stranice.

const MetaHubPages := preload("res://scripts/meta/meta_hub_pages.gd")


func _initialize() -> void:
	call_deferred("_run")


func _ms(t0: int) -> float:
	return float(Time.get_ticks_usec() - t0) / 1000.0


func _run() -> void:
	var gs: Node = get_root().get_node("GameState")
	gs.set("tutorial_complete", true)
	change_scene_to_file("res://scenes/run/run_scene.tscn")
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 3000:
		await process_frame
	var t0 := Time.get_ticks_usec()
	current_scene.queue_free()
	await process_frame
	print("free run scene: %.1f ms" % _ms(t0))
	for i in MetaHubPages.PAGE_COUNT:
		var p := Time.get_ticks_usec()
		var packed := load(MetaHubPages.PAGE_SCENES[i]) as PackedScene
		var l := _ms(p)
		p = Time.get_ticks_usec()
		var inst := packed.instantiate()
		var ins := _ms(p)
		inst.free()
		print("page %-8s load %7.1f ms  instantiate %6.1f ms" % [MetaHubPages.PAGE_LABELS[i], l, ins])
	t0 = Time.get_ticks_usec()
	var hub_packed := load("res://scenes/meta/meta_hub.tscn") as PackedScene
	print("hub load: %.1f ms" % _ms(t0))
	gs.set("meta_hub_pending_page", MetaHubPages.CAMP)
	t0 = Time.get_ticks_usec()
	var hub := hub_packed.instantiate()
	print("hub instantiate: %.1f ms" % _ms(t0))
	t0 = Time.get_ticks_usec()
	get_root().add_child(hub)
	print("hub add_child + _ready: %.1f ms" % _ms(t0))
	t0 = Time.get_ticks_usec()
	await process_frame
	print("first hub frame (deferred boot: Camp + neighbours): %.1f ms" % _ms(t0))
	t0 = Time.get_ticks_usec()
	await process_frame
	print("second frame: %.1f ms" % _ms(t0))
	quit(0)

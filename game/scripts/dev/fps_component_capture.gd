extends SceneTree

## Dev (FPS b24): slike pojedinačnih animiranih elemenata u zadanoj fazi animacije, da se
## optimizacija crtanja (crtež → slojevi s transformacijom) provjeri piksel po piksel.
## Element se renderuje sam u SubViewportu s neprozirnom pozadinom; faza se postavi ručno, a
## `_process` elementa je ugašen (ne ide dalje sam).
##   MM_OUT=<folder>            — snimi PNG-ove (prije izmjene u jedan folder, poslije u drugi)
##   MM_COMPARE=<folder>        — uporedi sa snimljenim: najveća razlika kanala i broj različitih piksela
##   MM_PARTS=bubble,card,flower — samo ovi dijelovi (zadano svi)
## Pokretanje BEZ --headless (treba renderer), prozor van ekrana:
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##     -s res://scripts/dev/fps_component_capture.gd

const BG := Color(0.42, 0.55, 0.36)

var _out := ""
var _cmp := ""
var _parts := ""
var _fails := 0
var _shots := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_out = OS.get_environment("MM_OUT")
	_cmp = OS.get_environment("MM_COMPARE")
	_parts = OS.get_environment("MM_PARTS")
	if not _out.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	if _want("bubble"):
		await _gift_bubbles()
	if _want("card"):
		await _gift_cards()
	if _want("flower"):
		await _flowers()
	print("CAPTURE done: %d shots, %d differ" % [_shots, _fails])
	quit(1 if _fails > 0 else 0)


func _want(part: String) -> bool:
	return _parts.is_empty() or part in _parts.split(",")


func _viewport(size: Vector2i) -> SubViewport:
	var svp := SubViewport.new()
	svp.size = size
	svp.transparent_bg = false
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(svp)
	var bg := ColorRect.new()
	bg.color = BG
	bg.size = Vector2(size)
	svp.add_child(bg)
	return svp


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _shot(svp: SubViewport, name: String) -> void:
	await RenderingServer.frame_post_draw
	await _frames(1)
	await RenderingServer.frame_post_draw
	var img := svp.get_texture().get_image()
	_shots += 1
	if not _out.is_empty():
		img.save_png(_out.path_join(name + ".png"))
	if not _cmp.is_empty():
		var ref := Image.load_from_file(_cmp.path_join(name + ".png"))
		if ref == null or ref.get_size() != img.get_size():
			print("CAPTURE %-40s MISSING / SIZE" % name)
			_fails += 1
			return
		ref.convert(img.get_format())
		var worst := 0.0
		var diff := 0
		for y in img.get_height():
			for x in img.get_width():
				var a := img.get_pixel(x, y)
				var b := ref.get_pixel(x, y)
				var d := maxf(maxf(absf(a.r - b.r), absf(a.g - b.g)), maxf(absf(a.b - b.b), absf(a.a - b.a)))
				if d > 0.0:
					diff += 1
					worst = maxf(worst, d)
		var tag := "SAME" if diff == 0 else "DIFF"
		if diff > 0:
			_fails += 1
		print("CAPTURE %-40s %s  pixels %d  max %.1f/255" % [name, tag, diff, worst * 255.0])


## Oblačić s poklonom iznad Pipa (G4 / G3): obje vrste, obje strane, faze njihanja.
func _gift_bubbles() -> void:
	for kind in ["daily", "comeback"]:
		for left in [false, true]:
			var svp := _viewport(Vector2i(300, 220))
			var field := Control.new()
			field.size = Vector2(1000, 400)
			svp.add_child(field)
			var host := Control.new()
			host.size = Vector2(190, 190)
			# Desni rub polja → oblačić lijevo od glave.
			host.position = Vector2(760.0 if left else 200.0, 60.0)
			field.add_child(host)
			# Polje 1000 px, prikaz 300: pomakni polje da se oblačić vidi.
			field.position = Vector2(-host.position.x + 40.0, 0.0)
			var bubble := PipGiftBubble.new()
			host.add_child(bubble)
			bubble.set_kind(kind)
			await _frames(2)
			bubble.set_process(false)
			for ph in [0.0, 0.21, 0.4, 0.63, 1.05, 1.37]:
				bubble.set("_t", ph)
				bubble.call("_process", 0.0)
				await _shot(svp, "bubble_%s_%s_%02d" % [kind, "left" if left else "right", int(ph * 100.0)])
			svp.queue_free()
			await _frames(1)


## Pločica dnevnog poklona na Home polju: spreman (njiše se), uzet, zaključan; sa i bez sjene.
func _gift_cards() -> void:
	for state in ["ready", "open", "locked"]:
		for drop in [false, true]:
			var svp := _viewport(Vector2i(220, 220))
			var card := HomeGiftCard.new()
			card.position = Vector2(20, 20)
			svp.add_child(card)
			card.claimable = state == "ready"
			card.locked = state == "locked"
			card.drop = drop
			# Tačka obavijesti svjetluca u shaderu (TIME) — nije dio onoga što se poredi.
			card.notify_dot().visible = false
			await _frames(2)
			card.set_process(false)
			var phases: Array = [0.0, 0.3, 0.6, 1.5, 2.1] if state == "ready" else [0.0]
			for ph in phases:
				card.set("_sway_t", ph)
				card.call("_process", 0.0)
				await _shot(svp, "card_%s_%s_%03d" % [state, "drop" if drop else "flat", int(ph * 100.0)])
			svp.queue_free()
			await _frames(1)


## Cvijet polja sezone: kit (tekstura) i proceduralni crtež, ★1–★3, sivi izdanak, tamni kit;
## njihanje, naklon i skala rasporeda; mirni znak „spreman" (Reduce motion: sjaj iza, iskrice ispred).
func _flowers() -> void:
	var gs: Node = get_root().get_node_or_null("GameState")
	var rm0: Variant = gs.get("reduce_motion") if gs != null else null
	var defs: Array = SeasonCatalog.all_defs()
	var cases: Array = []
	for d in [defs[0], defs[defs.size() - 1]]:
		var def: SeasonDef = d
		var dark := UiSeasons.is_dark(def.id)
		for crop in [true, false]:
			cases.append([def.seed_type_ids[0], 3, false, crop, dark, false])
		cases.append([def.seed_type_ids[1], 2, false, true, dark, false])
		cases.append([def.seed_type_ids[0], 1, true, true, dark, false])
		cases.append([def.seed_type_ids[0], 3, false, true, dark, true])
	for c in cases:
		var svp := _viewport(Vector2i(220, 220))
		var fl := SeasonFieldFlower.new()
		fl.dark_kit = bool(c[4])
		fl.crop_fill = bool(c[3])
		fl.shadow_color = Color(0, 0, 0.04, 0.32) if bool(c[4]) else UiHomeField.FLOWER_SHADOW
		fl.position = Vector2(50, 60)
		svp.add_child(fl)
		fl.setup_spot(str(c[0]), 120.0, int(c[1]))
		if bool(c[2]):
			fl.set_stage(1, true)
		if bool(c[5]) and gs != null:
			# Mirni znak (bez shadera, deterministički): Reduce motion + polje prima tapove.
			gs.set("reduce_motion", true)
			fl.set_ready_cue_allowed(true)
		await _frames(2)
		var tag := "flower_%s_t%d%s%s%s%s" % [str(c[0]), int(c[1]), "_grey" if bool(c[2]) else "",
			"_kit" if bool(c[3]) else "_proc", "_dark" if bool(c[4]) else "", "_cue" if bool(c[5]) else ""]
		var poses: Array = [[0.0, 1.0, 0.0], [2.4, 1.0, 0.0], [-3.0, 0.85, 0.0], [1.2, 1.0, 0.5]]
		for pose in poses:
			fl.set_layout_scale(float(pose[1]))
			fl.set_sway(float(pose[0]))
			if float(pose[2]) > 0.0:
				fl.call("_set_bow", float(pose[2]))
			await _shot(svp, "%s_%s" % [tag, str(poses.find(pose))])
		if gs != null and rm0 != null:
			gs.set("reduce_motion", rm0)
		svp.queue_free()
		await _frames(1)


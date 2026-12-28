extends SceneTree

## Dev (memorija): mali pokusi bez huba — koliko košta backbuffer (clip_children), glyph keš fonta
## po veličini i koliko traje ponovno crtanje glifova kad se keš obriše.
##   godot --path game --rendering-driver opengl3 --audio-driver Dummy --position -12000,-12000 \
##         --resolution 64x64 -s res://scripts/dev/mem_probe.gd

const SIZES_900: Array[int] = [16, 26, 28, 30, 32, 34, 36, 38, 40, 44, 46, 48, 50, 52, 54, 56, 60, 72, 76, 80, 96]
const SIZES_800: Array[int] = [16, 30, 32, 36, 40, 44, 56]
const SIZES_700: Array[int] = [16, 34, 36, 38]
const TEXT := "Merge Meadow 0123456789 Shop Journal Home Camp Arena Seeds Coins Level Play Claim Daily Gift +x/!?"

var _svp: SubViewport


func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(64, 64))
	DisplayServer.window_set_position(Vector2i(-12000, -12000))
	call_deferred("_run")


func _tex() -> float:
	return Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0


func _static() -> float:
	return OS.get_static_memory_usage() / 1048576.0


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	_svp = SubViewport.new()
	_svp.size = Vector2i(1080, 1920)
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_svp)
	await _frames(3)
	var t0 := _tex()
	print("PROBE prazno teksture %.2f MB static %.2f MB" % [t0, _static()])

	# 1) clip_children: canvas group → backbuffer render targeta.
	var clip := Control.new()
	clip.size = Vector2(300, 300)
	clip.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var cr := ColorRect.new()
	cr.size = Vector2(400, 400)
	cr.color = Color.RED
	clip.add_child(cr)
	_svp.add_child(clip)
	await _frames(4)
	var t1 := _tex()
	print("PROBE clip_children backbuffer +%.2f MB" % (t1 - t0))
	clip.queue_free()
	await _frames(3)
	print("PROBE poslije brisanja clip čvora teksture %.2f MB (backbuffer ostaje: %s)" % [_tex(), str(_tex() - t0 > 1.0)])

	# 1b) Da li GLES3 sam dodaje mipmape LA8 teksturi (ImageTexture bez mipmapa)?
	var ta := _tex()
	var im := Image.create_empty(1024, 1024, false, Image.FORMAT_LA8)
	var it := ImageTexture.create_from_image(im)
	await _frames(1)
	print("PROBE ImageTexture 1024² LA8 bez mipmapa: +%.3f MB (2,000 = bez, 2,667 = s mipmapama)" % (_tex() - ta))
	it = null
	await _frames(1)
	var font_file: FontFile = UiStage.NUNITO
	print("PROBE Nunito generate_mipmaps=%s antialiasing=%d subpixel=%d hinting=%d oversampling=%.2f msdf=%s" % [
		str(font_file.generate_mipmaps), font_file.antialiasing, font_file.subpixel_positioning, font_file.hinting,
		font_file.oversampling, str(font_file.multichannel_signed_distance_field)])
	# Jedan label 80 px = jedna 1024² tekstura glifova.
	var t80 := _tex()
	var l80 := Label.new()
	l80.text = "Merge 0123"
	UiStage.style(l80, 900, 80, Color.BLACK)
	_svp.add_child(l80)
	await _frames(3)
	print("PROBE jedan label 900/80 px: teksture +%.3f MB" % (_tex() - t80))
	for ci in font_file.get_cache_count():
		for sz in font_file.get_size_cache_list(ci):
			for ti in font_file.get_texture_count(ci, sz):
				var gi := font_file.get_texture_image(ci, sz, ti)
				if gi != null:
					print("PROBE   glyph slika %dx%d f%d mipmapa %d" % [gi.get_width(), gi.get_height(), gi.get_format(), gi.get_mipmap_count()])
	l80.queue_free()
	await _frames(2)
	for ci in font_file.get_cache_count():
		font_file.clear_size_cache(ci)
	await _frames(2)

	# 2) Glyph keš: labeli u svim veličinama Homea / runa.
	var holder := VBoxContainer.new()
	_svp.add_child(holder)
	var tb := _tex()
	var sb := _static()
	var t_us := Time.get_ticks_usec()
	_labels(holder)
	await _frames(3)
	var first_ms := float(Time.get_ticks_usec() - t_us) / 1000.0
	print("PROBE font prvi put: %.1f ms (3 frejma), teksture +%.2f MB, static +%.2f MB" % [first_ms, _tex() - tb, _static() - sb])
	for row in _per_size(font_file):
		print(row)

	# 3) Obriši keš (kao pri ulasku u run) i izmjeri ponovno crtanje istih labela.
	var tc := _tex()
	var sc := _static()
	for ci in font_file.get_cache_count():
		font_file.clear_size_cache(ci)
	await _frames(2)
	print("PROBE poslije clear_size_cache: teksture %.2f MB (−%.2f), static %.2f MB (−%.2f)" % [_tex(), tc - _tex(), _static(), sc - _static()])
	for c in holder.get_children():
		c.queue_free()
	await _frames(2)
	var reps: Array[float] = []
	for rep in 3:
		for ci in font_file.get_cache_count():
			font_file.clear_size_cache(ci)
		var t2 := Time.get_ticks_usec()
		_labels(holder)
		# Oblikovanje (i crtanje glifova) se dešava pri prvom računanju veličine / crtanju.
		for c in holder.get_children():
			(c as Label).get_minimum_size()
		var shape_ms := float(Time.get_ticks_usec() - t2) / 1000.0
		reps.append(shape_ms)
		await _frames(2)
		for c in holder.get_children():
			c.queue_free()
		await _frames(2)
	print("PROBE ponovno crtanje glifova (svih %d veličina, %d znakova teksta): %s ms" % [
		SIZES_900.size() + SIZES_800.size() + SIZES_700.size(), TEXT.length(), str(reps)])
	# Isto bez brisanja keša (samo oblikovanje), za poređenje.
	var warm: Array[float] = []
	for rep in 3:
		var t3 := Time.get_ticks_usec()
		_labels(holder)
		for c in holder.get_children():
			(c as Label).get_minimum_size()
		warm.append(float(Time.get_ticks_usec() - t3) / 1000.0)
		await _frames(2)
		for c in holder.get_children():
			c.queue_free()
		await _frames(2)
	print("PROBE isto s toplim kešom: %s ms" % str(warm))
	quit(0)


func _labels(holder: Control) -> void:
	for pair in [[900, SIZES_900], [800, SIZES_800], [700, SIZES_700]]:
		for px in pair[1]:
			var l := Label.new()
			l.text = TEXT
			UiStage.style(l, int(pair[0]), int(px), Color.BLACK)
			holder.add_child(l)


func _per_size(font: FontFile) -> Array[String]:
	var out: Array[String] = []
	var seen := {}
	var by_size := {}
	for ci in font.get_cache_count():
		for sz in font.get_size_cache_list(ci):
			for ti in font.get_texture_count(ci, sz):
				var img := font.get_texture_image(ci, sz, ti)
				if img == null or seen.has(img.get_instance_id()):
					continue
				seen[img.get_instance_id()] = true
				var k := "w%s px%d" % [str(font.get_variation_coordinates(ci).values()), sz.x]
				by_size[k] = String(by_size.get(k, "")) + " %dx%d" % [img.get_width(), img.get_height()]
	var keys := by_size.keys()
	keys.sort()
	for k in keys:
		out.append("  PROBE %s:%s" % [k, by_size[k]])
	return out

extends SceneTree

## Dev (FPS b24): CPU cijena jednog kadra ambijenta (SeasonAmbient.append_frame — Home polje i run
## pozovu ga jednom po frejmu) za svih 8 sezona, polje (1080 × 1920) i run. Headless:
##   godot --headless --path game -s res://scripts/dev/ambient_cpu_bench.gd
## Ispisuje µs po pozivu (minimum od 5 serija po 300 poziva) i kontrolni zbir izlaza (tačke, boje,
## indeksi) za niz vremena — isti zbir prije i poslije optimizacije = isti crtež.

const SERIES := 5
const CALLS := 300


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var total_min := 0.0
	var sums := PackedStringArray()
	for d in SeasonCatalog.all_defs():
		var id: String = d.id
		var field_parts := SeasonAmbient.build_parts(UiSeasons.ambient(id))
		var run_parts := SeasonAmbient.build_parts(UiSeasons.run_def(id).get("ambient", {}))
		for kind in ["field", "run"]:
			var parts: Array = field_parts if kind == "field" else run_parts
			if parts.is_empty():
				continue
			var rect := Rect2(Vector2.ZERO, Vector2(1080, 1920))
			var k := 1.0
			var best := INF
			for _s in SERIES:
				var t0 := Time.get_ticks_usec()
				for i in CALLS:
					var pts := PackedVector2Array()
					var cols := PackedColorArray()
					var idx := PackedInt32Array()
					SeasonAmbient.append_frame(parts, 0.016 * i, rect, k, 1.0, false, pts, cols, idx)
				best = minf(best, float(Time.get_ticks_usec() - t0) / CALLS)
			total_min += best
			# Kontrolni zbir: 240 vremena (4 s), uključujući trenutke kad su čestice nevidljive.
			var ctx := HashingContext.new()
			ctx.start(HashingContext.HASH_MD5)
			var max_pts := 0
			var max_idx := 0
			for i in 240:
				var pts := PackedVector2Array()
				var cols := PackedColorArray()
				var idx := PackedInt32Array()
				SeasonAmbient.append_frame(parts, 0.0167 * i + 0.003, rect, k, 0.8, false, pts, cols, idx)
				max_pts = maxi(max_pts, pts.size())
				max_idx = maxi(max_idx, idx.size())
				ctx.update(pts.to_byte_array())
				ctx.update(cols.to_byte_array())
				ctx.update(idx.to_byte_array())
			# Mirno stanje (Reduce motion) — isti put kroz kod.
			var pts2 := PackedVector2Array()
			var cols2 := PackedColorArray()
			var idx2 := PackedInt32Array()
			SeasonAmbient.append_frame(parts, 1.0, rect, k, 1.0, true, pts2, cols2, idx2)
			ctx.update(pts2.to_byte_array())
			ctx.update(cols2.to_byte_array())
			ctx.update(idx2.to_byte_array())
			var md5 := ctx.finish().hex_encode()
			sums.append(md5)
			print("AMBIENT %-16s %-5s parts %2d  verts %4d  idx %5d  %7.1f µs/frame  sum %s" % [
				id, kind, parts.size(), max_pts, max_idx, best, md5.substr(0, 12)])
	var all := HashingContext.new()
	all.start(HashingContext.HASH_MD5)
	all.update("|".join(sums).to_utf8_buffer())
	print("AMBIENT total %.1f µs (zbir minimuma) · all sum %s" % [total_min, all.finish().hex_encode()])
	quit(0)

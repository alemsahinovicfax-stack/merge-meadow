extends SceneTree

## Dev (krug 5, § 10.10): VRAM kompresija pečenih bina i pejzaža redizajna — koliko memorije štedi i
## kako izgleda gradijent neba. Ne uvezuje se u igru.
## Ulaz: pečene slike iz keša bencha (user://rb_cache ili MM_RB_CACHE): bina Pip Blossom iza Pipa
## (sky + back + ground + side) i sloj ispred (prozirni rubovi), pejzaž kartice sezone (sky + far, Seasons lista / Journal hero) i krilo
## pejzaža snimka runa (Looks). Svaka se kompresuje kao uvoz „VRAM Compressed" — isti kompresori kao
## import (desktop: S3TC = normalno, BPTC = high quality; telefon: ETC2 = normalno, ASTC 4×4 = high
## quality; ASTC 8×8 = najmanje), dekompresuje (tako je GPU prikaže) i snimi cijela kao PNG + JSON
## (bajtovi u VRAM-u, vrijeme kompresije). Isječke 1:1, razlike i metrike pravi
## scripts/perf/redesign_vram_sheet.py.
##   godot --headless --path game --audio-driver Dummy -s res://scripts/dev/redesign_vram_crops.gd
## Env: MM_SHOTS=izlazni folder (obavezno) · MM_RB_CACHE=folder keša (zadano user://rb_cache) ·
## MM_VRAM_ALIGN=1: slika se prvo odsiječe na višekratnik 8 (bez preuzorkovanja) i dobije „_a8" u imenu —
## Godot sliku čija strana nije višekratnik bloka dopuni (S3TC, BPTC, ETC2) ili skalira (ASTC), a skaliranje
## samo po sebi zamuti ivice (vidi redesign_vram_sheet.py, kolona „veličina u GPU-u").

const SOURCES := [
	"blossom_behind_1306.png",
	"blossom_front_1306.png",
	"country_bloom_back_full_941.png",
	"moonlit_warren_back_full_941.png",
	"land_moonlit_warren_back_L_1959.png",
]
## [oznaka, način, ASTC blok]
const FORMATS := [
	["s3tc", Image.COMPRESS_S3TC, Image.ASTC_FORMAT_4x4],
	["bptc", Image.COMPRESS_BPTC, Image.ASTC_FORMAT_4x4],
	["etc2", Image.COMPRESS_ETC2, Image.ASTC_FORMAT_4x4],
	["astc4x4", Image.COMPRESS_ASTC, Image.ASTC_FORMAT_4x4],
	["astc8x8", Image.COMPRESS_ASTC, Image.ASTC_FORMAT_8x8],
]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var out := OS.get_environment("MM_SHOTS")
	if out.is_empty():
		print("VRAM CROPS FAIL: MM_SHOTS nije postavljen")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	var src_dir := OS.get_environment("MM_RB_CACHE")
	if src_dir.is_empty():
		src_dir = ProjectSettings.globalize_path("user://rb_cache")
	var report: Array = []
	var fails := 0
	for name: String in SOURCES:
		var path := src_dir.path_join(name)
		if not FileAccess.file_exists(path):
			print("VRAM: nema %s" % path)
			fails += 1
			continue
		var img := Image.load_from_file(path)
		if img == null or img.is_empty():
			fails += 1
			continue
		img.convert(Image.FORMAT_RGBA8)
		var base := name.get_basename()
		if OS.get_environment("MM_VRAM_ALIGN") == "1":
			img = img.get_region(Rect2i(0, 0, img.get_width() / 8 * 8, img.get_height() / 8 * 8))
			base += "_a8"
		img.save_png(out.path_join("%s__rgba8.png" % base))
		var entry := {"source": name, "aligned": base.ends_with("_a8"), "w": img.get_width(), "h": img.get_height(),
			"rgba8_bytes": img.get_data_size(), "opaque": not img.detect_alpha(), "formats": {}}
		for f: Array in FORMATS:
			var tag: String = f[0]
			var c := img.duplicate() as Image
			var t0 := Time.get_ticks_usec()
			var err := c.compress(f[1], Image.COMPRESS_SOURCE_SRGB, f[2])
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			if err != OK or not c.is_compressed():
				print("VRAM: %s %s kompresija nije uspjela (%s)" % [base, tag, error_string(err)])
				entry["formats"][tag] = {"ok": false}
				fails += 1
				continue
			var fmt := c.get_format()
			var bytes := c.get_data_size()
			var d := c.duplicate() as Image
			if d.decompress() != OK:
				print("VRAM: %s %s dekompresija nije uspjela" % [base, tag])
				entry["formats"][tag] = {"ok": false}
				fails += 1
				continue
			d.convert(Image.FORMAT_RGBA8)
			d.save_png(out.path_join("%s__%s.png" % [base, tag]))
			entry["formats"][tag] = {"ok": true, "format": fmt, "bytes": bytes, "compress_ms": ms,
				"ratio": float(img.get_data_size()) / maxf(1.0, float(bytes))}
			print("VRAM %-38s %-8s %6.2f MB -> %5.2f MB (x%.1f, format %d, %.0f ms)" % [
				base, tag, img.get_data_size() / 1048576.0, bytes / 1048576.0,
				float(img.get_data_size()) / maxf(1.0, float(bytes)), fmt, ms])
		report.append(entry)
	var features := {}
	for ftr in ["s3tc", "bptc", "etc2", "astc"]:
		features[ftr] = RenderingServer.has_os_feature(ftr)
	# Headless (bez prozora) nema pravog renderera: podrška formata se tada ne zna (vidi bench s MM_VRAM).
	var doc := {"gpu": RenderingServer.get_video_adapter_name(), "display": DisplayServer.get_name(),
		"renderer_features": features, "images": report}
	var fj := FileAccess.open(out.path_join("vram.json"), FileAccess.WRITE)
	if fj != null:
		fj.store_string(JSON.stringify(doc, "  "))
		fj.close()
	print("VRAM CROPS %s (%d slika, %d grešaka) -> %s" % ["OK" if fails == 0 else "FAIL", report.size(), fails, out])
	quit(0 if fails == 0 else 1)

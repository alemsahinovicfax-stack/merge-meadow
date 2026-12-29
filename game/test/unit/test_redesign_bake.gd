## U5 · Art: čiste funkcije alata za pečenje (scripts/dev/redesign_bake.gd) — poravnanje na blok,
## rezanje / izvlačenje SVG elemenata po id-u, kadar u tačnoj veličini, parametri uvoza (nepoznat predložak =
## greška, N-34), zastarjele slike i --prune (N-35).
extends GutTest

const BAKE := preload("res://scripts/dev/redesign_bake.gd")

const SVG := """<svg xmlns="http://www.w3.org/2000/svg" width="100" height="50" viewBox="-10 0 100 50"><defs><linearGradient id="g" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="0" y2="50"><stop offset="0" stop-color="#ff0000"/><stop offset="1" stop-color="#0000ff"/></linearGradient></defs><g id="layer-sky"><path d="M-10 0L90 0L90 50L-10 50Z" fill="url(#g)"/><g transform="translate(40 0)"><g id="cloud-1"><path d="M0 10L20 10L20 20L0 20Z" fill="#ffffff"/></g></g><path id="cloud-2b" d="M60 30L70 30L70 40L60 40Z" fill="#ffffff"/></g></svg>"""


func test_align_rect_grows_to_block_from_anchor() -> void:
	var r := Rect2i(0, 0, 1016, 677)
	assert_eq(BAKE.align_rect(r, 4, "top-left"), Rect2i(0, 0, 1016, 680))
	assert_eq(BAKE.align_rect(r, 4, "bottom"), Rect2i(0, -3, 1016, 680), "višak ide gore")
	assert_eq(BAKE.align_rect(Rect2i(5, 5, 9, 9), 4, "center"), Rect2i(4, 4, 12, 12), "višak 3: 1 lijevo / gore, 2 desno / dolje")
	assert_eq(BAKE.align_rect(Rect2i(0, 0, 370, 460), 1, "top-left"), Rect2i(0, 0, 370, 460), "align 1 ne mijenja")


func test_viewbox_parsed() -> void:
	assert_eq(BAKE.viewbox(SVG), Rect2(-10, 0, 100, 50))
	assert_eq(BAKE.viewbox("<svg></svg>"), Rect2())


func test_find_and_cut_elements_by_id() -> void:
	var els: Array = BAKE.find_elements(SVG, "cloud-\\d+[^\"]*")
	assert_eq(els.size(), 2)
	assert_eq(str(els[0]["id"]), "cloud-1")
	assert_eq(str(els[1]["id"]), "cloud-2b")
	var cut: String = BAKE.cut_elements(SVG, "cloud-\\d+[^\"]*")
	assert_false(cut.contains("cloud-"), "oba oblaka izbačena")
	assert_true(cut.contains("id=\"layer-sky\""), "ostatak sloja ostaje")
	assert_true(cut.ends_with("</g></svg>"))


func test_extract_keeps_ancestors_and_defs() -> void:
	var one: String = BAKE.extract_element(SVG, "cloud-1")
	assert_true(one.contains("<defs>"), "gradijenti ostaju")
	assert_true(one.contains("translate(40 0)"), "transform pretka ostaje")
	assert_false(one.contains("cloud-2b"))
	assert_false(one.contains("M-10 0L90 0"), "pozadina sloja nije u izvučenom elementu")
	var img: Image = BAKE.raster_region([one], Vector2(-10, 0), Vector2i(100, 50), 1.0)
	var used := img.get_used_rect()
	assert_eq(used, Rect2i(50, 10, 20, 10), "oblak na x 40 (preko pretka) = px 50")


func test_raster_region_exact_size_and_scale() -> void:
	var img: Image = BAKE.raster_region([SVG], Vector2(-10, 0), Vector2i(200, 100), 2.0)
	assert_not_null(img)
	assert_eq(img.get_size(), Vector2i(200, 100))
	var crop: Image = BAKE.raster_region([SVG], Vector2(50, 25), Vector2i(20, 12), 1.0)
	assert_eq(crop.get_size(), Vector2i(20, 12))
	assert_true(crop.get_pixel(15, 10).is_equal_approx(Color.WHITE), "drugi oblak (60..70, 30..40) u kadru")
	assert_false(crop.get_pixel(2, 2).is_equal_approx(Color.WHITE), "lijevo od oblaka je gradijent")


func test_sub_image_pads_transparent() -> void:
	var img := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var out: Image = BAKE.sub_image(img, Rect2i(2, -2, 4, 4))
	assert_eq(out.get_size(), Vector2i(4, 4))
	assert_eq(out.get_pixel(0, 0).a, 0.0, "van slike je proziran")
	assert_eq(out.get_pixel(1, 3).a, 1.0)


func test_import_params_presets() -> void:
	var astc: Dictionary = BAKE.import_params("astc")
	assert_eq(int(astc["compress/mode"]), 2)
	assert_true(bool(astc["compress/high_quality"]))
	assert_false(bool(astc["mipmaps/generate"]))
	var ll: Dictionary = BAKE.import_params("lossless")
	assert_eq(int(ll["compress/mode"]), 0)
	var custom: Dictionary = BAKE.import_params({"base": "astc", "compress/high_quality": false})
	assert_eq(int(custom["compress/mode"]), 2)
	assert_false(bool(custom["compress/high_quality"]))


## Review N-34: greška u kucanju u manifestu obori pečenje; nikad tihi ASTC.
func test_import_unknown_preset_is_error_not_astc() -> void:
	assert_eq(BAKE.import_error("lossless"), "")
	assert_eq(BAKE.import_error("astc"), "")
	assert_eq(BAKE.import_error({"base": "astc", "compress/high_quality": false}), "")
	assert_eq(BAKE.import_error({"compress/mode": 0}), "", "rječnik bez base = astc + izmjene")
	assert_string_contains(BAKE.import_error("loseless"), "'loseless'")
	assert_string_contains(BAKE.import_error({"base": "lossles"}), "'lossles'")
	assert_string_contains(BAKE.import_error({"base": "astc", "compress/high_qualty": false}), "high_qualty",
		"nepoznat parametar Godot bi tiho ignorisao")
	assert_ne(BAKE.import_error(3), "", "broj nije predložak")
	assert_eq(BAKE.import_params("loseless"), {}, "nepoznato ime ne postaje ASTC")
	assert_eq(BAKE.import_params({"base": "lossles"}), {})


## Review N-35: preimenovan / izbačen art — PNG koji _bake.json više nema se nađe, a --prune ga obriše s
## .import, uvezenim fajlovima (.godot/imported) i praznim folderima; ništa drugo se ne dira.
func test_stale_pngs_found_and_pruned() -> void:
	var root := OS.get_temp_dir().path_join("mm_u5_prune_%d" % Time.get_ticks_usec())
	var cache := ProjectSettings.globalize_path("res://.godot/imported/u5_prune_test.png-0123456789abcdef0123456789abcdef")
	var keep_file := root.path_join("not_import_cache.txt")
	_touch(root.path_join("ui/ribbons/ribbon_amber.png"))
	_touch(root.path_join("ui/ribbons/ribbon_amber.png.import"))
	_touch(root.path_join("ui/ribbons/ribbon_gold.png"))  # preimenovan u ribbon_amber
	_touch(root.path_join("ui/ribbons/ribbon_gold.png.import"), "[remap]\n\nimporter=\"texture\"\n\n[deps]\n\ndest_files=[\"res://.godot/imported/u5_prune_test.png-0123456789abcdef0123456789abcdef.astc.ctex\", \"%s\"]\n" % keep_file.replace("\\", "/"))
	_touch(cache + ".astc.ctex")
	_touch(cache + ".md5")
	_touch(keep_file)
	_touch(root.path_join("season_scene/old_season/parts/cloud-1.png"))  # izbačena sezona
	_touch(root.path_join("ui/badges/orphan.png.import"))  # .import bez PNG-a
	_touch(root.path_join("_bake.json"), "{}")
	_touch(root.path_join(".hidden/skip.png"))
	var keep := {"ui/ribbons/ribbon_amber.png": {}}
	var stale: Array[String] = BAKE.stale_pngs(root, keep)
	assert_eq(stale, ["season_scene/old_season/parts/cloud-1.png", "ui/badges/orphan.png", "ui/ribbons/ribbon_gold.png"] as Array[String])
	var errs: Array[String] = BAKE.prune_pngs(root, stale)
	assert_eq(errs, [] as Array[String])
	assert_eq(BAKE.stale_pngs(root, keep), [] as Array[String], "poslije --prune nema zastarjelih")
	assert_false(FileAccess.file_exists(root.path_join("ui/ribbons/ribbon_gold.png")))
	assert_false(FileAccess.file_exists(root.path_join("ui/ribbons/ribbon_gold.png.import")))
	assert_false(FileAccess.file_exists(cache + ".astc.ctex"), "uvezen fajl obrisan")
	assert_false(FileAccess.file_exists(cache + ".md5"), ".md5 obrisan")
	assert_false(FileAccess.file_exists(root.path_join("ui/badges/orphan.png.import")))
	assert_false(DirAccess.dir_exists_absolute(root.path_join("season_scene")), "prazni folderi obrisani")
	assert_true(FileAccess.file_exists(root.path_join("ui/ribbons/ribbon_amber.png")), "slika iz _bake.json ostaje")
	assert_true(FileAccess.file_exists(root.path_join("ui/ribbons/ribbon_amber.png.import")))
	assert_true(FileAccess.file_exists(keep_file), "dest van .godot/imported se ne briše")
	assert_true(FileAccess.file_exists(root.path_join("_bake.json")))
	assert_true(FileAccess.file_exists(root.path_join(".hidden/skip.png")), "skriveni folder se ne dira")
	assert_false(DirAccess.dir_exists_absolute(root.path_join("ui/badges")), "prazan ui/badges obrisan")
	_rm_tree(root)
	for p in [cache + ".astc.ctex", cache + ".md5"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _touch(path: String, text: String = "x") -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _rm_tree(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	d.include_hidden = true
	for f in d.get_files():
		DirAccess.remove_absolute(dir.path_join(f))
	for sub in d.get_directories():
		_rm_tree(dir.path_join(sub))
	DirAccess.remove_absolute(dir)


func test_re_escape() -> void:
	assert_eq(BAKE.re_escape("a.b(1)"), "a\\.b\\(1\\)")
	assert_eq(BAKE.re_escape("cloud-1"), "cloud-1")

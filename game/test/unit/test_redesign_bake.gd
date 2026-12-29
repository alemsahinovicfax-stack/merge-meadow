## U5 · Art: čiste funkcije alata za pečenje (scripts/dev/redesign_bake.gd) — poravnanje na blok,
## rezanje / izvlačenje SVG elemenata po id-u, kadar u tačnoj veličini, parametri uvoza.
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


func test_re_escape() -> void:
	assert_eq(BAKE.re_escape("a.b(1)"), "a\\.b\\(1\\)")
	assert_eq(BAKE.re_escape("cloud-1"), "cloud-1")

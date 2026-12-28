## Katalog #142: GlyphCacheTrim briše keš glifova na oversamplingu 1,0 (raspored teksta) na ekranu koji nije
## širok 1080 px. Raspored poslije brisanja mora biti isti (iste mjere i položaji glifova), a brisanje se
## dešava samo kad tekst nije nacrtan iz tog keša.
extends GutTest

const Trim := preload("res://scripts/visual/glyph_cache_trim.gd")
const NUNITO := preload("res://assets/fonts/nunito/Nunito-Variable.ttf")
const TEXT := "Spoji cvijeće, napuni teglu — čšćžđ ČŠĆŽĐ 0123456789 Level 12 · +250"


func after_each() -> void:
	Trim.target = null
	Trim.enabled = true
	Trim.force = false


func _fv(weight: int) -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = NUNITO
	fv.variation_opentype = {0x77676874: weight}
	return fv


## Glifovi oblikovanog teksta: indeks, pomak, napredak i položaj — sve što crtanje koristi.
func _layout(font: Font, px: int, width: float) -> Array:
	var ts := TextServerManager.get_primary_interface()
	var para := TextParagraph.new()
	para.width = width
	para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	para.add_string(TEXT, font, px)
	var out: Array = [para.get_line_count(), para.get_size()]
	for li in para.get_line_count():
		out.append(para.get_line_size(li))
		for g in ts.shaped_text_get_glyphs(para.get_line_rid(li)):
			out.append([g["index"], g["advance"], g["offset"], g["start"], g["end"]])
	return out


func _entries_at_1() -> int:
	var n := 0
	for ci in NUNITO.get_cache_count():
		n += NUNITO.get_size_cache_list(ci).size()
	return n


func test_needed_only_off_1080() -> void:
	assert_false(Trim.needed(1.0), "1080 px phone: layout cache is the draw cache")
	assert_false(Trim.needed(1.0 + Trim.SAME_EPS * 0.5), "rounding noise")
	assert_true(Trim.needed(1440.0 / 1080.0), "1440 px phone")
	assert_true(Trim.needed(720.0 / 1080.0), "720 px phone")
	assert_false(Trim.needed(0.0), "unknown")


func test_trim_removes_layout_cache() -> void:
	var fv := _fv(800)
	_layout(fv, 37, 600.0)
	assert_gt(_entries_at_1(), 0, "layout made a cache at oversampling 1.0")
	assert_gt(Trim.trim_font(NUNITO), 0, "entries removed")
	assert_eq(_entries_at_1(), 0, "no cache at oversampling 1.0 left")


func test_layout_is_identical_after_trim() -> void:
	for weight in [400, 800]:
		for px in [24, 37, 64]:
			var fv := _fv(weight)
			var before := _layout(fv, px, 520.0)
			Trim.trim_font(NUNITO)
			var after := _layout(_fv(weight), px, 520.0)
			assert_eq(after, before, "weight %d, %d px: same lines, sizes and glyph positions" % [weight, px])


func test_trim_if_needed_follows_target_and_switch() -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(1080, 2400)
	sv.size_2d_override = Vector2i(1080, 2400)
	sv.size_2d_override_stretch = true
	add_child_autofree(sv)
	Trim.target = sv
	_layout(_fv(600), 41, 400.0)
	assert_eq(Trim.trim_if_needed(), 0, "1080 px: nothing removed")
	assert_gt(_entries_at_1(), 0)
	sv.size = Vector2i(1440, 3200)
	sv.size_2d_override = Vector2i(1080, 2400)
	if not Trim.needed(sv.get_oversampling()):
		pending("SubViewport oversampling is %.3f here (renderer)" % sv.get_oversampling())
		return
	Trim.enabled = false
	assert_eq(Trim.trim_if_needed(), 0, "switched off")
	Trim.enabled = true
	assert_gt(Trim.trim_if_needed(), 0, "1440 px: layout cache removed")
	assert_eq(_entries_at_1(), 0)


func test_force_trims_even_when_not_needed() -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(1080, 2400)
	sv.size_2d_override = Vector2i(1080, 2400)
	sv.size_2d_override_stretch = true
	add_child_autofree(sv)
	Trim.target = sv
	assert_false(Trim.needed(sv.get_oversampling()), "1080 px target")
	_layout(_fv(700), 29, 300.0)
	assert_eq(Trim.trim_if_needed(), 0, "1080 px: nothing removed")
	Trim.force = true
	assert_gt(Trim.trim_if_needed(), 0, "force: removed even at 1.0")
	assert_eq(_entries_at_1(), 0)


func test_start_adds_periodic_timer() -> void:
	var host := Node.new()
	add_child_autofree(host)
	var timer := Trim.start(host)
	assert_eq(timer.get_parent(), host)
	assert_almost_eq(timer.wait_time, Trim.PERIOD_S, 0.001)
	# Timer vrati autostart na false kad krene — provjerava se da radi.
	assert_false(timer.is_stopped(), "running")
	assert_eq(timer.process_mode, Node.PROCESS_MODE_ALWAYS)

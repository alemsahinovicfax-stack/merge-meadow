## Katalog #142: GlyphCacheTrim briše keš glifova na oversamplingu 1,0 (raspored teksta) na ekranu koji nije
## širok 1080 px. Raspored poslije brisanja mora biti isti (iste mjere i položaji glifova), a brisanje se
## dešava samo kad tekst nije nacrtan iz tog keša. Katalog #195: zapamćeni glifovi huba se na loot ekranu
## ponovo rasterizuju (isti glifovi u kešu na 1,0), a brisanje čeka dok je loot otvoren.
extends GutTest

const Trim := preload("res://scripts/visual/glyph_cache_trim.gd")
const NUNITO := preload("res://assets/fonts/nunito/Nunito-Variable.ttf")
const TEXT := "Spoji cvijeće, napuni teglu — čšćžđ ČŠĆŽĐ 0123456789 Level 12 · +250"


func after_each() -> void:
	Trim.target = null
	Trim.enabled = true
	Trim.force = false
	Trim.prewarm_enabled = true
	Trim.stop_prewarm()
	Trim.forget()
	Trim.prewarm_stats()["hold_until_ms"] = 0
	(Trim.prewarm_stats()["seen"] as Dictionary).clear()
	(Trim.prewarm_stats()["levels"] as Dictionary).clear()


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


## Glifovi u kešu na 1,0 po parametrima keša i veličini (povezane varijacije dijele unose). Prazni unosi (zadana
## veličina koju napravi sama FontVariation, bez glifova) se ne broje.
func _glyphs_at_1() -> Dictionary:
	var out := {}
	for ci in NUNITO.get_cache_count():
		var base := str(NUNITO.get_variation_coordinates(ci))
		for sz in NUNITO.get_size_cache_list(ci):
			var arr := Array(NUNITO.get_glyph_list(ci, sz))
			if arr.is_empty():
				continue
			arr.sort()
			out["%s|%s" % [base, sz]] = arr
	return out


func _has_all(have: Dictionary, want: Dictionary) -> bool:
	for k in want:
		if not have.has(k):
			return false
		for g in want[k]:
			if not (have[k] as Array).has(g):
				return false
	return true


## Svaki glif keša na 1,0: napredak, pomak, veličina i pikseli njegove slike (položaj u teksturi se smije razlikovati).
func _glyph_bitmaps() -> Dictionary:
	var out := {}
	for ci in NUNITO.get_cache_count():
		var base := str(NUNITO.get_variation_coordinates(ci))
		for sz in NUNITO.get_size_cache_list(ci):
			for g in NUNITO.get_glyph_list(ci, sz):
				var key := "%s|%s|%d" % [base, sz, g]
				if out.has(key):
					continue
				var px := PackedByteArray()
				var ti := NUNITO.get_glyph_texture_idx(ci, sz, g)
				var uv := Rect2i(NUNITO.get_glyph_uv_rect(ci, sz, g))
				if ti >= 0 and uv.size.x > 0 and uv.size.y > 0:
					var img := NUNITO.get_texture_image(ci, sz, ti)
					if img != null:
						px = img.get_region(uv).get_data()
				out[key] = [NUNITO.get_glyph_advance(ci, sz.x, g), NUNITO.get_glyph_offset(ci, sz, g),
					NUNITO.get_glyph_size(ci, sz, g), px]
	return out


func _hub_text() -> void:
	for w in [400, 800]:
		for px in [24, 37]:
			_layout(_fv(w), px, 520.0)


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


func _sizes_at_1() -> Array:
	var out: Array = []
	for ci in NUNITO.get_cache_count():
		for sz in NUNITO.get_size_cache_list(ci):
			if not NUNITO.get_glyph_list(ci, sz).is_empty() and not out.has(sz.x):
				out.append(sz.x)
	out.sort()
	return out


## Q-01 (katalog #420): ključ keša je veličina × 64 (raspored) i veličina × m (crtanje). Na ekranu od 540 px
## (m = 32) se tekst od 64 px crta iz unosa rasporeda od 32 px — brisanje ga ne smije obrisati (crni „Play").
func test_trim_keeps_layout_entry_that_text_is_drawn_from() -> void:
	var fv := _fv(900)
	for px in [64, 32, 40]:
		_layout(fv, px, 900.0)
	Trim.note_level(540.0 / 1080.0)
	assert_eq(_sizes_at_1(), [32, 40, 64], "layout made entries at 1.0")
	Trim.trim_font(NUNITO)
	assert_eq(_sizes_at_1(), [32], "32 px is the draw cache of 64 px at m = 32; 40 and 64 are only layout")
	assert_gt(Trim.kept_count(), 0, "kept entries are counted")


## Tekst od 64 px je i dalje nacrtan kad je njegov unos rasporeda obrisan: sljedeće brisanje i dalje čuva 32 px.
func test_shared_entry_stays_kept_after_its_text_layout_is_gone() -> void:
	var fv := _fv(900)
	_layout(fv, 64, 900.0)
	_layout(fv, 32, 900.0)
	Trim.note_level(0.5)
	Trim.trim_font(NUNITO)
	_layout(fv, 32, 900.0)
	Trim.trim_font(NUNITO)
	assert_eq(_sizes_at_1(), [32], "64 px was on screen: its draw entry (32 px at 1.0) is still kept")


## Bez poklapanja (720 px: m = 42 / 43, nijedan od ovih tekstova ne pada na cijelu veličinu rasporeda) se briše sve.
func test_trim_removes_entries_that_no_draw_level_shares() -> void:
	var fv := _fv(900)
	for px in [64, 32, 40]:
		_layout(fv, px, 900.0)
	Trim.note_level(720.0 / 1080.0)
	Trim.trim_font(NUNITO)
	assert_eq(_sizes_at_1(), [], "no draw level makes k x 64 = n x m for these sizes")


## Pravilo je samo aritmetika ključa: k × 64 = n × m, n je bio na rasporedu u istom kešu (QA slučaj: 506 px).
func test_shared_rule_matches_key_arithmetic() -> void:
	var fv := _fv(900)
	_layout(fv, 64, 900.0)
	_layout(fv, 30, 900.0)
	Trim.note_level(506.0 / 1080.0)
	var ci := -1
	for i in NUNITO.get_cache_count():
		if NUNITO.get_size_cache_list(i).has(Vector2i(30, 0)):
			ci = i
	assert_gt(ci, -1, "cache of the 900 weight")
	Trim.trim_font(NUNITO)
	assert_true(Trim.shared_with_draw(NUNITO, ci, Vector2i(30, 0)), "506 px: m = 30, 64 x 30 = 30 x 64")
	assert_false(Trim.shared_with_draw(NUNITO, ci, Vector2i(31, 0)), "31 x 64 is not 64 x 30")
	assert_true(NUNITO.get_size_cache_list(ci).has(Vector2i(30, 0)), "the Play draw entry survives the trim")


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
	# Q-01 (katalog #420): na 1,0 je svaki unos i keš iz kog se crta — ni stres-test ga više ne briše (tekst
	# nacrtan iz obrisanog unosa je pun pravougaonik do sljedećeg crtanja).
	assert_eq(Trim.trim_if_needed(), 0, "force at 1.0: entries text is drawn from stay")
	assert_gt(_entries_at_1(), 0)
	assert_gt(Trim.kept_count(), 0, "counted as kept")


func test_start_adds_periodic_timer() -> void:
	var host := Node.new()
	add_child_autofree(host)
	var timer := Trim.start(host)
	assert_eq(timer.get_parent(), host)
	assert_almost_eq(timer.wait_time, Trim.PERIOD_S, 0.001)
	# Timer vrati autostart na false kad krene — provjerava se da radi.
	assert_false(timer.is_stopped(), "running")
	assert_eq(timer.process_mode, Node.PROCESS_MODE_ALWAYS)


func test_prewarm_puts_remembered_glyphs_back() -> void:
	Trim.force = true
	Trim.trim_font(NUNITO)
	_hub_text()
	var before := _glyphs_at_1()
	assert_gt(Trim.remember_hub(), 0, "hub glyphs remembered")
	assert_eq(Trim.remember_hub(), 0, "remembering the same cache again adds nothing")
	assert_gt(Trim.trim_font(NUNITO), 0)
	assert_false(_has_all(_glyphs_at_1(), before), "trimmed")
	var host := Node.new()
	add_child_autofree(host)
	var loot := Node.new()
	add_child_autofree(loot)
	assert_eq(Trim.prewarm_for(loot, host), Trim.remembered_count(), "every remembered glyph is queued")
	assert_true(Trim.prewarm_running())
	await wait_seconds(Trim.PREWARM_DELAY_S + 0.1)
	var guard := 0
	while Trim.prewarm_running() and guard < 600:
		await wait_frames(1)
		guard += 1
	assert_false(Trim.prewarm_running(), "finished")
	var warmed := _glyphs_at_1()
	assert_true(_has_all(warmed, before), "the same glyphs are back in the 1.0 cache")
	_hub_text()
	var after := _glyphs_at_1()
	for k in before:
		assert_eq(after.get(k, []), warmed.get(k, []), "layout found every glyph already rasterized (%s)" % k)


func test_layout_is_identical_after_prewarm() -> void:
	Trim.force = true
	var before := _layout(_fv(800), 37, 520.0)
	Trim.remember_hub()
	Trim.trim_font(NUNITO)
	var host := Node.new()
	add_child_autofree(host)
	var loot := Node.new()
	add_child_autofree(loot)
	Trim.prewarm_for(loot, host)
	await wait_seconds(Trim.PREWARM_DELAY_S + 0.1)
	var guard := 0
	while Trim.prewarm_running() and guard < 600:
		await wait_frames(1)
		guard += 1
	assert_eq(_layout(_fv(800), 37, 520.0), before, "same lines, sizes and glyph positions")


func test_trim_waits_while_loot_is_open() -> void:
	Trim.force = true
	_layout(_fv(600), 33, 400.0)
	Trim.remember_hub()
	var host := Node.new()
	add_child_autofree(host)
	var loot := Node.new()
	add_child(loot)
	assert_gt(Trim.prewarm_for(loot, host), 0)
	assert_true(Trim.held())
	assert_eq(Trim.trim_if_needed(), 0, "held while the loot screen is open")
	remove_child(loot)
	loot.free()
	assert_true(Trim.held(), "still held while the hub is built")
	Trim.prewarm_stats()["hold_until_ms"] = 0
	assert_false(Trim.held())
	assert_gt(Trim.trim_if_needed(), 0, "trims again after the hold")


func test_hold_ends_after_max_on_loot() -> void:
	Trim.force = true
	_layout(_fv(600), 33, 400.0)
	Trim.remember_hub()
	var host := Node.new()
	add_child_autofree(host)
	var loot := Node.new()
	add_child_autofree(loot)
	Trim.prewarm_for(loot, host)
	assert_true(Trim.held())
	Trim.prewarm_stats()["hold_started_ms"] = Time.get_ticks_msec() - int(Trim.HOLD_MAX_S * 1000.0) - 1
	assert_false(Trim.held(), "loot open longer than HOLD_MAX_S: trimming resumes")


func test_prewarm_only_when_trimming() -> void:
	Trim.force = true
	_layout(_fv(500), 30, 300.0)
	Trim.remember_hub()
	assert_gt(Trim.remembered_count(), 0)
	var host := Node.new()
	add_child_autofree(host)
	var loot := Node.new()
	add_child_autofree(loot)
	Trim.enabled = false
	assert_eq(Trim.prewarm_for(loot, host), 0, "trim off")
	Trim.enabled = true
	Trim.prewarm_enabled = false
	assert_eq(Trim.prewarm_for(loot, host), 0, "prewarm off")
	Trim.prewarm_enabled = true
	Trim.force = false
	var sv := SubViewport.new()
	sv.size = Vector2i(1080, 2400)
	sv.size_2d_override = Vector2i(1080, 2400)
	sv.size_2d_override_stretch = true
	add_child_autofree(sv)
	Trim.target = sv
	assert_eq(Trim.prewarm_for(loot, host), 0, "1080 px: nothing to prewarm")
	assert_eq(host.get_child_count(), 0, "no prewarm node")
	assert_false(Trim.held(), "no hold")


func test_trim_on_hub_remembers_glyphs() -> void:
	Trim.force = true
	var was: bool = GameState.meta_hub_active
	GameState.meta_hub_active = false
	_layout(_fv(700), 45, 400.0)
	Trim.trim_if_needed()
	assert_eq(Trim.remembered_count(), 0, "not on the hub: nothing remembered")
	_layout(_fv(700), 45, 400.0)
	GameState.meta_hub_active = true
	Trim.trim_if_needed()
	GameState.meta_hub_active = was
	assert_gt(Trim.remembered_count(), 0, "hub on screen: remembered before trimming")


func test_prewarm_bitmaps_match_layout() -> void:
	Trim.force = true
	Trim.trim_font(NUNITO)
	_hub_text()
	var before := _glyph_bitmaps()
	var with_pixels := 0
	for k in before:
		if not (before[k][3] as PackedByteArray).is_empty():
			with_pixels += 1
	assert_gt(with_pixels, 50, "glyph images to compare")
	Trim.remember_hub()
	Trim.trim_font(NUNITO)
	assert_eq(Trim.prewarm_now(), Trim.remembered_count())
	var after := _glyph_bitmaps()
	var differ: Array = []
	for k in before:
		if not after.has(k) or after[k] != before[k]:
			differ.append(k)
	assert_eq(differ, [], "render_glyph makes the same metrics and pixels as layout (%d glyphs)" % before.size())

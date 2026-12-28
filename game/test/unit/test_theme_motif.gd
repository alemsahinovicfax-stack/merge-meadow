extends GutTest

## Build 24 · § 12.6 (I5): motiv plaćene teme — koje sezone ga imaju, crtež iz SVG teksta (i iz
## kopije za export), keš po veličini, medaljon kao čvor.

const ThemeMotif := preload("res://scripts/visual/ui_theme_motif.gd")
const MotifBadge := preload("res://scripts/ui/theme_motif_badge.gd")
const PAID := ["moonlit_warren", "coral_tide", "starfall_glade", "ember_fen"]


func after_each() -> void:
	SvgSource.force_mirror = false


func test_free_seasons_have_no_motif() -> void:
	for def in SeasonCatalog.free_defs_sorted():
		assert_false(ThemeMotif.has_motif(def.id), "%s is free: no motif" % def.id)
		assert_eq(ThemeMotif.motif_path(def.id), "")
	assert_false(ThemeMotif.has_motif(""))
	assert_false(ThemeMotif.has_motif("no_such_season"))


func test_every_paid_theme_has_its_motif() -> void:
	for sid in PAID:
		var def := SeasonCatalog.get_def(sid)
		assert_not_null(def, sid)
		assert_true(def.is_paid(), "%s is a paid theme" % sid)
		var locked := GameState.is_test_locked_season(sid)
		# Ember Fen dobije žar tek kad izađe (E1); dok je test-zaključana, motiva nema.
		assert_eq(ThemeMotif.has_motif(sid), not locked, "%s motif follows the release lock" % sid)
	assert_eq(ThemeMotif.MOTIFS["moonlit_warren"], "res://assets/pip/fx/moon.svg")
	assert_eq(ThemeMotif.MOTIFS["coral_tide"], "res://assets/pip/fx/shell.svg")
	assert_eq(ThemeMotif.MOTIFS["starfall_glade"], "res://assets/pip/fx/meteor.svg")
	assert_eq(ThemeMotif.MOTIFS["ember_fen"], "res://assets/pip/fx/ember.svg")


## U exportu nema sirovog .svg (ima .import) — crtež mora doći iz kopije data/svg_src.
func test_motif_svg_reads_from_the_export_copy() -> void:
	SvgSource.force_mirror = true
	for sid in ThemeMotif.MOTIFS:
		var path := str(ThemeMotif.MOTIFS[sid])
		var svg := SvgSource.read(path)
		assert_false(svg.is_empty(), "%s: %s needs its data/svg_src copy (scripts/sync-svg-src.ps1)" % [sid, path])
		assert_true(svg.begins_with("<svg"), "%s copy is SVG text" % sid)


func test_texture_fits_the_size_and_is_cached() -> void:
	for sid in PAID:
		if not ThemeMotif.has_motif(sid):
			assert_null(ThemeMotif.texture(sid, 40), "%s without motif: no texture" % sid)
			continue
		var tex := ThemeMotif.texture(sid, 40)
		assert_not_null(tex, sid)
		if tex == null:
			continue
		var s := tex.get_size()
		assert_almost_eq(maxf(s.x, s.y), 40.0, 1.0, "%s: bigger side is the asked size" % sid)
		assert_same(ThemeMotif.texture(sid, 40), tex, "%s: same size comes from the cache" % sid)
		assert_ne(ThemeMotif.texture(sid, 64), tex, "%s: another size is its own texture" % sid)
	assert_null(ThemeMotif.texture("country_bloom", 40))


func test_badge_node_shows_only_for_a_motif() -> void:
	var b: Control = MotifBadge.new()
	add_child_autofree(b)
	b.call("setup", "coral_tide", ThemeMotif.JOURNAL_D)
	assert_true(b.visible, "Coral Tide shows its badge")
	assert_eq(b.custom_minimum_size, Vector2(ThemeMotif.JOURNAL_D, ThemeMotif.JOURNAL_D))
	assert_eq(b.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the badge never takes a tap")
	b.call("setup", "country_bloom", ThemeMotif.JOURNAL_D)
	assert_false(b.visible, "a free season has no badge")


## Crtež stane u sredinu medaljona (ne preko plavog ruba) na svakoj veličini.
func test_icon_stays_inside_the_core() -> void:
	for d in [ThemeMotif.JOURNAL_D, ThemeMotif.CAMP_D, ThemeMotif.LOOT_D, ThemeMotif.HOME_D]:
		var core := ThemeMotif.core_radius(d)
		assert_gt(core, d * 0.3, "core keeps most of the badge (d %d)" % int(d))
		var px := int(roundf(core * 2.0 * ThemeMotif.ICON_K))
		for sid in PAID:
			var tex := ThemeMotif.texture(sid, px)
			if tex == null:
				continue
			var half := Vector2(tex.get_size()) * 0.5
			assert_lt(half.length(), core + 2.0, "%s icon corners stay in the core at d %d" % [sid, int(d)])

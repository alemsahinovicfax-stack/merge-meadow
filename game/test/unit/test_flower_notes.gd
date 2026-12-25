## Build 24 (§ 8.6 · H7): svaka vrsta cvijeta ima jednu kratku rečenicu za detalj u Journalu
## (data/journal/flower_notes.json), a svaka sezona tagline (zaglavlje Journala, Home polje).
## Čiste funkcije — ne dira GameState ni save.
extends GutTest

const FlowerNotes := preload("res://scripts/seasons/flower_notes.gd")
## Tagline stane u jedan red zaglavlja Journala (34 px) i u dva reda na Home polju (32 px / 600).
const TAGLINE_MAX := 48


func _roster_ids() -> Array[String]:
	var out: Array[String] = []
	for def in SeasonCatalog.all_defs():
		for entry in def.roster:
			out.append(str((entry as Dictionary).get("id", "")))
	return out


func test_every_flower_has_a_short_note() -> void:
	var ids := _roster_ids()
	assert_gt(ids.size(), 0, "seasons have rosters")
	for id in ids:
		var text := FlowerNotes.note(id)
		assert_false(text.is_empty(), "%s has a note" % id)
		assert_lte(text.length(), FlowerNotes.MAX_CHARS, "%s note ≤ %d chars ('%s')" % [id, FlowerNotes.MAX_CHARS, text])


func test_no_note_for_an_unknown_flower() -> void:
	var ids := _roster_ids()
	for key in FlowerNotes.all():
		assert_true(ids.has(str(key)), "note key '%s' is a flower in seasons.json" % key)
	assert_eq(FlowerNotes.all().size(), ids.size(), "one note per flower")


func test_notes_are_one_plain_sentence() -> void:
	for key in FlowerNotes.all():
		var text := str(FlowerNotes.all()[key])
		assert_false(text.contains("\n"), "%s: one line" % key)
		assert_false(text.contains("  "), "%s: no double spaces" % key)
		assert_true(text.ends_with(".") or text.ends_with("!"), "%s ends like a sentence" % key)
		assert_eq(text.substr(0, 1), text.substr(0, 1).to_upper(), "%s starts with a capital" % key)
		assert_false(text.contains("★"), "%s: no stars (rarity is color only)" % key)


func test_unknown_flower_has_no_note() -> void:
	assert_eq(FlowerNotes.note("no_such_flower"), "")


func test_every_season_has_a_short_tagline() -> void:
	for def in SeasonCatalog.all_defs():
		assert_false(def.tagline.is_empty(), "%s has a tagline" % def.id)
		assert_lte(def.tagline.length(), TAGLINE_MAX, "%s tagline ≤ %d chars" % [def.id, TAGLINE_MAX])

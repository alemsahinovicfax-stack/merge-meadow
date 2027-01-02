## Build 23 (B9) — „New seed!" u runu (scripts/run/run_news.gd): vrsta je nova dok nije u Journalu,
## a prvi pickup je upiše, pa je poruka jednom po vrsti. Plan: docs/06-production/build-23/male-stavke.md.
extends "res://test/unit/game_state_test_base.gd"

const RunNews := preload("res://scripts/run/run_news.gd")

var _state_before: Variant


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.discovered_blooms = {}
	_gs.lifetime_seeds_collected = {}


func after_each() -> void:
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	super.after_each()


func test_unknown_species_is_new() -> void:
	assert_true(RunNews.is_new_seed("clover"), "never picked, not in the Journal: new")


func test_species_in_journal_is_not_new() -> void:
	_gs.discovered_blooms = {"clover": true}
	assert_false(RunNews.is_new_seed("clover"))
	assert_true(RunNews.is_new_seed("tulip"), "another species is still new")


func test_empty_type_is_never_new() -> void:
	assert_false(RunNews.is_new_seed(""))


func test_first_pickup_ends_newness() -> void:
	assert_true(RunNews.is_new_seed("tulip"))
	_gs.record_seed_pickup_lifetime("tulip", 1)
	assert_false(RunNews.is_new_seed("tulip"), "the pickup wrote it into the Journal: no second toast")


func test_each_season_species_counts_on_its_own() -> void:
	# Svaka vrsta pripada jednoj sezoni — prva sjemenka druge sezone je opet „New seed!".
	_gs.record_seed_pickup_lifetime("clover", 1)
	var other := ""
	for type_id in SeedCatalog.types_for_season("frost_orchard"):
		other = str(type_id)
		break
	assert_false(other.is_empty(), "frost_orchard has seed types")
	assert_ne(SeedCatalog.season_id_for(other), SeedCatalog.season_id_for("clover"))
	assert_true(RunNews.is_new_seed(other), "first seed of the next season is new")

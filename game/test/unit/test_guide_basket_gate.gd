## Build 22 P12 — lekcija Basketa („Choose seeds") čeka dok picker ne ponudi bar jedno sjeme
## (vlasnik: „neka se basket tutorijal prikaže tek onda kada ima neko sjeme da se selektuje").
## Ponuda = GameState.get_basket_candidates(sezona polja na Homeu): uhvaćena + otključana vrsta.
extends "res://test/unit/game_state_test_base.gd"

var _state_before: Variant


func before_each() -> void:
	super.before_each()
	_state_before = JSON.parse_string(_gs._build_save_text())
	_gs.reset_seasons_to_s1()
	_gs.set_active_season("country_bloom")
	_gs.home_season_field_id = "country_bloom"
	_gs.seed_unlock_index = 0
	_gs.lifetime_seeds_collected = {}


func after_each() -> void:
	if _state_before is Dictionary:
		_gs._apply_save_dict(_state_before)
	super.after_each()


func test_no_caught_seed_no_basket_lesson() -> void:
	assert_true((_gs.get_basket_candidates(str(_gs.home_season_field_id)) as Array).is_empty(), "nothing caught yet")
	assert_false(GuideHub._basket_has_choice(_gs), "empty picker: the lesson waits")


func test_caught_seed_of_this_season_opens_the_lesson() -> void:
	var first := str(SeedCatalog.types_for_season("country_bloom")[0])
	_gs.lifetime_seeds_collected = {first: 1}
	assert_true(GuideHub._basket_has_choice(_gs), "one caught seed of the field's season: the lesson may show")


func test_seed_of_another_season_does_not_count() -> void:
	var frost := str(SeedCatalog.types_for_season("frost_orchard")[0])
	_gs.lifetime_seeds_collected = {frost: 5}
	assert_false(GuideHub._basket_has_choice(_gs), "a Frost seed is not offered on the Country Bloom field")


func test_null_game_state_is_safe() -> void:
	assert_false(GuideHub._basket_has_choice(null))

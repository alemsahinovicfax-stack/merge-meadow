## U3a · Loot Burst kartica: crtani tekstovi (opis cilja i podnaslov) staju za SVE stvarne parove
## sezona → ★3 cvijet prethodne sezone, najviše smanjeni do LOOT_CAP_MIN / LOOT_SUB_MIN, bez elipse.
## Crtani tekst (draw_string) text_clip_audit ne vidi — na 20:9 je „…needed to open Frost Orchard"
## izlazio iz kartice (31. 12.).
extends "res://test/unit/game_state_test_base.gd"

const LOOT_CARD := preload("res://scripts/ui/shop/shop_loot_card.gd")


## [sljedeća sezona, ime sezone, ime ★3 cvijeta prethodne] za svaku besplatnu sezonu koja ima prethodnu.
func _pairs() -> Array:
	var out: Array = []
	for def in SeasonCatalog.all_defs():
		var from_id: String = _gs.previous_free_id_for(def.id)
		if from_id.is_empty():
			continue
		var flower: String = _gs.star3_type_id_for_season(from_id)
		if flower.is_empty():
			continue
		out.append([def.id, def.display_name, _gs.get_seed_display_name(flower)])
	return out


func test_there_are_pairs() -> void:
	assert_gt(_pairs().size(), 1, "at least two seasons open with ★3 flowers of the previous one")


func test_caption_fits_every_pair() -> void:
	var room: float = LOOT_CARD.caption_room()
	for p in _pairs():
		var text := UiShopBoosters.S_LOOT_CAP % [str(p[2]), str(p[1])]
		var px := UiShopBoosters.fit_px(800, UiShopBoosters.LOOT_CAP_FONT, text, room, UiShopBoosters.LOOT_CAP_MIN)
		assert_true(UiHomeV3.text_w(800, px, text) <= room + 0.5,
			"%s: caption does not fit at %.0f px (%.0f > %.0f)" % [str(p[0]), px, UiHomeV3.text_w(800, px, text), room])
		assert_eq(UiShopBoosters.fit_text(800, px, text, room), text, "%s: caption must not be cut" % str(p[0]))


func test_sub_line_fits_every_pair() -> void:
	var card: Control = LOOT_CARD.new()
	add_child_autofree(card)
	card.call("setup", MonetizationConfig.BOOSTER_LOOT_BURST)
	var room: float = card.call("sub_room")
	assert_gt(room, 300.0, "room left of the button")
	for p in _pairs():
		for text in [UiShopBoosters.S_LOOT_SUB % str(p[2]), UiShopBoosters.S_LOOT_ENOUGH % str(p[1]),
				UiShopBoosters.S_LOOT_READY % str(p[1])]:
			var px := UiShopBoosters.fit_px(800, ShopCard.SUB_PX, text, room, UiShopBoosters.LOOT_SUB_MIN)
			assert_true(UiHomeV3.text_w(800, px, text) <= room + 0.5,
				"%s: '%s' does not fit at %.0f px" % [str(p[0]), text, px])


func test_fit_helpers() -> void:
	var t := "★3 Harvest Pumpkin needed to open Frost Orchard"
	var full := UiHomeV3.text_w(800, 34, t)
	assert_eq(UiShopBoosters.fit_px(800, 34, t, full + 10.0, 26), 34.0, "fits: size unchanged")
	assert_lt(UiShopBoosters.fit_px(800, 34, t, full * 0.9, 26), 34.0, "too wide: smaller")
	assert_eq(UiShopBoosters.fit_px(800, 34, t, 50.0, 26), 26.0, "never below the minimum")
	var cut := UiShopBoosters.fit_text(800, 26, t, 200.0)
	assert_true(cut.ends_with("…") and UiHomeV3.text_w(800, 26, cut) <= 200.0, "ellipsis when even the minimum is too wide")

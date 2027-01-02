## Ormar, redizajn 2027-01 (garderoba-plan § 3, § 4): pravila koja ne trebaju scenu — prva kategorija,
## ćelije mreže (samo tvoje + osnovna, ništa zaključano), broj u Shopu, visina bine na niskom i visokom
## telefonu, 3 kolone u 1032, tekstovi broja i Trail stanja. Zamjenjuje test_wardrobe_tabs (stari tabovi).
extends GutTest

const PIP := {"id": "pip_skin", "allow_default": true}
const TRAIL := {"id": "trail", "allow_default": true}
const ITEMS: Array = [
	{"id": "pip_blossom"}, {"id": "pip_sky"}, {"id": "pip_frost"}, {"id": "pip_honey"},
]


func test_first_category_prefers_the_link_then_new_then_pip() -> void:
	var ids: Array[String] = ["pip_skin", "meadow_bg", "journal_frame", "trail"]
	assert_eq(WardrobeRules.first_category(ids, "trail", ["meadow_bg"]), "trail", "Shop link wins")
	assert_eq(WardrobeRules.first_category(ids, "", ["journal_frame", "meadow_bg"]), "meadow_bg", "first with NEW, menu order")
	assert_eq(WardrobeRules.first_category(ids, "", []), "pip_skin", "nothing new: Pip")
	assert_eq(WardrobeRules.first_category(ids, "gone_slot", []), "pip_skin", "unknown link slot is ignored")
	var no_pip: Array[String] = ["meadow_bg", "trail"]
	assert_eq(WardrobeRules.first_category(no_pip, "", []), "meadow_bg")


func test_grid_has_only_yours_and_the_default() -> void:
	var owned := {"pip_sky": true, "pip_honey": true}
	var cells := WardrobeRules.owned_cells(PIP, ITEMS, owned)
	assert_eq(Array(cells), ["", "pip_sky", "pip_honey"], "default first, then owned in catalog order")
	assert_eq(WardrobeRules.shop_count(ITEMS, owned), 2, "the other two are counted, not shown locked")


func test_new_player_sees_only_the_default() -> void:
	var cells := WardrobeRules.owned_cells(PIP, ITEMS, {})
	assert_eq(Array(cells), [""])
	assert_eq(WardrobeRules.shop_count(ITEMS, {}), 4)


func test_trail_has_no_default_card() -> void:
	var items: Array = [{"id": "trail_windmill"}, {"id": "trail_flower_arch"}]
	assert_eq(Array(WardrobeRules.owned_cells(TRAIL, items, {"trail_windmill": true})), ["trail_windmill"])
	assert_eq(Array(WardrobeRules.owned_cells(TRAIL, items, {})), [])


func test_shop_count_is_what_you_do_not_have() -> void:
	var items: Array = [{"id": "a"}, {"id": "b"}, {"id": "c"}]
	assert_eq(WardrobeRules.shop_count(items, {"b": true}), 2)


## Trail v2: izbačeni ukrasi nisu u listi slota, pa ni u mreži ni u „+N more".
func test_retired_decor_is_not_listed() -> void:
	var listed: Array[String] = []
	for it in WardrobeRules.listed_items("trail"):
		listed.append(str(it.get("id", "")))
	assert_false(listed.is_empty(), "the catalog has trail decor")
	for r in CosmeticCatalog.retired():
		assert_false(listed.has(str((r as Dictionary).get("id", ""))))


func test_three_columns_fill_the_page_width() -> void:
	var row := UiWardrobe.CARD3.x * UiWardrobe.GRID3_COLS + UiWardrobe.GRID3_GAP * (UiWardrobe.GRID3_COLS - 1)
	assert_almost_eq(row, 1032.0, 0.5, "1080 − 2 × 24")
	assert_eq(WardrobeRules.cell3_pos(4), Vector2(UiWardrobe.CARD3.x + UiWardrobe.GRID3_GAP, UiWardrobe.CARD3.y + UiWardrobe.GRID3_GAP))
	assert_almost_eq(WardrobeRules.grid3_height(4), UiWardrobe.CARD3.y * 2.0 + UiWardrobe.GRID3_GAP, 0.01)
	assert_eq(WardrobeRules.grid3_height(0), 0.0)


func test_card_window_keeps_the_baked_card_ratio() -> void:
	# Pečena slika kartice U2 je 466 × 400: izlog Ormara mora imati isti omjer, inače slika viri desno.
	var w := UiWardrobe.CARD3.x - UiWardrobe.CARD3_PAD * 2.0
	assert_almost_eq(w / UiWardrobe.CARD3_WINDOW_H, 466.0 / 400.0, 0.02)


func _body(page_h: float) -> Vector2:
	var sheet_h := page_h - UiWardrobe.TOP_GAP
	return Vector2(sheet_h, sheet_h - ShopSheet.HEAD_H)


func test_stage_is_big_on_tall_phones_and_leaves_the_grid_visible() -> void:
	for page_h in [1633.0, 1840.0, 2113.0, 2400.0]:
		var b := _body(page_h)
		var stage := WardrobeRules.stage_height(b.x, b.y)
		assert_between(stage, UiWardrobe.STAGE_MIN_H, UiWardrobe.STAGE_MAX_H, "page %d" % page_h)
		var grid_top := UiWardrobe.RAIL_TOP + UiShopLooks.RAIL_H + UiWardrobe.STAGE_TOP_GAP + stage + UiWardrobe.STAGE_BELOW + UiWardrobe.SECTION_H
		var rows := (b.y - grid_top) / (UiWardrobe.CARD3.y + UiWardrobe.GRID3_GAP)
		assert_true(rows >= 1.5 - 0.01, "page %d: %.2f rows of cards still visible (plan § 5: ≥ 1.5)" % [page_h, rows])
	var tall := _body(2113.0)
	assert_true(WardrobeRules.stage_height(tall.x, tall.y) >= 800.0, "20:9: the stage is about three times the old 300")


func test_texts() -> void:
	assert_eq(WardrobeRules.count_text("pip_skin", 4, 8, 0), "4 / 8")
	assert_eq(WardrobeRules.count_text("trail", 5, 6, 3), "3 of 5 on")
	assert_eq(WardrobeRules.trail_state_text(true, ""), "On · shows in runs")
	assert_eq(WardrobeRules.trail_state_text(true, "Frost Orchard"), "On · Frost Orchard runs")
	assert_eq(WardrobeRules.trail_state_text(false, "Frost Orchard"), "Off")
	assert_eq(WardrobeRules.more_title("pip_skin", 8), "8 Pip looks in the Shop")


func test_menu_fits_without_the_filter_button() -> void:
	var rail := LooksRail.new()
	add_child_autofree(rail)
	rail.show_filter = false
	rail.reserve_count(["trail"])
	rail.size = Vector2(1032.0, UiShopLooks.RAIL_ROW_H)
	rail.set_slots(WardrobeRules.categories())
	await get_tree().process_frame
	assert_true(rail.pills_fit(), "all categories fit in one row (Q-09: no tab touches the edge)")
	rail.set_count("trail", 3)
	assert_eq(rail.get_count("trail"), 3)
	assert_false(rail.get_filter_button().visible, "the Wardrobe has no filter")


## Bina Pipa u Ormaru je široka i niska (16:9 ≈ 1032 × 425): contain drži glavu Pipa u bini (ranije je
## išla 170 px iznad, preko menija kategorija). Na visokoj bini Pip ostaje iste veličine kao u Looksu.
func test_short_stage_keeps_pip_inside() -> void:
	for h in [425.0, 560.0, 877.0]:
		var st := LookStagePip.new()
		st.contain = true
		add_child_autofree(st)
		st.size = Vector2(1032.0, h)
		st.call("_layout")
		assert_true(st.pip_top_px() >= LookStagePip.CONTAIN_TOP - 0.5, "stage %d: Pip head at %.0f" % [h, st.pip_top_px()])
		var free := LookStagePip.new()
		add_child_autofree(free)
		free.size = Vector2(1032.0, h)
		free.call("_layout")
		if h >= 877.0:
			assert_almost_eq(st.pip_box_px(), free.pip_box_px(), 0.5, "tall stage: same Pip as the Looks pop-up")
		else:
			assert_true(st.pip_box_px() >= free.pip_box_px() * 0.85, "stage %d: Pip shrinks at most 15 %%" % h)
	var u2 := LookStagePip.new()
	add_child_autofree(u2)
	u2.size = Vector2(1032.0, 425.0)
	u2.call("_layout")
	assert_true(u2.pip_top_px() < 0.0, "the Looks pop-up framing is unchanged (contain is off by default)")


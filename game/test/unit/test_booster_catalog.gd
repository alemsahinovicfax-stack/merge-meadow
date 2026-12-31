## U3a · Shop › Boosters: katalog redova (BoosterCatalog) — ugovor s U3b (plan-ugradnje § 6.6a) — i
## pečena umjetnost (design/ui-redesign/bake/boosters.json → game/assets/ui/redesign/boosters).
extends GutTest

const CONFIG := preload("res://scripts/monetization/monetization_config.gd")
const ART_BUDGET_BYTES := 640 * 1024


func test_sections_in_spec_order() -> void:
	assert_eq(",".join(BoosterCatalog.section_ids()), "arena,run,season")
	assert_eq(str(BoosterCatalog.section("arena")["title"]), "Arena helpers")
	assert_eq(str(BoosterCatalog.section("run")["title"]), "Run boosts")
	assert_eq(str(BoosterCatalog.section("season")["title"]), "Season boosts")


func test_rows_per_section() -> void:
	assert_eq(",".join(_ids(BoosterCatalog.rows_in("arena"))), "merge_hint,auto_merge")
	assert_eq(",".join(_ids(BoosterCatalog.rows_in("run"))), "magnet,loot_boost,twin_seeds")
	assert_eq(",".join(_ids(BoosterCatalog.rows_in("season"))), "loot_burst")


func test_row_ids_unique_and_complete() -> void:
	var ids := BoosterCatalog.row_ids()
	assert_eq(ids.size(), 6)
	var seen := {}
	for id in ids:
		assert_false(seen.has(id), "duplicate row %s" % id)
		seen[id] = true
		var r := BoosterCatalog.row(id)
		assert_true(BoosterCatalog.section_ids().has(str(r["section"])), "%s: unknown section" % id)


func test_track_rows_match_u3b_contract() -> void:
	var want := {"auto_merge": "automerge", "magnet": "magnet", "loot_boost": "loot", "twin_seeds": "twin"}
	for id in want:
		var r := BoosterCatalog.row(id)
		assert_eq(str(r["kind"]), BoosterCatalog.KIND_LEVELS, id)
		assert_eq(str(r["track"]), str(want[id]), id)
		assert_eq(BoosterCatalog.row_for_track(str(want[id])), id)
	assert_eq(BoosterCatalog.TRACK_CARD, "res://scripts/ui/boosts/boost_track_card.gd")
	assert_eq(BoosterCatalog.TRACK_CARD_FACTORY, "make_shop_card")


func test_booster_rows_are_real_offers() -> void:
	for id in ["merge_hint", "loot_burst"]:
		var r := BoosterCatalog.row(id)
		var booster := str(r["booster"])
		assert_true(CONFIG.all_booster_ids().has(booster), "%s not in MonetizationConfig" % booster)
		assert_eq(BoosterCatalog.row_for_booster(booster), id)
	assert_eq(str(BoosterCatalog.row("merge_hint")["kind"]), BoosterCatalog.KIND_ONCE)
	assert_eq(str(BoosterCatalog.row("loot_burst")["kind"]), BoosterCatalog.KIND_REPEAT)
	assert_true(BoosterCatalog.has_preview("merge_hint"))
	assert_false(BoosterCatalog.has_preview("loot_burst"))


func test_unknown_ids_are_empty() -> void:
	assert_true(BoosterCatalog.row("nope").is_empty())
	assert_true(BoosterCatalog.row_for_track("nope").is_empty())
	assert_true(BoosterCatalog.rows_in("nope").is_empty())


## Pečeno (U5 alat): ruka 256 (320 × 0,8), ikone Loot Bursta 304, sve u budžetu U3a (0,64 MB).
func test_baked_art_present_and_sized() -> void:
	for pressed in [false, true]:
		var hand := UiShopBoosters.hand(pressed)
		assert_not_null(hand, "hand pressed=%s not baked" % pressed)
		if hand != null:
			assert_eq(hand.get_size(), Vector2(256, 256))
	for season in ["country_bloom", "frost_orchard", "lantern_meadow"]:
		var icon := UiShopBoosters.loot_icon(season)
		assert_not_null(icon, "loot icon %s not baked" % season)
		if icon != null:
			assert_eq(icon.get_size(), Vector2(304, 304))


func test_baked_art_within_budget() -> void:
	if not OS.has_feature("editor"):
		# Izvezen paket nema izvorne PNG-ove (samo .import / .ctex): budžet se mjeri u projektu.
		pass_test("source art is measured in the project only")
		return
	var total := 0
	for sub in ["merge_hint", "loot"]:
		var dir := DirAccess.open(UiShopBoosters.ART_DIR + sub)
		assert_not_null(dir, "%s missing" % sub)
		if dir == null:
			continue
		for f in dir.get_files():
			if f.ends_with(".png"):
				# Veličina u AAB-u ≈ uvezen .ctex (lossless WebP); izvorni PNG je gornja granica.
				total += FileAccess.get_file_as_bytes(UiShopBoosters.ART_DIR + sub + "/" + f).size()
	assert_gt(total, 0)
	assert_lt(total, ART_BUDGET_BYTES, "U3a art %d B over the 0.64 MB budget" % total)


func _ids(rows: Array) -> Array[String]:
	var out: Array[String] = []
	for r in rows:
		out.append(str(r["id"]))
	return out

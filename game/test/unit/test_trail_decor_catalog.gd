## Build 24 · kozmetika paket 3: slot Trail, ukrasi i trail_decor.json su u skladu.
## Spec: docs/06-production/build-23/kozmetika-paket-3.md § 3, § 5, § 7.
## Trail v2 (docs/06-production/sljedeci-build/trail-ukrasi-v2.md): Mushroom Rings i Bunting Flags su
## izbačeni (cosmetics.json "retired"), 8 sezonskih ukrasa — svi ukrasi slota prolaze iste provjere.
extends GutTest

const PACK_3 := ["trail_flower_arch", "trail_paper_lanterns", "trail_windmill", "trail_crystal_post"]
const PACK_3_TOTAL := 9500
const SEASONAL := {
	"trail_scarecrow": "country_bloom", "trail_iceberg": "frost_orchard",
	"trail_firefly_jar": "lantern_meadow", "trail_acorn_house": "amber_canopy",
	"trail_moon_chimes": "moonlit_warren", "trail_lighthouse": "coral_tide",
	"trail_star_pinwheel": "starfall_glade", "trail_ember_brazier": "ember_fen",
}
const RETIRED := ["trail_mushroom_ring", "trail_bunting"]


func _all_trail() -> Array:
	return PACK_3 + SEASONAL.keys()


func before_each() -> void:
	CosmeticCatalog.reload()


func test_trail_slot_is_a_run_look() -> void:
	var sd := CosmeticCatalog.get_slot_def(CosmeticCatalog.SLOT_TRAIL)
	assert_false(sd.is_empty(), "slot trail exists")
	assert_eq(str(sd.get("preview", "")), "trail")
	assert_eq(sd.get("applies_to", []), ["run", "shop"])
	assert_true(bool(sd.get("allow_default", false)), "no decor is allowed")
	assert_eq(str(sd.get("default_title", "")), "No decor")
	assert_eq(str(sd.get("toast", "")), "Runs show {title}")
	assert_true(ResourceLoader.exists(str(sd.get("icon", ""))), "slot icon is imported")
	assert_true(UiWardrobe.PREVIEW_KINDS.has("trail"), "trail is a preview kind")
	var ids := CosmeticCatalog.slot_ids()
	assert_eq(ids[ids.size() - 1], CosmeticCatalog.SLOT_TRAIL, "Trail is the 4th (last) tab")


func test_pack_3_items_are_coin_looks() -> void:
	assert_eq(CosmeticCatalog.catalog_version(), 4, "Trail v2 raises the catalog version")
	var total := 0
	for iid: String in PACK_3:
		assert_eq(CosmeticCatalog.get_slot(iid), CosmeticCatalog.SLOT_TRAIL, "%s is a Trail look" % iid)
		assert_true(CosmeticCatalog.is_shop_item(iid), "%s sells for coins" % iid)
		assert_eq(CosmeticCatalog.get_new_since(iid), 3, "%s is new in version 3" % iid)
		assert_eq(CosmeticCatalog.get_item_season(iid), "", "%s shows in every season" % iid)
		assert_lte(CosmeticCatalog.get_description(iid).length(), 40, "%s description fits" % iid)
		# Pillar 2: look nosi samo crtež — nikakav bonus, brzina ili nagrada.
		assert_eq(CosmeticCatalog.get_look(iid).keys(), ["decor"], "%s look is only a drawing" % iid)
		total += CosmeticCatalog.get_coin_cost(iid)
	assert_eq(total, PACK_3_TOTAL, "pack 3 total (without the retired two)")
	assert_eq(CosmeticCatalog.items_in_slot(CosmeticCatalog.SLOT_TRAIL).size(), PACK_3.size() + SEASONAL.size())


## Trail v2: jedan sezonski ukras po sezoni, 2 000 coina, kupuje se coinima, nov u verziji 4.
func test_one_seasonal_decor_per_season() -> void:
	var seasons := {}
	for sd: SeasonDef in SeasonCatalog.all_defs():
		seasons[sd.id] = 0
	assert_eq(seasons.size(), 8, "8 seasons")
	for iid: String in SEASONAL:
		var sid: String = SEASONAL[iid]
		assert_eq(CosmeticCatalog.get_slot(iid), CosmeticCatalog.SLOT_TRAIL, "%s is a Trail look" % iid)
		assert_eq(CosmeticCatalog.get_item_season(iid), sid, "%s belongs to %s" % [iid, sid])
		assert_true(seasons.has(sid), "%s season %s exists" % [iid, sid])
		seasons[sid] = int(seasons.get(sid, 0)) + 1
		assert_true(CosmeticCatalog.is_shop_item(iid), "%s sells for coins" % iid)
		assert_eq(CosmeticCatalog.get_coin_cost(iid), 2000, "%s costs 2 000" % iid)
		assert_eq(CosmeticCatalog.get_new_since(iid), 4, "%s is new in version 4" % iid)
		assert_lte(CosmeticCatalog.get_description(iid).length(), 40, "%s description fits" % iid)
		assert_lte(CosmeticCatalog.get_title(iid).length(), 18, "%s title fits a card" % iid)
		assert_eq(CosmeticCatalog.get_look(iid).keys(), ["decor"], "%s look is only a drawing" % iid)
	for sid in seasons:
		assert_eq(int(seasons[sid]), 1, "season %s has exactly one decor" % sid)


func test_retired_decor_left_the_catalog_with_a_refund() -> void:
	assert_true(CosmeticCatalog.is_multi_slot(CosmeticCatalog.SLOT_TRAIL), "Trail holds many looks at once")
	assert_false(CosmeticCatalog.is_multi_slot(CosmeticCatalog.SLOT_PIP_SKIN), "Pip wears one look")
	var retired := {}
	for r in CosmeticCatalog.retired():
		retired[str(r["id"])] = r
	for iid: String in RETIRED:
		assert_true(CosmeticCatalog.get_item(iid).is_empty(), "%s left the catalog" % iid)
		assert_true(retired.has(iid), "%s is listed as retired" % iid)
		assert_eq(int((retired.get(iid, {}) as Dictionary).get("refund", 0)), 2500, "%s refunds its full price" % iid)
		assert_false((retired.get(iid, {}) as Dictionary).get("title", "") == "", "%s keeps a title for the notice" % iid)
	for key in ["mushroom_ring", "bunting"]:
		assert_false(CosmeticCatalog.trail_decor_defs().has(key), "%s art data is gone" % key)


func test_every_decor_has_art_inside_the_frame() -> void:
	for iid: String in _all_trail():
		var key := CosmeticCatalog.get_trail_decor_key(iid)
		var def := CosmeticCatalog.get_trail_decor(iid)
		assert_false(def.is_empty(), "%s → %s is in trail_decor.json" % [iid, key])
		var sz := TrailDecorArt.size_of(def)
		assert_lte(sz.x, TrailDecorArt.MAX_SIZE.x, "%s width ≤ 150" % key)
		assert_lte(sz.y, TrailDecorArt.MAX_SIZE.y, "%s height ≤ 220" % key)
		var box := Rect2(Vector2.ZERO, sz)
		assert_true(box.grow(0.5).has_point(TrailDecorArt.foot_of(def)), "%s foot inside the frame" % key)
		assert_true(TrailDecorArt.ANIMS.has(str(def.get("anim", "none"))), "%s anim is allowed" % key)
		assert_true(ResourceLoader.exists(str(def.get("base", ""))), "%s base is imported" % key)
		var tex := TrailDecorArt.load_textures(def)
		assert_eq(tex.size(), 2, "%s loads" % key)
		if str(def.get("anim", "none")) != "none":
			# Najviše JEDAN pokretni dio: jedan fajl, pivot u okviru.
			assert_true(def.get("part", null) is String, "%s has one moving part" % key)
			assert_true(ResourceLoader.exists(str(def["part"])), "%s part is imported" % key)
			assert_not_null(tex[1], "%s part loads" % key)
			assert_true(box.has_point(TrailDecorArt.pivot_of(def)), "%s pivot inside the frame" % key)
			assert_lte(float(def.get("period", 0.0)), 3.0, "%s loop ≤ 3 s" % key)


func test_rest_pose_is_still() -> void:
	for iid: String in _all_trail():
		var def := CosmeticCatalog.get_trail_decor(iid)
		for t in [0.0, 0.4, 1.1, 2.7]:
			assert_eq(TrailDecorArt.part_xform(def, t, true), Transform2D.IDENTITY, "%s still at %s s" % [iid, t])
		if str(def.get("anim", "")) == "glint":
			assert_false(TrailDecorArt.part_visible(def, 0.3, true), "glint is off in Reduce motion")
			assert_true(TrailDecorArt.part_visible(def, 0.3, false), "glint shows while running")
			assert_false(TrailDecorArt.part_visible(def, 1.5, false), "glint is off between flashes")


func test_tap_plays_once_and_returns_to_rest() -> void:
	for iid: String in _all_trail():
		var def := CosmeticCatalog.get_trail_decor(iid)
		if str(def.get("anim", "")) == "glint":
			assert_true(TrailDecorArt.part_visible(def, 0.3, false, true), "%s tap shows the glint" % iid)
			assert_false(TrailDecorArt.part_visible(def, TrailDecorArt.TAP_SEC, false, true), "%s glint ends off" % iid)
			continue
		var end := TrailDecorArt.part_xform(def, TrailDecorArt.TAP_SEC, false, true)
		var p := TrailDecorArt.pivot_of(def) + Vector2(30.0, 40.0)
		assert_almost_eq((end * p).distance_to(_rest_point(def, p)), 0.0, 0.5, "%s ends at rest" % iid)


## Krila vjetrenjače se na kraju tapa okrenu pola kruga (simetrična su), ostali dijelovi su u mirnoj pozi.
func _rest_point(def: Dictionary, p: Vector2) -> Vector2:
	if str(def.get("anim", "")) == "spin":
		return TrailDecorArt.pivot_of(def) * 2.0 - p
	return p


func test_unknown_or_empty_decor_draws_nothing() -> void:
	assert_true(CosmeticCatalog.get_trail_decor("").is_empty())
	assert_true(CosmeticCatalog.get_trail_decor("pip_blossom").is_empty(), "other slots have no decor")
	assert_eq(TrailDecorArt.load_textures({}), [])
	assert_eq(TrailDecorArt.load_textures({"base": "res://assets/run/trail/missing.svg"}), [], "missing art = no decor")

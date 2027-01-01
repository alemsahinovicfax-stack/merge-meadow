## U2-a · Shop › Looks: bine skinova (data/cosmetics/look_stages.json + pečeno u assets/ui/redesign/looks).
## Svaki skin iz cosmetics.json (i Classic) ima binu i sve slike za ResourceLoader; pokreti dijelova su
## poznate vrste PartMotion, a jedna bina ne prelazi kapu živih dijelova. Plan-ugradnje § 6.5.
extends GutTest

const STAGE_FILES := ["sky", "back", "front"]
const CARD_FILES := ["back", "front"]
const LAYERS := ["sky", "back", "fx"]


func before_each() -> void:
	CosmeticCatalog.reload()


func _skin_keys() -> Array[String]:
	var out: Array[String] = ["classic"]
	for item: Dictionary in CosmeticCatalog.items_in_slot(CosmeticCatalog.SLOT_PIP_SKIN):
		var key := UiShopLooks.skin_key(str(item.get("id", "")))
		if not out.has(key):
			out.append(key)
	return out


func test_stages_json_has_the_frame() -> void:
	var st := UiShopLooks.stages()
	assert_eq(int(st.get("schema", 0)), 1, "look_stages.json schema 1")
	for k in ["dir", "art_w", "art_h", "feet", "pip_units", "ground_y", "walk_x", "card", "stage", "motion", "stages"]:
		assert_true(st.has(k), "look_stages.json has %s" % k)
	var walk: Array = st.get("walk_x", [])
	assert_eq(walk.size(), 2)
	assert_lt(float(walk[0]), float(walk[1]), "walk_x goes left to right")
	var feet: Array = st.get("feet", [])
	assert_gt(float(feet[1]), float(st.get("ground_y", 0.0)), "Pip stands on the ground (feet below ground_y)")


func test_every_skin_has_a_stage() -> void:
	var keys := _skin_keys()
	assert_gt(keys.size(), 5, "classic + coin skins + Sir Pip")
	for key in keys:
		assert_true(UiShopLooks.has_stage(key), "skin %s needs a stage row in look_stages.json" % key)
		var row: Dictionary = (UiShopLooks.stages().get("stages", {}) as Dictionary).get(key, {})
		assert_false(str(row.get("about", "")).is_empty(), "stage %s has an about line" % key)


func test_every_stage_is_baked_and_loadable() -> void:
	var dir := UiShopLooks.stage_dir()
	for key in _skin_keys():
		for f in STAGE_FILES:
			var rel := "stages/%s/%s.png" % [key, f]
			assert_false(UiShopLooks.bake_row(rel).is_empty(), "_bake.json row for %s" % rel)
			assert_true(ResourceLoader.exists(dir.path_join(rel)), "%s imported" % rel)
		for f in CARD_FILES:
			var rel := "cards/%s/%s.png" % [key, f]
			assert_false(UiShopLooks.bake_row(rel).is_empty(), "_bake.json row for %s" % rel)
			assert_true(ResourceLoader.exists(dir.path_join(rel)), "%s imported" % rel)


func test_card_art_fits_the_window_height() -> void:
	var dir := UiShopLooks.stage_dir()
	for key in _skin_keys():
		var back := load(dir.path_join("cards/%s/back.png" % key)) as Texture2D
		assert_not_null(back, "card back %s loads" % key)
		if back != null:
			assert_eq(back.get_height(), int(UiShopLooks.WINDOW_H), "card %s baked at the window height" % key)


func test_parts_have_known_motion_and_stay_under_the_cap() -> void:
	var dir := UiShopLooks.stage_dir()
	for key in _skin_keys():
		var total := 0
		for layer in LAYERS:
			for rel in UiShopLooks.part_rows(key, layer):
				total += 1
				var id := rel.get_file().get_basename()
				var m := UiShopLooks.motion_for(id)
				assert_false(m.is_empty(), "%s: part %s has a motion row" % [key, id])
				assert_true(PartMotion.KIND_BY_NAME.has(str(m.get("kind", ""))), "%s: %s kind %s is known" % [key, id, str(m.get("kind", ""))])
				assert_true(ResourceLoader.exists(dir.path_join(rel)), "%s imported" % rel)
		assert_lte(total, PartMotion.CARD_MAX_PARTS, "stage %s: %d live parts (cap %d)" % [key, total, PartMotion.CARD_MAX_PARTS])


func test_motion_patterns_compile() -> void:
	for m in UiShopLooks.stages().get("motion", []):
		var re := RegEx.create_from_string(str((m as Dictionary).get("match", "")))
		assert_true(re != null and re.is_valid(), "motion pattern %s" % str((m as Dictionary).get("match", "")))


func test_every_slot_is_a_category_and_spotlight_strings_are_calm() -> void:
	# Meni kategorija (vlasnik 31. 12.): svaki slot iz cosmetics.json je kategorija, i Album (okviri Journala).
	for slot_def in CosmeticCatalog.slots():
		var slot := str(slot_def.get("id", ""))
		assert_true(UiShopLooks.slot_shown(slot), "%s should be a Looks category" % slot)
		assert_true(UiShopLooks.SECTION_SUBS.has(slot), "%s needs a section line" % slot)
	assert_eq(UiShopLooks.DEFAULT_CATEGORY, "pip_skin")
	# Trail v2 (N-71): Trail nosi više ukrasa odjednom (prekidač On / Off), ostali slotovi jednu stvar.
	assert_true(UiShopLooks.is_multi_wear("trail"), "Trail v2: several decors at once (On/Off switch)")
	assert_false(UiShopLooks.is_multi_wear("pip_skin"), "Pip wears one skin")
	# Pillar 2: bez odbrojavanja i „ograničeno vrijeme".
	var words := [UiShopLooks.S_SPOT_KICKER, UiShopLooks.S_SPOT_CTA, UiShopLooks.S_END]
	for line in UiShopLooks.SPOT_LINES.values():
		words.append(str(line))
	for w: String in words:
		var low := w.to_lower()
		for bad in ["limited", "hurry", "left", "ends", "only today", "last chance", "expires"]:
			assert_false(low.contains(bad), "'%s' must not push the player (%s)" % [w, bad])

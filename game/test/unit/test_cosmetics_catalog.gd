## Build 24 · H3 (kozmetika paket 2): katalog, skinovi, rig i art paketa 2 su u skladu.
## Podaci: data/cosmetics/cosmetics.json, data/pip/{skins,rig,animations}.json.
## Plan: docs/06-production/build-24/kozmetika-2.md § 6.
extends GutTest

const PACK_2 := [
	"pip_frost", "pip_lantern", "pip_acorn", "pip_honey", "pip_gardener",
	"meadow_moon", "meadow_peach", "meadow_mint", "journal_pressed", "journal_night",
]
const PACK_2_SKINS := ["frost", "lantern", "acorn", "honey", "gardener"]
## Cijene po stvari iz cd-brief-kozmetika-2.md § 3.1 (zbir u spec-u je pogrešno sabran: 22 300).
const PACK_2_TOTAL := 23100
const CLASSIC_FUR := "#A8E6CF"
const CLASSIC_HEX := ["#A8E6CF", "#7CCBAE", "#D4F5E4", "#FFCCD5", "#FFB88C", "#F2899F", "#3E7D69"]
const TOKENS := ["fur", "fur_sh", "fur_lt", "ear_in", "cheek", "nose", "iris"]
const VIEWS := ["front", "three_q", "side", "back", "top"]


func _json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _skins() -> Dictionary:
	var out := {}
	for s in _json("res://data/pip/skins.json").get("skins", []):
		out[str(s["key"])] = s
	return out


func _anims() -> Dictionary:
	var out := {}
	for a in _json("res://data/pip/animations.json").get("list", []):
		out[str(a["id"])] = a
	return out


func before_each() -> void:
	CosmeticCatalog.reload()


func test_pack_2_items_are_coin_looks_with_short_text() -> void:
	assert_gte(CosmeticCatalog.catalog_version(), 2, "pack 2 raised the catalog version (pack 3 raises it again)")
	var total := 0
	for iid: String in PACK_2:
		var it := CosmeticCatalog.get_item(iid)
		assert_false(it.is_empty(), "%s is in the catalog" % iid)
		assert_true(CosmeticCatalog.is_shop_item(iid), "%s sells for coins" % iid)
		assert_gt(CosmeticCatalog.get_coin_cost(iid), 0, "%s has a price" % iid)
		assert_lte(CosmeticCatalog.get_description(iid).length(), 40, "%s description fits" % iid)
		assert_eq(CosmeticCatalog.get_new_since(iid), 2, "%s is new in version 2" % iid)
		assert_false(CosmeticCatalog.get_slot_def(CosmeticCatalog.get_slot(iid)).is_empty(), "%s has a slot" % iid)
		total += CosmeticCatalog.get_coin_cost(iid)
	assert_eq(total, PACK_2_TOTAL, "pack 2 total")


func test_old_items_are_not_new() -> void:
	for iid in ["pip_blossom", "pip_sky", "pip_knight", "meadow_sunset", "meadow_lavender", "journal_gold"]:
		assert_eq(CosmeticCatalog.get_new_since(iid), -1, "%s stays old" % iid)


func test_every_pip_look_has_a_skin() -> void:
	var skins := _skins()
	for it in CosmeticCatalog.items_in_slot(CosmeticCatalog.SLOT_PIP_SKIN):
		var iid := str(it["id"])
		var key := UiPip.skin_key_from_look(CosmeticCatalog.get_pip_look(iid))
		assert_ne(key, "classic", "%s is not drawn as Classic" % iid)
		assert_true(skins.has(key), "%s → skins.json %s" % [iid, key])
		var sk: Dictionary = skins.get(key, {})
		assert_eq(str(sk.get("cosmetic_id", "")), iid, "skin %s points back to %s" % [key, iid])
		assert_eq((sk.get("tokens", {}) as Dictionary).size(), 7, "%s has 7 colors" % key)


func test_pack_2_skins_are_complete() -> void:
	var skins := _skins()
	for key: String in PACK_2_SKINS:
		var sk: Dictionary = skins[key]
		var tokens: Dictionary = sk["tokens"]
		var recolor: Dictionary = sk["recolor"]
		for i in TOKENS.size():
			assert_eq(str(recolor.get(CLASSIC_HEX[i], "")), str(tokens[TOKENS[i]]), "%s recolor %s" % [key, TOKENS[i]])
		assert_true(ResourceLoader.exists(str(sk.get("hud", ""))), "%s HUD head is imported" % key)
		assert_true(ResourceLoader.exists(UiPip.HUD_DIR % key), "%s HUD found by UiPip.hud_texture" % key)


## Spec § 8.2: nijedan novi skin nema krzno kao Classic (svjetlina se razlikuje ≥ 0,15).
## Blossom / Sky iz prvog paketa su ispod toga (razlika u nijansi) — pravilo je za paket 2.
func test_pack_2_fur_differs_from_classic() -> void:
	var skins := _skins()
	var classic := Color(CLASSIC_FUR).get_luminance()
	for key: String in PACK_2_SKINS:
		var fur := Color(str(skins[key]["tokens"]["fur"])).get_luminance()
		assert_gte(absf(fur - classic), 0.15, "%s fur brightness vs Classic" % key)


func test_skins_json_has_no_prices() -> void:
	for key in _skins():
		assert_false((_skins()[key] as Dictionary).has("coin_cost"), "%s: price lives in cosmetics.json" % key)


func test_overlays_have_rig_nodes_and_art() -> void:
	var rig := _json("res://data/pip/rig.json")
	var skins := _skins()
	for key: String in PACK_2_SKINS:
		for o in skins[key].get("overlays", []):
			var oid := str(o["id"])
			var found := 0
			for v: String in VIEWS:
				for n in rig["views"][v]["nodes"]:
					if str(n.get("overlay", "")) != oid:
						continue
					found += 1
					var file := str(n["sprite"]["file"])
					assert_false(SvgSource.read(file).is_empty(), "%s %s art readable" % [oid, v])
			assert_gte(found, 4, "%s is on Pip in most views" % oid)
			assert_false(SvgSource.read(str(o["file"]["file"])).is_empty(), "%s skins.json file" % oid)


func test_gardener_parts_exist_only_for_gardener() -> void:
	var rig := _json("res://data/pip/rig.json")
	for v: String in VIEWS:
		var ids := []
		for n in rig["views"][v]["nodes"]:
			if str(n.get("skin", "")) == "gardener":
				ids.append(str(n["id"]))
				assert_false(SvgSource.read(str(n["sprite"]["file"])).is_empty(), "%s %s art" % [n["id"], v])
		assert_true(ids.has("g_hat"), "gardener hat in %s" % v)
	for f in ["drop", "sprout"]:
		var fx: Dictionary = rig["fx_frames"][f]
		assert_eq(str(fx.get("skin", "")), "gardener", "fx %s only in the Gardener atlas" % f)


## Novi dijelovi ne smiju imati klasične boje krzna — recolor bi ih obojio u boju skina.
func test_new_parts_avoid_classic_colors() -> void:
	var rig := _json("res://data/pip/rig.json")
	var files := {}
	for v: String in VIEWS:
		for n in rig["views"][v]["nodes"]:
			var sk := str(n.get("skin", ""))
			if sk == "gardener" or (n.has("overlay") and str(n["overlay"]).begins_with("ov_") and not str(n["overlay"]) in ["ov_sprig", "ov_btail", "ov_ctip_l", "ov_ctip_r", "ov_ctail"]):
				files[str(n["sprite"]["file"])] = true
	assert_gt(files.size(), 10, "pack 2 parts found")
	for f in files:
		var text := SvgSource.read(str(f)).to_upper()
		for hx: String in CLASSIC_HEX:
			assert_false(text.contains(hx), "%s uses classic %s" % [f, hx])


## Potpis ≤ 1,5 s, uz Reduce motion samo izraz (bez čestica); poza je mirna i drži zadnji kadar.
func test_signatures_and_poses() -> void:
	var anims := _anims()
	for key: String in PACK_2_SKINS:
		var sig: Dictionary = anims.get("sig_" + key, {})
		var pose: Dictionary = anims.get("pose_" + key, {})
		assert_false(sig.is_empty(), "sig_%s exists" % key)
		assert_false(pose.is_empty(), "pose_%s exists" % key)
		assert_lte(float(sig.get("length", 9.0)), 1.5, "sig_%s ≤ 1.5 s" % key)
		assert_eq(sig.get("reduce_motion", {}), {"type": "expr", "fx": false}, "sig_%s reduce motion" % key)
		assert_eq(str(pose.get("reduce_motion", {}).get("type", "")), "end", "pose_%s ends still" % key)
		assert_true(bool(pose.get("hold_last", false)), "pose_%s holds" % key)
		assert_eq(UiPip.signature_for_skin(key), "sig_" + key)
		assert_eq(UiPip.pose_for_skin(key), "pose_" + key)


## U2 (shop-looks odluka: nijanse × 2): staza se jasno vidi u boji, a i dalje se čita (kanal 0,7–1,2,
## najmanje jedan kanal makar 0,1 od bijele).
func test_meadow_tints_read_but_stay_soft() -> void:
	for iid in ["meadow_sunset", "meadow_lavender", "meadow_moon", "meadow_peach", "meadow_mint"]:
		var c := CosmeticCatalog.get_meadow_modulate(iid)
		assert_ne(c, Color.WHITE, "%s tints" % iid)
		var far := 0.0
		for ch in [c.r, c.g, c.b]:
			assert_between(float(ch), 0.7, 1.2, "%s channel" % iid)
			far = maxf(far, absf(float(ch) - 1.0))
		assert_gte(far, 0.1, "%s tint is visible (× 2)" % iid)
	assert_eq(CosmeticCatalog.get_meadow_modulate("meadow_sunset"), Color(1.16, 0.88, 0.72, 1.0))


func test_album_frames_keep_golden_and_add_new_colors() -> void:
	var gold := UiJournal.album_colors(CosmeticCatalog.get_album_frame("journal_gold"))
	assert_eq(gold["band"], UiJournal.COIN_GOLD, "Golden Album unchanged")
	assert_eq(gold["edge"], UiJournal.GOLD_EDGE)
	var night := UiJournal.album_colors(CosmeticCatalog.get_album_frame("journal_night"))
	assert_eq(night["band"], Color("#3B5292"))
	assert_eq(night["ink"], Color("#FFF3C4"), "light text on the dark plaque")
	var pressed := UiJournal.album_colors(CosmeticCatalog.get_album_frame("journal_pressed"))
	assert_eq(pressed["ink"], UiJournal.INK, "dark text on the pink plaque")
	assert_eq(CosmeticCatalog.get_album_ornament("journal_pressed"), "petals")
	assert_eq(CosmeticCatalog.get_album_ornament("journal_gold"), "")
	assert_eq(CosmeticCatalog.get_album_paper("journal_gold", UiJournal.PAGE_BG), UiJournal.PAGE_BG)
	for kind in ["petals", "stars"]:
		assert_not_null(AlbumOrnaments.texture_for(kind), "ornament %s imported" % kind)

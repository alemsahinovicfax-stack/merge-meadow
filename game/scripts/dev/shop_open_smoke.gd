extends SceneTree

## Shop v2 (design_handoff_shop_v2): četiri taba = četiri ScrollContainera, Seasons prvi i
## podrazumijevani, tab pamti skrol, pergament umjesto zelene, jedno dugme po prodajnoj
## kartici, Seasons kartice po listi stranice (U1: 6 cvjetova, Ember skriven dok je zaključan za
## test), Looks iz cosmetics.json, nema izbačenog teksta.
## Raspored s kupovinama pravim novcem (4 taba, Support) → iap_override = 1; v1 raspored (3 taba,
## coin cijene) provjerava iap_off_smoke.

const REMOVED := [
	"6 flowers for your Album", "same runs, same rewards", "yours to keep", "one-time",
	"wear one", "Journal page", "looks only", "earn in runs", "You have", "to your stock",
	"Bag is full", "for good, on this account", "once per account", "Buy & wear", "Use one",
]

## Stranica Seasons (U1) se učitava tek u radu: smoke se kompajlira prije autoloada.
const SEASONS_PAGE := "res://scripts/ui/shop/shop_page_seasons.gd"

var _backup := ""


func _initialize() -> void:
	call_deferred("_run")


func _fail(msg: String) -> void:
	push_error("shop_open_smoke: %s" % msg)
	MonetizationConfig.iap_override = -1
	CampSmokeUtil.restore_save(self, _backup)
	quit(1)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	_backup = CampSmokeUtil.backup_save()
	MonetizationConfig.iap_override = 1
	var err := change_scene_to_file("res://scenes/ui/shop_screen.tscn")
	if err != OK:
		_fail("shop failed %d" % err)
		return
	await _frames(20)
	var shop := current_scene as Control
	if shop == null:
		_fail("current_scene missing")
		return

	var bg := shop.get_node_or_null("Bg") as ColorRect
	if bg == null or not bg.color.is_equal_approx(Color("#FBEDD7")):
		_fail("page background should be parchment #FBEDD7")
		return
	var bar: Control = shop.call("get_tab_bar")
	var tabs: Array = bar.call("get_tabs")
	var labels: Array[String] = []
	for t in tabs:
		labels.append(str(t.get("label")))
	if labels != ["Seasons", "Looks", "Boosters", "Support"]:
		_fail("tabs %s" % str(labels))
		return
	for t in tabs:
		if (t as Control).size.y < 120.0:
			_fail("tab touch height < 120")
			return
	if str(shop.call("active_tab")) != "looks":
		_fail("shop should open on Looks (build 22)")
		return
	for tab in ["seasons", "looks", "boosters", "support"]:
		var page := shop.call("page_node", tab) as ScrollContainer
		if page == null:
			_fail("missing tab page %s" % tab)
			return
		if page.visible != (tab == "looks"):
			_fail("only Looks page should be visible at start (%s)" % tab)
			return

	# Seasons (U1): kartica po sezoni iz liste stranice (besplatne, pa plaćene teme), 6 cvjetova
	# scene kartice, jedno dugme. Ember Fen nije na listi dok je zaključan za test (inače bi se broj
	# kartica neprimjetno pomjerio).
	var cards := shop.find_children("SeasonCard_*", "", true, false)
	var defs: Array = (load(SEASONS_PAGE) as GDScript).call("list_defs")
	if cards.size() != defs.size() or defs.is_empty():
		_fail("expected %d season cards (list_defs), got %d" % [defs.size(), cards.size()])
		return
	var ember := SeasonCatalog.get_def("ember_fen")
	if ember != null and bool(get_root().get_node("GameState").call("is_test_locked_season", "ember_fen")):
		if shop.find_child("SeasonCard_ember_fen", true, false) != null or defs.has(ember):
			_fail("Ember Fen must not be listed while it is test-locked")
			return
	for card in cards:
		if int(card.call("flower_count")) != 6:
			_fail("%s should show 6 flowers" % card.name)
			return
		var buttons := (card as Node).find_children("BuyButton", "", true, false)
		if buttons.size() != 1:
			_fail("%s should have exactly one buy button" % card.name)
			return

	# Looks iz kataloga: slotovi i 21 stavka (5 + 10 iz paketa 2 + 6 ukrasa Trail iz paketa 3, build 24;
	# Sir Pip nije u Looks).
	shop.call("select_tab", "looks", false)
	await _frames(4)
	for slot_id in ["pip_skin", "meadow_bg", "journal_frame", "trail"]:
		if shop.find_child("LooksSlot_%s" % slot_id, true, false) == null:
			_fail("missing Looks slot %s" % slot_id)
			return
	# Trail v2: 4 opšta + 8 sezonskih ukrasa (Mushroom Rings i Bunting Flags izbačeni) → 27.
	if shop.find_children("CosmeticCard_*", "", true, false).size() != 27:
		_fail("expected 27 cosmetic cards")
		return
	if shop.find_child("WardrobeLink", true, false) == null:
		_fail("Looks should end with the Wardrobe link")
		return

	# Tab pamti skrol dok si u Shopu; ulaz iz huba vraća Looks od vrha (build 22).
	var looks := shop.call("page_node", "looks") as ScrollContainer
	looks.scroll_vertical = 400
	shop.call("select_tab", "support", false)
	await _frames(3)
	shop.call("select_tab", "looks", false)
	await _frames(3)
	if looks.scroll_vertical < 300:
		_fail("Looks should keep its scroll while in the Shop")
		return
	shop.call("refresh_for_meta_hub")
	await _frames(3)
	if str(shop.call("active_tab")) != "looks" or looks.scroll_vertical != 0:
		_fail("entering the Shop should reset to Looks from the top")
		return
	# Ormar · More in Shop → Looks na slotu.
	shop.call("show_cosmetic_slot", "journal_frame")
	await _frames(3)
	if str(shop.call("active_tab")) != "looks":
		_fail("More in Shop should open Looks")
		return
	var looks_page := shop.call("_page", "looks") as Node
	if looks_page != null and looks_page.has_method("get_category"):
		await _frames(3)
		if str(looks_page.call("get_category")) != "journal_frame":
			_fail("More in Shop should open the Album category, got %s" % str(looks_page.call("get_category")))
			return
		if not (shop.find_child("LooksSlot_journal_frame", true, false) as Control).visible:
			_fail("Album section should show in its category")
			return

	# Nijedan izbačeni tekst.
	var text := _all_text(shop)
	for phrase in REMOVED:
		if text.findn(phrase) >= 0:
			_fail("removed copy still present: %s" % phrase)
			return
	MonetizationConfig.iap_override = -1
	CampSmokeUtil.restore_save(self, _backup)
	print("shop_open_smoke OK")
	quit(0)


## Tekst koji kartice crtaju ili nose (imena, dugmad, status, podnaslovi) + Labeli.
func _all_text(root: Node) -> String:
	var out := ""
	for n in root.find_children("*", "", true, false):
		if n is Label:
			out += (n as Label).text + "\n"
		for prop in ["price", "owned_label", "text", "title", "label", "status_text"]:
			if prop in n:
				out += str(n.get(prop)) + "\n"
	for c in root.find_children("SeasonCard_*", "", true, false):
		out += str(c.call("get_name_text")) + "\n"
	return out

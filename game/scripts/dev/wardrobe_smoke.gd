extends SceneTree

## Ormar u pravoj igri (headless). Redizajn 2027-01 (garderoba.md, varijanta A; plan garderoba-plan.md):
##  1. pločica Looks na polju, 0 presjeka s keepoutima / cvijećem / Pipom (kao prije);
##  2. mjere: sheet od vrha stranice (−24), X 96, meni kategorija stane, bina ≥ 420 i mreža vidljiva,
##     kartice 328 × 466 u 3 kolone;
##  3. tap = obuci odmah (Blossom → Pip na polju u Blossomu, poruka u Ormaru); Classic skida izgled;
##     X, veo, povlačenje > 160 i Back zatvaraju; poslije zatvaranja Pip na polju skoči (ApplyMoment),
##     bez druge poruke na polju; Meadow poruka „Runs use Lavender Meadow";
##  4. samo tvoje stvari + osnovna, 0 zaključanih, najviše 1 kartica „+N more in the Shop", 0 cijena;
##  5. proširenje samo podacima: 9 kategorija (meni se skrola), demoN 1 / 5 / 30;
##  6. katalog iz cosmetics.json: id / slot / cijena kao prije;
##  7. svaki recolor ključ postoji u pip parts SVG-ima, atlas skina se rasterizuje;
##  8. Android back zatvara ormar, ne polje; nema riječi „Save";
##  9. Trail: red po ukrasu s prekidačem, broj uključenih na pilulici / bini / zaglavlju.
## Bez statičkih tipova za klase koje vide GameState (-s skripta se kompajlira prije autoloada).
## Build 23 (#115): zatvaranje ormara (0,28 s) i skok Pipa poslije njega se čekaju kao STANJE —
## „0,45 s pa provjeri" je pucalo kad jedan spor frejm pređe i kraj animacije i tajmer.

const SmokeWait := preload("res://scripts/dev/smoke_wait.gd")

const DEMO := preload("res://scripts/dev/wardrobe_demo_catalog.gd")
const PAGE := Vector2(1080.0, 1633.0)
## Slot i cijena po stavci (cijene: balans ciklus 1, 2026-10-21 — ranije 250/200/150/180/120).
const LEGACY := {
	"pip_blossom": ["pip_skin", 2500], "pip_sky": ["pip_skin", 2000],
	"meadow_sunset": ["meadow_bg", 1000], "meadow_lavender": ["meadow_bg", 1200],
	"journal_gold": ["journal_frame", 800], "pip_knight": ["pip_skin", 0],
}
## Build 24 · kozmetika 2 (kozmetika-2.md): 10 stvari samo za coine.
const PACK_2 := {
	"pip_frost": ["pip_skin", 2500], "pip_lantern": ["pip_skin", 2500], "pip_acorn": ["pip_skin", 2500],
	"pip_honey": ["pip_skin", 3000], "pip_gardener": ["pip_skin", 6000],
	"meadow_moon": ["meadow_bg", 1500], "meadow_peach": ["meadow_bg", 1200], "meadow_mint": ["meadow_bg", 1200],
	"journal_pressed": ["journal_frame", 1200], "journal_night": ["journal_frame", 1500],
}
## Build 24 · kozmetika 3 (kozmetika-3.md): slot Trail. Trail v2 (trail-ukrasi-v2.md): Mushroom Rings i
## Bunting Flags izbačeni, 8 sezonskih ukrasa po 2 000 coina.
const PACK_3 := {
	"trail_flower_arch": ["trail", 1500], "trail_paper_lanterns": ["trail", 2000], "trail_windmill": ["trail", 2000],
	"trail_crystal_post": ["trail", 4000],
	"trail_scarecrow": ["trail", 2000], "trail_iceberg": ["trail", 2000], "trail_firefly_jar": ["trail", 2000],
	"trail_acorn_house": ["trail", 2000], "trail_moon_chimes": ["trail", 2000], "trail_lighthouse": ["trail", 2000],
	"trail_star_pinwheel": ["trail", 2000], "trail_ember_brazier": ["trail", 2000],
}

var _failed: bool = false
var _backup := ""
var _gs: Node
var _home: Control
var _stage: Control
var _w: Node


func _initialize() -> void:
	_backup = CampSmokeUtil.backup_save()
	call_deferred("_run")


func _fail(msg: String) -> void:
	_failed = true
	push_error("wardrobe_smoke: " + msg)


func _settle(frames: int = 6) -> void:
	for _i in frames:
		await process_frame


## Ormar je do kraja zatvoren (sljedeći open() inače izađe odmah jer je još „otvoren").
func _closed() -> void:
	await SmokeWait.until(func() -> bool: return not bool(_w.call("is_open")) and not bool(_w.call("is_closing")), 5.0)
	await _settle(2)


func _run() -> void:
	_check_catalog()
	_check_recolor()
	_gs = get_root().get_node_or_null("GameState")
	# Stanje ne smije zavisiti od developerovog save-a: fokus na nekupljenoj
	# premium sezoni (home_band "paid") ne otvara polje.
	_gs.set("skip_debug_season_unlock", true)
	_gs.call("reset_seasons_to_s1")
	_gs.set("tutorial_complete", true)
	var err := change_scene_to_file("res://scenes/meta/meta_hub.tscn")
	if err != OK:
		_fail("hub load failed")
		_finish()
		return
	await _settle(14)
	var hub := get_nodes_in_group("meta_hub")[0] as Control
	hub.call("go_to_page", 2, false)
	await _settle(10)
	var host: Node = hub.get_node("RootVBox/SwipePager").call("get_pages_host")
	_home = host.get_node("Page_2") as Control
	_stage = _home.get_node("%SeasonStage") as Control
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {"pip_blossom": true, "meadow_sunset": true, "meadow_lavender": true, "journal_gold": true})
	cos.set("equipped", {"meadow_bg": "meadow_sunset"})
	if not bool(_stage.call("open_season_field")):
		_fail("could not open the season field")
		_finish()
		return
	await _settle(2)
	await SmokeWait.until(func() -> bool: return not bool(_stage.call("is_field_transitioning")), 20.0)
	await _settle(4)
	_w = _home.get("wardrobe_sheet") as Node
	if _w == null:
		_fail("WardrobeSheet missing on MainMenu")
		_finish()
		return
	_check_field()
	await _check_sheet_layout()
	await _check_live_flow()
	await _check_back()
	await _check_trail()
	await _check_extra()
	_finish()


func _finish() -> void:
	CosmeticCatalog.reload()
	if _stage != null and _stage.has_method("close_season_field"):
		_stage.call("close_season_field", false)
	await _settle(2)
	CampSmokeUtil.restore_save(self, _backup)
	if _failed:
		quit(1)
		return
	print("wardrobe_smoke OK")
	quit(0)


# 6 — katalog
func _check_catalog() -> void:
	var ids := CosmeticCatalog.all_ids()
	var all := LEGACY.merged(PACK_2).merged(PACK_3)
	if ids.size() != all.size():
		_fail("catalog has %d items, expected %d" % [ids.size(), all.size()])
	for id in all:
		var want: Array = all[id]
		if CosmeticCatalog.get_slot(id) != str(want[0]) or CosmeticCatalog.get_coin_cost(id) != int(want[1]):
			_fail("%s slot/cost changed: %s %d" % [id, CosmeticCatalog.get_slot(id), CosmeticCatalog.get_coin_cost(id)])
	for sid in ["pip_skin", "meadow_bg", "journal_frame", "trail"]:
		var sd := CosmeticCatalog.get_slot_def(sid)
		if sd.is_empty() or not bool(sd.get("allow_default", false)):
			_fail("slot %s missing or without Default" % sid)
		if not UiWardrobe.PREVIEW_KINDS.has(str(sd.get("preview", ""))):
			_fail("slot %s has unknown preview kind" % sid)
	if CosmeticCatalog.get_meadow_modulate("meadow_sunset") != Color(1.16, 0.88, 0.72, 1.0):
		_fail("meadow_sunset tint changed")
	if CosmeticCatalog.get_journal_title_color("journal_gold") != Color(0.8, 0.8, 0.8, 1.0):
		_fail("journal_gold title modulate changed")


# 7 — recolor na pravom artu
func _check_recolor() -> void:
	var src := ""
	var dir := DirAccess.open("res://assets/pip/parts")
	if dir == null:
		_fail("assets/pip/parts not readable")
		return
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		if fname.ends_with(".svg"):
			src += FileAccess.get_file_as_string("res://assets/pip/parts/" + fname)
		fname = dir.get_next()
	if src.is_empty():
		_fail("pip part SVGs not readable")
		return
	for it in CosmeticCatalog.items_in_slot("pip_skin"):
		var id := str(it.get("id", ""))
		if CosmeticCatalog.get_look(id).has("skin"):
			# Premium skin (Sir Pip): vlastiti dijelovi, nema recolor mape u katalogu.
			var sk := UiPip.skin_key_from_look(CosmeticCatalog.get_look(id))
			if sk == "classic" or UiPip.atlas_for(sk).get("texture") == null:
				_fail("%s premium skin %s missing" % [id, sk])
			continue
		var map := CosmeticCatalog.get_recolor(id)
		if map.is_empty():
			_fail("%s has no recolor" % id)
		for k in map:
			if src.findn(str(k)) < 0:
				_fail("%s recolor key %s not in pip parts" % [id, k])
		if not UiWardrobe.skin_body_ok(Color(str(map.get("#A8E6CF", "#A8E6CF")))):
			_fail("%s body too dark for the double edge" % id)
		var key := UiPip.skin_key_from_cosmetic(id)
		var atlas: Dictionary = UiPip.atlas_for(key)
		if atlas.is_empty() or atlas.get("texture") == null:
			_fail("%s atlas missing" % id)
	if UiPip.atlas_for("classic").get("texture") == null:
		_fail("classic Pip atlas missing")


# 1 — polje
func _check_field() -> void:
	var btn := _home.get("wardrobe_button") as Control
	if btn == null or not btn.is_visible_in_tree():
		_fail("WardrobeButton not visible on the field")
		return
	var r := Rect2(btn.position, btn.size)
	if r != Rect2(UiHomeField.WARDROBE_RECT):
		_fail("WardrobeButton at %s, expected %s" % [r, Rect2(UiHomeField.WARDROBE_RECT)])
	if not btn.is_in_group("block_hub_swipe"):
		_fail("WardrobeButton must block the hub swipe")
	var own := Rect2(860, 1249, 212, 212)
	for zone in UiHomeField.KEEPOUT:
		var z := Rect2(zone)
		if z != own and z.intersects(r):
			_fail("WardrobeButton hits keepout %s" % z)
	for spot in UiHomeField.MEADOW_SPOTS:
		var base := UiHomeField.spot_base(spot)
		var side := float(spot[2])
		var sr := Rect2(base.x - side * 0.5, base.y - side, side, side)
		if sr.intersects(own):
			_fail("meadow spot %s under the wardrobe keepout" % [spot])
	var zone := Rect2(UiHomeField.PIP_BASE_ZONE)
	var pip_right := zone.end.x + float(UiHomeField.PIP_SIZE) * 0.5
	if pip_right > own.position.x + 0.5:
		_fail("Pip can stand under the wardrobe (right edge %.0f)" % pip_right)


# 2 + 4 — sheet
func _check_sheet_layout() -> void:
	_w.call("open", "", false)
	await _settle(4)
	var page := _home as Control
	var sheet := _w.call("sheet_node") as Control
	var top := sheet.get_global_rect().position.y - page.get_global_rect().position.y
	# Panel ide UiShopV2.RADIUS_SHEET (64) ispod dna (donji uglovi se ne vide, kao u Shopu); mreža ostaje na stranici.
	if absf(top - UiWardrobe.TOP_GAP) > 1.5 or absf(sheet.size.y - 64.0 - (page.size.y - UiWardrobe.TOP_GAP)) > 1.5:
		_fail("sheet rect %s on page %.0f, expected top %.0f" % [Rect2(sheet.position, sheet.size), page.size.y, UiWardrobe.TOP_GAP])
	var close_btn := _w.call("close_button") as Control
	if close_btn == null or not close_btn.is_visible_in_tree() or absf(close_btn.size.y - 96.0) > 0.5:
		_fail("X button %s" % (Rect2(close_btn.position, close_btn.size) if close_btn else "missing"))
	var rail := _w.call("rail") as Control
	if not bool(rail.call("pills_fit")):
		_fail("the 4 categories should fit in one row")
	if rail.call("get_filter_button") != null and (rail.call("get_filter_button") as Control).visible:
		_fail("the Wardrobe menu has no Filter")
	var stage: Rect2 = _w.call("stage_rect")
	if stage.size.y < UiWardrobe.STAGE_MIN_H - 0.5:
		_fail("stage %.0f px, expected at least %.0f" % [stage.size.y, UiWardrobe.STAGE_MIN_H])
	var grid := _w.call("grid_scroll") as Control
	if grid.get_global_rect().end.y > page.get_global_rect().end.y + 0.5:
		_fail("the grid ends under the page bottom (%.0f > %.0f)" % [grid.get_global_rect().end.y, page.get_global_rect().end.y])
	var visible_rows := (grid.get_global_rect().end.y - grid.get_global_rect().position.y) / (UiWardrobe.CARD3.y + UiWardrobe.GRID3_GAP)
	if visible_rows < 1.49:
		_fail("only %.2f rows of cards visible under the stage" % visible_rows)
	for slot_id in (_rules().call("categories") as Array).map(func(sd: Dictionary) -> String: return str(sd.get("id", ""))):
		_w.call("select_slot", slot_id)
		await _settle(2)
		_check_screen(slot_id)
	_w.call("close", false)
	await _settle(2)


func _check_screen(slot_id: String) -> void:
	var defaults := 0
	var links := 0
	for n in _w.call("grid_cell_nodes"):
		var c := n as Control
		if c.name == "ShopLink":
			links += 1
			if int(c.get("count")) != _rules().call("shop_count", _rules().call("listed_items", slot_id), _gs.get("cosmetics").get("owned")):
				_fail("%s: Shop card says +%d" % [slot_id, int(c.get("count"))])
		if c.has_method("is_default"):
			if c.size != UiWardrobe.CARD3:
				_fail("card size %s" % c.size)
			var id := str(c.get("item_id"))
			if id.is_empty():
				defaults += 1
			elif not bool(_gs.call("owns_cosmetic", id)):
				_fail("%s shows an item the player does not own: %s" % [slot_id, id])
		if c.has_method("state_text") and not bool(_gs.call("owns_cosmetic", str(c.get("item_id")))):
			_fail("%s: trail row for an unowned decor %s" % [slot_id, c.get("item_id")])
		var t := (str(c.get("title")) + " " + str(c.get("item_id"))).to_lower()
		for word in ["buy", "coins", "price", "$", "€", "save"]:
			if t.contains(word):
				_fail("card text '%s' contains '%s'" % [t, word])
	var want_default := 0 if slot_id == "trail" else 1
	if defaults != want_default:
		_fail("%s has %d default cards, expected %d" % [slot_id, defaults, want_default])
	if links > 1:
		_fail("%s has %d Shop cards" % [slot_id, links])


# 3 — živi tok: tap = obuci odmah
func _check_live_flow() -> void:
	var field := _stage.get_node("%SeasonField")
	var pip := field.get_node("MeadowPip")
	var apply_toast := _home.get_node_or_null("%FieldOverlayInner/ApplyToast") as Control
	_w.call("open", "", false, "pip_skin")
	await _settle(2)
	if str(_w.call("stage_kind")) != "companion":
		_fail("Pip stage kind %s" % _w.call("stage_kind"))
	var card := _w.call("get_card", "pip_blossom") as Control
	if card == null:
		_fail("pip_blossom card missing")
		return
	card.call("simulate_tap")
	await _settle(2)
	if str(_gs.call("get_equipped_cosmetic", "pip_skin")) != "pip_blossom":
		_fail("tap should wear pip_blossom at once")
	if UiPip.equipped_skin_key() != "blossom":
		_fail("equipped rig skin is '%s', want blossom" % UiPip.equipped_skin_key())
	if not bool(card.get("worn")):
		_fail("Blossom card should say Wearing")
	var stage_texts: PackedStringArray = _w.call("stage_texts")
	if stage_texts[0] != "Pip Blossom" or stage_texts[1] != UiWardrobe.WEARING_TEXT:
		_fail("stage texts %s" % str(stage_texts))
	if not str(_w.call("last_toast")).contains("Pip Blossom"):
		_fail("tap should toast in the Wardrobe: '%s'" % _w.call("last_toast"))
	(_w.call("close_button") as Node).call("_emit_clicked")
	# Stanje, ne vrijeme (#115): skok (0,56 s) krene kad se sheet zatvori — gleda se svaki frejm.
	var hop := {"seen": false}
	await SmokeWait.until(func() -> bool:
		hop["seen"] = bool(hop["seen"]) or bool(pip.call("is_apply_playing"))
		return not bool(_w.call("is_open")) and bool(hop["seen"]), 5.0)
	if bool(_w.call("is_open")):
		_fail("sheet still open after X")
	if not bool(hop["seen"]):
		_fail("ApplyMoment hop did not start after close")
	if apply_toast != null and apply_toast.visible and str(apply_toast.get("text")).contains("Blossom"):
		_fail("the field must not toast again after the Wardrobe closes")
	await SmokeWait.until(func() -> bool: return not bool(pip.call("is_apply_playing")), 5.0)

	# Classic Pip skida izgled odmah; tap na veo zatvara.
	_w.call("open", "", false, "pip_skin")
	await _settle(2)
	(_w.call("get_card", "") as Node).call("simulate_tap")
	if str(_gs.call("get_equipped_cosmetic", "pip_skin")) != "":
		_fail("Classic card should take the look off at once")
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	((_w.get("sheet") as Node).get("_veil") as Control).gui_input.emit(ev)
	await _settle(2)
	if bool(_w.call("is_open")) and not bool(_w.call("is_closing")):
		_fail("veil tap did not close the Wardrobe")
	await _closed()

	# Povlačenje: 100 px ostaje, 200 px zatvara.
	_w.call("open", "", false)
	await _settle(2)
	_w.call("simulate_drag", 100.0)
	if not bool(_w.call("is_open")) or bool(_w.call("is_closing")):
		_fail("drag 100 px closed the sheet")
	_w.call("simulate_drag", 200.0)
	if not bool(_w.call("is_closing")) and bool(_w.call("is_open")):
		_fail("drag 200 px did not close the sheet")
	await _closed()

	# Meadow: staza na bini, poruka iz slot.toast odmah na tap.
	_w.call("open", "", false, "meadow_bg")
	await _settle(2)
	if str(_w.call("stage_kind")) != "meadow":
		_fail("Meadow stage kind %s" % _w.call("stage_kind"))
	_w.call("pick", "meadow_bg", "meadow_lavender")
	if str(_w.call("last_toast")) != "Runs use Lavender Meadow":
		_fail("meadow toast '%s'" % _w.call("last_toast"))
	if str(_gs.call("get_equipped_cosmetic", "meadow_bg")) != "meadow_lavender":
		_fail("Lavender should be worn at once")
	var compare := _w.call("compare_button") as Control
	if compare == null or not compare.visible:
		_fail("Meadow stage should offer Hold to compare")
	_w.call("close", false)
	await _settle(2)
	var save_dict: Dictionary = (_gs.get("cosmetics") as Object).call("to_save_dict")
	if not save_dict.has("owned_cosmetics") or not save_dict.has("equipped_cosmetics"):
		_fail("save keys changed")
	if (save_dict["equipped_cosmetics"] as Dictionary).has("pip_skin"):
		_fail("Default must be stored as a missing key")

	# Album: stranica Journala s okvirom na bini.
	_w.call("open", "", false, "journal_frame")
	await _settle(2)
	if str(_w.call("stage_kind")) != "album":
		_fail("Album stage kind %s" % _w.call("stage_kind"))
	_w.call("pick", "journal_frame", "journal_gold")
	var album := _w.call("album_stage") as Node
	if str(album.get("frame_id")) != "journal_gold":
		_fail("Album stage should show the gold frame, got %s" % album.get("frame_id"))
	_w.call("pick", "journal_frame", "")
	_w.call("close", false)
	await _settle(2)


# 9 — Trail: red po ukrasu s prekidačem
func _check_trail() -> void:
	var cos: Object = _gs.get("cosmetics")
	cos.set("owned", {"trail_paper_lanterns": true})
	_w.call("open", "", false, "trail")
	await _settle(3)
	var tabs: Array = _w.call("get_tabs")
	if tabs.size() != 4:
		_fail("trail: %d categories, expected 4" % tabs.size())
	if (_w.call("get_cards") as Array).size() != 0:
		_fail("trail: no cards, only rows (no 'No decor' card any more)")
	var rows: Array = _w.call("trail_rows")
	if rows.size() != 1 or str((rows[0] as Node).get("item_id")) != "trail_paper_lanterns":
		_fail("trail: rows %s, expected only the owned Paper Lanterns" % str(rows.map(func(r: Node) -> String: return str(r.get("item_id")))))
		return
	var row := rows[0] as Node
	var thumb := row.get("thumb") as Control
	if thumb == null or str(thumb.get("kind")) != "trail" or not bool(thumb.call("decor_loaded")):
		_fail("trail: the row should draw its decor")
	if _w.call("more_card") == null:
		_fail("trail: the list should link to the Shop for more decor")
	var stage := _w.call("stage_preview") as Control
	if str(stage.get("kind")) != "trail" or str((_w.call("stage_texts") as PackedStringArray)[1]) != "No decor on":
		_fail("trail: empty stage should say No decor on")
	row.call("simulate_tap")
	await _settle(2)
	if not bool(row.get("on")) or not bool(_w.call("rail").call("get_count", "trail") == 1):
		_fail("trail: tap should switch the decor on and count it on the pill")
	if not _trail().call("is_on", "trail_paper_lanterns"):
		_fail("trail: GameState should have Paper Lanterns on")
	if str(_w.call("shown_decor")) != "trail_paper_lanterns" or not bool(stage.call("is_playing_decor")):
		_fail("trail: the stage should play Paper Lanterns")
	if str(_w.call("last_toast")) != "Paper Lanterns on · 1 on":
		_fail("trail toast '%s'" % _w.call("last_toast"))
	_w.call("close", false)
	await _settle(2)
	_trail().call("set_on", "trail_paper_lanterns", false)
	cos.set("owned", {})


# 8 — back
func _check_back() -> void:
	_w.call("open", "", false)
	await _settle(2)
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _settle(3)
	if bool(_w.call("is_open")) and not bool(_w.call("is_closing")):
		_fail("back did not close the wardrobe")
	if not bool(_gs.get("home_season_field_open")):
		_fail("back closed the field instead of the wardrobe")
	await _closed()


# 5 — proširenje samo podacima
func _check_extra() -> void:
	var cos: Object = _gs.get("cosmetics")
	CosmeticCatalog.load_from_dict(DEMO.catalog())
	cos.set("owned", DEMO.owned())
	cos.set("equipped", {})
	cos.set("wardrobe_seen", 1)
	_w.call("open", "", false, "pip_skin")
	await _settle(3)
	var tabs: Array = _w.call("get_tabs")
	var want_tabs: int = (_rules().call("categories") as Array).size()
	if tabs.size() != want_tabs or want_tabs < 5:
		_fail("extra: %d pills, expected %d (4 real + demo slots)" % [tabs.size(), want_tabs])
	var cards: Array = _w.call("get_cards")
	var owned_pips := 0
	for it in CosmeticCatalog.items_in_slot("pip_skin"):
		if bool(DEMO.owned().get(str(it.get("id", "")), false)):
			owned_pips += 1
	if cards.size() != owned_pips + 1:
		_fail("extra: %d Pip cards, expected %d owned + Classic" % [cards.size(), owned_pips])
	var fresh := 0
	for c in cards:
		if bool(c.get("is_new")):
			fresh += 1
	if fresh != 1:
		_fail("extra: %d NEW cards, expected 1" % fresh)
	_w.call("select_slot", "combo_ring")
	await _settle(3)
	if str(_w.call("current_slot")) != "combo_ring" or str(_w.call("rail").call("active_slot")) != "combo_ring":
		_fail("extra: the last category should be active after select")
	var act := _w.call("rail").call("get_pill", "combo_ring") as Control
	var rail := _w.call("rail") as Control
	if act == null or act.get_global_rect().end.x > rail.get_global_rect().end.x + 0.5:
		_fail("extra: active pill not in view")
	_w.call("close", false)
	await _settle(2)
	for n in [1, 5, 30]:
		CosmeticCatalog.load_from_dict(DEMO.catalog_n(n))
		cos.set("owned", DEMO.owned_n(n))
		cos.set("equipped", {})
		_w.call("open", "", false, "pip_skin")
		await _settle(2)
		var got: int = (_w.call("get_cards") as Array).size() - 1
		if got != n:
			_fail("demoN %d: %d cards" % [n, got])
		_w.call("close", false)
		await _settle(2)
	CosmeticCatalog.reload()
	cos.set("owned", {})
	cos.set("equipped", {})


## WardrobeRules / WardrobeTrail koriste GameState: -s skripta ih ne smije imenovati (#250) — load u runtimeu.
func _rules() -> GDScript:
	return load("res://scripts/ui/wardrobe/wardrobe_rules.gd") as GDScript


func _trail() -> GDScript:
	return load("res://scripts/ui/wardrobe/wardrobe_trail.gd") as GDScript

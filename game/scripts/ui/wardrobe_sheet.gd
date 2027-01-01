class_name WardrobeSheet
extends Control

## Ormar (Wardrobe) — redizajn 2027-01, varijanta A (docs/04-experience/ui-redesign/garderoba.md;
## mockup design/ui-redesign/wardrobe; plan ugradnja/garderoba-plan.md). Otvara se s polja sezone
## (dugme „Looks") i iz Shop › Looks („Wardrobe"); zatvara X, povlačenjem, tapom na veo i Backom.
## Raspored (sheet = ShopSheet U0a do vrha stranice; ništa nije konstanta 1633 / 1920):
##   zaglavlje — „Wardrobe" + X; ispod „Looks only — no effect on play" (Pillar 2);
##   meni kategorija — LooksRail (U2) bez Filtera: Pip · Meadow · Album · Trail; roza tačka = NEW,
##                     Trail pilula nosi broj uključenih ukrasa;
##   bina — ono što se nosi, veliko: Pip na bini skina (LookStagePip), Meadow na stazi runa (ItemPreview),
##          Album kao stranica Journala (WardrobeAlbumStage), Trail sa uključenim ukrasima koji se
##          smjenjuju nasumičnim redom (kao vreća u runu); čip „✓ Wearing" / „3 on" i natpis;
##   sekcija — „Your Pip looks" + podnaslov + čip „4 / 8" (Trail „3 of 5 on");
##   mreža — SAMO tvoje stvari (3 kolone, WardrobeCard) + osnovna; ništa zaključano; na kraju
##           „+N more in the Shop" (WardrobeMoreCard → Shop › Looks, ista kategorija);
##   Trail — redovi s prekidačem (WardrobeTrailRow, WardrobeTrail šav prema trail-decor-v2).
## Tap = obuci odmah (apply_wardrobe sa svim slotovima, isto kao Looks; save „uskoro", F3): nema pending
## stanja ni snimanja na zatvaranju (Q-04 / Q-13 klasa bugova nestaje). Poruka (PopupToast) u sheetu.

## (nošeno, promijenjeni slotovi) — na početku zatvaranja.
signal applied(pending: Dictionary, changed: Array)
## Sheet je sasvim spušten (ApplyMoment na polju kreće odavde).
signal close_finished(changed: Array)
## item_id "" = „+N more in the Shop" (Shop › Looks na kategoriji slota).
signal shop_requested(slot_id: String, item_id: String)

const OPEN_GROUP := "wardrobe_sheet_open"
const CHIPS_Z := UiPip.HOST_LIFT + 20
## Bina Pipa crta dijelove i masku do HOST_LIFT + 15 (LookStagePip). Ispod bine je traka u boji panela
## iznad tih dijelova, a naslov sekcije i mreža su iznad trake: pad (pahulje) i tlo spuštene slike
## (LookStagePip.contain) ne izlaze preko kartica. GL Compat ne reže (greske-katalog #24).
const COVER_Z := UiPip.HOST_LIFT + 21
const ABOVE_Z := UiPip.HOST_LIFT + 22
const TOAST_Z := UiPip.HOST_LIFT + 30

## Ono što se sad nosi, po slotu (čitaju ga main_menu i testovi; Ormar više nema „pending" izbor).
var pending: Dictionary = {}
var sheet: ShopSheet

var _slot: String = ""
var _season: String = ""
var _changed: Array = []
var _grid_sig: String = ""
var _laid_h: float = -1.0

var _sub: Control
var _rail: LooksRail
var _stage_slot: Control
var _stage_cover: Control
var _stage_pip: LookStagePip
var _stage_preview: ItemPreview
var _stage_album: WardrobeAlbumStage
var _chips: StageChips
var _compare: CompareButton
var _section: SectionHead
var _scroll: ScrollContainer
var _grid: Control
var _toast: PopupToast
var _cycle: Timer
var _bag: Array[String] = []
var _shown_decor: String = ""
var _swap_tween: Tween
## Ormar sam oblači (pick / toggle_trail): cosmetics_changed tog tapa ne gradi binu drugi put.
var _applying: bool = false
var _last_toast: String = ""


func _ready() -> void:
	name = "WardrobeOverlay"
	# Ista ravan kao BasketPickerOverlay / UpgradesOverlay (z 45) — iznad chromea polja.
	z_index = 45
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build()
	GameState.cosmetics_changed.connect(_on_cosmetics_changed)
	WardrobeTrail.connect_changed(_on_trail_changed)


func is_open() -> bool:
	return sheet != null and sheet.is_open()


func is_closing() -> bool:
	return sheet != null and sheet.is_closing()


func current_slot() -> String:
	return _slot


func sheet_node() -> Control:
	return sheet.panel


func open_y() -> float:
	return sheet.open_y()


# ── Otvaranje / zatvaranje ────────────────────────────────────────────────────

## `slot` = kategorija koju traži link iz Shop › Looksa ("" = prva s NEW, inače Pip).
func open(season_id: String = "", animated: bool = true, slot: String = "") -> void:
	if is_open() and not is_closing():
		return
	_season = season_id
	_changed = []
	_snapshot()
	var ids := _category_ids()
	_slot = WardrobeRules.first_category(ids, slot, _new_slots())
	visible = true
	add_to_group(OPEN_GROUP)
	_layout(true)
	_rebuild_rail()
	_show_slot()
	sheet.open(animated)


## Zatvori (X, veo, povlačenje, Back). Izbor je već snimljen na tap — ovdje samo „viđeno" (NEW).
func close(animated: bool = true) -> void:
	if not is_open() or is_closing():
		return
	sheet.close(animated)


func _on_sheet_closing() -> void:
	GameState.cosmetics.mark_wardrobe_seen()
	_stop_cycle()
	if _stage_pip != null:
		_stage_pip.park()
	_toast.clear()
	_last_toast = ""
	applied.emit(pending.duplicate(), _changed.duplicate())


func _on_sheet_closed() -> void:
	visible = false
	if is_in_group(OPEN_GROUP):
		remove_from_group(OPEN_GROUP)
	# Kartice drže NEW do zatvaranja; sljedeće otvaranje gradi mrežu iznova.
	_grid_sig = ""
	close_finished.emit(_changed.duplicate())


func _snapshot() -> void:
	pending = {}
	for sid in CosmeticCatalog.slot_ids():
		var eq := GameState.get_equipped_cosmetic(sid)
		if not eq.is_empty():
			pending[sid] = eq


## Home: izgradi mrežu dok igrač još gleda polje, da tap na „Looks" ne čeka gradnju kartica (FIX-TEL-2).
## Sheet ostaje sakriven; izlozi (slike, atlas Pipa) se učitaju lijeno, kao u Looksu.
func prewarm(season_id: String) -> void:
	if is_open() or not is_inside_tree():
		return
	_season = season_id
	_snapshot()
	_slot = WardrobeRules.first_category(_category_ids(), "", _new_slots())
	_layout(false)
	if _grid_signature() != _grid_sig:
		_rebuild_grid()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and sheet != null and is_open():
		_layout(false)
	elif (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST) and is_open() \
			and not _changed.is_empty():
		# Q-13: izbor je već primijenjen, save je bio „uskoro" (F3) — u pozadini ga snimi odmah.
		GameState.save_player_save()


# ── Izbor ─────────────────────────────────────────────────────────────────────

## Tap na karticu: obuci odmah (id "" = osnovna stvar slota). Ista stvar ponovo = samo skok na bini.
## Trail nema „jednu" stvar: tap prebacuje prekidač tog ukrasa.
func pick(slot_id: String, item_id: String) -> void:
	if is_closing():
		return
	if slot_id == WardrobeTrail.SLOT:
		toggle_trail(item_id, not WardrobeTrail.is_on(item_id))
		return
	if GameState.get_equipped_cosmetic(slot_id) == item_id:
		Sfx.play("ui_tap")
		_hop_stage()
		return
	var want := {}
	for sid in CosmeticCatalog.slot_ids():
		var eq := GameState.get_equipped_cosmetic(sid)
		if not eq.is_empty():
			want[sid] = eq
	if item_id.is_empty():
		want.erase(slot_id)
	else:
		want[slot_id] = item_id
	var before := GameState.get_equipped_cosmetic(slot_id)
	_applying = true
	var changed := GameState.apply_wardrobe(want)
	_applying = false
	if not changed.has(slot_id):
		Sfx.play("ui_tap")
		return
	_note_changed(changed)
	Sfx.play("wear")
	_snapshot()
	_sync_cards()
	if slot_id == _slot:
		_refresh_stage(_step_dir(slot_id, before, item_id))
		var card := get_card(item_id)
		if card != null:
			card.show_worn()
	_show_toast(WardrobeRules.wear_toast(CosmeticCatalog.get_slot_def(slot_id), item_id), slot_id)


## Prekidač ukrasa staze (više uključenih odjednom; trail-decor-v2).
func toggle_trail(item_id: String, on: bool) -> void:
	if is_closing():
		return
	_applying = true
	var ok := WardrobeTrail.set_on(item_id, on)
	_applying = false
	if not ok:
		return
	_note_changed([WardrobeTrail.SLOT])
	Sfx.play("ui_toggle_on" if on else "ui_toggle_off")
	_snapshot()
	_sync_trail()
	if on and _slot == WardrobeTrail.SLOT:
		# Upravo uključen ukras odmah na bini i pusti svoj pokret (odgovor na tap, i uz Reduce motion).
		_bag.clear()
		_show_decor(item_id)
		_stage_preview.hop()
		_stop_cycle()
		_refresh_trail_stage()
	var n := WardrobeTrail.enabled_ids().size()
	var text := UiWardrobe.TRAIL_TOAST_ON if on else UiWardrobe.TRAIL_TOAST_OFF
	_show_toast(text % [CosmeticCatalog.get_title(item_id), n], WardrobeTrail.SLOT)


## Važi samo zadnja promjena: nova poruka zamijeni staru (dvije složene bi druga pala iza donje trake).
func _show_toast(text: String, slot_id: String) -> void:
	_last_toast = text
	_toast.clear()
	_toast.show_text(text, _slot_icon(slot_id))


## Zadnja poruka Ormara (testovi; PopupToast pilula je prvih ~180 ms prozirna).
func last_toast() -> String:
	return _last_toast


func select_slot(slot_id: String) -> void:
	if slot_id == _slot or not _category_ids().has(slot_id):
		return
	_slot = slot_id
	_rail.set_active(slot_id)
	_show_slot()
	_scroll.scroll_vertical = 0


func changed_slots() -> Array:
	return _changed.duplicate()


func _note_changed(slots: Array) -> void:
	for s in slots:
		if not _changed.has(s):
			_changed.append(s)


## Q-04: izgled obučen ili kupljen negdje drugo dok je Ormar otvoren (Shop, poklon) — Ormar pokaže istinu.
func _on_cosmetics_changed(slots: Array) -> void:
	if _applying or not is_open() or is_closing():
		return
	_snapshot()
	if _grid_signature() != _grid_sig:
		_rebuild_grid()
		_refresh_stage(0)
	else:
		_sync_cards()
		_sync_trail()
		if slots.has(_slot) and _slot != WardrobeTrail.SLOT:
			_refresh_stage(0)
	_sync_rail()


func _on_trail_changed(_ids: Array) -> void:
	_on_cosmetics_changed([WardrobeTrail.SLOT])


# ── Gradnja ───────────────────────────────────────────────────────────────────

func _build() -> void:
	sheet = ShopSheet.new()
	sheet.name = "WardrobeSheet"
	sheet.scroll_root = get_parent()
	add_child(sheet)
	sheet.closing.connect(_on_sheet_closing)
	sheet.closed.connect(_on_sheet_closed)
	sheet.head.draw.connect(_draw_head)
	var body := sheet.body

	_sub = Control.new()
	_sub.name = "LooksOnly"
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub.draw.connect(_draw_sub)
	body.add_child(_sub)

	_rail = LooksRail.new()
	_rail.show_filter = false
	_rail.reserve_count([WardrobeTrail.SLOT])
	body.add_child(_rail)
	_rail.section_picked.connect(select_slot)

	_stage_slot = Control.new()
	_stage_slot.name = "StageSlot"
	_stage_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_stage_slot)
	_stage_pip = LookStagePip.new()
	_stage_pip.contain = true
	_stage_pip.visible = false
	_stage_slot.add_child(_stage_pip)
	_stage_preview = ItemPreview.new()
	_stage_preview.name = "StagePreview"
	_stage_preview.preview_size = ItemPreview.SIZE_STAGE
	_stage_preview.live_pose = true
	_stage_preview.visible = false
	_stage_slot.add_child(_stage_preview)
	_stage_album = WardrobeAlbumStage.new()
	_stage_album.visible = false
	_stage_slot.add_child(_stage_album)
	_chips = StageChips.new()
	_chips.name = "StageChips"
	_chips.z_index = CHIPS_Z
	_stage_slot.add_child(_chips)
	_compare = CompareButton.new()
	_compare.name = "HoldToCompare"
	_compare.z_index = CHIPS_Z
	_compare.visible = false
	_stage_slot.add_child(_compare)
	_compare.held.connect(_on_compare)

	_stage_cover = Control.new()
	_stage_cover.name = "StageCover"
	_stage_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_cover.z_index = COVER_Z
	_stage_cover.draw.connect(_draw_stage_cover)
	body.add_child(_stage_cover)

	_section = SectionHead.new()
	_section.name = "SectionHead"
	_section.z_index = ABOVE_Z
	body.add_child(_section)

	_scroll = ScrollContainer.new()
	_scroll.name = "ItemGrid"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.z_index = ABOVE_Z
	body.add_child(_scroll)
	_grid = Control.new()
	_grid.name = "Grid"
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(_grid)
	TouchScroller.attach(_scroll)

	_toast = PopupToast.new()
	_toast.name = "WardrobeToast"
	_toast.z_index = TOAST_Z
	sheet.panel.add_child(_toast)

	_cycle = Timer.new()
	_cycle.name = "TrailCycle"
	_cycle.wait_time = UiWardrobe.TRAIL_CYCLE_SEC
	_cycle.timeout.connect(_next_decor)
	add_child(_cycle)


func _ready_sheet_colors() -> void:
	_stage_pip.panel_fill = sheet.panel_fill
	_stage_preview.set_frame(float(UiWardrobe.STAGE2_BORDER), float(UiWardrobe.STAGE2_RADIUS), UiShopV2.INK, sheet.panel_fill)
	_stage_album.panel_fill = sheet.panel_fill


## Raspored iz visine stranice (stranica je viša na visokim telefonima).
func _layout(force: bool) -> void:
	if size.y < 10.0 or (not force and is_equal_approx(_laid_h, size.y)):
		return
	_laid_h = size.y
	_ready_sheet_colors()
	sheet.sheet_h = size.y - UiWardrobe.TOP_GAP
	sheet.call("_layout")
	var body_h := sheet.sheet_h - ShopSheet.HEAD_H
	var x := UiWardrobe.PAD_X
	var w := size.x - x * 2.0
	_sub.position = Vector2(x + 16.0, 0.0)
	_sub.size = Vector2(w, UiWardrobe.SUB_LINE_H)
	_rail.position = Vector2(x, UiWardrobe.RAIL_TOP - (UiShopLooks.RAIL_ROW_H - UiShopLooks.RAIL_H) * 0.5)
	_rail.size = Vector2(w, UiShopLooks.RAIL_ROW_H)
	var stage_y := UiWardrobe.RAIL_TOP + UiShopLooks.RAIL_H + UiWardrobe.STAGE_TOP_GAP
	var stage_h := WardrobeRules.stage_height(sheet.sheet_h, body_h)
	_stage_slot.position = Vector2(x, stage_y)
	_stage_slot.size = Vector2(w, stage_h)
	for n: Control in [_stage_pip, _stage_preview, _stage_album, _chips]:
		n.position = Vector2.ZERO
		n.size = _stage_slot.size
	_compare.size = _compare.get_combined_minimum_size()
	_compare.position = Vector2(w - UiWardrobe.CHIP2_INSET - _compare.size.x, stage_h - UiWardrobe.CHIP2_INSET - UiWardrobe.CHIP2_H)
	# Traka od dna bine do dna panela, unutar ivice panela (ivica ostaje vidljiva).
	var edge := float(UiShopV2.SHEET_EDGE)
	_stage_cover.position = Vector2(edge, stage_y + stage_h)
	_stage_cover.size = Vector2(size.x - edge * 2.0, body_h - stage_y - stage_h + UiShopV2.RADIUS_SHEET)
	_stage_cover.queue_redraw()
	var sec_y := stage_y + stage_h + UiWardrobe.STAGE_BELOW
	_section.position = Vector2(x, sec_y)
	_section.size = Vector2(w, UiWardrobe.SECTION_H)
	var grid_y := sec_y + UiWardrobe.SECTION_H
	_scroll.position = Vector2(x, grid_y)
	_scroll.size = Vector2(w, maxf(100.0, body_h - grid_y))
	_toast.setup(sheet.sheet_h - UiWardrobe.TOAST_LANE_UP, 1.6, size.x * 0.5)


func _draw_stage_cover() -> void:
	_stage_cover.draw_rect(Rect2(Vector2.ZERO, _stage_cover.size), sheet.panel_fill)


func _draw_head() -> void:
	UiHomeV3.draw_text(sheet.head, 900, float(UiWardrobe.TITLE2_PX), UiWardrobe.TITLE, Vector2(40.0, 44.0), UiShopV2.INK)


func _draw_sub() -> void:
	var y := (_sub.size.y - float(UiWardrobe.SUB_LINE_PX)) * 0.5
	_sub.draw_circle(Vector2(10.0, _sub.size.y * 0.5), 9.0, UiShopLooks.MINT)
	_sub.draw_arc(Vector2(10.0, _sub.size.y * 0.5), 9.0, 0.0, TAU, 20, UiShopV2.INK, 2.5, true)
	UiHomeV3.draw_text(_sub, 800, float(UiWardrobe.SUB_LINE_PX), UiShopLooks.S_LOOKS_ONLY, Vector2(32.0, y), UiShopV2.INK_SUB)


func _category_ids() -> Array[String]:
	var out: Array[String] = []
	for sd in WardrobeRules.categories():
		out.append(str(sd.get("id", "")))
	return out


func _new_slots() -> Array[String]:
	var out: Array[String] = []
	for sid in _category_ids():
		if _slot_has_new(sid):
			out.append(sid)
	return out


func _slot_has_new(slot_id: String) -> bool:
	for it in CosmeticCatalog.items_in_slot(slot_id):
		if GameState.cosmetics.is_new(str(it.get("id", ""))):
			return true
	return false


func _slot_icon(slot_id: String) -> Texture2D:
	return UiWardrobe.icon(str(CosmeticCatalog.get_slot_def(slot_id).get("icon", "")))


func _rebuild_rail() -> void:
	_rail.set_slots(WardrobeRules.categories())
	_rail.set_active(_slot)
	_sync_rail()


func _sync_rail() -> void:
	for sid in _category_ids():
		_rail.set_dot(sid, _slot_has_new(sid))
	_rail.set_count(WardrobeTrail.SLOT, WardrobeTrail.enabled_ids().size())


## Nova kategorija: mreža (ako se promijenila), zaglavlje sekcije i bina.
func _show_slot() -> void:
	if _grid_signature() != _grid_sig:
		_rebuild_grid()
	else:
		_sync_cards()
		_sync_trail()
	_refresh_stage(0)


func _owned_dict() -> Dictionary:
	return GameState.cosmetics.owned


func _grid_signature() -> String:
	var parts := PackedStringArray([_slot, _season, str(MonetizationConfig.iap_enabled())])
	for it in CosmeticCatalog.items_in_slot(_slot):
		var iid := str(it.get("id", ""))
		parts.append("%s:%d%d" % [iid, int(GameState.owns_cosmetic(iid)), int(GameState.cosmetics.is_new(iid))])
	return "|".join(parts)


func _rebuild_grid() -> void:
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_grid_sig = _grid_signature()
	var sd := CosmeticCatalog.get_slot_def(_slot)
	if sd.is_empty():
		return
	var items := WardrobeRules.listed_items(_slot)
	var owned := _owned_dict()
	var more := WardrobeRules.shop_count(items, owned)
	var h := 0.0
	if _slot == WardrobeTrail.SLOT:
		h = _build_trail(items, owned, more)
	else:
		h = _build_cards(sd, items, owned, more)
	_grid.custom_minimum_size = Vector2(_scroll.size.x, h + UiWardrobe.GRID_BOTTOM_PAD)
	_grid.size = _grid.custom_minimum_size
	_sync_section()


func _build_cards(sd: Dictionary, items: Array[Dictionary], owned: Dictionary, more: int) -> float:
	var cells := WardrobeRules.owned_cells(sd, items, owned)
	var worn := GameState.get_equipped_cosmetic(_slot)
	var index := 0
	for cell in cells:
		var card := WardrobeCard.new()
		card.name = "Card_%s" % (cell if not cell.is_empty() else "default")
		card.position = WardrobeRules.cell3_pos(index)
		_grid.add_child(card)
		card.setup(_slot, cell, cell == worn, not cell.is_empty() and GameState.cosmetics.is_new(cell))
		var sid := _slot
		card.wear_tapped.connect(func(iid: String) -> void: pick(sid, iid))
		index += 1
	if more > 0:
		var wide := cells.size() <= 1
		if wide and index % UiWardrobe.GRID3_COLS == UiWardrobe.GRID3_COLS - 1:
			index += 1
		var link := WardrobeMoreCard.new()
		link.name = "ShopLink"
		link.position = WardrobeRules.cell3_pos(index)
		_grid.add_child(link)
		link.setup(_slot, more, wide)
		link.shop_tapped.connect(_on_shop_link)
		index += 2 if wide else 1
	return WardrobeRules.grid3_height(index)


func _build_trail(items: Array[Dictionary], owned: Dictionary, more: int) -> float:
	var y := 0.0
	var any := false
	for it in items:
		var iid := str(it.get("id", ""))
		if not bool(owned.get(iid, false)):
			continue
		any = true
		var row := WardrobeTrailRow.new()
		row.name = "Row_%s" % iid
		row.position = Vector2(0.0, y)
		_grid.add_child(row)
		var season := WardrobeTrail.season_of(iid)
		var def := SeasonCatalog.get_def(season) if not season.is_empty() else null
		row.setup(iid, WardrobeTrail.is_on(iid), def.display_name if def != null else "")
		row.toggled_to.connect(toggle_trail)
		y += UiWardrobe.TRAIL_ROW_H + UiWardrobe.TRAIL_ROW_GAP
	if more > 0:
		var link := WardrobeMoreCard.new()
		link.name = "ShopLink"
		link.position = Vector2(0.0, y)
		_grid.add_child(link)
		link.setup(_slot, more, not any, any)
		link.shop_tapped.connect(_on_shop_link)
		y += link.size.y + UiWardrobe.TRAIL_ROW_GAP
	if any:
		var note := Label.new()
		note.name = "TrailNote"
		note.text = UiWardrobe.TRAIL_NOTE
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiStage.style(note, 800, UiWardrobe.TRAIL_NOTE_PX, UiShopV2.INK_SUB, 1.2)
		note.position = Vector2(16.0, y)
		note.size = Vector2(_scroll.size.x - 32.0, 80.0)
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_grid.add_child(note)
		y += 80.0
	return y


func _sync_cards() -> void:
	var worn := GameState.get_equipped_cosmetic(_slot)
	for card in get_cards():
		card.set_worn(card.item_id == worn)


func _sync_trail() -> void:
	if _slot != WardrobeTrail.SLOT:
		_sync_rail()
		return
	for row in trail_rows():
		row.set_on(WardrobeTrail.is_on(row.item_id))
		row.queue_redraw()
	_sync_section()
	_sync_rail()
	_refresh_trail_stage()


func _sync_section() -> void:
	var sd := CosmeticCatalog.get_slot_def(_slot)
	var items := WardrobeRules.listed_items(_slot)
	var owned := 0
	for it in items:
		if GameState.owns_cosmetic(str(it.get("id", ""))):
			owned += 1
	var on := WardrobeTrail.enabled_ids().size()
	_section.title = WardrobeRules.section_title(_slot)
	_section.sub = WardrobeRules.section_sub(sd)
	_section.count = WardrobeRules.count_text(_slot, owned, items.size(), on)
	_section.mint = _slot == WardrobeTrail.SLOT and on > 0
	_section.queue_redraw()


# ── Bina ──────────────────────────────────────────────────────────────────────

func _kind(slot_id: String) -> String:
	return str(CosmeticCatalog.get_slot_def(slot_id).get("preview", "swatch"))


## Smjer ulaska bine pri promjeni skina (‹ › kao u Looksu): kartica desno od stare = s desna.
func _step_dir(slot_id: String, before: String, after: String) -> int:
	var cells := WardrobeRules.owned_cells(CosmeticCatalog.get_slot_def(slot_id), WardrobeRules.listed_items(slot_id), _owned_dict())
	var a := cells.find(before)
	var b := cells.find(after)
	if a < 0 or b < 0 or a == b:
		return 0
	return 1 if b > a else -1


func _refresh_stage(dir: int) -> void:
	_stop_cycle()
	_compare.visible = false
	var kind := _kind(_slot)
	var worn := GameState.get_equipped_cosmetic(_slot)
	_stage_pip.visible = kind == "companion"
	_stage_album.visible = kind == "album"
	_stage_preview.visible = kind != "companion" and kind != "album"
	var chips := _chips
	chips.mode = "wearing"
	chips.name_text = CosmeticCatalog.get_title(worn) if not worn.is_empty() else str(CosmeticCatalog.get_slot_def(_slot).get("default_title", ""))
	chips.new_on = not worn.is_empty() and GameState.cosmetics.is_new(worn)
	chips.swatch = Color.TRANSPARENT
	chips.decor = []
	match kind:
		"companion":
			_stage_pip.show_skin(UiShopLooks.skin_key(worn), dir, false)
		"album":
			_stage_album.show_frame(worn)
		"trail":
			_refresh_trail_stage()
			return
		_:
			var args: Dictionary = CosmeticCatalog.get_slot_def(_slot).get("preview_args", {})
			_stage_preview.configure(kind, CosmeticCatalog.get_look(worn), _pip_look(), _season, str(args.get("subject", "pip")))
			if kind == "meadow":
				chips.swatch = _tint_color(worn)
				_compare.visible = not worn.is_empty()
			if dir != 0:
				_swap_in()
	chips.queue_redraw()


func _refresh_trail_stage() -> void:
	if _kind(_slot) != "trail":
		return
	var on := WardrobeTrail.enabled_ids()
	_chips.mode = "trail"
	_chips.count = on.size()
	_chips.new_on = false
	var icons: Array = []
	for i in mini(3, on.size()):
		var tex := TrailDecorArt.load_textures(CosmeticCatalog.get_trail_decor_def(str(CosmeticCatalog.get_look(on[i]).get("decor", ""))))
		icons.append(tex[0] if not tex.is_empty() else null)
	_chips.decor = icons
	_chips.queue_redraw()
	if on.is_empty():
		_shown_decor = ""
		_stage_preview.configure("trail", {}, {}, _season)
		_stop_cycle()
		return
	if not on.has(_shown_decor):
		_bag.clear()
		_show_decor(on[0] if UiMotion.on() else _draw_from_bag(on))
	# Reduce motion: bina ne smjenjuje ukrase sama (stoji prvi uključeni; redovi pokazuju sve).
	if on.size() >= 2 and _cycle.is_stopped() and visible and not UiMotion.on():
		_cycle.start()
	elif on.size() < 2 or UiMotion.on():
		_stop_cycle()


## Vreća kao u runu (trail-ukrasi-v2 § 5): svaki jednom dok se ne prođu svi, nikad isti dvaput zaredom.
func _draw_from_bag(on: Array[String]) -> String:
	if _bag.is_empty():
		_bag = on.duplicate()
		_bag.shuffle()
		if _bag.size() > 1 and _bag[0] == _shown_decor:
			_bag.push_back(_bag.pop_front())
	return _bag.pop_front()


func _next_decor() -> void:
	var on := WardrobeTrail.enabled_ids()
	if on.size() < 2 or not is_open() or _slot != WardrobeTrail.SLOT:
		_stop_cycle()
		return
	_bag = _bag.filter(func(id: String) -> bool: return on.has(id))
	_show_decor(_draw_from_bag(on))
	_swap_in()
	_stage_preview.hop()


func _show_decor(item_id: String) -> void:
	_shown_decor = item_id
	var season := WardrobeTrail.season_of(item_id)
	_stage_preview.configure("trail", CosmeticCatalog.get_look(item_id), {}, season if not season.is_empty() else _season)


func _stop_cycle() -> void:
	if _cycle != null and not _cycle.is_stopped():
		_cycle.stop()


## Nova stvar na bini: kratko pretapanje (UiMotion: uz Reduce motion bez pretapanja).
func _swap_in() -> void:
	if _swap_tween != null and _swap_tween.is_valid():
		_swap_tween.kill()
	if UiMotion.on() or not is_inside_tree():
		_stage_preview.modulate.a = 1.0
		return
	_stage_preview.modulate.a = 0.35
	_swap_tween = create_tween()
	_swap_tween.tween_property(_stage_preview, "modulate:a", 1.0, UiWardrobe.T_STAGE_SWAP)


func _hop_stage() -> void:
	match _kind(_slot):
		"companion":
			_stage_pip.hop()
		"album":
			pass
		_:
			_stage_preview.hop()


func _pip_look() -> Dictionary:
	return CosmeticCatalog.get_pip_look(GameState.get_equipped_cosmetic(CosmeticCatalog.SLOT_PIP_SKIN))


func _tint_color(item_id: String) -> Color:
	var tint: Variant = CosmeticCatalog.get_look(item_id).get("tint", null)
	var base := Color("#C3DDA8")
	if tint is Array and (tint as Array).size() >= 3:
		return Color(base.r * float(tint[0]), base.g * float(tint[1]), base.b * float(tint[2]))
	return base


## „Hold to compare": dok se drži, staza bez nijanse.
func _on_compare(down: bool) -> void:
	var worn := GameState.get_equipped_cosmetic(_slot)
	_stage_preview.configure("meadow", {} if down else CosmeticCatalog.get_look(worn), _pip_look(), _season)
	_chips.dim = down
	_chips.queue_redraw()


func _on_shop_link(slot_id: String) -> void:
	shop_requested.emit(slot_id, "")


# ── Za testove ────────────────────────────────────────────────────────────────

func get_cards() -> Array[WardrobeCard]:
	var out: Array[WardrobeCard] = []
	for c in _grid.get_children():
		if c is WardrobeCard and not c.is_queued_for_deletion():
			out.append(c as WardrobeCard)
	return out


func get_card(item_id: String) -> WardrobeCard:
	for card in get_cards():
		if card.item_id == item_id:
			return card
	return null


func trail_rows() -> Array[WardrobeTrailRow]:
	var out: Array[WardrobeTrailRow] = []
	for c in _grid.get_children():
		if c is WardrobeTrailRow and not c.is_queued_for_deletion():
			out.append(c as WardrobeTrailRow)
	return out


func trail_row(item_id: String) -> WardrobeTrailRow:
	for row in trail_rows():
		if row.item_id == item_id:
			return row
	return null


func more_card() -> WardrobeMoreCard:
	for c in _grid.get_children():
		if c is WardrobeMoreCard and not c.is_queued_for_deletion():
			return c as WardrobeMoreCard
	return null


## Pilule menija (stari smokeovi zovu ih „tabovi").
func get_tabs() -> Array[Control]:
	var out: Array[Control] = []
	for sid in _category_ids():
		var p := _rail.get_pill(sid)
		if p != null:
			out.append(p)
	return out


func rail() -> LooksRail:
	return _rail


func grid_cell_nodes() -> Array[Control]:
	var out: Array[Control] = []
	for c in _grid.get_children():
		if not c.is_queued_for_deletion():
			out.append(c as Control)
	return out


func stage_kind() -> String:
	return _kind(_slot)


func stage_pip() -> LookStagePip:
	return _stage_pip


func stage_preview() -> ItemPreview:
	return _stage_preview


func album_stage() -> WardrobeAlbumStage:
	return _stage_album


func stage_rect() -> Rect2:
	return _stage_slot.get_global_rect()


## [natpis bine, čip gore lijevo] — „Frost Pip", „Wearing" / „3 on" / „No decor on".
func stage_texts() -> PackedStringArray:
	return PackedStringArray([_chips.name_text if _chips.mode != "trail" else "", _chips.top_text()])


func section_texts() -> PackedStringArray:
	return PackedStringArray([_section.title, _section.sub, _section.count])


func shown_decor() -> String:
	return _shown_decor


## Bina Traila sama smjenjuje ukrase (tajmer radi)?
func trail_cycling() -> bool:
	return _cycle != null and not _cycle.is_stopped()


func toast() -> PopupToast:
	return _toast


func close_button() -> Control:
	return sheet.close_button


func grid_scroll() -> ScrollContainer:
	return _scroll


func tabs_scroll() -> Control:
	return _rail


func compare_button() -> Control:
	return _compare


func simulate_drag(dy: float) -> void:
	sheet.simulate_drag(dy)


# ══ Unutrašnje komponente ═════════════════════════════════════════════════════

## Čipovi bine: gore lijevo „✓ Wearing" (breskva) ili Trail „3 on" + sličice uključenih (mint);
## NEW pored; dolje lijevo bijeli natpis s imenom (Meadow: s krugom nijanse). Ne hvata dodir.
class StageChips extends Control:
	var mode: String = "wearing"
	var name_text: String = ""
	var new_on: bool = false
	var swatch: Color = Color.TRANSPARENT
	var count: int = 0
	var decor: Array = []
	var dim: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func top_text() -> String:
		if mode == "trail":
			return UiWardrobe.TRAIL_N_ON % count if count > 0 else UiWardrobe.TRAIL_NONE_ON
		return UiWardrobe.WEARING_TEXT

	func _draw() -> void:
		var inset := UiWardrobe.CHIP2_INSET
		var h := UiWardrobe.CHIP2_H
		var px := float(UiWardrobe.CHIP2_PX)
		var x := inset
		if mode == "trail":
			x = _draw_trail_chip(Vector2(inset, inset), h, px)
		else:
			var tw := UiHomeV3.text_w(900, px, UiWardrobe.WEARING_TEXT)
			var r := Rect2(Vector2(inset, inset), Vector2(tw + 84.0, h))
			draw_style_box(UiShopV2.box(UiShopLooks.PEACH, roundi(h * 0.5), 4, UiShopV2.INK), r)
			var cy := r.get_center().y
			draw_polyline(PackedVector2Array([Vector2(r.position.x + 24.0, cy + 1.0), Vector2(r.position.x + 32.0, cy + 9.0),
				Vector2(r.position.x + 46.0, cy - 7.0)]), UiShopV2.INK, 5.0, true)
			UiHomeV3.draw_text(self, 900, px, UiWardrobe.WEARING_TEXT, Vector2(r.position.x + 58.0, cy - px * 0.5), UiShopV2.INK)
			x = r.end.x
		if new_on:
			UiShopLooks.draw_new_pill(self, Vector2(x + 16.0 + 50.0, inset + h * 0.5), 28.0)
		if mode == "trail" or name_text.is_empty():
			return
		var sw := swatch.a > 0.0
		var nw := UiHomeV3.text_w(900, 40, name_text)
		var lead := 66.0 if sw else 32.0
		var nr := Rect2(Vector2(inset, size.y - inset - 84.0), Vector2(nw + lead + 32.0, 84.0))
		draw_style_box(UiShopV2.box(Color(0.102, 0.102, 0.078, 0.22), 24), Rect2(nr.position + Vector2(0.0, 6.0), nr.size))
		draw_style_box(UiShopV2.box(UiShopV2.CREAM, 24, 4, UiShopV2.INK), nr)
		if sw:
			var c := Vector2(nr.position.x + 38.0, nr.get_center().y)
			draw_circle(c, 18.0, UiSettings.OFF if dim else swatch)
			draw_arc(c, 18.0, 0.0, TAU, 24, UiShopV2.INK, 3.0, true)
		UiHomeV3.draw_text(self, 900, 40.0, name_text, Vector2(nr.position.x + lead, nr.get_center().y - 20.0), UiShopV2.INK)

	func _draw_trail_chip(at: Vector2, h: float, px: float) -> float:
		var text := top_text()
		var tw := UiHomeV3.text_w(900, px, text)
		var icons := decor.size()
		var w := tw + 48.0 + float(icons) * (h - 12.0 + 6.0) + (8.0 if icons > 0 else 0.0)
		var r := Rect2(at, Vector2(w, h))
		var fill := UiShopV2.CREAM if count > 0 else Color.WHITE
		draw_style_box(UiShopV2.box(fill, roundi(h * 0.5), 4, UiShopV2.INK), r)
		var x := r.position.x + 24.0
		if count > 0:
			var c := Vector2(x + 18.0, r.get_center().y)
			draw_circle(c, 22.0, UiShopLooks.MINT)
			draw_arc(c, 22.0, 0.0, TAU, 24, UiShopV2.INK, 3.0, true)
			var n := str(count)
			var nw := UiHomeV3.text_w(900, 30, n)
			UiHomeV3.draw_text(self, 900, 30.0, n, Vector2(c.x - nw * 0.5, c.y - 15.0), UiShopV2.INK)
			UiHomeV3.draw_text(self, 900, px, " on", Vector2(x + 40.0, r.get_center().y - px * 0.5), UiShopV2.INK)
			x += 40.0 + UiHomeV3.text_w(900, px, " on") + 10.0
		else:
			UiHomeV3.draw_text(self, 900, px, text, Vector2(x, r.get_center().y - px * 0.5), UiShopV2.INK)
			x += tw + 10.0
		var s := h - 12.0
		for tex in decor:
			var cell := Rect2(Vector2(x, r.position.y + 6.0), Vector2(s, s))
			draw_style_box(UiShopV2.box(UiShopLooks.MINT.lerp(Color.WHITE, 0.55), 12, 2, Color(UiShopV2.INK, 0.4)), cell)
			if tex is Texture2D:
				var t := tex as Texture2D
				var k := (s - 8.0) / maxf(1.0, maxf(t.get_width(), t.get_height()))
				var ts := Vector2(t.get_size()) * k
				draw_texture_rect(t, Rect2(cell.get_center() - ts * 0.5, ts), false)
			x += s + 6.0
		return r.end.x


## „Hold to compare": drži = staza bez nijanse (kao Looks); bez zvuka. Pilula dolje desno na bini.
class CompareButton extends Control:
	signal held(down: bool)
	var _down: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _get_minimum_size() -> Vector2:
		return Vector2(UiHomeV3.text_w(900, 30, UiWardrobe.COMPARE_TEXT) + 96.0, UiWardrobe.CHIP2_H)

	func is_down() -> bool:
		return _down

	func _gui_input(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
			return
		accept_event()
		set_down(mb.pressed)

	func set_down(on: bool) -> void:
		if _down == on:
			return
		_down = on
		held.emit(on)
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_VISIBILITY_CHANGED:
			set_down(false)

	func _draw() -> void:
		var r := Rect2(Vector2(0.0, 3.0 if _down else 0.0), size)
		draw_style_box(UiShopV2.box(UiShopLooks.GOLD_FLASH if _down else UiShopV2.CREAM, roundi(size.y * 0.5), 4, UiShopV2.INK), r)
		var c := Vector2(r.position.x + 38.0, r.get_center().y)
		draw_circle(c, 16.0, Color.WHITE)
		draw_arc(c, 16.0, 0.0, TAU, 24, UiShopV2.INK, 3.0, true)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -16), c + Vector2(0, 16), c + Vector2(-16, 0)]), UiShopV2.INK)
		UiHomeV3.draw_text(self, 900, 30.0, UiWardrobe.COMPARE_TEXT, Vector2(r.position.x + 66.0, r.get_center().y - 15.0), UiShopV2.INK)


## Zaglavlje sekcije: naslov 48/900, podnaslov 30/800, čip broja desno (Trail: mint kad je nešto uključeno).
class SectionHead extends Control:
	var title: String = ""
	var sub: String = ""
	var count: String = ""
	var mint: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var px := float(UiWardrobe.SECTION_TITLE_PX)
		UiHomeV3.draw_text(self, 900, px, title, Vector2(8.0, 4.0), UiShopV2.INK)
		var cw := 0.0
		if not count.is_empty():
			var tw := UiHomeV3.text_w(900, 32, count, 0.0, true)
			cw = tw + 44.0
			var h := UiWardrobe.COUNT_CHIP_H
			var r := Rect2(Vector2(size.x - cw - 4.0, 2.0), Vector2(cw, h))
			draw_style_box(UiShopV2.box(UiShopLooks.MINT if mint else UiShopV2.PAGE, roundi(h * 0.5), 3, Color(UiShopV2.INK, 0.5)), r)
			UiHomeV3.draw_text(self, 900, 32.0, count, Vector2(r.position.x + 22.0, r.get_center().y - 16.0), UiShopV2.INK, 0.0, true)
		var sp := float(UiWardrobe.SECTION_SUB_PX)
		var line := UiShopLooks.ellipsize(sub, 800, sp, size.x - 16.0)
		UiHomeV3.draw_text(self, 800, sp, line, Vector2(8.0, 4.0 + px + 10.0), UiShopV2.INK_SUB)

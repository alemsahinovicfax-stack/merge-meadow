extends ShopPage

## Shop · tab Looks v3 (U2, plan-ugradnje § 6.5, spec design/ui-redesign/shop-looks/spec.md).
## Redom: meni kategorija (LooksRail: pilula po slotu + Filter; zalijepi se ispod tende) · Spotlight
## (najnovije nekupljene stvari svoje kategorije, bez odbrojavanja — Pillar 2) · sekcija IZABRANE
## kategorije `LooksSlot_<slot>` (zaglavlje s medaljonom i „2 / 8", mreža 2 kolone ShopLookCard:
## CosmeticCard_<id> za coine, PremiumCard_<id> za Sir Pipa) · kraj (Ormar + „New looks arrive with updates.").
## Kategorije (vlasnik 31. 12.: „meni gdje se bira šta se prikazuje, a ne da se skrola 4 km"): grade se
## sve sekcije, vidi se jedna; pilula je bira. Zadnja kategorija živi dok igra radi; prva u sesiji je ona
## s NEW stvarima, inače Pip. Back i promjena taba Shopa ne diraju kategoriju (ona nije nivo navigacije).
## Tap na karticu (van dugmeta, i na dugme koje trenutno ništa ne radi — „✓ Wearing") → pop-up stavke
## (LookSheet): bina, ‹ ›, Wear / ✓ Wearing / Take off.
## Wear / Take off idu kroz GameState.apply_wardrobe (F3: save odgođen 0,5 s, kao zatvaranje Ormara) s
## cijelim stanjem slotova, pa ih Ormar (Q-04) ne vraća.
## Red „Free coins" (J2) više nije u Looksu: gradi ga Support (U3a). Build 24 (kozmetika 2): NEW na
## karticama i tačka na tabu dok u ovoj posjeti ima novih nekupljenih stvari (snimak pri ulasku u Shop;
## „viđeno" čim se Looks otvori).

const SLOT_FLASH_SEC := UiShopLooks.SLOT_FLASH_SEC
## Sekcija ispod zalijepljene trake: razmak od trake do zaglavlja.
const JUMP_GAP := 16.0

## Zadnja izabrana kategorija u ovoj sesiji igre (preživi novu gradnju stranice, npr. poslije runa).
static var _session_category: String = ""

var _cosmetic_cards: Dictionary = {}
## Sir Pip: sku → ShopLookCard (PremiumCard_<id>).
var _premium_cards: Dictionary = {}
var _slot_headers: Dictionary = {}
var _groups: Dictionary = {}
var _grids: Dictionary = {}
var _empty_rows: Dictionary = {}
## Stavke po slotu, redom iz kataloga (i redom u mreži).
var _slot_items: Dictionary = {}
var _rail_slots: Array = []
var _rail: LooksRail
var _rail_slot: Control
var _rail_host: Control
var _filter_menu: LooksFilterMenu
var _filter: int = 0
## N-63: kartice koje su se vidjele kad su filter / kategorija izabrani ostaju vidljive dok se izbor ne
## promijeni. Inače „Not yours yet" sakrije upravo kupljenu karticu, mreža pomakne sljedeću pod prst i
## brzi tapovi kupe stvar koju igrač nije birao.
var _filter_view: Dictionary = {}
## N-72: stvari Spotlighta pri zadnjem izboru igrača. Kupovina zadnje nove stvari iz mreže ne skloni
## Spotlight (288 px + razmak) do sljedećeg izbora — mreža ispod prsta se ne pomakne (kao _filter_view).
var _spot_hold: Array[String] = []
var _spot: _Spotlight
var _sheet: LookSheet
## Kategorija koja se vidi (slot id).
var _category: String = ""
var _cat_tween: Tween
## Stvari s oznakom NEW u ovoj posjeti (snimak pri ulasku u Shop).
var _new_looks: Dictionary = {}
## Igrač je stvarno u Shopu (hub gradi stranicu unaprijed — tada se ništa ne označava viđenim).
var _visit: bool = false


func tab_id() -> String:
	return "looks"


func content_separation() -> int:
	return UiShopV2.LOOKS_SLOT_GAP


func queue_build(steps: Array[Callable]) -> void:
	_rail_slots.clear()
	_slot_items.clear()
	for slot in CosmeticCatalog.slots():
		var slot_id := str(slot.get("id", ""))
		var items := UiShopLooks.shop_items(slot_id)
		if items.is_empty():
			continue
		_slot_items[slot_id] = items
		if UiShopLooks.slot_shown(slot_id):
			_rail_slots.append(slot)
	_category = _pick_category()
	steps.append(_add_rail_slot)
	steps.append(_add_spotlight)
	for slot in CosmeticCatalog.slots():
		var slot_id := str(slot.get("id", ""))
		if not _slot_items.has(slot_id):
			continue
		steps.append(_add_slot_group.bind(slot))
		for iid: String in _slot_items[slot_id]:
			steps.append(_add_cosmetic_card.bind(slot_id, iid))
	steps.append(_add_looks_end)
	steps.append(_add_rail_host)
	steps.append(_add_sheet)


## Red „Free coins" gradi Support (vlasnik UiShopV2.FREE_COINS_PAGE, review N-52); Looks ga ne gradi,
## a školjka (`shop_screen.get_free_coins_row`) pita stranicu vlasnika.


# --- traka, Spotlight, sekcije, kartice ---


## Mjesto trake u listi (traka sama je zadnje dijete sadržaja: iznad kartica i za dodir, _add_rail_host).
func _add_rail_slot() -> void:
	_rail_slot = Control.new()
	_rail_slot.name = "LooksRailSlot"
	_rail_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rail_slot.custom_minimum_size = Vector2(UiShopV2.CARD_W, UiShopLooks.RAIL_ROW_H)
	content.add_child(_rail_slot)


func _add_spotlight() -> void:
	_spot = _Spotlight.new()
	_spot.name = "LooksSpotlight"
	content.add_child(_spot)
	_spot.clicked.connect(_on_spotlight)
	_sync_spotlight()


func _add_slot_group(slot: Dictionary) -> void:
	var slot_id := str(slot.get("id", ""))
	var group := VBoxContainer.new()
	group.name = "LooksSlot_%s" % slot_id
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_theme_constant_override("separation", 24)
	group.visible = slot_id == _category and UiShopLooks.slot_shown(slot_id)
	content.add_child(group)
	var head := _SlotHeader.new()
	head.name = "SlotHeader"
	head.slot = slot_id
	head.icon = UiWardrobe.icon(str(slot.get("icon", "")))
	group.add_child(head)
	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = UiShopLooks.GRID_COLS
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", UiShopLooks.GRID_GAP_X)
	grid.add_theme_constant_override("v_separation", UiShopLooks.GRID_GAP_Y)
	group.add_child(grid)
	var empty := _EmptyRow.new()
	empty.name = "NothingHere"
	empty.visible = false
	group.add_child(empty)
	_slot_headers[slot_id] = head
	_groups[slot_id] = group
	_grids[slot_id] = grid
	_empty_rows[slot_id] = empty


func _add_cosmetic_card(slot_id: String, iid: String) -> void:
	var grid := _grids[slot_id] as GridContainer
	var card := ShopLookCard.new()
	var iap := CosmeticCatalog.is_iap_item(iid)
	card.name = ("PremiumCard_%s" if iap else "CosmeticCard_%s") % iid
	grid.add_child(card)
	card.configure(iid, flow.confirm_id, flow.iap_busy_sku(), false, flow.restoring())
	card.open_requested.connect(_open_sheet)
	card.press_started.connect(_prepare_sheet)
	card.wear_pressed.connect(wear)
	card.take_off_pressed.connect(take_off)
	if iap:
		card.buy_pressed.connect(flow.money_buy)
		flow.connect_coin_card(card)
		_premium_cards[CosmeticCatalog.get_sku(iid)] = card
		return
	card.set_new(_is_new_card(iid))
	card.buy_requested.connect(flow.request_confirm)
	card.buy_confirmed.connect(buy_confirmed)
	card.short_tapped.connect(_on_cosmetic_short)
	_cosmetic_cards[iid] = card


func _add_looks_end() -> void:
	var end := add_end_row()
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 28)
	end.add_child(col)
	var link := _PillLink.new()
	link.name = "WardrobeLink"
	link.text = UiShopV2.S_WARDROBE
	link.icon = UiAssets.get_chrome_icon("icon_wardrobe")
	if link.icon == null:
		link.icon = UiWardrobe.icon("res://assets/ui/wardrobe/icon_wardrobe.svg")
	link.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(link)
	link.clicked.connect(_on_wardrobe_link)
	var note := _EndNote.new()
	note.name = "LooksEndNote"
	col.add_child(note)


## Traka sekcija + meni filtera: zadnje dijete sadržaja (crta se i dobija dodir prije kartica kad je
## zalijepljena preko njih); položaj prati skrol (_sync_rail).
func _add_rail_host() -> void:
	_rail_host = Control.new()
	_rail_host.name = "LooksRailHost"
	_rail_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rail_host.custom_minimum_size = Vector2(UiShopV2.CARD_W, 0.0)
	# N-67: zalijepljen meni i meni filtera crtaju se iznad slika kartica (Pip, luk, NEW do TAG_Z 18),
	# strogo ispod trake tabova (20) i pop-upa (21). Oba menija su na 19: meni filtera nema svoj z,
	# nego se crta iznad trake kategorija jer je dodan poslije nje (#522: sa z 20 je bio u ravni s
	# trakom tabova, a traka mora biti iznad svega na stranici).
	_rail_host.z_index = ShopLookCard.TAG_Z + 1
	content.add_child(_rail_host)
	_rail = LooksRail.new()
	_rail_host.add_child(_rail)
	_rail.set_slots(_rail_slots)
	_rail.set_active(_category)
	_rail.section_picked.connect(select_category)
	_rail.filter_pressed.connect(_open_filter)
	_filter_menu = LooksFilterMenu.new()
	_rail_host.add_child(_filter_menu)
	_filter_menu.picked.connect(set_filter)
	get_v_scroll_bar().value_changed.connect(_on_scrolled)
	content.sort_children.connect(_sync_rail)
	_sync_rail_dots()


## Pop-up stavke: gradi se unaprijed (pravilo 6), u školjci iznad tende (add_sheet).
func _add_sheet() -> void:
	_sheet = LookSheet.new()
	# Pravilo 5: kad pop-up stane, lista Looksa ispod se ne crta (kao Seasons).
	_sheet.under = self
	if flow.host != null and flow.host.has_method("add_sheet"):
		flow.host.call("add_sheet", _sheet)
	else:
		add_child(_sheet)
	_sheet.buy_requested.connect(flow.request_confirm)
	_sheet.buy_confirmed.connect(buy_confirmed)
	_sheet.short_tapped.connect(_on_cosmetic_short)
	_sheet.wear_pressed.connect(wear)
	_sheet.take_off_pressed.connect(take_off)
	_sheet.money_buy_pressed.connect(flow.money_buy)
	_sheet.closing.connect(_on_sheet_closing)
	flow.connect_coin_card(_sheet.holder)


## N-64 (kao N-59 na Seasons): zatvaranje pop-upa (X, veo, Back, swipe) otkaže potvrdu — dok je pop-up
## otvoren, potvrda može biti samo njegova (open_sheet otkaže staru), a kartica u listi ispod bi je
## inače kupila jednim tapom.
## Tiho, kao Seasons (U1 N-59): potvrda dok je pop-up otvoren može biti samo za njegovu stvar (id ili SKU
## Sir Pipa), pa se osvježe samo kartica te stvari i red pop-upa. flow.cancel_confirm() bi osvježio cijeli
## Shop (refresh_shop, sve 4 stranice) u frejmu tapa X: izmjereno medijan 21 ms (headless, ovaj laptop).
## Tajmer potvrde ostaje, ali ne radi ništa (_on_confirm_timeout traži isti confirm_id).
func _on_sheet_closing() -> void:
	if flow == null or flow.confirm_id.is_empty():
		return
	var id := _sheet.item_id
	var sku := CosmeticCatalog.get_sku(id) if CosmeticCatalog.is_iap_item(id) else ""
	if id.is_empty() or (flow.confirm_id != id and (sku.is_empty() or flow.confirm_id != sku)):
		flow.cancel_confirm()
		return
	flow.confirm_id = ""
	var busy := flow.iap_busy_sku()
	var restoring := flow.restoring()
	var card := get_card(id) as ShopLookCard
	if card != null:
		card.configure(id, "", busy, false, restoring)
		flow.sync_need(card)
	_sheet.sync_state("", busy, restoring)
	flow.sync_need(_sheet.holder)


func refresh() -> void:
	var restoring := flow.restoring()
	var busy := flow.iap_busy_sku()
	for iid in _cosmetic_cards:
		var look := _cosmetic_cards[iid] as ShopLookCard
		look.configure(str(iid), flow.confirm_id)
		flow.sync_need(look)
	for sku in _premium_cards:
		var premium := _premium_cards[sku] as ShopLookCard
		premium.configure(premium.item_id, flow.confirm_id, busy, false, restoring)
		flow.sync_need(premium)
	if _sheet != null and not _sheet.item_id.is_empty():
		_sheet.sync_state(flow.confirm_id, busy, restoring)
		flow.sync_need(_sheet.holder)
	for slot in _slot_headers:
		(_slot_headers[slot] as _SlotHeader).queue_redraw()
	_sync_spotlight()
	_apply_filter()


# --- kupovina i nošenje (kroz ShopPurchaseFlow) ---


## Drugi tap na kozmetiku: GameState.buy_cosmetic_with_coins (analitika `look_buy`). Iz pop-upa
## oblačić / status / skok idu na red dugmadi pop-upa, inače na karticu.
## Spec § 3 (L-kupovina): poslije kupovine dugme kaže „Wear" — igrač bira kad obući (namjerno jedan tap
## više). Ekonomija (buy_with_coins) kupljeno odmah obuče, pa Shop slot vrati na ono što je Pip nosio
## (apply_wardrobe: F3, bez zvuka i toasta). Analitika `look_buy` ostaje ista.
## Trail v2 (T4, trail-ukrasi-v2.md): u slotu s više uključenih kupovina uključi novi ukras UZ ostale
## (ništa se ne gasi), pa prekidač odmah stoji na „Wearing" — Shop to ne vraća (vraćanje kroz
## apply_wardrobe bi ugasilo sve ostale uključene, review N-71).
func buy_confirmed(item_id: String) -> void:
	var slot := CosmeticCatalog.get_slot(item_id)
	var had := GameState.owns_cosmetic(item_id)
	var before := GameState.get_equipped_cosmetic(slot)
	flow.buy_cosmetic(item_id, func() -> ShopCard: return _buy_target(item_id))
	if UiShopLooks.is_multi_wear(slot):
		return
	if not had and GameState.owns_cosmetic(item_id) and GameState.get_equipped_cosmetic(slot) != before:
		_apply(slot, before)


## coins.short → „Need N more coins"; zaključan sezonski ukras (N-70) → razlog u istom oblačiću na
## kartici. U pop-upu razlog već piše na dugmetu pune širine: samo drhtaj i zvuk, bez oblačića preko teksta.
func _on_cosmetic_short(item_id: String) -> void:
	var locked := UiShopLooks.locked_reason(item_id)
	if not locked.is_empty():
		flow.locked_feedback(_buy_target(item_id), "" if _sheet_shows(item_id) else locked)
		return
	flow.short_feedback(_buy_target(item_id), UiShopLooks.coin_price(item_id))


func _buy_target(item_id: String) -> ShopCard:
	if _sheet_shows(item_id):
		return _sheet.holder
	return get_card(item_id) as ShopCard


func _sheet_shows(item_id: String) -> bool:
	return _sheet != null and _sheet.is_open() and not _sheet.is_closing() and _sheet.item_id == item_id


## „Wear" (kartica ili pop-up): stavka u svoj slot, ostali slotovi kako jesu (F3 apply_wardrobe).
func wear(item_id: String) -> void:
	if not GameState.owns_cosmetic(item_id):
		return
	var slot := CosmeticCatalog.get_slot(item_id)
	set_worn(item_id, true)
	Sfx.play("wear")
	_hop_for(item_id)
	flow.toast.show_text(UiShopLooks.slot_toast(slot, CosmeticCatalog.get_title(item_id)))


## „Take off" (pop-up, nošena stavka): slot nazad na default (Classic Pip, boje sezone, bez ukrasa).
## Trail v2: prekidač na „Wearing" (kartica ili pop-up) isključi samo tu stvar; ostale uključene ostaju.
func take_off(item_id: String) -> void:
	var slot := CosmeticCatalog.get_slot(item_id)
	if not UiShopLooks.is_worn(item_id):
		return
	set_worn(item_id, false)
	Sfx.play("wear")
	if _sheet != null and _sheet.is_open():
		_sheet.hop()
	flow.toast.show_text(UiShopLooks.slot_toast_off(slot, CosmeticCatalog.get_title(item_id)))


## Jedino mjesto koje oblači / skida stvar iz Looksa (kartica, pop-up). Slot s jednom stvari: cijelo stanje
## slotova kroz apply_wardrobe (F3, Q-04). Slot s više uključenih (Trail v2, UiShopLooks.is_multi_wear):
## prekidač te jedne stvari kroz GameState.set_trail_enabled — ostali uključeni ostaju.
func set_worn(item_id: String, on: bool) -> void:
	var slot := CosmeticCatalog.get_slot(item_id)
	if UiShopLooks.is_multi_wear(slot):
		flow.cancel_confirm()
		GameState.set_trail_enabled(item_id, on)
		flow.changed.emit()
		return
	_apply(slot, item_id if on else "")


func _apply(slot: String, item_id: String) -> void:
	flow.cancel_confirm()
	var pending := {}
	for s in CosmeticCatalog.slot_ids():
		var cur := GameState.get_equipped_cosmetic(str(s))
		if not cur.is_empty():
			pending[str(s)] = cur
	if item_id.is_empty():
		pending.erase(slot)
	else:
		pending[slot] = item_id
	GameState.apply_wardrobe(pending)
	flow.changed.emit()


func _hop_for(item_id: String) -> void:
	if _sheet_shows(item_id):
		_sheet.hop()
	var card := get_card(item_id) as ShopLookCard
	if card != null:
		card.show_bought()


## Stari API (školjka `_on_premium_wear`, testovi): kupljen Sir Pip — obuci ga.
func wear_premium(item_id: String) -> void:
	wear(item_id)


func _on_wardrobe_link() -> void:
	if not GameState.meta_hub_active:
		SceneRouter.change_to(GameState.SCENE_MAIN)
		return
	# Ormar (redizajn 2027-01) se otvori na istoj kategoriji kao Looks — na oba puta ispod
	# (Home u hubu nije u grupi "main_menu", pa ide drugim putem; ranije bez kategorije → uvijek Pip).
	var category := _category
	GameState.go_to_meta_page(MetaHubPages.MAIN)
	for menu in get_tree().get_nodes_in_group("main_menu"):
		if menu.has_method("open_wardrobe_from_shop"):
			menu.call("open_wardrobe_from_shop", category)
			return
	var hubs := get_tree().get_nodes_in_group("meta_hub")
	if hubs.is_empty():
		return
	var host: Node = hubs[0].get_node("RootVBox/SwipePager").call("get_pages_host")
	var home := host.get_node_or_null("Page_%d" % MetaHubPages.MAIN)
	if home != null and home.has_method("open_wardrobe_from_shop"):
		home.call("open_wardrobe_from_shop", category)


# --- pop-up ---


func _prepare_sheet(item_id: String) -> void:
	if _sheet != null:
		_sheet.prepare(item_id)


func _open_sheet(item_id: String) -> void:
	if _sheet == null or item_id.is_empty():
		return
	_close_filter()
	var host: Control = flow.host if flow.host != null else self
	_sheet.fit(host.size.y)
	_sheet.sync_state(flow.confirm_id, flow.iap_busy_sku(), flow.restoring())
	_sheet.show_item(item_id, section_list(CosmeticCatalog.get_slot(item_id)))
	if flow.host != null and flow.host.has_method("open_sheet"):
		flow.host.call("open_sheet", _sheet)
	else:
		_sheet.open()


## Stavke sekcije koje ‹ › obilazi: vidljive kartice (filter), redom u mreži.
func section_list(slot: String) -> Array[String]:
	var out: Array[String] = []
	for iid: String in _slot_items.get(slot, []):
		var card := get_card(iid)
		if card != null and card.visible:
			out.append(iid)
	if out.is_empty():
		out.assign(_slot_items.get(slot, []))
	return out


func get_sheet() -> LookSheet:
	return _sheet


# --- traka: lijepljenje i kategorije ---


func _on_scrolled(_v: float) -> void:
	_close_filter()
	_sync_rail()


func _stick_y() -> float:
	return float(scroll_vertical) - float(UiShopV2.CONTENT_TOP) + UiShopLooks.RAIL_STICK_Y


func _sync_rail() -> void:
	if _rail == null or _rail_slot == null or _rail_host == null:
		return
	var natural := _rail_slot.position.y
	var stick := _stick_y()
	_rail.position = Vector2(0.0, maxf(natural, stick) - _rail_host.position.y)
	_rail.set_stuck(stick > natural + 0.5)
	_rail.set_active(_category)


## Kategorija na početku: zapamćena u ovoj sesiji, inače prva s NEW stvarima (snimak posjete), inače Pip.
func _pick_category() -> String:
	if _category_ok(_session_category):
		return _session_category
	for s in _rail_slots:
		var slot := str((s as Dictionary).get("id", ""))
		for iid: String in _slot_items.get(slot, []):
			if _is_new_card(iid):
				return slot
	if _category_ok(UiShopLooks.DEFAULT_CATEGORY):
		return UiShopLooks.DEFAULT_CATEGORY
	return str((_rail_slots[0] as Dictionary).get("id", "")) if not _rail_slots.is_empty() else ""


func _category_ok(slot: String) -> bool:
	if slot.is_empty() or not UiShopLooks.slot_shown(slot) or not _slot_items.has(slot):
		return false
	return true


## Pilula menija: pokaži samo tu kategoriju (zvuk `ui_tap` pušta pilula).
func select_category(slot: String) -> void:
	_set_category(slot, true)


## Stari ključ (Ormar, testovi): skok na sekciju je sada izbor kategorije.
func jump_to_section(slot: String) -> void:
	select_category(slot)


func get_category() -> String:
	return _category


## Testovi: nova „sesija igre" (zaboravi zapamćenu kategoriju).
static func reset_session_category() -> void:
	_session_category = ""


static func session_category() -> String:
	return _session_category


## Vidljive su samo sekcija i Spotlight izabrane kategorije. Ako je lista bila skrolana ispod menija,
## nova kategorija počinje odmah ispod zalijepljenog menija (ne skače se na vrh stranice).
func _set_category(slot: String, animated: bool) -> void:
	if not _category_ok(slot):
		return
	var changed := slot != _category
	_category = slot
	_session_category = slot
	_close_filter()
	_apply_category()
	_reset_filter_view()
	if _rail != null:
		_rail.set_active(slot)
	if changed and _rail_slot != null:
		var top := int(maxf(0.0, _rail_slot.position.y + float(UiShopV2.CONTENT_TOP) - UiShopLooks.RAIL_STICK_Y))
		if scroll_vertical > top:
			scroll_vertical = top
		if animated and is_inside_tree():
			_fade_in_category()
	_sync_rail()


func _apply_category() -> void:
	# N-68: prekinuto pretapanje ne ostavlja grupu poluprozirnu (izbor bez animacije je ne bi vratio).
	if _cat_tween != null and _cat_tween.is_valid():
		_cat_tween.kill()
	_cat_tween = null
	for slot in _groups:
		(_groups[slot] as CanvasItem).modulate.a = 1.0
	if _spot != null:
		_spot.modulate.a = 1.0
	for slot in _groups:
		(_groups[slot] as Control).visible = str(slot) == _category and UiShopLooks.slot_shown(str(slot))
	_sync_spotlight()


## Novi sadržaj se pretopi (K7: kao sadržaj taba Shopa; Reduce motion — kraće, i dalje bez pomaka).
func _fade_in_category() -> void:
	if _cat_tween != null and _cat_tween.is_valid():
		_cat_tween.kill()
	var parts: Array[CanvasItem] = []
	var g := _groups.get(_category) as CanvasItem
	if g != null:
		parts.append(g)
	if _spot != null and _spot.visible:
		parts.append(_spot)
	if parts.is_empty():
		return
	_cat_tween = create_tween().set_parallel(true)
	for part in parts:
		part.modulate.a = 0.0
		_cat_tween.tween_property(part, "modulate:a", 1.0, UiMotion.dur(UiShopLooks.T_CATEGORY)) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func get_rail() -> LooksRail:
	return _rail


# --- filter ---


func _open_filter() -> void:
	if _filter_menu == null:
		return
	if _filter_menu.is_open():
		_close_filter()
		return
	_filter_menu.current = _filter
	_filter_menu.open_at(_rail.get_filter_button().get_global_rect(), get_global_rect())


func _close_filter() -> void:
	if _filter_menu != null:
		_filter_menu.close()


## 0 = All looks · 1 = Not yours yet · 2 = Yours. Prazna sekcija kaže „Nothing here yet".
func set_filter(f: int) -> void:
	_filter = clampi(f, 0, 2)
	if _filter_menu != null:
		_filter_menu.current = _filter
	_reset_filter_view()
	_sync_rail()


func get_filter() -> int:
	return _filter


func get_filter_menu() -> LooksFilterMenu:
	return _filter_menu


func _apply_filter() -> void:
	for slot in _slot_items:
		var any := false
		for iid: String in _slot_items[slot]:
			var card := get_card(iid)
			if card == null:
				continue
			card.visible = UiShopLooks.passes_filter(iid, _filter) or _filter_view.has(iid)
			any = any or card.visible
		var empty := _empty_rows.get(slot) as Control
		if empty != null:
			empty.visible = not any
		var grid := _grids.get(slot) as Control
		if grid != null:
			grid.visible = any
	if _rail != null:
		_rail.set_filter_on(_filter != 0)


## Novi izbor (filter, kategorija, posjeta, tab): vidi se tačno ono što filter pušta, i to se pamti.
## Isto za Spotlight (N-72): pokaže trenutno najnovije nekupljene i drži ih do sljedećeg izbora.
func _reset_filter_view() -> void:
	_spot_hold = _spotlight_items()
	_sync_spotlight()
	_filter_view.clear()
	_apply_filter()
	for slot in _slot_items:
		for iid: String in _slot_items[slot]:
			var card := get_card(iid)
			if card != null and card.visible:
				_filter_view[iid] = true


# --- Spotlight ---


## Najnovije nekupljene stvari (najveći new_since, jedna sekcija). Nema ih → Spotlight se ne vidi.
func _spotlight_items() -> Array[String]:
	var best := -1
	var slot := ""
	for s in _rail_slots:
		var sid := str((s as Dictionary).get("id", ""))
		for iid: String in _slot_items.get(sid, []):
			if GameState.owns_cosmetic(iid):
				continue
			var since := int(CosmeticCatalog.get_new_since(iid))
			if since > best:
				best = since
				slot = sid
	var out: Array[String] = []
	if best <= 0:
		return out
	for iid: String in _slot_items.get(slot, []):
		if not GameState.owns_cosmetic(iid) and int(CosmeticCatalog.get_new_since(iid)) == best:
			out.append(iid)
	return out


## Spotlight stoji samo u kategoriji svojih stvari. Između dva izbora igrača pokazuje ono što je
## zapamćeno pri izboru (N-72): kupovina ne mijenja ni visinu ni broj u tekstu dok igrač ne izabere dalje.
func _sync_spotlight() -> void:
	if _spot == null:
		return
	var items := _spotlight_items()
	if not _spot_hold.is_empty() and CosmeticCatalog.get_slot(_spot_hold[0]) == _category:
		items = _spot_hold
	_spot.visible = not items.is_empty() and CosmeticCatalog.get_slot(items[0]) == _category
	if items.is_empty():
		return
	_spot.configure(items)


func _on_spotlight() -> void:
	if _spot != null and not _spot.items.is_empty():
		_open_sheet(_spot.items[0])


# --- posjeta, NEW, ulaz ---


## Build 24: početak posjete — koje su stvari iz Shopa nove (nekupljene, novije od zadnjeg Looksa).
func on_visit_begin() -> void:
	_visit = true
	_new_looks.clear()
	for iid in CosmeticCatalog.all_ids():
		if GameState.cosmetics.is_new_in_shop(iid):
			_new_looks[iid] = true
	# Prva posjeta u sesiji: kategorija s NEW (snimak iznad), inače Pip; kasnije zapamćena.
	_set_category(_pick_category(), false)


func _is_new_card(item_id: String) -> bool:
	return _new_looks.has(item_id) and not GameState.owns_cosmetic(item_id)


## NEW na karticama i tačke na pilulama; tačka na tabu dok u ovoj posjeti ima nove nekupljene stvari.
func tab_dot() -> bool:
	var any := false
	for iid in _cosmetic_cards:
		var on := _is_new_card(str(iid))
		(_cosmetic_cards[iid] as ShopLookCard).set_new(on)
		any = any or on
	_sync_rail_dots()
	return any


func _sync_rail_dots() -> void:
	if _rail == null:
		return
	for s in _rail_slots:
		var slot := str((s as Dictionary).get("id", ""))
		var on := false
		for iid: String in _slot_items.get(slot, []):
			on = on or _is_new_card(iid)
		_rail.set_dot(slot, on)


func on_shown() -> void:
	if _visit and GameState.cosmetics.mark_looks_seen():
		chrome_changed.emit()
	_sync_rail()


func on_hidden() -> void:
	_close_filter()
	_reset_filter_view()


## Shop više nije stranica huba: pop-up i meni se zatvore bez animacije.
func on_left() -> void:
	_close_filter()
	if _sheet != null and _sheet.is_open():
		_sheet.close(false)


## Ormar · „More in Shop": skrol na zaglavlje slota (ispod zalijepljene trake), zaglavlje bljesne 1,2 s.
## Tap na nekupljen skin u Ormaru daje i `item_id`: skrol na njegovu karticu. Filter se vrati na „All".
func scroll_to_slot(slot: String, item_id: String = "") -> void:
	var head := _slot_headers.get(slot) as _SlotHeader
	if head == null:
		return
	if _filter != 0:
		set_filter(0)
	_set_category(slot, false)
	await get_tree().process_frame
	if not is_instance_valid(head):
		return
	var target: Control = _groups.get(slot, head) as Control
	if not item_id.is_empty():
		var card := get_card(item_id)
		if card != null and is_instance_valid(card):
			target = card
	var y := target.get_global_rect().position.y - content.get_global_rect().position.y
	var off := UiShopLooks.RAIL_STICK_Y + UiShopLooks.RAIL_ROW_H + JUMP_GAP - float(UiShopV2.CONTENT_TOP)
	scroll_vertical = int(maxf(0.0, y - off))
	_sync_rail()
	head.flash(SLOT_FLASH_SEC)


# --- getteri ---


func get_card(id: String) -> Control:
	if _cosmetic_cards.has(id):
		return _cosmetic_cards[id] as Control
	return _premium_cards.get(CosmeticCatalog.get_sku(id)) as Control


## Sir Pip: dok pop-up pokazuje njega, flow (status, oblačić, kupljeno) gađa red dugmadi pop-upa.
func card_for_sku(sku: String) -> ShopCard:
	var card := _premium_cards.get(sku) as ShopLookCard
	if card != null and _sheet_shows(card.item_id):
		return _sheet.holder
	return card


func cosmetic_cards() -> Dictionary:
	return _cosmetic_cards


func cosmetic_card(item_id: String) -> ShopLookCard:
	return _cosmetic_cards.get(item_id) as ShopLookCard


func premium_card(sku: String) -> ShopLookCard:
	return _premium_cards.get(sku) as ShopLookCard


func section(slot: String) -> Control:
	return _groups.get(slot) as Control


func slot_header(slot: String) -> Control:
	return _slot_headers.get(slot) as Control


func get_spotlight() -> Control:
	return _spot


# --- male komponente ---


## Zaglavlje sekcije (spec § 1.4): medaljon 123 (krug u boji slota, ink rub, ikona), naslov 56/900,
## podnaslov 35, desno „2 / 8" (bijeli čip) ili mint „All yours". Iz Ormara bljesne `#FFF6D6`.
class _SlotHeader:
	extends Control

	var slot: String = ""
	var icon: Texture2D
	var _flash: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(UiShopV2.CARD_W, UiShopLooks.HEAD_H)

	func flash(sec: float) -> void:
		_flash = 1.0
		queue_redraw()
		var tw := create_tween()
		tw.tween_interval(sec)
		tw.tween_callback(func() -> void:
			_flash = 0.0
			queue_redraw()
		)

	func is_flashing() -> bool:
		return _flash > 0.0

	func _draw() -> void:
		var h := size.y
		if _flash > 0.0:
			draw_style_box(UiShopV2.box(UiShopV2.CARD_YOURS, 48, 4), Rect2(Vector2.ZERO, size))
		var d := UiShopLooks.MEDAL_D
		var c := Vector2(14.0 + d * 0.5, h * 0.5)
		draw_circle(c + Vector2(0.0, 6.0), d * 0.5, UiShopV2.SHADOW_CARD)
		draw_circle(c, d * 0.5, UiShopV2.INK)
		draw_circle(c, d * 0.5 - 5.0, UiShopLooks.slot_color(slot))
		if icon != null:
			var ic := UiShopLooks.MEDAL_ICON
			draw_texture_rect(icon, Rect2(c - Vector2(ic, ic) * 0.5, Vector2(ic, ic)), false)
		var x := c.x + d * 0.5 + 24.0
		var have := 0
		var items := UiShopLooks.shop_items(slot)
		for iid in items:
			if GameState.owns_cosmetic(iid):
				have += 1
		var chip_w := UiShopLooks.draw_progress_chip(self, Vector2(size.x - 14.0, h * 0.5), have, items.size())
		var text_w := size.x - x - chip_w - 32.0
		var title := UiShopLooks.ellipsize(UiShopLooks.section_title(slot), 900, UiShopLooks.HEAD_TITLE_PX, text_w)
		UiHomeV3.draw_text(self, 900, UiShopLooks.HEAD_TITLE_PX, title, Vector2(x, h * 0.5 - 62.0), UiShopV2.INK)
		var sub := UiShopLooks.ellipsize(UiShopLooks.section_sub(slot), 700, UiShopLooks.HEAD_SUB_PX, text_w)
		UiHomeV3.draw_text(self, 700, UiShopLooks.HEAD_SUB_PX, sub, Vector2(x, h * 0.5 + 8.0), UiShopV2.INK_SUB)


## Spotlight (spec § 1.3): roza → breskva, „NEW IN THE MEADOW", „N new looks for Pip", „Take a look ›",
## scena prve stavke desno (izlog kao na kartici). Bez odbrojavanja i „samo danas" (Pillar 2).
class _Spotlight:
	extends HubPressable

	var items: Array[String] = []
	var window: ShopLookWindow
	var _grad: GradientTexture2D

	func _init() -> void:
		action_on_release = true
		custom_minimum_size = Vector2(UiShopV2.CARD_W, UiShopLooks.SPOT_H + UiShopV2.SHADOW_CARD_Y)

	func _ready() -> void:
		super()
		var g := Gradient.new()
		g.colors = PackedColorArray([UiShopLooks.SPOT_A, UiShopLooks.SPOT_B])
		_grad = GradientTexture2D.new()
		_grad.gradient = g
		_grad.width = 64
		_grad.height = 8
		window = ShopLookWindow.new()
		window.name = "SpotScene"
		add_child(window)
		_place_window()
		if not items.is_empty():
			window.configure(items[0], UiShopLooks.SPOT_B)

	func configure(p_items: Array[String]) -> void:
		var changed := p_items != items
		items = p_items
		if window != null and changed and not items.is_empty():
			window.configure(items[0], UiShopLooks.SPOT_B)
		queue_redraw()

	func _place_window() -> void:
		var pad := 18.0
		window.position = Vector2(UiShopV2.CARD_W - pad - UiShopLooks.SPOT_SCENE_W, pad)
		window.size = Vector2(UiShopLooks.SPOT_SCENE_W, UiShopLooks.SPOT_H - pad * 2.0)

	func _apply_state() -> void:
		queue_redraw()

	func _draw() -> void:
		var down := 4.0 if is_pressing() else 0.0
		var r := Rect2(Vector2(0.0, down), Vector2(UiShopV2.CARD_W, UiShopLooks.SPOT_H))
		if not is_pressing():
			draw_style_box(UiShopV2.box(UiShopV2.SHADOW_CARD, UiShopLooks.SPOT_RADIUS), Rect2(Vector2(0.0, UiShopV2.SHADOW_CARD_Y), r.size))
		draw_style_box(UiShopV2.box(UiShopLooks.SPOT_A, UiShopLooks.SPOT_RADIUS), r)
		if _grad != null:
			draw_texture_rect(_grad, r.grow(-UiShopLooks.SPOT_RADIUS * 0.6), false)
		var edge := UiShopV2.box(Color(0, 0, 0, 0), UiShopLooks.SPOT_RADIUS, 6)
		edge.draw_center = false
		draw_style_box(edge, r)
		if items.is_empty():
			return
		var slot := CosmeticCatalog.get_slot(items[0])
		var x := 44.0
		var text_w := UiShopV2.CARD_W - UiShopLooks.SPOT_SCENE_W - 18.0 - x - 24.0
		UiShopLooks.draw_new_pill(self, Vector2(x + 50.0, r.position.y + 58.0), 28.0)
		UiHomeV3.draw_text(self, 900, 30, UiShopLooks.S_SPOT_KICKER, Vector2(x + 112.0, r.position.y + 43.0), UiShopV2.INK_SUB, 0.08)
		var line := str(UiShopLooks.SPOT_LINES.get(slot, "%d new looks")) % items.size()
		var lines := UiShopLooks.wrap(line, 900, 52.0, text_w, 2)
		var y := r.position.y + 100.0
		for ln in lines:
			UiHomeV3.draw_text(self, 900, 52, ln, Vector2(x, y), UiShopV2.INK)
			y += 60.0
		UiHomeV3.draw_text(self, 900, 40, UiShopLooks.S_SPOT_CTA, Vector2(x, r.end.y - 72.0), UiShopV2.WEAR_INK)


## „Nothing here yet" (filter je ispraznio sekciju).
class _EmptyRow:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(UiShopV2.CARD_W, 120.0)

	func _draw() -> void:
		draw_style_box(UiShopV2.box(Color(1, 1, 1, 0.5), 40, 3, Color(UiShopV2.INK, 0.25)), Rect2(Vector2.ZERO, size))
		var px := 40.0
		var tw := UiHomeV3.text_w(800, px, UiShopLooks.S_NOTHING)
		UiHomeV3.draw_text(self, 800, px, UiShopLooks.S_NOTHING, Vector2((size.x - tw) * 0.5, (size.y - px) * 0.5), UiShopV2.INK_SUB)


## „New looks arrive with updates." (kraj liste, mirno — nema odbrojavanja).
class _EndNote:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(UiShopV2.CARD_W, 56.0)

	func _draw() -> void:
		var px := 36.0
		var tw := UiHomeV3.text_w(700, px, UiShopLooks.S_END)
		UiHomeV3.draw_text(self, 700, px, UiShopLooks.S_END, Vector2((size.x - tw) * 0.5, (size.y - px) * 0.5), UiShopV2.INK_SUB)


## Pilula s ikonom i tekstom (Looks → Wardrobe): bijela, rub 4, tvrda sjena 8.
class _PillLink:
	extends HubPressable

	var text: String = ""
	var icon: Texture2D

	func _ready() -> void:
		super()
		custom_minimum_size = Vector2(36.0 + 64.0 + 18.0 + UiHomeV3.text_w(900, 44, text) + 48.0, 120.0 + 8.0)

	func _apply_state() -> void:
		queue_redraw()

	func _draw() -> void:
		var down := 4.0 if is_pressing() else 0.0
		var r := Rect2(Vector2(0, down), Vector2(size.x, 120))
		draw_style_box(UiShopV2.box(UiShopV2.SHADOW_CARD, 60), Rect2(Vector2(0, 8), r.size))
		draw_style_box(UiShopV2.box(UiShopV2.CARD, 60, 4), r)
		if icon != null:
			draw_texture_rect(icon, Rect2(36, down + 28.0, 64, 64), false)
		UiHomeV3.draw_text(self, 900, 44, text, Vector2(36.0 + 64.0 + 18.0, down + 38.0), UiShopV2.INK)

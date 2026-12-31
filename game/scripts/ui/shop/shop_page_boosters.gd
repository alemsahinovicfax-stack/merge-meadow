extends ShopPage

## Shop · tab Boosters (U3a, plan-ugradnje § 6.6a; spec shop-boosters § 1, § 5).
## Sekcije i redoslijed daje BoosterCatalog: „Arena helpers" (Merge Hint, Auto Merge) → „Run boosts"
## (Magnet, Loot Boost, Twin Seeds) → „Season boosts" (Loot Burst). Naslov sekcije se vidi samo dok
## se vidi bar jedna njena kartica; sekcija bez kartica se i ne gradi.
## Kartice:
##   once   — ShopBoosterCard „BoosterCard_merge_hint": tap van dugmeta otvara Merge Hint sheet
##   repeat — ShopLootCard „BoosterCard_loot_burst": samo dok ima zaključanih besplatnih sezona
##   levels — kartice 4 traka iz U3b, ugovor po putanji (plan § 6.6a): ako postoji
##            BoosterCatalog.TRACK_CARD, stranica je zove `make_shop_card(track) -> Control`, karticu
##            pamti pod id-em reda (`get_card(id)`, `booster_card(id)`), a `refresh()` stranice zove
##            `refresh()` kartice. Izgled, tap, kupovinu i put u Camp radi U3b. Bez fajla red se
##            preskoči. Skripta se traži u pozadinskom threadu čim se gradnja zakaže (BackgroundLoad,
##            katalog #302), a uzme u koraku gradnje.
## Merge Hint sheet (pravilo 15): gradi se i prvi put crta tek kad je igrač stvarno u Shopu (posjeta
## ili ulaz), komad po komad iz hub_prewarm_step (≤ 2,5 ms), pa se ispod pokrova huba nacrta dio po
## dio i prvi trenuci petlje (pravila 14, 16). Nikad na start huba, nikad na tap — osim rezerve: tap
## prije kraja pripreme (ili Shop van huba) dogradi ostatak odmah.
## Kraj „All set here" s Pipom ostaje kad je Merge Hint tvoj, a Loot Bursta nema.

const CONFIG := preload("res://scripts/monetization/monetization_config.gd")

var _cards: Dictionary = {}
var _sections: Dictionary = {}
var _section_rows: Dictionary = {}
var _boosters_end: Control
var _track_threaded: bool = false
var _track_script: Script
var _track_script_tried: bool = false
var _sheet: ShopBoosterSheet
var _sheet_steps: Array[Callable] = []
var _sheet_queued: bool = false
## Igrač je stvarno u Shopu (posjeta / ulaz): tek tada se gradi Merge Hint sheet.
var _visited: bool = false
var _predraw: Array[Callable] = []
var _predraw_done: bool = false
var _predraw_n: int = 0
## Dev: najduži komad pripreme po imenu (ms).
var _slow: Dictionary = {}
## Redovi liste koje otvoren sheet POTPUNO pokriva se ne crtaju (pravilo 5). ShopSheet pali / gasi
## `under` tačno kad treba (otvoren do kraja → skrij; povlačenje / zatvaranje → pokaži), ali cijela
## stranica ne smije u `under`: veo je providan i vrh liste se vidi iznad panela. Zato je `under`
## prazan čvor-posrednik (`_cover`) — njegov `visibility_changed` sakrije samo pokrivene redove.
## modulate.a = 0, ne visible: skriven red bi promijenio raspored VBoxa i opseg skrola (lista skoči).
var _cover: Control
## Pokriveni red → njegova alfa prije pokrivanja.
var _covered: Dictionary = {}
## Dev / bench A/B: false = pokriveni redovi se crtaju kao prije.
static var cover_rows: bool = true


func tab_id() -> String:
	return "boosters"


func content_separation() -> int:
	return 28


func queue_build(steps: Array[Callable]) -> void:
	var has_track := ResourceLoader.exists(BoosterCatalog.TRACK_CARD)
	if has_track:
		_track_threaded = BackgroundLoad.request(BoosterCatalog.TRACK_CARD)
	var first := true
	for sec in BoosterCatalog.SECTIONS:
		var rows: Array[Dictionary] = []
		for r in BoosterCatalog.rows_in(str(sec["id"])):
			if _row_offered(r, has_track):
				rows.append(r)
		if rows.is_empty():
			continue
		steps.append(_timed.bind(_add_section.bind(sec, first), "section:%s" % str(sec["id"])))
		first = false
		for r in rows:
			match str(r["kind"]):
				BoosterCatalog.KIND_ONCE:
					steps.append(_timed.bind(_add_hint_card.bind(r), "card:%s" % str(r["id"])))
				BoosterCatalog.KIND_REPEAT:
					steps.append(_timed.bind(_add_loot_card.bind(r), "card:%s" % str(r["id"])))
				BoosterCatalog.KIND_LEVELS:
					steps.append(_timed.bind(_add_track_card.bind(r), "card:%s" % str(r["id"])))
	steps.append(_add_boosters_end)


func _row_offered(r: Dictionary, has_track: bool) -> bool:
	match str(r["kind"]):
		BoosterCatalog.KIND_LEVELS:
			return has_track
		_:
			var booster_id := str(r.get("booster", ""))
			return CONFIG.all_booster_ids().has(booster_id) and offers(CONFIG.booster_sku(booster_id))


func _add_section(sec: Dictionary, first: bool) -> void:
	var head := UiShopBoosters.SectionHead.new()
	head.name = "Section_%s" % str(sec["id"])
	head.title = str(sec["title"])
	head.icon = UiShopBoosters.icon(str(sec["icon"]))
	head.top_gap = 0.0 if first else UiShopBoosters.SEC_LATER_GAP
	content.add_child(head)
	_sections[str(sec["id"])] = head
	_section_rows[str(sec["id"])] = []


func _note_row(r: Dictionary, card: Control) -> void:
	_cards[str(r["id"])] = card
	(_section_rows[str(r["section"])] as Array).append(str(r["id"]))


func _add_hint_card(r: Dictionary) -> void:
	var card := ShopBoosterCard.new()
	card.name = "BoosterCard_%s" % str(r["id"])
	content.add_child(card)
	card.setup(str(r["booster"]))
	card.buy_pressed.connect(flow.money_buy)
	flow.connect_coin_card(card)
	card.card_tapped.connect(open_hint_sheet)
	_note_row(r, card)
	_queue_sheet()


func _add_loot_card(r: Dictionary) -> void:
	var card := ShopLootCard.new()
	card.name = "BoosterCard_%s" % str(r["id"])
	content.add_child(card)
	card.setup(str(r["booster"]))
	card.buy_pressed.connect(flow.money_buy)
	flow.connect_coin_card(card)
	card.home_pressed.connect(_open_loot_on_home)
	_note_row(r, card)


## U3b: jedna kartica traka po redu kataloga (`make_shop_card(track)`); bez skripte / funkcije ništa.
func _add_track_card(r: Dictionary) -> void:
	var script := _track_card_script()
	if script == null:
		return
	var card := script.call(BoosterCatalog.TRACK_CARD_FACTORY, str(r["track"])) as Control
	if card == null:
		return
	if String(card.name).is_empty():
		card.name = "BoosterCard_%s" % str(r["id"])
	content.add_child(card)
	_note_row(r, card)


func _track_card_script() -> Script:
	if _track_script_tried:
		return _track_script
	_track_script_tried = true
	var script: Script = null
	if _track_threaded:
		script = ResourceLoader.load_threaded_get(BoosterCatalog.TRACK_CARD) as Script
	if script == null and ResourceLoader.exists(BoosterCatalog.TRACK_CARD):
		script = load(BoosterCatalog.TRACK_CARD) as Script
	if script == null:
		return null
	for m in script.get_script_method_list():
		if str(m.get("name", "")) == BoosterCatalog.TRACK_CARD_FACTORY:
			_track_script = script
			break
	if _track_script == null:
		push_warning("Shop Boosters: %s has no %s(track)" % [BoosterCatalog.TRACK_CARD, BoosterCatalog.TRACK_CARD_FACTORY])
	return _track_script


func _add_boosters_end() -> void:
	_boosters_end = _AllSet.new()
	_boosters_end.name = "TabEnd"
	content.add_child(_boosters_end)


# --- stanje ---


func refresh() -> void:
	var restoring := flow.restoring()
	var loot_on := GameState.can_buy_loot_burst()
	for id in _cards:
		var card := _cards[id] as Control
		if not is_instance_valid(card):
			continue
		if card is ShopBoosterCard:
			(card as ShopBoosterCard).apply(flow.iap_busy_sku(), false, restoring, flow.confirm_id)
			flow.sync_need(card as ShopCard)
		elif card is ShopLootCard:
			card.visible = loot_on
			(card as ShopLootCard).apply(flow.iap_busy_sku(), false, restoring, flow.confirm_id)
			flow.sync_need(card as ShopCard)
		elif card.has_method("refresh"):
			card.call("refresh")
	if _sheet != null and _sheet.is_built():
		_sheet.apply(flow.iap_busy_sku(), restoring, flow.confirm_id)
		flow.sync_need(_sheet.buy_card)
	for sec_id in _sections:
		var any := false
		for row_id in _section_rows[sec_id]:
			var c := _cards.get(row_id) as Control
			if c != null and is_instance_valid(c) and c.visible:
				any = true
				break
		(_sections[sec_id] as Control).visible = any
	if _boosters_end != null:
		_boosters_end.visible = GameState.merge_hint_owned and not loot_on


## Kartica po id-u reda kataloga; kartica traka (U3b) i po imenu traka (`magnet`, `twin` …) — U3b
## smokeovi je traže po traku (katalog #244).
func get_card(id: String) -> Control:
	if _cards.has(id):
		return _cards[id] as Control
	var row_id := BoosterCatalog.row_for_track(id)
	return _cards.get(row_id) as Control if not row_id.is_empty() else null


## Kartica po SKU-u za tok kupovine (oblačić, potvrda). Dok je Merge Hint sheet otvoren, oblačić
## „Need N more coins" stoji iznad dugmeta sheeta, ne iznad kartice ispod veoa.
func card_for_sku(sku: String) -> ShopCard:
	var booster_id := CONFIG.sku_booster_id(sku)
	if booster_id == CONFIG.BOOSTER_MERGE_HINT and _sheet != null and _sheet.is_open():
		return _sheet.buy_card
	return _cards.get(booster_id) as ShopCard


## Kartica reda (stari getter: merge_hint / loot_burst; i redovi traka iz U3b).
func booster_card(booster_id: String) -> Control:
	return _cards.get(booster_id) as Control


func section_visible(section_id: String) -> bool:
	var head := _sections.get(section_id) as Control
	return head != null and head.visible


## Redoslijed vidljivih naslova sekcija i kartica (testovi): ["section:arena", "merge_hint", …].
func layout_order() -> Array[String]:
	var out: Array[String] = []
	for c in content.get_children():
		var ctl := c as Control
		if ctl == null or not ctl.visible:
			continue
		if ctl is UiShopBoosters.SectionHead:
			out.append("section:%s" % String(ctl.name).trim_prefix("Section_"))
			continue
		for id in _cards:
			if _cards[id] == ctl:
				out.append(str(id))
				break
	return out


func is_all_set_visible() -> bool:
	return _boosters_end != null and _boosters_end.visible


# --- posjeta, petlje ---


func on_visit_begin() -> void:
	_visited = true


func on_enter() -> void:
	_visited = true


func on_shown() -> void:
	_visited = true


func on_hidden() -> void:
	if _sheet != null and _sheet.is_open():
		_sheet.close(false)


func on_left() -> void:
	if _sheet != null:
		_sheet.stop_stage()
	_end_predraw(true)


## Sheet se pravi pri gradnji stranice, a u stablo ide tek u pripremi huba / pri otvaranju
## (_host_sheet). Shop koji se ugasi prije toga (samostalna scena, izlaz iz igre prije posjete) bi
## ga ostavio kao orphan sa cijelom pozornicom (GUT test_free_coins_owner: 8 orphana po Shopu).
## Hostovan sheet pripada domaćinu i ide s njim.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_sheet) and _sheet.get_parent() == null:
		_sheet.free()


# --- Merge Hint sheet ---


func _queue_sheet() -> void:
	if _sheet_queued:
		return
	_sheet_queued = true
	_sheet = ShopBoosterSheet.new()
	_sheet.name = "MergeHintSheet"
	_sheet_steps = _sheet.build_steps()
	_sheet.buy_card.buy_pressed.connect(flow.money_buy)
	flow.connect_coin_card(_sheet.buy_card)
	_sheet.closed.connect(_on_sheet_closed)
	_cover = Control.new()
	_cover.name = "CoveredRowsProxy"
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_cover)
	_cover.visibility_changed.connect(_on_cover_toggled)
	_sheet.under = _cover


## ShopSheet je sakrio / pokazao `under` (vlastiti `visible` posrednika; vidljivost sheeta se ne broji).
func _on_cover_toggled() -> void:
	if _cover.visible:
		_uncover_rows()
	elif cover_rows:
		_cover_rows()


func _cover_rows() -> void:
	_uncover_rows()
	var top := _sheet.panel.get_global_rect().position.y
	for row in content.get_children():
		var c := row as Control
		if c == null or not c.visible or c.modulate.a < 0.01:
			continue
		if c.get_global_rect().position.y >= top - 0.5:
			_covered[c] = c.modulate.a
			c.modulate.a = 0.0


func _uncover_rows() -> void:
	for c in _covered:
		if is_instance_valid(c):
			(c as CanvasItem).modulate.a = float(_covered[c])
	_covered.clear()


## Testovi / bench: koliko redova liste sheet trenutno pokriva (ne crtaju se).
func covered_rows() -> int:
	return _covered.size()


## Bench A/B (smoke / bench ne vide class_name prije autoloada, pa preko skripte).
static func set_cover_rows(on: bool) -> void:
	cover_rows = on


## Sheet (null dok kartica Merge Hinta nije izgrađena).
func hint_sheet() -> ShopBoosterSheet:
	return _sheet


## Priprema i prvo crtanje gotovi (testovi: tap poslije ovoga ništa ne gradi).
func is_sheet_ready() -> bool:
	return _sheet != null and _sheet.is_built() and _predraw_done


## Komad pripreme (školjka → hub_prewarm_step, ≤ 2,5 ms): gradnja sheeta, pa prvo crtanje ispod
## pokrova, dio po dio. true = nema posla (ili još nije vrijeme: igrač nije ušao u Shop).
func prewarm_step() -> bool:
	var t0 := Time.get_ticks_usec()
	# Livada vinjete na kartici (lista, ne sheet): komadi od 1 ms, i prije posjete.
	var hint := _cards.get(CONFIG.BOOSTER_MERGE_HINT) as ShopBoosterCard
	if hint != null and not hint.prewarm_step():
		_note_ms("vignette_tex", t0)
		return false
	if _sheet == null or not _visited:
		return true
	if _sheet.get_parent() == null:
		_host_sheet()
		_note_ms("host_sheet", t0)
		return false
	if not _sheet_steps.is_empty():
		var step: Callable = _sheet_steps.front()
		if bool(step.call(false)):
			_sheet_steps.pop_front()
			if _sheet_steps.is_empty():
				refresh()
		_note_ms("sheet:%s" % step.get_method(), t0)
		return false
	if _predraw_done:
		return true
	if _predraw.is_empty():
		var hub := _hub()
		if hub == null:
			_predraw_done = true
			return true
		_predraw = _sheet.predraw_steps(hub)
		_predraw_n = 0
	var piece: Callable = _predraw.pop_front()
	piece.call()
	_note_ms("predraw:%d" % _predraw_n, t0)
	_predraw_n += 1
	if _predraw.is_empty():
		_predraw_done = true
	return _predraw_done


## Dev (pravilo 12: komad ≤ 2,5 ms): najduži komad pripreme po imenu, u ms — smoke i bench ga
## ispišu. Mjeri samo poziv (ne crtanje u frejmu).
func prewarm_slowest() -> Dictionary:
	return _slow


func _note_ms(label: String, t0: int) -> void:
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	if ms > float(_slow.get(label, 0.0)):
		_slow[label] = snappedf(ms, 0.01)


func _timed(step: Callable, label: String) -> void:
	var t0 := Time.get_ticks_usec()
	step.call()
	_note_ms(label, t0)


func _host_sheet() -> void:
	if _sheet.get_parent() != null:
		return
	if flow.host != null and flow.host.has_method("add_sheet"):
		flow.host.call("add_sheet", _sheet)
	else:
		flow.host.add_child(_sheet)


func _hub() -> Node:
	if not is_inside_tree():
		return null
	var hub := get_tree().get_first_node_in_group("meta_hub")
	return hub if hub != null and hub.has_method("draw_under_cover") else null


## Rezerva (tap prije kraja pripreme, Shop van huba, testovi): ostatak gradnje odmah, bez pokrova.
func ensure_sheet() -> ShopBoosterSheet:
	if _sheet == null:
		return null
	_end_predraw(false)
	_host_sheet()
	while not _sheet_steps.is_empty():
		var step: Callable = _sheet_steps.pop_front()
		while not bool(step.call(true)):
			pass
	refresh()
	return _sheet


func _end_predraw(aborted: bool) -> void:
	if _sheet == null:
		return
	_sheet.end_predraw(_hub(), aborted)
	if not _predraw.is_empty():
		_predraw.clear()


## Tap na karticu Merge Hinta (van dugmeta): otvori sheet s pregledom.
func open_hint_sheet() -> void:
	if _sheet == null:
		return
	var t0 := Time.get_ticks_usec()
	if not _sheet.is_built() or not _sheet_steps.is_empty():
		ensure_sheet()
		_note_ms("tap:ensure", t0)
	else:
		_end_predraw(false)
		_note_ms("tap:end_predraw", t0)
	# Otvaranje nacrta sve što predraw još nije stigao; poslije zatvaranja se ne ponavlja.
	_predraw_done = true
	var t1 := Time.get_ticks_usec()
	_sheet.apply(flow.iap_busy_sku(), flow.restoring(), flow.confirm_id)
	_note_ms("tap:apply", t1)
	t1 = Time.get_ticks_usec()
	if flow.host != null and flow.host.has_method("open_sheet"):
		flow.host.call("open_sheet", _sheet)
	else:
		_sheet.open()
	_note_ms("tap:open", t1)
	t1 = Time.get_ticks_usec()
	_sheet.start_stage()
	_note_ms("tap:start_stage", t1)


func _on_sheet_closed() -> void:
	flow.clear_need()
	_sheet.stop_stage()


# --- Loot Burst → Home ---


## Cilj Loot Bursta dostignut („Open on Home"): Home s tom sezonom u traci; otvara je igrač (B3 B).
## Shop ne otključava i ništa ne troši; `ui_play` je pustilo dugme.
func _open_loot_on_home(season_id: String) -> void:
	GameState.set_home_band("free")
	if not season_id.is_empty():
		GameState.set_free_strip_focus(season_id)
	if GameState.meta_hub_active:
		GameState.go_to_meta_page(MetaHubPages.MAIN)
	else:
		SceneRouter.change_to(GameState.SCENE_MAIN)


## Boosters bez ponude: Pip + „All set here". Pip je iz riga (settings_fixes · C): prednji
## pogled u nošenom skinu, nasmijan, miran — ranije stari crtež zeca.
class _AllSet:
	extends Control

	const PIP_BOX := 190.0
	var pip: UiPip
	var _syncing := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(UiShopV2.CARD_W, 24.0 + 180.0 + 8.0 + 40.0)
		GameState.cosmetics_changed.connect(_on_cosmetics)

	func _on_cosmetics(_slots: Array) -> void:
		_sync_pip()

	func _ready() -> void:
		_sync_pip()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED and pip != null:
			pip.position = Vector2(size.x * 0.5, 24.0 + 180.0)

	func _sync_pip() -> void:
		if not is_inside_tree() or _syncing:
			return
		_syncing = true
		var key := UiPip.equipped_skin_key()
		while not UiPip.atlas_ready(key):
			UiPip.request_atlas(key)
			await get_tree().process_frame
			if not is_inside_tree():
				_syncing = false
				return
		_syncing = false
		if pip == null:
			pip = UiPip.new()
			pip.name = "AllSetPip"
			pip.view = "front"
			pip.follow_equipped = false
			pip.still = true
			pip.box_px = PIP_BOX
			pip.skin = key
			pip.z_index = UiPip.HOST_LIFT
			add_child(pip)
		else:
			pip.set_skin(key)
		for eye in ["eye_L", "eye_R"]:
			pip.set_frame(eye, "happy")
		pip.set_frame("mouth", "smile")
		pip.position = Vector2(size.x * 0.5, 24.0 + 180.0)

	func _draw() -> void:
		var w := UiHomeV3.text_w(900, 40, UiShopV2.S_ALL_SET)
		UiHomeV3.draw_text(self, 900, 40, UiShopV2.S_ALL_SET, Vector2(size.x * 0.5 - w * 0.5, 24.0 + 180.0 + 8.0), UiShopV2.INK_SUB)

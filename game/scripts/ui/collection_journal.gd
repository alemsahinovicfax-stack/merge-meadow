extends Control

## Journal (Bloom Album) — redizajn U4 (spec `design/ui-redesign/journal/spec.md`, plan-ugradnje § 6.7).
## Školjka: zaglavlje (pločica s trakom-oznakom „Bloom Album" + „N / M blooms kept"), segment
## Album · Seasons · Blooms, paneli (JournalAlbum, JournalContents, JournalIndex), okvir iz Ormara
## (JournalFrameStyle), kuke huba (U0b) i detalj cvijeta.
##
## Priprema (FPS pravila 6, 12, 14): `hub_prewarm_step` gradi stranicu Albuma, sljedeću stranicu, sadržaj
## i indeks u komadima ≤ 2,5 ms dok je hub miran, pa prvo crtanje svakog dijela plati ispod pokrivača
## huba (`draw_under_cover`, jedan dio po frejmu). Ulazak u Journal zatekne sve gotovo.
## Stari API za testove i druge ekrane ostaje (open_flower_detail, row_for → kartica, …).

const FlowerDetailSheet := preload("res://scripts/ui/flower_detail_sheet.gd")

const TAB_ALBUM := "album"
const TAB_SEASONS := "seasons"
const TAB_BLOOMS := "blooms"
const TABS := [TAB_ALBUM, TAB_SEASONS, TAB_BLOOMS]
const TITLE := "Bloom Album"
const HEAD_TOP := 4.0
const SEG_PAD := 8.0               # 3 CSS
const CORNER := 144.0              # 54 CSS
const TOTAL_ICON := 69.0           # 26 CSS
## Koraci pokrivača (pravilo 14): dio koji se crta iza pozadine huba u svom frejmu.
const COVER_PARTS := ["album", "spare", "contents", "index", "detail"]
const TOAST_Y := 300.0
## Collect N (spec § 7): razmak između cvjetova i najviše novčića u zraku za cijelu sezonu.
const COLLECT_STAGGER_SEC := 0.09
const COLLECT_MAX_AIR := 24


## Stranica Albuma na kojoj je igrač bio u ovoj sesiji (spec § 3.2: povratak u Journal je vraća).
## Statična: hub se poslije runa učita ponovo, sesija ne.
static var _session_sid: String = ""

@onready var back_button: UiClickButton = %BackButton

var frame_style: JournalFrameStyle = JournalFrameStyle.from_key(JournalFrameStyle.KEY_BASE)

var _head: _Head
var _seg: _Segment
var _panels: Control
var _album: JournalAlbum
var _contents: JournalContents
var _index: JournalIndex
var _frame: _Frame
var _tab: String = TAB_ALBUM
var _tab_tween: Tween = null
var _thumb_pos: float = 0.0
var _entries: Array = []
var _pages: Array[Dictionary] = []
var _active: bool = false
var _has_new: bool = false
## Cvjetovi s NEW u ovoj posjeti (type_id → true); vidi _visit_entries. Prazno van posjete.
var _visit_new: Dictionary = {}
var _detail: Control = null
var _toast: PopupToast = null
## Priprema u komadima: faza ("data" → "head" → "album" → "contents" → "index" → "cover" → "done").
var _prep: String = "data"
## Komadi pripreme prije knjige: ulazak u Journal dok je priprema ovdje uzme novu sliku sam.
const PREP_DATA: Array[String] = ["data", "pages", "lists", "lists_index", "head"]
var _cover_i: int = 0
var _cover_item: CanvasItem = null
var _claim_lock: bool = false
var _page_covered: bool = false


func _ready() -> void:
	if not GameState.cosmetics_changed.is_connected(_on_cosmetics_changed):
		GameState.cosmetics_changed.connect(_on_cosmetics_changed)
	$Bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_button.clicked.connect(_on_back_pressed)
	add_to_group(UiMotion.RM_GROUP)
	_build()
	_apply_frame()
	resized.connect(_layout)
	_layout()
	if GameState.is_meta_hub_embedded(self):
		return
	_begin_visit()


func _build() -> void:
	_head = _Head.new()
	_head.shell = self
	add_child(_head)
	_seg = _Segment.new()
	_seg.shell = self
	add_child(_seg)
	_panels = Control.new()
	_panels.name = "Panels"
	_panels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panels)
	_album = JournalAlbum.new()
	_panels.add_child(_album)
	_album.details_requested.connect(func(id: String, _c: JournalFlowerCard) -> void: open_flower_detail(id))
	_album.mystery_requested.connect(func(id: String, _c: JournalFlowerCard) -> void: _show_mystery(id))
	_album.claim_requested.connect(_on_claim)
	_album.collect_all_requested.connect(_on_collect_all)
	_album.navigate_requested.connect(_on_navigate)
	_album.page_changed.connect(func(_sid: String) -> void: _head.queue_redraw())
	_contents = JournalContents.new()
	_contents.visible = false
	_panels.add_child(_contents)
	_contents.page_requested.connect(func(sid: String) -> void: open_season_page(sid))
	_contents.rewards_requested.connect(func() -> void: select_tab(TAB_BLOOMS, true, "rewards"))
	_index = JournalIndex.new()
	_index.visible = false
	_panels.add_child(_index)
	_index.page_requested.connect(func(sid: String) -> void: open_season_page(sid))
	_index.details_requested.connect(func(id: String, _t: Control) -> void: open_flower_detail(id))
	_index.mystery_requested.connect(func(id: String, _t: Control) -> void: _show_mystery(id))
	_frame = _Frame.new()
	_frame.shell = self
	add_child(_frame)
	move_child(back_button, -1)
	back_button.visibility_changed.connect(_layout)


## Prekidač Reduce motion promijenjen (UiMotion.RM_GROUP, Settings poslije UZ): pilule nagrada na obje
## stranice knjige odmah pređu u mirno (ili živo) stanje; ambijent stranice prati RM sam.
func on_reduce_motion_changed() -> void:
	for page: JournalPage in [_album.current_page(), _album.spare_page()]:
		if page == null:
			continue
		for card in page.cards():
			var fx := card.get_claim_fx()
			if fx != null:
				fx.call("sync_motion")


# --- kuke huba (U0b) ---

func hub_page_entered() -> void:
	_album.set_active(_tab == TAB_ALBUM)


func hub_page_left() -> void:
	_album.set_active(false)


## Jedan komad pripreme (≤ 2,5 ms). true = sve gotovo i nacrtano jednom iza pokrivača.
func hub_prewarm_step() -> bool:
	var hub := _hub()
	match _prep:
		# Podaci u četiri komada (U4 FPS: zajedno 8–11 ms toplo): slika knjige, knjiga + jahači, Seasons, Blooms.
		"data":
			_set_entries(GameState.get_collection_journal_entries())
			_prep = "pages"
		"pages":
			_album.set_pages(_pages, _entry_sid(), true)
			_prep = "lists"
		"lists":
			_contents.set_pages(_pages)
			_prep = "lists_index"
		"lists_index":
			_index.set_pages(_pages)
			_prep = "head"
		"head":
			# Zaseban frejm: prvo slaganje teksta zaglavlja u procesu je ~19 ms na laptopu (U4 FPS).
			_apply_head()
			_prep = "album"
		"album":
			# Trenutna stranica, pa susjedna (gotova unaprijed za prvi okret).
			if _album.prewarm_step():
				_prep = "contents"
		"contents":
			if _contents.step():
				_prep = "index"
		"index":
			if _index.step():
				_prep = "cover"
				_cover_i = 0
				get_tree().call_group("meta_hub", "prewarm_reward_burst")
		"cover":
			return _cover_step(hub)
		"done":
			return true
	return false


## Prvo crtanje jednog dijela iza pozadine huba (pravilo 14): dio uključen u ovom koraku, isključen u
## sljedećem. Hub bez pokrivača (test, stara verzija) → preskoči.
func _cover_step(hub: Node) -> bool:
	var can := hub != null and hub.has_method("draw_under_cover") and not _active
	if _cover_item != null:
		# Dodir je prekinuo pokrov (hub ga je već vratio): isti dio ide ponovo.
		var drawn := can and bool(hub.call("is_drawing_under_cover", _cover_item))
		if hub != null and hub.has_method("draw_under_cover"):
			hub.call("draw_under_cover", _cover_item, false)
		if _cover_item != self:
			_restore_cover_visibility(_cover_item)
		if drawn and str(COVER_PARTS[_cover_i]) == "spare":
			_album.mark_spare_drawn()
		_cover_item = null
		if drawn:
			_cover_i += 1
	if not can or _cover_i >= COVER_PARTS.size():
		_prep = "done"
		return true
	var item := _cover_part(str(COVER_PARTS[_cover_i]))
	if item == null:
		_cover_i += 1
		return false
	if item != self and not item.visible:
		item.set_meta("cover_hidden", true)
		item.visible = true
	_cover_item = item
	# Dio koji je već vidljiv (panel trenutnog taba) ne smije ostati skriven poslije prekida.
	hub.call("draw_under_cover", item, true, item.has_meta("cover_hidden"))
	return false


## Broj dijelova nacrtanih ispod pokrova (testovi).
func cover_parts_done() -> int:
	return _cover_i


func _cover_part(part: String) -> CanvasItem:
	match part:
		"album":
			return self
		"spare":
			var sp := _album.spare_page()
			return sp if sp != null and sp.is_built() else null
		"contents":
			return _contents
		"index":
			return _index
		"detail":
			# Detalj cvijeta (U4-b): prvo crtanje ispod pokrova, ne u frejmu prvog tapa.
			var id := _detail_prewarm_id()
			if id.is_empty():
				return null
			var d := _ensure_detail()
			return d if bool(d.call("prewarm_begin", id)) else null
	return null


## Prvi otkriveni cvijet ulazne sezone (inače bilo koje), za pripremu detalja; "" = nema nijednog.
func _detail_prewarm_id() -> String:
	var sid := _album.current_season_id()
	var any := ""
	for p in _pages:
		for e in (p as Dictionary).get("entries", []):
			var d := e as Dictionary
			if str(d.get("state", "locked")) == "locked":
				continue
			if str((p as Dictionary).get("sid", "")) == sid:
				return str(d.get("type_id", ""))
			if any.is_empty():
				any = str(d.get("type_id", ""))
	return any


func _restore_cover_visibility(item: CanvasItem) -> void:
	if item == _detail and _detail != null:
		_detail.call("prewarm_end")
	if item.has_meta("cover_hidden"):
		item.remove_meta("cover_hidden")
		item.visible = false


func prewarm_done() -> bool:
	return _prep == "done"


## Stari hub / test: priprema bez kuke (sve odjednom, bez pokrivača).
func prewarm() -> void:
	if _active or not is_inside_tree():
		return
	_refresh_data()
	_album.prewarm_step()
	get_tree().call_group("meta_hub", "prewarm_reward_burst")


func refresh_for_meta_hub() -> void:
	_begin_visit()


## Odlazak: NEW se gasi (spec § 3.4), detalj se zatvori, priprema ide ponovo (stanje se moglo promijeniti).
## Ništa se ne gradi u frejmu swipea: nova slika (NEW je već upisan kao viđen pri ulasku) ide kroz
## pripremu huba, koji poslije promjene stranice ponovo zove hub_prewarm_step.
func on_meta_page_left() -> void:
	_active = false
	_session_sid = _album.current_season_id()
	close_flower_detail(false)
	_album.set_active(false)
	_has_new = false
	_visit_new.clear()
	_prep = "data"


func set_meta_hub_mode(enabled: bool) -> void:
	if back_button:
		back_button.visible = not enabled


func _begin_visit() -> void:
	if _cover_item != null:
		var hub := _hub()
		if hub != null and hub.has_method("end_cover_draws"):
			hub.call("end_cover_draws", false)
		_restore_cover_visibility(_cover_item)
		_cover_item = null
	if _active:
		_refresh_visit()
		return
	_active = true
	# Priprema je već uzela istu sliku knjige (ništa se nije promijenilo od tada): ulazni frejm ne gradi
	# knjigu ponovo (U4 FPS: 4–9 ms u frejmu swipea). Inače nova slika, kao ranije.
	var fresh := GameState.get_collection_journal_entries()
	if PREP_DATA.has(_prep) or fresh != _entries or _entry_sid() != _album.current_season_id():
		_set_entries(fresh)
		_apply_pages(true)
	else:
		_apply_head()
	# Priprema dok je Journal na ekranu samo dograđuje (spec § 3.4: NEW se gasi tek pri odlasku).
	if PREP_DATA.has(_prep):
		_prep = "album"
	_visit_new.clear()
	for e in _entries:
		if bool((e as Dictionary).get("is_new", false)):
			_visit_new[str((e as Dictionary).get("type_id", ""))] = true
	GameState.mark_collection_journal_viewed()
	if _has_new:
		Sfx.play("discover")
	_album.set_active(_tab == TAB_ALBUM)
	if is_inside_tree():
		get_tree().call_group("meta_hub", "refresh_top_bar")


## N-56: hub osvježi stranicu koja je već na ekranu (swipe koji se vrati na Journal, zatvoren Settings).
## To je ista posjeta: stranica knjige, NEW (spec § 3.4: gasi se tek pri odlasku), zvuk i brojač ostaju;
## nova slika samo ako se nešto stvarno promijenilo, i to na stranici na kojoj je igrač.
func _refresh_visit() -> void:
	var fresh := _visit_entries()
	if fresh != _entries:
		_set_entries(fresh)
		_refresh_in_place()


## Unosi iz GameStatea s NEW ove posjete: GameState ga briše pri ulasku (mark_collection_journal_viewed),
## a kartice ga drže do odlaska (claim i povratak huba usred posjete ne smiju ugasiti NEW).
func _visit_entries() -> Array[Dictionary]:
	var fresh := GameState.get_collection_journal_entries()
	if _visit_new.is_empty():
		return fresh
	var out: Array[Dictionary] = []
	for e in fresh:
		if _visit_new.has(str(e.get("type_id", ""))) and not bool(e.get("is_new", false)):
			var d := e.duplicate()
			d["is_new"] = true
			out.append(d)
		else:
			out.append(e)
	return out


## Nova slika knjige iz GameStatea. Ulazna stranica po pravilu spec § 3.2 — isto u pripremi i pri
## ulasku, pa ulazak zatekne stranicu koju je priprema izgradila.
## `head` = false: zaglavlje i segment se osvježe u sljedećem koraku pripreme (_apply_head).
func _refresh_data(head: bool = true) -> void:
	_set_entries(GameState.get_collection_journal_entries())
	_apply_pages(head)


func _set_entries(entries: Array) -> void:
	_entries = entries
	_has_new = false
	for e in _entries:
		if bool((e as Dictionary).get("is_new", false)) and str((e as Dictionary).get("state", "locked")) != "locked":
			_has_new = true
			break
	_pages = UiJournal.book_pages(_entries)


func _apply_pages(head: bool) -> void:
	_album.set_pages(_pages, _entry_sid(), not head)
	_contents.set_pages(_pages)
	_index.set_pages(_pages)
	if head:
		_apply_head()


func _entry_sid() -> String:
	return UiJournal.entry_page(_pages, GameState.active_season_id, _session_sid)


func _apply_head() -> void:
	var t := UiJournal.book_totals(_pages)
	_head.apply(t)
	_seg.set_badges(t)


# --- tabovi ---

func current_tab() -> String:
	return _tab


## Segment (spec § 2.2): palac 0,2 s CUBIC OUT, panel ulazi ±48 px uz fade (RM: bez pomaka).
func select_tab(id: String, animated: bool = true, filter: String = "") -> void:
	if not id in TABS:
		return
	var old := _tab
	_tab = id
	if id == TAB_SEASONS:
		_contents.finish()
	elif id == TAB_BLOOMS:
		_index.finish()
		if not filter.is_empty():
			_index.set_filter(filter)
	_album.set_active(_active and id == TAB_ALBUM)
	var to := float(TABS.find(id))
	if _tab_tween != null and _tab_tween.is_valid():
		_tab_tween.kill()
	var inc := _panel(id)
	var out := _panel(old)
	for p in [_album, _contents, _index]:
		(p as Control).visible = p == inc or (animated and old != id and p == out)
		(p as Control).modulate.a = 1.0
		(p as Control).position = Vector2.ZERO
	if not animated or old == id or not is_visible_in_tree():
		_set_thumb(to)
		out.visible = out == inc
		return
	var from := _thumb_pos
	var dx := signf(to - float(TABS.find(old))) * UiMotion.tab_slide()
	_tab_tween = create_tween()
	_tab_tween.tween_method(func(e: float) -> void:
		_set_thumb(lerpf(from, to, e))
		out.modulate.a = 1.0 - e
		inc.modulate.a = e
		inc.position.x = dx * (1.0 - e), 0.0, 1.0, UiMotion.dur(UiMotion.TAB_SEC)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tab_tween.finished.connect(func() -> void:
		out.visible = out == inc
		out.modulate.a = 1.0
		inc.position = Vector2.ZERO)


func _panel(id: String) -> Control:
	match id:
		TAB_SEASONS:
			return _contents
		TAB_BLOOMS:
			return _index
	return _album


func _set_thumb(pos: float) -> void:
	_thumb_pos = pos
	_seg.thumb = pos
	_seg.queue_redraw()


## Red sadržaja / „Open ›" u indeksu → Album na toj stranici (journal_season; ui_tab se ne svira).
func open_season_page(sid: String) -> void:
	var was_album := _tab == TAB_ALBUM
	select_tab(TAB_ALBUM, false)
	if sid == _album.current_season_id():
		Sfx.play("journal_season")
		return
	_album.open_page(sid, "journal_season", was_album)


# --- nagrade ---

func _on_claim(type_id: String, card: JournalFlowerCard) -> void:
	if _claim_lock:
		return
	var coins := GameState.claim_journal_t3(type_id)
	if coins <= 0:
		return
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play", "seed_pick")
		audio.call("play", "gift")
		audio.call("haptic", 18)
	card.show_claimed()
	_fly_coins(card.burst_origin(), coins)
	_after_claim()


## Collect N (odluka vlasnika 1, spec § 7): sve nagrade stranice jednim saveom
## (`GameState.claim_journal_t3_batch`). `collect_all` jednom; svaki cvijet kao tap na pilulu (prsten,
## novčići iz kartice), ali bez `seed_pick` / `gift`, s razmakom 90 ms; najviše 24 novčića u zraku
## (`min(6, 24 / broj)` po cvijetu, Reduce motion: jedan).
func _on_collect_all(sid: String) -> void:
	if _claim_lock:
		return
	var page := _album.current_page()
	if page == null or page.season_id() != sid:
		return
	var cards: Array[JournalFlowerCard] = []
	var ids: Array = []
	for c in page.cards():
		if c.visible and c.is_t3_claim_waiting():
			cards.append(c)
			ids.append(c.get_type_id())
	if ids.is_empty():
		return
	_claim_lock = true
	var paid: Dictionary = GameState.claim_journal_t3_batch(ids)
	_claim_lock = false
	if paid.is_empty():
		return
	Sfx.play("collect_all")
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("haptic", 18)
	var shots: Array = []
	var total := 0
	for c in cards:
		var id := c.get_type_id()
		if not paid.has(id):
			continue
		c.show_claimed()
		shots.append(_visible_origin(page, c))
		total += int(paid[id])
	_fly_collect(shots, total)
	_after_claim()


## Izvor novčića kartice koja je van vidljivog dijela stranice: najbliža tačka ispod trake sezone.
func _visible_origin(page: JournalPage, card: JournalFlowerCard) -> Vector2:
	var at := card.burst_origin()
	var sc := page.scroll()
	if sc == null:
		return at
	var r := sc.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, sc.size)
	var top := r.position.y + (UiJournal.BAR_H if page.is_bar_stuck() else 0.0) + 40.0
	at.y = clampf(at.y, top, maxf(top, r.end.y - 40.0))
	return at


## Let Collect N kroz hubov ScatterBurst (kao berba). Prvi cvjetovi lete bez knjigovodstva huba, zadnji
## nosi cijeli iznos (`show_harvest_from`): brojač u zaglavlju stoji dok ne krene zadnji cvijet i odbroji
## kad njegovi novčići slete — bez skoka unaprijed. Novčanik je već upisan (save), let je samo prikaz.
func _fly_collect(shots: Array, total: int) -> void:
	var hub := _hub()
	if hub == null or not hub.has_method("show_harvest_from") or not hub.has_method("get_harvest_burst"):
		JournalClaimFx.fly_coins(self, shots[shots.size() - 1] if not shots.is_empty() else size * 0.5, total)
		return
	var per := clampi(COLLECT_MAX_AIR / maxi(1, shots.size()), 1, ScatterBurst.MAX_PER_BURST)
	for i in shots.size():
		var last := i == shots.size() - 1
		var at: Vector2 = shots[i]
		if i == 0 and last:
			hub.call("show_harvest_from", at, total)
		elif i == 0:
			_collect_piece(hub, at, per)
		else:
			get_tree().create_timer(COLLECT_STAGGER_SEC * i).timeout.connect(func() -> void:
				if not is_instance_valid(hub):
					return
				if last:
					hub.call("show_harvest_from", at, total)
				else:
					_collect_piece(hub, at, per))


func _collect_piece(hub: Node, at: Vector2, count: int) -> void:
	var burst: ScatterBurst = hub.call("get_harvest_burst")
	if burst == null:
		return
	burst.play(at, UiAssets.get_chrome_icon("icon_coin"), count, hub.get("coin_chip") as Control, 64.0)


func _fly_coins(at: Vector2, coins: int) -> void:
	var hub := _hub()
	if hub != null and hub.has_method("show_harvest_from"):
		hub.call("show_harvest_from", at, coins)
	else:
		JournalClaimFx.fly_coins(self, at, coins)


func _after_claim() -> void:
	# N-56: NEW ove posjete ostaje i poslije claima; _has_new se računa iznova (_set_entries).
	_set_entries(_visit_entries())
	_refresh_in_place()
	# Bez refresh_top_bar: brojač novčića huba raste tek kad novčići slete (berba, P11-A); refresh bi ga
	# odmah gurnuo na novčanik. Badge taba hub osvježi sam (svake sekunde).


## Nova slika na mjestu: knjiga ostaje na stranici na kojoj je igrač (set_pages bez ulazne stranice).
func _refresh_in_place() -> void:
	_album.set_pages(_pages)
	_contents.set_pages(_pages)
	_index.set_pages(_pages)
	_apply_head()
	if _detail != null and is_instance_valid(_detail):
		_detail.set("pages", _pages)


# --- navigacija iz stranice ---

func _on_navigate(kind: String, sid: String) -> void:
	var def := SeasonCatalog.get_def(sid)
	match kind:
		"shop":
			_open_shop_seasons()
		_:
			if def != null and def.is_paid():
				GameState.set_paid_strip_focus(sid)
				GameState.set_home_band("paid")
			else:
				GameState.set_free_strip_focus(sid)
				GameState.set_home_band("free")
			GameState.close_home_season_field()
			GameState.go_to_meta_page(MetaHubPages.MAIN)


## „See in the Shop" (bez cijene): Shop › Seasons. Obrazac kao Ormar → Shop (main_menu): stranica
## Shopa može biti tek učitana, pa se tab bira kad se pojavi.
func _open_shop_seasons() -> void:
	var hub := _hub()
	if hub == null:
		GameState.go_to_meta_page(MetaHubPages.SHOP)
		return
	hub.call("go_to_page", MetaHubPages.SHOP)
	for _i in 30:
		await get_tree().process_frame
		var swipe := hub.get_node_or_null("RootVBox/SwipePager")
		var host: Node = swipe.call("get_pages_host") if swipe != null and swipe.has_method("get_pages_host") else null
		var shop := host.get_node_or_null("Page_%d" % MetaHubPages.SHOP) if host != null else null
		if shop != null and shop.has_method("select_tab"):
			shop.call("select_tab", "seasons", false)
			return


## Tap na neotkrivenu karticu: mali sheet „Not found yet" (spec § 6.6) preko stranice.
func _show_mystery(type_id: String) -> void:
	Sfx.play("ui_tap")
	var d := _ensure_detail()
	d.call("open_mystery", type_id)


## Toast školjke (strelica detalja na neotkriven cvijet, O5): iznad detalja.
func _show_toast(text: String) -> void:
	if _toast == null:
		_toast = PopupToast.new().setup(TOAST_Y, UiMotion.TOAST_HOLD_SEC, size.x * 0.5)
		_toast.z_index = 30
		add_child(_toast)
	_toast.show_text(text, null, "lock")


# --- okvir ---

func _on_cosmetics_changed(slots: Array) -> void:
	if slots.is_empty() or slots.has(CosmeticCatalog.SLOT_JOURNAL_FRAME):
		_apply_frame()


func _apply_frame() -> void:
	frame_style = JournalFrameStyle.for_item(GameState.get_equipped_cosmetic(CosmeticCatalog.SLOT_JOURNAL_FRAME))
	$Bg.color = frame_style.paper
	_album.set_frame_style(frame_style)
	_contents.frame_style = frame_style
	_index.frame_style = frame_style
	_head.apply_style()
	_seg.queue_redraw()
	_frame.apply()
	_layout()


func _layout() -> void:
	if size.x < 10.0 or _head == null:
		return
	var pad := frame_style.pad()
	var w := size.x - pad * 2.0
	var y := pad + HEAD_TOP
	# Van huba (stari ulaz iz Campa) dugme Back stoji iznad zaglavlja.
	if back_button.visible:
		y += back_button.position.y + back_button.size.y
	_head.position = Vector2(pad, y)
	_head.size = Vector2(w, UiJournal.J_HEAD_H)
	y += UiJournal.J_HEAD_H
	_seg.position = Vector2(pad, y)
	_seg.size = Vector2(w, UiJournal.J_TABS_H)
	y += UiJournal.J_TABS_H + 16.0
	# Paneli su širi od zaglavlja (knjiga skoro do ivice); s okvirom ostaju unutar trake okvira.
	var inset := 5.0 if frame_style.band_w <= 0.0 else JournalFrameStyle.BAND_INSET + frame_style.band_w - 11.0
	_panels.position = Vector2(inset, y)
	_panels.size = Vector2(size.x - inset * 2.0, size.y - y)
	for p in [_album, _contents, _index]:
		(p as Control).size = _panels.size
	_frame.position = Vector2.ZERO
	_frame.size = size


# --- detalj cvijeta (U4-b: flower_detail_sheet.gd, spec § 6) ---

func open_flower_detail(type_id: String, animated: bool = true) -> void:
	_ensure_detail().call("open", type_id, animated)


## Detalj (U4-b): dijete školjke, reže crtanje na nju — hub zaglavlje i donji meni ostaju i rade (#13).
func _ensure_detail() -> Control:
	if _detail == null or not is_instance_valid(_detail):
		_detail = FlowerDetailSheet.new()
		add_child(_detail)
		_detail.connect("claim_requested", _on_detail_claim)
		_detail.connect("toast_requested", _show_toast)
		_detail.connect("cover_changed", _on_detail_cover)
	if _toast != null:
		move_child(_toast, -1)
	# Dok je detalj otvoren, panel ispod ne prima dodir ni ne radi (sheet ga pauzira i vrati).
	_detail.set("paused_scroller", _panel(_tab))
	_detail.set("pages", _pages)
	_detail.set("frame_style", frame_style)
	# N-57: Back zatvara sheet samo dok je Journal stranica na kojoj je igrač.
	_detail.set("shell_active", is_visit_active)
	return _detail


## „Collect N coins" u detalju: ista nagrada kao pilula (zvuk, novčići iz portreta u heroju).
func _on_detail_claim(type_id: String) -> void:
	if _claim_lock:
		return
	var coins := GameState.claim_journal_t3(type_id)
	if coins <= 0:
		return
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.call("play", "seed_pick")
		audio.call("play", "gift")
		audio.call("haptic", 18)
	_detail.call("show_claimed")
	_fly_coins(_detail.call("burst_origin"), coins)
	_after_claim()


## Pravilo 5: sheet preko cijele stranice → sve ispod je skriveno (ne crta se); stranica se vrati čim
## sheet krene dolje.
## Detalj pokriva Journal (pravilo 5): zaglavlje, segment, paneli i okvir se ne crtaju dok je sheet gore.
## Skrivaju se u RenderingServeru, ne kroz `visible`: CanvasItem koji ponovo postane vidljiv pozove
## queue_redraw cijelom podstablu (stranica, kartice, traka), pa je zatvaranje detalja plaćalo 10–14 ms
## (prvi put 27–36 ms) u jednom frejmu (U4-b A/B, katalog #369). Dodir ionako hvata sheet.
func _on_detail_cover(covered: bool) -> void:
	_page_covered = covered
	for n: CanvasItem in [_head, _seg, _panels, _frame]:
		if n != null:
			RenderingServer.canvas_item_set_visible(n.get_canvas_item(), n.visible and not covered)


## true dok detalj pokriva stranicu (dijelovi ispod se ne crtaju; test pravila 5).
func is_page_covered() -> bool:
	return _page_covered


## Zatvori detalj i „Not found yet" (N-57: odlazak donjim menijem ostavljao je „Not found yet" otvoren,
## pa je overlay ostao u grupi flower_detail_open i prvi Back na drugoj stranici se izgubio).
func close_flower_detail(animated: bool = true) -> void:
	if _detail == null or not is_instance_valid(_detail):
		return
	if bool(_detail.call("is_mystery_open")):
		_detail.call("close_mystery", animated)
	if bool(_detail.call("is_open")):
		_detail.call("close", animated)


func flower_detail() -> Control:
	return _detail


## Igrač je u Journalu (posjeta huba je aktivna, ili Journal kao samostalan ekran).
func is_visit_active() -> bool:
	return _active


func is_flower_detail_open() -> bool:
	return _detail != null and is_instance_valid(_detail) and bool(_detail.call("is_open"))


# --- upiti (testovi, drugi ekrani) ---

func album() -> JournalAlbum:
	return _album


func contents() -> JournalContents:
	return _contents


func index() -> JournalIndex:
	return _index


func segment() -> Control:
	return _seg


func header() -> Control:
	return _head


## Kartica cvijeta na stranici Albuma (stari testovi zovu `row_for`). null ako nije na trenutnoj stranici.
func row_for(type_id: String) -> Control:
	var page := _album.current_page()
	return page.card_for(type_id) if page != null else null


func card_for(type_id: String) -> JournalFlowerCard:
	return row_for(type_id) as JournalFlowerCard


## Sezona čija je traka na vrhu (stari Journal: zalijepljeno zaglavlje) = stranica Albuma.
func sticky_season_id() -> String:
	return _album.current_season_id()


func sticky_node() -> Control:
	var page := _album.current_page()
	return page.bar() if page != null else null


func season_order() -> Array[String]:
	var out: Array[String] = []
	for p in _pages:
		out.append(str(p["sid"]))
	return out


func total_season_count() -> int:
	return _pages.size()


func loaded_season_count() -> int:
	return _pages.size() if _contents.is_built() else 0


func loading_season_count() -> int:
	return 0


func is_building() -> bool:
	var page := _album.current_page()
	return page == null or not page.is_built()


func _hub() -> Node:
	return get_tree().get_first_node_in_group("meta_hub") if is_inside_tree() else null


func _on_back_pressed() -> void:
	if GameState.meta_hub_active:
		GameState.go_to_meta_page(MetaHubPages.CAMP)
	else:
		SceneRouter.change_to(GameState.SCENE_CAMP)


# ══════════════════════════════════════════════════════════════════════════════════════════════
class _Head extends Control:
	var shell: Node
	var _t: Dictionary = {}
	var _ribbon: Texture2D = null

	func _init() -> void:
		name = "JournalHead"
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func apply(t: Dictionary) -> void:
		_t = t
		queue_redraw()

	func apply_style() -> void:
		var fs: JournalFrameStyle = shell.get("frame_style")
		var path := fs.ribbon_path()
		_ribbon = load(path) as Texture2D if UiJournal.res_exists(path) else null
		queue_redraw()

	func plaque_rect() -> Rect2:
		var f := UiStage.font(900, UiJournal.J_TITLE_FONT, 1.0, -0.01)
		var w := 21.0 + UiJournal.J_RIBBON.x + 24.0 + UiStage.text_w(f, UiJournal.J_TITLE_FONT, "Bloom Album") + 37.0
		return Rect2(Vector2(0.0, (size.y - UiJournal.J_PLAQUE_H) * 0.5), Vector2(w, UiJournal.J_PLAQUE_H))

	func _draw() -> void:
		var fs: JournalFrameStyle = shell.get("frame_style")
		var pr := plaque_rect()
		if not fs.is_base():
			draw_style_box(UiJournal.plaque_shadow_style(), Rect2(pr.position + Vector2(0.0, 8.0), pr.size))
		draw_style_box(UiJournal.plaque_style(fs.plaque, fs.plaque_edge), pr)
		var x := pr.position.x + 21.0
		if _ribbon != null:
			draw_texture_rect(_ribbon, Rect2(Vector2(x, pr.position.y + 16.0), UiJournal.J_RIBBON), false)
		x += UiJournal.J_RIBBON.x + 24.0
		var f := UiStage.font(900, UiJournal.J_TITLE_FONT, 1.0, -0.01)
		f.draw_string(get_canvas_item(), Vector2(x, pr.get_center().y - UiJournal.J_TITLE_FONT * 0.5 + UiStage.baseline(f, UiJournal.J_TITLE_FONT, 0.0)), "Bloom Album",
			HORIZONTAL_ALIGNMENT_LEFT, -1, UiJournal.J_TITLE_FONT, fs.plaque_ink)
		var bf := UiStage.font(900, UiJournal.J_TOTAL_FONT, 1.05)
		var sf := UiStage.font(750, UiJournal.J_TOTAL_SUB_FONT, 1.1)
		var big := "%d / %d" % [int(_t.get("kept", 0)), int(_t.get("total", 0))]
		var bw := UiStage.text_w(bf, UiJournal.J_TOTAL_FONT, big)
		var sw := UiStage.text_w(sf, UiJournal.J_TOTAL_SUB_FONT, UiJournal.T_KEPT)
		var right := size.x - 5.0
		var cy := size.y * 0.5
		bf.draw_string(get_canvas_item(), Vector2(right - bw, cy - 46.0 + UiStage.baseline(bf, UiJournal.J_TOTAL_FONT, 0.0)), big, HORIZONTAL_ALIGNMENT_LEFT, -1, UiJournal.J_TOTAL_FONT, UiJournal.INK)
		sf.draw_string(get_canvas_item(), Vector2(right - sw, cy + 3.0 + UiStage.baseline(sf, UiJournal.J_TOTAL_SUB_FONT, 0.0)), UiJournal.T_KEPT, HORIZONTAL_ALIGNMENT_LEFT, -1, UiJournal.J_TOTAL_SUB_FONT, UiJournal.SUB_INK)
		var icon := UiAssets.get_chrome_icon("icon_flower")
		if icon != null:
			var ix := right - maxf(bw, sw) - 19.0 - TOTAL_ICON
			draw_texture_rect(icon, Rect2(Vector2(ix, cy - TOTAL_ICON * 0.5), Vector2.ONE * TOTAL_ICON), false)


## Segment Album · Seasons · Blooms (kao ShopTabBar): udubljenje (well okvira), palac ispod labela,
## podvlaka aktivnog u boji okvira. Bedž: zlatni broj nagrada (Seasons / Blooms), roza NEW na Albumu.
class _Segment extends Control:
	var shell: Node
	var thumb: float = 0.0
	var _zones: Array[HubPressable] = []
	var _badges: Dictionary = {}

	func _init() -> void:
		name = "JournalTabs"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in 3:
			var z := HubPressable.new()
			z.name = "Tab_" + str(TABS[i])
			z.tap_sfx = "ui_tab"
			z.action_on_release = true
			add_child(z)
			var id := str(TABS[i])
			z.clicked.connect(func() -> void: shell.call("select_tab", id))
			_zones.append(z)

	func zone(id: String) -> Control:
		var i := TABS.find(id)
		return _zones[i] if i >= 0 else null

	func set_badges(t: Dictionary) -> void:
		_badges = {
			TAB_ALBUM: "NEW" if int(t.get("fresh", 0)) > 0 else "",
			TAB_SEASONS: "",
			TAB_BLOOMS: str(int(t.get("rewards", 0))) if int(t.get("rewards", 0)) > 0 else "",
		}
		queue_redraw()

	func badge(id: String) -> String:
		return str(_badges.get(id, ""))

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			var w := (size.x - SEG_PAD * 4.0) / 3.0
			for i in 3:
				_zones[i].position = Vector2(SEG_PAD + i * (w + SEG_PAD), SEG_PAD)
				_zones[i].size = Vector2(w, size.y - SEG_PAD * 2.0)

	func _draw() -> void:
		var fs: JournalFrameStyle = shell.get("frame_style")
		draw_style_box(UiJournal.well_style(fs.well), Rect2(Vector2.ZERO, size))
		var w := (size.x - SEG_PAD * 4.0) / 3.0
		var tr := Rect2(Vector2(SEG_PAD + thumb * (w + SEG_PAD), SEG_PAD), Vector2(w, size.y - SEG_PAD * 2.0))
		draw_style_box(UiJournal.thumb_shadow_style(), Rect2(tr.position + Vector2(0.0, 8.0), tr.size))
		draw_style_box(UiJournal.thumb_style(), tr)
		draw_rect(Rect2(Vector2(tr.position.x + 24.0, tr.end.y - 8.0), Vector2(tr.size.x - 48.0, 8.0)), fs.active)
		var cur := str(shell.call("current_tab"))
		for i in 3:
			var id := str(TABS[i])
			var on := id == cur
			var r := Rect2(Vector2(SEG_PAD + i * (w + SEG_PAD), SEG_PAD), Vector2(w, size.y - SEG_PAD * 2.0))
			var f := UiStage.font(900 if on else 800, UiJournal.J_TAB_FONT)
			var label := str(UiJournal.T_TABS[i])
			var b := badge(id)
			var lw := UiStage.text_w(f, UiJournal.J_TAB_FONT, label)
			var bw := 0.0
			if not b.is_empty():
				bw = maxf(UiJournal.J_TAB_BADGE, UiStage.text_w(UiStage.font(900, 35), 35, b) + 27.0) + 16.0
			var x := r.get_center().x - (lw + bw) * 0.5
			f.draw_string(get_canvas_item(), Vector2(x, r.get_center().y - UiJournal.J_TAB_FONT * 0.5 + UiStage.baseline(f, UiJournal.J_TAB_FONT, 0.0)), label,
				HORIZONTAL_ALIGNMENT_LEFT, -1, UiJournal.J_TAB_FONT, UiJournal.INK if on else UiJournal.SUB_INK)
			if not b.is_empty():
				var br := Rect2(Vector2(x + lw + 16.0, r.get_center().y - UiJournal.J_TAB_BADGE * 0.5), Vector2(bw - 16.0, UiJournal.J_TAB_BADGE))
				draw_style_box(UiJournal.badge_style(UiJournal.NEW_PINK if b == "NEW" else UiJournal.COIN_GOLD), br)
				UiStage.draw_text_centered(self, UiStage.font(900, 35), 35, b, br, UiJournal.INK)


## Traka okvira i uglovi (samo kad je okvir iz Ormara obučen). Iznad svega, ne hvata dodir.
class _Frame extends Control:
	var shell: Node
	var _corner: Texture2D = null

	func _init() -> void:
		name = "JournalFrame"
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func apply() -> void:
		var fs: JournalFrameStyle = shell.get("frame_style")
		visible = fs.band_w > 0.0
		var path := fs.corner_path()
		_corner = load(path) as Texture2D if visible and UiJournal.res_exists(path) else null
		queue_redraw()

	func _draw() -> void:
		var fs: JournalFrameStyle = shell.get("frame_style")
		var r := Rect2(Vector2.ONE * JournalFrameStyle.BAND_INSET, size - Vector2(JournalFrameStyle.BAND_INSET * 2.0, JournalFrameStyle.BAND_INSET * 2.0 - 3.0))
		draw_style_box(UiJournal.band_style(fs.band_edge, JournalFrameStyle.BAND_RADIUS + 5, 3.0 + fs.band_w + 4.0), r.grow(JournalFrameStyle.EDGE_W))
		draw_style_box(UiJournal.band_style(fs.band, JournalFrameStyle.BAND_RADIUS, fs.band_w), r)
		if _corner == null:
			return
		var c := CORNER
		for i in 4:
			var flip := Vector2(-1.0 if i % 2 == 1 else 1.0, -1.0 if i >= 2 else 1.0)
			var at := Vector2(3.0 if i % 2 == 0 else size.x - 3.0, 3.0 if i < 2 else size.y)
			draw_set_transform(at, 0.0, flip)
			draw_texture_rect(_corner, Rect2(Vector2.ZERO, Vector2(c, c)), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

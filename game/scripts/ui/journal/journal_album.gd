class_name JournalAlbum
extends Control

## Tab Album (spec Journala § 3): jahači sezona + knjiga sa stranicom po sezoni.
##
## Knjiga drži DVIJE JournalPage (trenutna + sljedeća, FPS pravilo 7: teksture najviše dvije sezone).
## Sljedeća se gradi unaprijed u komadima (`prewarm_step`, kuka huba, ≤ 2,5 ms), pa okret kreće bez
## gradnje u frejmu okreta (pravilo 6). Skok preko rail-a gradi ciljnu stranicu u komadima i okret
## krene kad je gotova (par frejmova).
##
## Okret (§ 3.5): naprijed se stara stranica okreće oko hrpta (scale.x 1 → 0, pivot lijevo), nova je
## ispod (pomak 10 → 0 px, sjena 0,9 → 0); nazad obrnuto. 0,52 s CUBIC IN-OUT, RM × 0,55. Sjene crta
## `journal_page_turn.gdshader` na jednom ColorRectu — bez SubViewporta (pravilo 8).
##
## Listanje prstom (O4 = prag `swipe_pager.gd`): pomak 20 px prije odluke, os 1,15, 18 % širine ili
## 320 px/s. Knjiga je u `block_hub_swipe`: potez u knjizi lista stranice, nikad tabove huba (pitanje 4).
## Na kraju knjige list ide za prstom × 0,35 i vrati se 0,28 s CUBIC OUT, tiho.

signal page_changed(season_id: String)
signal details_requested(type_id: String, card: JournalFlowerCard)
signal mystery_requested(type_id: String, card: JournalFlowerCard)
signal claim_requested(type_id: String, card: JournalFlowerCard)
signal collect_all_requested(season_id: String)
signal navigate_requested(kind: String, season_id: String)

const TURN_SHADER := preload("res://shaders/redesign/journal_page_turn.gdshader")
const BOOK_MARGIN := Vector2(19.0, 24.0)       # 7 lijevo, 9 desno (CSS)
const BOOK_RADIUS := 43.0                      # 16
const BOOK_BORDER := 5.0
const SPINE_W := 32.0                          # 12
const STACK := [Vector2(8.0, -3.0), Vector2(16.0, -5.0)]
const UNDER_SHIFT := 27.0                      # 10 CSS
const EDGE_PX := 48.0                          # 18 CSS
## Album sam gradi sljedeću stranicu poslije okreta (hub ponovo zove pripremu tek na promjenu stranice
## huba) — kad prst miruje bar ovoliko, kao PREWARM_CALM_MS huba.
const IDLE_BUILD_MS := 120
## U4-c: slike T1–T2 otkrivenih cvjetova trenutne stranice (detalj crta T1–T3, hub unaprijed ima samo T3) se
## traže u pozadini, najviše ovoliko po frejmu i samo kad niko ne dira ekran (UiActivity.busy). Na telefonu s
## malo RAM-a ne.
const ART_PER_FRAME := 2

var frame_style: JournalFrameStyle = JournalFrameStyle.from_key(JournalFrameStyle.KEY_BASE)

var _pages: Array[Dictionary] = []
## U4-c: [type_id, tier] slika koje trenutna stranica još treba zatražiti; stranica za koju je red napravljen.
var _art_queue: Array = []
var _art_sid: String = ""
var _rail: JournalSeasonRail
var _book: Control
var _back: _BookBack
var _slots: Array[JournalPage] = []
var _cur: JournalPage
var _spare: JournalPage
var _fx: ColorRect
var _fx_mat: ShaderMaterial
var _rim: _BookRim
var _sid: String = ""
var _last_sid: String = ""
var _turning: bool = false
var _turn_tween: Tween = null
var _pending_sid: String = ""
## Stranica koju priprema huba pokaže u svom prvom koraku (set_pages s defer). Svaki API koji čita ili
## mijenja stranicu je prvo pokaže (_flush_defer), pa je ponašanje isto kao bez odgode.
var _defer_sid: String = ""
var _pending_sfx: String = ""
var _queued_sid: String = ""
var _active: bool = false

# swipe
var _press_pos: Vector2 = Vector2.INF
var _press_t: float = 0.0
var _locked_axis: int = 0          # 0 nije odlučeno, 1 vodoravno (knjiga), 2 uspravno (stranica)
var _rubber: float = 0.0
var _rubber_tween: Tween = null
var _last_x: float = 0.0
var _last_t: float = 0.0
var _vel: float = 0.0
# gradnja sljedeće stranice dok je Album na ekranu (poslije okreta)
var _idle_build: bool = false
var _touch_ms: int = 0
## Sljedeća stranica je gotova i jednom nacrtana iza papira knjige (pravilo 14, prvo crtanje unaprijed).
var _spare_drawn: bool = false
var _drawing_spare: bool = false


func _init() -> void:
	name = "Album"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rail = JournalSeasonRail.new()
	add_child(_rail)
	_rail.tab_tapped.connect(_on_tab_tapped)
	_book = Control.new()
	_book.name = "Book"
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.add_to_group(TouchScroller.BLOCK_HUB_SWIPE_GROUP)
	add_child(_book)
	_back = _BookBack.new()
	_back.album = self
	_book.add_child(_back)
	for i in 2:
		var p := JournalPage.new()
		p.name = "Page%s" % ["A", "B"][i]
		p.visible = false
		_book.add_child(p)
		p.details_requested.connect(func(id: String, c: JournalFlowerCard) -> void: details_requested.emit(id, c))
		p.mystery_requested.connect(func(id: String, c: JournalFlowerCard) -> void: mystery_requested.emit(id, c))
		p.claim_requested.connect(func(id: String, c: JournalFlowerCard) -> void: claim_requested.emit(id, c))
		p.collect_all_requested.connect(func(sid: String) -> void: collect_all_requested.emit(sid))
		p.navigate_requested.connect(func(kind: String, sid: String) -> void: navigate_requested.emit(kind, sid))
		_slots.append(p)
	_cur = _slots[0]
	_spare = _slots[1]
	_fx = ColorRect.new()
	_fx.name = "TurnShade"
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.visible = false
	_fx_mat = ShaderMaterial.new()
	_fx_mat.shader = TURN_SHADER
	_fx.material = _fx_mat
	_book.add_child(_fx)
	_rim = _BookRim.new()
	_rim.album = self
	_book.add_child(_rim)
	set_process(false)


func _ready() -> void:
	resized.connect(_layout)
	_layout()


# --- API ---

## Nova slika knjige (ulazak, claim, NEW očišćen). Trenutna stranica ostaje ako i dalje postoji.
## `defer` (priprema huba): stranica se ne pokaže ovdje nego u prvom koraku `prewarm_step` — prvi
## `_show_now` u procesu (zahtjevi tekstura, raspored jahača s hladnim fontom) je ~18 ms (U4 FPS).
func set_pages(pages: Array[Dictionary], entry_sid: String = "", defer: bool = false) -> void:
	_defer_sid = ""
	_pages = pages
	var sid := entry_sid if not entry_sid.is_empty() else _sid
	if UiJournal.page_index(_pages, sid) < 0:
		sid = UiJournal.entry_page(_pages, str(UiJournal.gs().get("active_season_id")) if UiJournal.gs() != null else "", _last_sid)
	_rail.set_pages(_pages, sid)
	for p in _slots:
		var i := UiJournal.page_index(_pages, p.season_id())
		if i < 0:
			p.page = {}
			continue
		if p.is_built():
			p.refresh(_pages[i])
		else:
			p.page = _pages[i]
	if sid != _sid or _cur.season_id() != sid or not _cur.is_built():
		if defer and not _active:
			_defer_sid = sid
		else:
			_show_now(sid)
	_back.queue_redraw()


func pages() -> Array[Dictionary]:
	return _pages


func current_season_id() -> String:
	_flush_defer()
	return _sid


func current_page() -> JournalPage:
	_flush_defer()
	return _cur


func spare_page() -> JournalPage:
	_flush_defer()
	return _spare


func _flush_defer() -> void:
	if not _defer_sid.is_empty():
		var sid := _defer_sid
		_defer_sid = ""
		_show_now(sid)


func rail() -> JournalSeasonRail:
	return _rail


func book() -> Control:
	return _book


func is_turning() -> bool:
	return _turning or not _pending_sid.is_empty()


## Stranica na kojoj se vrti, ili gotova unaprijed (testovi: okret bez gradnje).
func page_for(sid: String) -> JournalPage:
	_flush_defer()
	for p in _slots:
		if p.season_id() == sid:
			return p
	return null


func set_frame_style(s: JournalFrameStyle) -> void:
	frame_style = s
	for p in _slots:
		p.set_frame_style(s)
	_back.queue_redraw()
	_rim.queue_redraw()


## Album je vidljiv (tab Album + Journal na ekranu): ambijent i sjaj nagrada samo tada. Stranica koja
## nije stigla da se izgradi unaprijed (prvi ulaz prije pripreme) gradi se sada — mora se vidjeti.
func set_active(on: bool) -> void:
	_active = on
	if on:
		_flush_defer()
	if on and not _cur.season_id().is_empty() and not _cur.is_built():
		_cur.finish()
	_cur.set_active(on and not _turning)
	if on:
		_arm_idle_build()


## Okret na stranicu sezone. sfx "" = po skoku (journal_page za susjednu, journal_season za 2+).
func open_page(sid: String, sfx: String = "", animated: bool = true) -> void:
	_flush_defer()
	if UiJournal.page_index(_pages, sid) < 0:
		return
	if sid == _sid and _pending_sid.is_empty():
		return
	if _turning or not _pending_sid.is_empty():
		# Dok traje okret, novi tap čeka kraj okreta (spec § 3.5).
		_queued_sid = sid
		return
	if not animated or not is_visible_in_tree():
		_show_now(sid)
		return
	var jump := absi(UiJournal.page_index(_pages, sid) - UiJournal.page_index(_pages, _sid))
	_pending_sfx = sfx if not sfx.is_empty() else ("journal_season" if jump >= 2 else "journal_page")
	_pending_sid = sid
	_rail.set_active(sid, true)
	if _spare.season_id() != sid:
		_spare.begin(_pages[UiJournal.page_index(_pages, sid)])
		_spare_drawn = false
	_spare.size = _cur.size
	set_process(true)


func turn_by(d: int) -> bool:
	var i := UiJournal.page_index(_pages, _sid) + d
	if i < 0 or i >= _pages.size():
		return false
	open_page(str(_pages[i]["sid"]), "journal_page")
	return true


## Kuka huba (U0b): jedan komad pripreme ≤ 2,5 ms. Gradi sljedeću stranicu (naprijed, ili nazad na
## kraju knjige). true = nema više posla.
func prewarm_step() -> bool:
	if _turning or not _pending_sid.is_empty():
		return false
	if not _defer_sid.is_empty():
		_flush_defer()
		return false
	# Grbovi jahača stižu u pozadini; dio „album" je gotov tek kad su svi tu (pokrov ih nacrta).
	var emblems := _rail.poll_emblems()
	if not _cur.is_built():
		_cur.step()
		return false
	var target := _neighbor_sid()
	if target.is_empty():
		return emblems
	if _spare.season_id() != target:
		_spare.begin(_pages[UiJournal.page_index(_pages, target)])
		_spare.size = _cur.size
		_spare_drawn = false
		return false
	if not _spare.is_built():
		_spare.step()
		return false
	return emblems


func prewarm_pending() -> bool:
	var target := _neighbor_sid()
	return not _cur.is_built() or (not target.is_empty() and (_spare.season_id() != target or not _spare.is_built()))


func _neighbor_sid() -> String:
	var i := UiJournal.page_index(_pages, _sid)
	if i < 0:
		return ""
	if i + 1 < _pages.size():
		return str(_pages[i + 1]["sid"])
	if i - 1 >= 0:
		return str(_pages[i - 1]["sid"])
	return ""


# --- prikaz ---

## Stranica bez okreta (ulaz, skok iz Seasons / Blooms dok Album nije na ekranu). Gradi se odmah samo
## ako se Album vidi; inače je gradi priprema huba po komadima (prewarm_step).
func _show_now(sid: String) -> void:
	var i := UiJournal.page_index(_pages, sid)
	if i < 0:
		return
	_end_spare_draw()
	if _spare.season_id() == sid and (_spare.is_built() or _cur.season_id() != sid):
		var t := _cur
		_cur = _spare
		_spare = t
		_spare_drawn = false
	elif _cur.season_id() != sid:
		_cur.begin(_pages[i])
	_cur.size = _book_rect().size
	if _active and not _cur.is_built():
		_cur.finish()
	_sid = sid
	_last_sid = sid
	_cur.visible = true
	_cur.position = Vector2.ZERO
	_cur.scale = Vector2.ONE
	_spare.visible = false
	_book.move_child(_cur, _book.get_child_count() - 3)
	_rail.set_active(sid, false)
	_cur.set_active(_active)
	page_changed.emit(sid)


func _process(_delta: float) -> void:
	if _drawing_spare:
		_end_spare_draw()
	if _pending_sid.is_empty():
		_idle_step()
		return
	# Ciljna stranica se dogradi komad po komad (pravilo 12), pa okret.
	if not _spare.is_built():
		_spare.step()
		if not _spare.is_built():
			return
	# Prvo crtanje ciljne stranice jedan frejm prije okreta, iza papira (skok preko rail-a).
	if not _spare_drawn:
		_begin_spare_draw()
		return
	var sid := _pending_sid
	_pending_sid = ""
	set_process(false)
	_start_turn(sid, _pending_sfx)


func _start_turn(sid: String, sfx: String) -> void:
	var dir := 1 if UiJournal.page_index(_pages, sid) > UiJournal.page_index(_pages, _sid) else -1
	var old := _cur
	var nw := _spare
	_cur = nw
	_spare = old
	_sid = sid
	_last_sid = sid
	Sfx.play(sfx)
	_turning = true
	_end_spare_draw()
	old.set_active(false)
	nw.visible = true
	nw.size = _book_rect().size
	old.position = Vector2.ZERO
	var top := old if dir > 0 else nw
	var under := nw if dir > 0 else old
	_book.move_child(under, 1)
	_book.move_child(top, 2)
	top.pivot_offset = Vector2(0.0, top.size.y * 0.5)
	_fx.visible = true
	_fx.position = Vector2.ZERO
	_fx.size = _book_rect().size
	_fx_mat.set_shader_parameter("edge_w", EDGE_PX / maxf(1.0, _fx.size.x))
	_turn_at(0.0, dir, top, under)
	if _turn_tween != null and _turn_tween.is_valid():
		_turn_tween.kill()
	_turn_tween = create_tween()
	_turn_tween.tween_method(func(e: float) -> void: _turn_at(e, dir, top, under), 0.0, 1.0, UiMotion.dur(UiJournal.TURN_SEC)) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_turn_tween.finished.connect(func() -> void: _end_turn(top, under))
	page_changed.emit(sid)


## e = napredak tweena 0…1 (već s krivom). k: 0 = list ravan, 1 = okrenut.
func _turn_at(e: float, dir: int, top: JournalPage, under: JournalPage) -> void:
	var k := e if dir > 0 else 1.0 - e
	var sx := maxf(0.001, 1.0 - k)
	top.scale = Vector2(sx, 1.0)
	under.position = Vector2(((1.0 - e) if dir > 0 else e) * UNDER_SHIFT, 0.0)
	_fx_mat.set_shader_parameter("fold", sx)
	_fx_mat.set_shader_parameter("edge_alpha", sin(k * PI) * 1.1)
	_fx_mat.set_shader_parameter("shade", ((1.0 - e) if dir > 0 else e) * 0.9)


func _end_turn(top: JournalPage, under: JournalPage) -> void:
	for p in [top, under]:
		(p as JournalPage).scale = Vector2.ONE
		(p as JournalPage).position = Vector2.ZERO
	_spare.visible = false
	_fx.visible = false
	_turning = false
	_book.move_child(_cur, 2)
	_cur.set_active(_active)
	_spare_drawn = false
	if not _queued_sid.is_empty():
		var q := _queued_sid
		_queued_sid = ""
		if q != _sid:
			open_page(q)
			return
	_arm_idle_build()


# --- sljedeća stranica dok je Album na ekranu ---

## Hub zove pripremu stranice tek kad se promijeni stranica huba; poslije okreta album sam gradi
## susjeda kad prst miruje, komad po frejmu, pa ga jednom nacrta iza papira knjige.
func _arm_idle_build() -> void:
	if not _active:
		return
	_queue_art()
	_idle_build = true
	set_process(true)


## U4-c: red slika T1–T2 za trenutnu stranicu (jednom po stranici; ponovo tek kad se stranica promijeni).
func _queue_art() -> void:
	if _art_sid == _sid:
		return
	_art_sid = _sid
	_art_queue.clear()
	var i := UiJournal.page_index(_pages, _sid)
	if i < 0 or LowRamMode.on() or FlowerAssets.wait_for_art:
		return
	var p: Dictionary = _pages[i]
	if not bool(p.get("playable", true)):
		return
	for e: Dictionary in p.get("entries", []):
		var id := str(e.get("type_id", ""))
		if id.is_empty() or str(e.get("state", "locked")) == "locked":
			continue
		for tier in [1, 2]:
			_art_queue.append([id, tier])


## true = ovaj frejm je zatražio slike (jedan posao po frejmu). Dok prst radi (i kinetički skrol poslije) red
## čeka, a gradnja sljedeće stranice ide po svom pravilu (IDLE_BUILD_MS) kao prije U4-c.
func _art_step() -> bool:
	if _art_queue.is_empty() or UiActivity.busy():
		return false
	for k in ART_PER_FRAME:
		if _art_queue.is_empty():
			break
		var job: Array = _art_queue.pop_front()
		FlowerAssets.prefetch([job[0]], int(job[1]))
	return true


## Slike koje stranica još treba zatražiti (testovi).
func art_queue_size() -> int:
	return _art_queue.size()


func _idle_step() -> void:
	if not _idle_build or not _active or _turning:
		_idle_build = false
		set_process(_drawing_spare)
		return
	if Time.get_ticks_msec() - _touch_ms < IDLE_BUILD_MS or _press_pos != Vector2.INF:
		return
	if _art_step():
		return
	if not prewarm_step():
		return
	if _spare.is_built() and not _spare_drawn and _spare.season_id() == _neighbor_sid():
		_begin_spare_draw()
		return
	if not _art_queue.is_empty():
		return
	_idle_build = false
	set_process(_drawing_spare)


## Prvo crtanje sljedeće stranice (teksture scene, glifovi): jedan frejm vidljiva, ali ispod svega
## (z −1, iza pozadine huba i papira knjige), pa nazad skrivena.
func _begin_spare_draw() -> void:
	_spare.position = Vector2.ZERO
	_spare.scale = Vector2.ONE
	_spare.z_index = -1
	_spare.visible = true
	_drawing_spare = true
	_spare_drawn = true
	set_process(true)


func _end_spare_draw() -> void:
	if not _drawing_spare:
		return
	_drawing_spare = false
	_spare.z_index = 0
	if _spare != _cur and not _turning:
		_spare.visible = false


func is_spare_drawn() -> bool:
	return _spare_drawn


## Hub je nacrtao sljedeću stranicu ispod pokrova (školjka, korak „spare").
func mark_spare_drawn() -> void:
	_spare_drawn = true


func _on_tab_tapped(sid: String) -> void:
	if sid == _sid:
		_cur.scroll_to_top(true)
		return
	open_page(sid)


# --- listanje prstom ---

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_touch_ms = Time.get_ticks_msec()
	if not is_visible_in_tree() or _pages.is_empty():
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.index != 0:
			return
		if t.pressed:
			if _book.get_global_rect().has_point(t.position) and not _turning and _pending_sid.is_empty():
				_press_pos = t.position
				_press_t = Time.get_ticks_msec() / 1000.0
				_locked_axis = 0
				_last_x = t.position.x
				_last_t = _press_t
				_vel = 0.0
			else:
				_press_pos = Vector2.INF
		elif _press_pos != Vector2.INF:
			_release(t.position)
	elif event is InputEventScreenDrag and _press_pos != Vector2.INF:
		var d := event as InputEventScreenDrag
		if d.index != 0:
			return
		_drag(d.position)


func _drag(at: Vector2) -> void:
	var delta := at - _press_pos
	var now := Time.get_ticks_msec() / 1000.0
	if now > _last_t:
		_vel = lerpf(_vel, (at.x - _last_x) / (now - _last_t), 0.5)
	_last_x = at.x
	_last_t = now
	if _locked_axis == 0:
		if delta.length() < UiJournal.SWIPE_LOCK_PX:
			return
		var ts := _cur.scroll().get_node_or_null("TouchScroller")
		if ts != null and ts.has_method("is_scrolling") and bool(ts.call("is_scrolling")):
			_locked_axis = 2
			return
		if absf(delta.x) > absf(delta.y) * UiJournal.SWIPE_DOMINANCE:
			_locked_axis = 1
			_claim()
			# Ciljna stranica se počne graditi dok prst još ide (obično je već gotova unaprijed).
			var target := UiJournal.page_index(_pages, _sid) + (1 if delta.x < 0.0 else -1)
			if target >= 0 and target < _pages.size() and _spare.season_id() != str(_pages[target]["sid"]):
				_spare.begin(_pages[target])
				_spare.size = _cur.size
				_spare_drawn = false
		else:
			_locked_axis = 2
			return
	if _locked_axis != 1:
		return
	if not _spare.is_built():
		_spare.step()
	if _at_end(delta.x):
		_rubber = delta.x * UiJournal.BOOK_RUBBER
		_cur.position.x = _rubber
	get_viewport().set_input_as_handled()


func _release(at: Vector2) -> void:
	var delta := at - _press_pos
	_press_pos = Vector2.INF
	if _locked_axis != 1:
		_locked_axis = 0
		return
	_locked_axis = 0
	get_viewport().set_input_as_handled()
	if absf(_rubber) > 0.0:
		_snap_rubber()
		return
	var w := maxf(1.0, _book.size.x)
	var far := absf(delta.x) >= w * UiJournal.SWIPE_RATIO
	var fast := absf(_vel) >= UiJournal.SWIPE_VELOCITY and signf(_vel) == signf(delta.x)
	if far or fast:
		var d := 1 if delta.x < 0.0 else -1
		var i := UiJournal.page_index(_pages, _sid) + d
		if i >= 0 and i < _pages.size():
			# Nedograđena stranica se dogradi u komadima (_process), pa okret — ne u frejmu puštanja.
			open_page(str(_pages[i]["sid"]), "journal_page")


func _at_end(dx: float) -> bool:
	var i := UiJournal.page_index(_pages, _sid)
	return (dx > 0.0 and i <= 0) or (dx < 0.0 and i >= _pages.size() - 1)


func _snap_rubber() -> void:
	var from := _rubber
	_rubber = 0.0
	if _rubber_tween != null and _rubber_tween.is_valid():
		_rubber_tween.kill()
	_rubber_tween = create_tween()
	_rubber_tween.tween_method(func(x: float) -> void: _cur.position.x = x, from, 0.0, UiMotion.dur(UiJournal.RAIL_CENTER_SEC)) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Gesta je postala listanje: skrol stranice i dugmad pod prstom je puste (U0b ugovor).
func _claim() -> void:
	var scroll := _cur.scroll()
	scroll.propagate_call("touch_scroller_yield", [self], false)
	_cur.propagate_call("cancel_press", [], false)


# --- raspored ---

func _book_rect() -> Rect2:
	var top := UiJournal.RAIL_H - 5.0
	return Rect2(Vector2(BOOK_MARGIN.x, top), Vector2(size.x - BOOK_MARGIN.x - BOOK_MARGIN.y, size.y - top))


func _layout() -> void:
	if size.x < 10.0:
		return
	_rail.position = Vector2.ZERO
	_rail.size = Vector2(size.x, UiJournal.RAIL_H)
	var r := _book_rect()
	_book.position = r.position
	_book.size = r.size
	_back.position = Vector2.ZERO
	_back.size = r.size
	for p in _slots:
		p.size = r.size
	_fx.size = r.size
	_rim.position = Vector2.ZERO
	_rim.size = r.size
	# Rail je iznad knjige (z traka sezone u mockupu = 3): zadnje dijete albuma.
	move_child(_rail, get_child_count() - 1)


## Papir iza stranica i rub hrpe listova desno (box-shadow knjige u mockupu).
class _BookBack extends Control:
	var album: JournalAlbum

	func _init() -> void:
		name = "BookBack"
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Bez punih listova (U4 FPS: 3 StyleBoxa veličine stranice = −2,9 ms GPU na iGPU-u): pozadina školjke
	## je isti papir, pa listovi hrpe crtaju samo ivicu, a papirne trake (lijevo, dno) pokriju njihove
	## linije unutar knjige — kao kad je puni list stajao preko njih.
	func _draw() -> void:
		var paper := album.frame_style.paper
		for off in JournalAlbum.STACK:
			var r := Rect2(Vector2(off.x, off.y), size)
			draw_style_box(JournalAlbum._edge_style(Color(0.102, 0.102, 0.078, 0.13)), r)
		var last: Vector2 = JournalAlbum.STACK[JournalAlbum.STACK.size() - 1]
		draw_rect(Rect2(0.0, 0.0, last.x + 4.0, size.y), paper)
		draw_rect(Rect2(0.0, size.y + last.y - 4.0, size.x, 4.0 - last.y), paper)


## Iznad stranica: sjena hrpta, uglovi-maske (pravilo 4, bez clip_children) i ivica knjige.
class _BookRim extends Control:
	var album: JournalAlbum
	static var _spine: GradientTexture2D = null

	func _init() -> void:
		name = "BookRim"
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var bg := album.frame_style.paper
		var rad := JournalAlbum.BOOK_RADIUS
		draw_texture_rect(_spine_tex(), Rect2(Vector2.ZERO, Vector2(JournalAlbum.SPINE_W, size.y)), false)
		# Maske gornjih uglova: papir Journala preko kvadrata ugla, osim četvrtine kruga.
		for left in [true, false]:
			var cx := rad if left else size.x - rad
			var pts := PackedVector2Array()
			var corner := Vector2(0.0 if left else size.x, 0.0)
			pts.append(corner)
			for i in 13:
				var a := (PI if left else PI * 1.5) + (PI * 0.5) * float(i) / 12.0
				if not left:
					a = PI * 1.5 + (PI * 0.5) * float(i) / 12.0
				pts.append(Vector2(cx, rad) + Vector2(cos(a), sin(a)) * rad)
			draw_colored_polygon(pts, bg)
		var edge := Color(0.102, 0.102, 0.078, 0.2)
		draw_style_box(JournalAlbum._rim_style(edge), Rect2(Vector2.ZERO, size + Vector2(0.0, rad)))

	static func _spine_tex() -> GradientTexture2D:
		if _spine == null:
			var g := Gradient.new()
			g.set_color(0, Color(0.102, 0.102, 0.078, 0.10))
			g.set_color(1, Color(0.102, 0.102, 0.078, 0.0))
			_spine = GradientTexture2D.new()
			_spine.gradient = g
			_spine.width = 32
			_spine.height = 4
		return _spine


static var _styles: Dictionary = {}


## Ivica lista hrpe bez papira u sredini (draw_center = false): crta se samo prsten od 3 px.
static func _edge_style(edge: Color) -> StyleBoxFlat:
	var key := "edge" + edge.to_html()
	if not _styles.has(key):
		var sb := UiStage.box(Color.TRANSPARENT, roundi(BOOK_RADIUS), 3, edge)
		sb.draw_center = false
		sb.corner_radius_bottom_left = 0
		sb.corner_radius_bottom_right = 0
		_styles[key] = sb
	return _styles[key] as StyleBoxFlat


static func _rim_style(edge: Color) -> StyleBoxFlat:
	var key := "rim" + edge.to_html()
	if not _styles.has(key):
		var sb := UiStage.box(Color.TRANSPARENT, roundi(BOOK_RADIUS), roundi(BOOK_BORDER), edge)
		sb.draw_center = false
		sb.border_width_bottom = 0
		_styles[key] = sb
	return _styles[key] as StyleBoxFlat

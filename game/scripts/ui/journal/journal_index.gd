class_name JournalIndex
extends Control

## Tab Blooms (spec Journala § 5): indeks svih cvjetova. Filteri All · Rewards · New · Missing (broj
## u čipu), pa blok po sezoni: zaglavlje (emblem, ime, x / 6, „Open ›") i 4 pločice u redu.
## Zaglavlje sezone se lijepi dok traje njen blok i PRAVI je čvor iznad skrola (b24 #2): tap otvara
## stranicu sezone u Albumu, nikad pločicu ispod. Prazan filter: Pip i poruka.
## Gradi se po 3 sezone u komadu (kao JournalSkeleton starog Journala, FPS pravilo 12).

signal page_requested(season_id: String)
signal details_requested(type_id: String, tile: Control)
signal mystery_requested(type_id: String, tile: Control)

const FILTERS := [["all", "All"], ["rewards", "Rewards"], ["new", "New"], ["missing", "Missing"]]
const FILTER_H := 144.0          # 54 CSS
const PAD_X := 27.0
const TILE_GAP := Vector2(19.0, 21.0)
const TILE_PLATE := 213.0
const TILE_NAME := 35
const HEAD_ICON := 80.0
## Sezona po koraku pripreme (U4 FPS: 3 su bile 4–5 ms toplo, 56 ms hladno u jednom koraku).
const SEASONS_PER_STEP := 1
const EMPTY := {
	"rewards": ["No rewards waiting", "Grow ★3 crystals in the Arena. Each new one gives coins here."],
	"new": ["Nothing new yet", "Play a run to spot new blooms."],
	"missing": ["Nothing missing!", "Every bloom you can grow is a ★3 crystal."],
}

var frame_style: JournalFrameStyle = JournalFrameStyle.from_key(JournalFrameStyle.KEY_BASE)
var filter: String = "all"
var _filters: Control
var _chips: Array[_Chip] = []
var _scroll: ScrollContainer
var _content: Control
var _sections: Array[_Section] = []
var _sticky: _Head
var _empty: _Empty
var _pages: Array[Dictionary] = []
var _queue: Array[Dictionary] = []
## Stranice čije cvijeće pločica još treba zatražiti u pozadini (jedna po koraku, prije slaganja).
var _prefetch_q: Array[Dictionary] = []
var _built_key: String = ""


func _init() -> void:
	name = "Blooms"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_filters = Control.new()
	_filters.name = "Filters"
	_filters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_filters)
	for f in FILTERS:
		var c := _Chip.new()
		c.id = str(f[0])
		c.label = str(f[1])
		c.name = "Filter_" + c.id
		_filters.add_child(c)
		c.clicked.connect(func() -> void: set_filter(c.id))
		_chips.append(c)
	_scroll = ScrollContainer.new()
	_scroll.name = "IndexScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_scroll)
	_content = Control.new()
	_content.name = "IndexList"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(_content)
	_empty = _Empty.new()
	_empty.visible = false
	_content.add_child(_empty)
	_sticky = _Head.new()
	_sticky.name = "StickyHead"
	_sticky.visible = false
	_sticky.sticky = true
	add_child(_sticky)
	_sticky.clicked.connect(func() -> void: page_requested.emit(_sticky.sid))


func _ready() -> void:
	TouchScroller.attach(_scroll)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _update_sticky())
	resized.connect(_layout)


func set_pages(pages: Array[Dictionary]) -> void:
	_pages = []
	for p in pages:
		# Festival u Blooms samo dok traje i poslije (spec § 5).
		if str(p["kind"]) == UiJournal.KIND_EVENT and not (str(p["phase"]) in ["active", "after"]):
			continue
		_pages.append(p)
	var key := str(_pages.hash())
	if key == _built_key:
		return
	_built_key = key
	_queue.clear()
	_prefetch_q.clear()
	var keep: Dictionary = {}
	for s in _sections:
		keep[s.sid] = s
	var order: Array[_Section] = []
	for p in _pages:
		var sec: _Section = keep.get(str(p["sid"]), null)
		if sec == null:
			sec = _Section.new()
			sec.index = self
			sec.sid = str(p["sid"])
			sec.name = "Sec_" + sec.sid
			_content.add_child(sec)
		else:
			keep.erase(sec.sid)
		order.append(sec)
		_queue.append({"sec": sec, "page": p})
		_prefetch_q.append(p)
	for sid in keep:
		_content.remove_child(keep[sid] as Node)
		(keep[sid] as Node).queue_free()
	_sections = order
	for i in _sections.size():
		_content.move_child(_sections[i], i)
	_update_counts()


func step() -> bool:
	# Prvo zahtjevi za cvijeće (jedna sezona po koraku; 54 zahtjeva u jednom frejmu su hladno ~31 ms).
	if not _prefetch_q.is_empty():
		UiJournal.prefetch_flowers(_prefetch_q.pop_front())
		return false
	var n := 0
	while not _queue.is_empty() and n < SEASONS_PER_STEP:
		var job: Dictionary = _queue.pop_front()
		(job["sec"] as _Section).apply(job["page"])
		n += 1
	if _queue.is_empty():
		_apply_filter(false)
	return _queue.is_empty()


func finish() -> void:
	while not step():
		pass


func is_built() -> bool:
	return _queue.is_empty()


func set_filter(id: String, to_top: bool = true) -> void:
	filter = id
	_apply_filter(to_top)


func chip(id: String) -> Control:
	for c in _chips:
		if c.id == id:
			return c
	return null


func tile_for(type_id: String) -> Control:
	for s in _sections:
		var t := s.tile_for(type_id)
		if t != null:
			return t
	return null


func sticky_head() -> Control:
	return _sticky


func scroll() -> ScrollContainer:
	return _scroll


static func passes(entry: Dictionary, playable: bool, id: String) -> bool:
	var locked := str(entry.get("state", "locked")) == "locked" or not playable
	match id:
		"rewards":
			return bool(entry.get("t3_claimable", false))
		"new":
			return bool(entry.get("is_new", false)) and playable and not locked
		"missing":
			return playable and UiJournal.filled_tiers(str(entry.get("state", "locked"))) < 3
	return true


func _update_counts() -> void:
	for c in _chips:
		var n := 0
		for p in _pages:
			for e in p["entries"]:
				n += 1 if passes(e, bool(p["playable"]), c.id) else 0
		c.count = n
		c.on = c.id == filter
		c.queue_redraw()


func _apply_filter(to_top: bool) -> void:
	var any := 0
	for c in _chips:
		c.on = c.id == filter
		c.queue_redraw()
	for s in _sections:
		any += s.set_filter(filter)
	_empty.visible = any == 0 and is_built()
	if _empty.visible:
		_empty.apply(filter)
	if to_top:
		_scroll.scroll_vertical = 0
	_layout()


func _layout() -> void:
	if size.x < 10.0:
		return
	_filters.position = Vector2.ZERO
	_filters.size = Vector2(size.x, FILTER_H)
	var x := PAD_X + 5.0
	for c in _chips:
		c.size = Vector2(c.width(), UiJournal.CHIP_H)
		c.position = Vector2(x, (FILTER_H - 16.0 - UiJournal.CHIP_H) * 0.5)
		x += c.size.x + 19.0
	_scroll.position = Vector2(0.0, FILTER_H)
	_scroll.size = Vector2(size.x, size.y - FILTER_H)
	var w := size.x - PAD_X * 2.0
	var y := 0.0
	for s in _sections:
		if not s.visible:
			continue
		s.position = Vector2(PAD_X, y)
		s.size = Vector2(w, s.height_for(w))
		y += s.size.y
	if _empty.visible:
		_empty.position = Vector2(PAD_X, y)
		_empty.size = Vector2(w, 640.0)
		y += _empty.size.y
	y += 48.0
	_content.custom_minimum_size = Vector2(size.x, y)
	_content.size = _content.custom_minimum_size
	_sticky.size = Vector2(w, UiJournal.INDEX_HEAD_H)
	_update_sticky()


## Zaglavlje sekcije koja je pod vrhom skrola, dok traje njen blok; gura ga sljedeća sekcija.
func _update_sticky() -> void:
	var top := float(_scroll.scroll_vertical)
	var cur: _Section = null
	for s in _sections:
		if s.visible and s.position.y <= top + 1.0 and s.position.y + s.size.y > top:
			cur = s
			break
	if cur == null or top <= cur.position.y + 1.0:
		_sticky.visible = false
		return
	_sticky.sid = cur.sid
	_sticky.apply(cur.page)
	var bottom := cur.position.y + cur.size.y - top
	_sticky.position = Vector2(PAD_X, FILTER_H + minf(0.0, bottom - UiJournal.INDEX_HEAD_H))
	_sticky.visible = true


class _Chip extends HubPressable:
	var id: String = ""
	var label: String = ""
	var count: int = 0
	var on: bool = false
	var _down: bool = false

	func _init() -> void:
		action_on_release = true

	func width() -> float:
		var w := UiStage.text_w(UiStage.font(900, UiJournal.CHIP_FONT), UiJournal.CHIP_FONT, label) + 13.0 + UiStage.text_w(UiStage.font(900, 35), 35, str(count)) + 64.0
		if id == "rewards" and count > 0:
			w += 27.0 + 13.0
		return w

	func _apply_state() -> void:
		if _down != is_pressing():
			_down = is_pressing()
			pivot_offset = size * 0.5
			UiMotion.press(self, _down)

	func _draw() -> void:
		draw_style_box(UiJournal.chip_style(on), Rect2(Vector2.ZERO, size))
		var x := 32.0
		var cy := size.y * 0.5
		if id == "rewards" and count > 0:
			draw_circle(Vector2(x + 13.0, cy), 13.0, UiJournal.COIN_GOLD)
			draw_arc(Vector2(x + 13.0, cy), 12.0, 0.0, TAU, 24, UiJournal.INK, 4.0, true)
			x += 27.0 + 13.0
		var f := UiStage.font(900, UiJournal.CHIP_FONT)
		var ink := Color("#FFF8F0") if on else UiJournal.INK
		f.draw_string(get_canvas_item(), Vector2(x, cy - UiJournal.CHIP_FONT * 0.5 + UiStage.baseline(f, UiJournal.CHIP_FONT, 0.0)), label, HORIZONTAL_ALIGNMENT_LEFT, -1, UiJournal.CHIP_FONT, ink)
		x += UiStage.text_w(f, UiJournal.CHIP_FONT, label) + 13.0
		var cf := UiStage.font(900, 35)
		cf.draw_string(get_canvas_item(), Vector2(x, cy - 17.0 + UiStage.baseline(cf, 35, 0.0)), str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, 35, UiJournal.COIN_GOLD if on else UiJournal.SUB_INK)


## Zaglavlje sezone u indeksu (u sekciji, i kao zalijepljena kopija iznad skrola).
class _Head extends HubPressable:
	var sid: String = ""
	var page: Dictionary = {}
	var sticky: bool = false
	var _emblem: Texture2D = null
	var _emblem_path: String = ""

	func _init() -> void:
		action_on_release = true
		tap_sfx = ""

	func apply(p: Dictionary) -> void:
		if page.get("sid", "") == p.get("sid", "") and page.hash() == p.hash():
			return
		page = p
		sid = str(p.get("sid", ""))
		var path := JournalSeasonRail.EMBLEM % sid
		if str(p.get("kind", "")) == UiJournal.KIND_EVENT:
			path = UiJournal.event_asset("journal_emblem")
		_emblem_path = path
		_emblem = UiJournal.tex(path)
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if sticky:
			draw_rect(Rect2(Vector2(-JournalIndex.PAD_X, 0.0), Vector2(size.x + JournalIndex.PAD_X * 2.0, size.y)), (get_parent() as JournalIndex).frame_style.paper)
			draw_rect(Rect2(Vector2(-JournalIndex.PAD_X, size.y - 5.0), Vector2(size.x + JournalIndex.PAD_X * 2.0, 5.0)), Color(0.102, 0.102, 0.078, 0.09))
		var cy := r.get_center().y
		var x := 5.0
		var playable := bool(page.get("playable", true))
		if _emblem == null and not _emblem_path.is_empty():
			_emblem = UiJournal.tex_for_draw(self, _emblem_path)
		if _emblem != null:
			draw_texture_rect(_emblem, Rect2(Vector2(x, cy - JournalIndex.HEAD_ICON * 0.5), Vector2.ONE * JournalIndex.HEAD_ICON), false, Color.WHITE if playable else Color(0.78, 0.78, 0.78, 0.6))
		x += JournalIndex.HEAD_ICON + 21.0
		var nf := UiStage.font(900, 40)
		var name_ := str(page.get("name", ""))
		nf.draw_string(get_canvas_item(), Vector2(x, cy - 20.0 + UiStage.baseline(nf, 40, 0.0)), name_, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 260.0, 40, UiJournal.INK)
		x += minf(UiStage.text_w(nf, 40, name_), size.x - x - 260.0) + 21.0
		var sf := UiStage.font(800, 35)
		var sub := "%d / %d" % [int(page.get("kept", 0)), int(page.get("total", 0))] if playable else "Locked"
		sf.draw_string(get_canvas_item(), Vector2(x, cy - 17.0 + UiStage.baseline(sf, 35, 0.0)), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 35, UiJournal.SUB_INK)
		var of := UiStage.font(900, 35)
		var ow := UiStage.text_w(of, 35, "Open")
		var ox := size.x - 11.0 - 48.0 - ow
		of.draw_string(get_canvas_item(), Vector2(ox, cy - 17.0 + UiStage.baseline(of, 35, 0.0)), "Open", HORIZONTAL_ALIGNMENT_LEFT, -1, 35, UiJournal.INK)
		UiHomeV3.draw_chevron(self, Vector2(size.x - 11.0 - 24.0, cy), 24.0, 6.0, false, UiJournal.INK)


class _Section extends Control:
	var index: JournalIndex
	var sid: String = ""
	var page: Dictionary = {}
	var head: _Head
	var tiles: Array[_Tile] = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		head = _Head.new()
		head.name = "Head"
		add_child(head)
		head.clicked.connect(func() -> void: index.page_requested.emit(sid))

	func apply(p: Dictionary) -> void:
		page = p
		head.apply(p)
		var entries: Array = p.get("entries", [])
		while tiles.size() < entries.size():
			var t := _Tile.new()
			t.index = index
			add_child(t)
			t.clicked.connect(func() -> void: t.tapped())
			tiles.append(t)
		for i in tiles.size():
			if i < entries.size():
				tiles[i].apply(entries[i], bool(p.get("playable", true)))
				tiles[i].name = "Tile_" + tiles[i].type_id
			else:
				tiles[i].visible = false

	func set_filter(id: String) -> int:
		var n := 0
		var entries: Array = page.get("entries", [])
		for i in mini(tiles.size(), entries.size()):
			var ok := JournalIndex.passes(entries[i], bool(page.get("playable", true)), id)
			tiles[i].visible = ok
			n += 1 if ok else 0
		visible = n > 0
		return n

	func tile_for(type_id: String) -> Control:
		for t in tiles:
			if t.type_id == type_id and t.visible:
				return t
		return null

	func height_for(w: float) -> float:
		var shown := 0
		for t in tiles:
			if t.visible:
				shown += 1
		var cols := UiJournal.INDEX_COLS
		var tw := (w - JournalIndex.TILE_GAP.x * (cols - 1)) / cols
		var th := tw + 80.0
		var rows := ceili(shown / float(cols))
		head.position = Vector2.ZERO
		head.size = Vector2(w, UiJournal.INDEX_HEAD_H)
		var y := UiJournal.INDEX_HEAD_H + 24.0
		var i := 0
		for t in tiles:
			if not t.visible:
				continue
			t.position = Vector2((i % cols) * (tw + JournalIndex.TILE_GAP.x), y + (i / cols) * (th + JournalIndex.TILE_GAP.y))
			t.size = Vector2(tw, th)
			i += 1
		return y + rows * th + maxf(0.0, rows - 1) * JournalIndex.TILE_GAP.y + 32.0


## Pločica: ploča rijetkosti s cvijetom, znak rijetkosti, novčić (nagrada čeka) ili roza tačka (NEW), ime.
class _Tile extends HubPressable:
	var index: JournalIndex
	var type_id: String = ""
	var entry: Dictionary = {}
	var locked: bool = true
	var _tex: Texture2D = null
	var _down: bool = false

	func _init() -> void:
		action_on_release = true
		tap_sfx = ""

	func apply(e: Dictionary, playable: bool) -> void:
		entry = e
		type_id = str(e.get("type_id", ""))
		locked = str(e.get("state", "locked")) == "locked" or not playable
		var tier := UiJournal.filled_tiers(str(e.get("state", "locked")))
		_tex = FlowerAssets.get_texture(type_id, 3 if locked else maxi(1, tier))
		visible = true
		queue_redraw()

	func tapped() -> void:
		if locked:
			index.mystery_requested.emit(type_id, self)
		else:
			index.details_requested.emit(type_id, self)

	func _apply_state() -> void:
		if _down != is_pressing():
			_down = is_pressing()
			pivot_offset = size * 0.5
			UiMotion.press(self, _down)

	func _draw() -> void:
		var rarity := clampi(int(entry.get("rarity", 1)), 1, 3)
		var plate := Rect2(Vector2.ZERO, Vector2(size.x, size.x))
		draw_style_box(UiJournal.tile_style(rarity, locked), plate)
		if _tex != null:
			var ts := _tex.get_size()
			var k := minf(plate.size.x * 0.78 / ts.x, plate.size.y * 0.78 / ts.y)
			var d := ts * k
			draw_texture_rect(_tex, Rect2(Vector2(plate.get_center().x - d.x * 0.5, plate.end.y - 11.0 - d.y), d), false,
				Color(0.10, 0.10, 0.08, 0.28) if locked else Color.WHITE)
		if not locked:
			UiPalette.draw_rarity_mark(self, Vector2(13.0 + 13.0, 13.0 + 13.0), rarity, 27.0)
			if bool(entry.get("t3_claimable", false)):
				var coin := UiAssets.get_chrome_icon("icon_coin")
				if coin != null:
					draw_texture_rect(coin, Rect2(Vector2(plate.end.x - 11.0 - 53.0, plate.end.y - 11.0 - 53.0), Vector2(53.0, 53.0)), false)
			elif bool(entry.get("is_new", false)):
				var c := Vector2(plate.end.x - 11.0 - 16.0, plate.end.y - 11.0 - 16.0)
				draw_circle(c, 16.0, UiJournal.PINK_DEEP)
				draw_arc(c, 15.0, 0.0, TAU, 24, UiJournal.INK, 4.0, true)
		var f := UiStage.font(900, JournalIndex.TILE_NAME, 1.12)
		var t := "???" if locked else str(entry.get("display_name", ""))
		var lines := UiStage.balance_lines(t, f, JournalIndex.TILE_NAME, size.x - 8.0)
		var y := plate.end.y + 8.0
		for i in mini(2, lines.size()):
			UiStage.draw_text_centered(self, f, JournalIndex.TILE_NAME, lines[i], Rect2(Vector2(0.0, y), Vector2(size.x, 37.0)), UiJournal.SUB_INK if locked else UiJournal.INK)
			y += 37.0


class _Empty extends Control:
	var _title: String = ""
	var _body: String = ""
	var _pip: Texture2D = null

	func _init() -> void:
		name = "Empty"
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func apply(id: String) -> void:
		var m: Array = JournalIndex.EMPTY.get(id, ["", ""])
		_title = str(m[0])
		_body = str(m[1])
		_pip = UiPip.hud_texture(UiPip.equipped_skin_key())
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 230.0)
		if _pip != null:
			var ps := _pip.get_size()
			var k := 320.0 / maxf(ps.x, ps.y)
			draw_texture_rect(_pip, Rect2(c - ps * k * 0.5, ps * k), false)
		var tf := UiStage.font(900, 45)
		UiStage.draw_text_centered(self, tf, 45, _title, Rect2(Vector2(0.0, 430.0), Vector2(size.x, 56.0)), UiJournal.INK)
		var bf := UiStage.font(750, 37, 1.3)
		bf.draw_multiline_string(get_canvas_item(), Vector2(64.0, 510.0 + UiStage.baseline(bf, 37, 0.0)), _body, HORIZONTAL_ALIGNMENT_CENTER, size.x - 128.0, 37, 3, UiJournal.SUB_INK)

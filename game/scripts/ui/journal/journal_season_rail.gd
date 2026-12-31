class_name JournalSeasonRail
extends ScrollContainer

## Jahači sezona iznad knjige (spec Journala § 3.2): jezičak po stranici, redom knjige. Neaktivan 40 CSS
## (emblem 32), aktivan 48 (emblem 36 + ime). Zlatna tačka s brojem = nagrade koje čekaju, roza = NEW.
## Zaključana sezona: blijed emblem + mali lokot. Vodoravni skrol kroz TouchScroller.attach_rail (U0b):
## traka je u `block_hub_swipe`, pa potez po njoj nikad ne pomjeri hub.
## Tap je tih (zvuk daje okret, J3 A); radnja na puštanje (O2), meta dodira = cijela visina trake.

signal tab_tapped(season_id: String)

const EMBLEM := "res://assets/ui/redesign/journal/headers/%s/emblem.png"
const TAB_PAD := 24.0
const TAB_PAD_ON := Vector2(21.0, 32.0)
const RADIUS := 37
const BORDER := 5.0
const NAME_GAP := 16.0
const SIDE := 37.0                 # 14 CSS lijevo / desno
const LOCK := 40.0
const LOCK_ON := 43.0
const DOT_FONT := 32

var _row: Control
var _tabs: Array[_Tab] = []
var _active: String = ""
var _center_tween: Tween = null


func _init() -> void:
	name = "SeasonRail"
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	custom_minimum_size.y = UiJournal.RAIL_H
	mouse_filter = Control.MOUSE_FILTER_PASS
	_row = Control.new()
	_row.name = "Tabs"
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)


func _ready() -> void:
	TouchScroller.attach_rail(self)


## Jezičci za stranice knjige (UiJournal.book_pages). Postojeći se ponovo koriste po sezoni.
func set_pages(pages: Array[Dictionary], active_sid: String) -> void:
	var keep: Dictionary = {}
	for t in _tabs:
		keep[t.sid] = t
	_tabs.clear()
	for p in pages:
		var sid := str(p["sid"])
		var tab: _Tab = keep.get(sid, null)
		if tab == null:
			tab = _Tab.new()
			tab.rail = self
			tab.sid = sid
			tab.name = "Tab_" + sid
			_row.add_child(tab)
			tab.clicked.connect(func() -> void: tab_tapped.emit(tab.sid))
		else:
			keep.erase(sid)
		tab.apply(p)
		_tabs.append(tab)
	for sid in keep:
		(keep[sid] as Node).queue_free()
	for i in _tabs.size():
		_row.move_child(_tabs[i], i)
	set_active(active_sid, false)


func set_active(sid: String, animated: bool = true) -> void:
	_active = sid
	for t in _tabs:
		t.set_on(t.sid == sid)
	_layout()
	center_active(animated)


func active_season_id() -> String:
	return _active


func tab_for(sid: String) -> Control:
	for t in _tabs:
		if t.sid == sid:
			return t
	return null


func tab_count() -> int:
	return _tabs.size()


func season_order() -> PackedStringArray:
	var out := PackedStringArray()
	for t in _tabs:
		out.append(t.sid)
	return out


## Aktivni jezičak u sredinu (0,28 s CUBIC OUT kao stranica huba; RM × 0,55).
func center_active(animated: bool = true) -> void:
	var tab := tab_for(_active)
	if tab == null:
		return
	var max_x := maxf(0.0, _row.custom_minimum_size.x - size.x)
	var target := clampf(tab.position.x - (size.x - tab.size.x) * 0.5, 0.0, max_x)
	if _center_tween != null and _center_tween.is_valid():
		_center_tween.kill()
	if not animated or not is_inside_tree():
		scroll_horizontal = int(target)
		return
	_center_tween = create_tween()
	_center_tween.tween_method(func(v: float) -> void: scroll_horizontal = int(v), float(scroll_horizontal), target,
		UiMotion.dur(UiJournal.RAIL_CENTER_SEC)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _layout() -> void:
	var x := SIDE
	for t in _tabs:
		var w := t.width()
		var h := UiJournal.RAIL_TAB_ON_H if t.on else UiJournal.RAIL_TAB_H
		# Meta dodira je cijela traka (CSS ::after top −10): čvor je visok kao traka, crta se samo dno.
		t.position = Vector2(x, 0.0)
		t.size = Vector2(w, UiJournal.RAIL_H)
		t.face_h = h
		t.queue_redraw()
		x += w + UiJournal.RAIL_GAP
	_row.custom_minimum_size = Vector2(x - UiJournal.RAIL_GAP + SIDE, UiJournal.RAIL_H)
	_row.size = _row.custom_minimum_size


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()
		center_active(false)


class _Tab extends HubPressable:
	var rail: JournalSeasonRail
	var sid: String = ""
	var on: bool = false
	var face_h: float = UiJournal.RAIL_TAB_H
	var title: String = ""
	var locked: bool = false
	var rewards: int = 0
	var fresh: bool = false
	var _emblem: Texture2D = null
	var _emblem_path: String = ""
	var _flower: Texture2D = null
	var _look: Dictionary = {}
	var _down: bool = false

	func _init() -> void:
		tap_sfx = ""
		action_on_release = true

	func apply(p: Dictionary) -> void:
		title = str(p.get("name", ""))
		locked = not bool(p.get("playable", true))
		rewards = int(p.get("rewards", 0))
		fresh = int(p.get("fresh", 0)) > 0
		_look = UiJournal.season_look(sid)
		var path := JournalSeasonRail.EMBLEM % sid
		if str(p.get("kind", "")) == UiJournal.KIND_EVENT:
			path = UiJournal.event_asset("journal_emblem")
		_emblem_path = path if UiJournal.res_exists(path) else ""
		_emblem = UiJournal.tex(_emblem_path)
		_flower = null
		if _emblem_path.is_empty():
			var sig := UiJournal.signature_flower(p)
			_flower = FlowerAssets.get_texture(sig, 3) if not sig.is_empty() else null
		queue_redraw()

	func set_on(v: bool) -> void:
		if on != v:
			on = v
			queue_redraw()

	func is_on() -> bool:
		return on

	func width() -> float:
		var em := UiJournal.RAIL_EMBLEM_ON if on else UiJournal.RAIL_EMBLEM
		if not on:
			return maxf(UiJournal.RAIL_TAB_W, em + JournalSeasonRail.TAB_PAD * 2.0)
		var w := JournalSeasonRail.TAB_PAD_ON.x + em + JournalSeasonRail.NAME_GAP + UiStage.text_w(UiStage.font(900, UiJournal.RAIL_NAME_FONT), UiJournal.RAIL_NAME_FONT, title) + JournalSeasonRail.TAB_PAD_ON.y
		if locked:
			w += JournalSeasonRail.LOCK_ON + 8.0
		return w

	func _apply_state() -> void:
		if _down != is_pressing():
			_down = is_pressing()
			# Pritisak segmenta: 0,97 / 0,08 s (UiMotion.press) oko dna jezička.
			pivot_offset = Vector2(size.x * 0.5, size.y)
			UiMotion.press(self, _down)

	func _draw() -> void:
		var top := size.y - face_h
		var r := Rect2(Vector2(0.0, top), Vector2(size.x, face_h + 4.0))
		var bg := Color(str(_look.get("tab", "#EFE8DC")))
		var ink := Color(str(_look.get("ink", "#1A1A14")))
		var edge := Color(0.102, 0.102, 0.078, 0.32 if on else 0.22)
		draw_style_box(JournalSeasonRail._tab_style(bg, edge), r)
		# Odsjaj vrha (inset 0 2px rgba(255,255,255,.35)): pravougaonik, ne debela linija (pravilo 17).
		draw_rect(Rect2(Vector2(JournalSeasonRail.RADIUS * 0.6, top + 4.0), Vector2(size.x - JournalSeasonRail.RADIUS * 1.2, 5.0)), Color(1, 1, 1, 0.35))
		var em := UiJournal.RAIL_EMBLEM_ON if on else UiJournal.RAIL_EMBLEM
		var x := JournalSeasonRail.TAB_PAD_ON.x if on else (size.x - em) * 0.5
		var cy := top + face_h * 0.5
		var mod := Color(0.78, 0.78, 0.78, 0.6) if locked else Color.WHITE
		if _emblem == null and not _emblem_path.is_empty():
			# Još se učitava (u pozadini, UiJournal.tex): crta se čim stigne, do tada prazno mjesto grba.
			_emblem = UiJournal.tex_for_draw(self, _emblem_path)
		if _emblem != null:
			draw_texture_rect(_emblem, Rect2(Vector2(x, cy - em * 0.5), Vector2(em, em)), false, mod)
		elif _emblem_path.is_empty():
			var c := Vector2(x + em * 0.5, cy)
			draw_circle(c, em * 0.5, Color("#FFF8F0"))
			draw_arc(c, em * 0.5 - 3.0, 0.0, TAU, 32, UiJournal.INK, 7.0, true)
			if _flower != null:
				var ts := _flower.get_size()
				var k := minf(em * 0.7 / ts.x, em * 0.7 / ts.y)
				draw_texture_rect(_flower, Rect2(c - ts * k * 0.5, ts * k), false, mod)
		if on:
			var f := UiStage.font(900, UiJournal.RAIL_NAME_FONT)
			var nx := x + em + JournalSeasonRail.NAME_GAP
			f.draw_string(get_canvas_item(), Vector2(nx, cy - UiJournal.RAIL_NAME_FONT * 0.5 + UiStage.baseline(f, UiJournal.RAIL_NAME_FONT, 0.0)), title,
				HORIZONTAL_ALIGNMENT_LEFT, -1, UiJournal.RAIL_NAME_FONT, ink)
			if locked:
				var lx := nx + UiStage.text_w(f, UiJournal.RAIL_NAME_FONT, title) + 8.0
				_lock(Rect2(Vector2(lx, cy - JournalSeasonRail.LOCK_ON * 0.5), Vector2.ONE * JournalSeasonRail.LOCK_ON), ink)
		elif locked:
			_lock(Rect2(Vector2(size.x - 8.0 - JournalSeasonRail.LOCK, size.y - 8.0 - JournalSeasonRail.LOCK), Vector2.ONE * JournalSeasonRail.LOCK), ink)
		if rewards > 0:
			var f2 := UiStage.font(900, JournalSeasonRail.DOT_FONT)
			var t := str(rewards)
			var w := maxf(UiJournal.RAIL_DOT, UiStage.text_w(f2, JournalSeasonRail.DOT_FONT, t) + 21.0)
			var dr := Rect2(Vector2(size.x + 8.0 - w, maxf(0.0, top - 11.0)), Vector2(w, UiJournal.RAIL_DOT))
			draw_style_box(JournalSeasonRail._dot_style(UiJournal.COIN_GOLD), dr)
			UiStage.draw_text_centered(self, f2, JournalSeasonRail.DOT_FONT, t, dr, UiJournal.INK)
		elif fresh:
			var d := UiJournal.RAIL_NEW_DOT
			draw_style_box(JournalSeasonRail._dot_style(UiJournal.PINK_DEEP), Rect2(Vector2(size.x + 5.0 - d, maxf(0.0, top - 8.0)), Vector2(d, d)))

	func _lock(r: Rect2, ink: Color) -> void:
		var name_ := "icon_lock" if ink.get_luminance() > 0.5 else "icon_lock_ink"
		var t := UiAssets.get_chrome_icon(name_)
		if t != null:
			draw_texture_rect(t, r, false)


static var _styles: Dictionary = {}
## Priprema: preuzmi grbove koji su stigli. true = nijedan više ne čeka.
func poll_emblems() -> bool:
	var waiting := false
	for t in _tabs:
		if t._emblem == null and not t._emblem_path.is_empty():
			t._emblem = UiJournal.tex(t._emblem_path)
			if t._emblem == null:
				waiting = waiting or UiJournal.tex_pending(t._emblem_path)
			else:
				t.queue_redraw()
	return not waiting


## Test: grb jezička je stigao (ili sezona nema grb).
func emblem_ready(sid: String) -> bool:
	for t in _tabs:
		if t.sid == sid:
			return t._emblem != null or t._emblem_path.is_empty() or not UiJournal.tex_pending(t._emblem_path)
	return false


static func _tab_style(bg: Color, edge: Color) -> StyleBoxFlat:
	var key := bg.to_html() + edge.to_html()
	if not _styles.has(key):
		var sb := UiStage.box(bg, RADIUS, roundi(BORDER), edge)
		sb.corner_radius_bottom_left = 0
		sb.corner_radius_bottom_right = 0
		sb.border_width_bottom = 0
		_styles[key] = sb
	return _styles[key] as StyleBoxFlat


static func _dot_style(fill: Color) -> StyleBoxFlat:
	var key := "dot" + fill.to_html()
	if not _styles.has(key):
		_styles[key] = UiStage.box(fill, 24, 5, UiJournal.INK)
	return _styles[key] as StyleBoxFlat

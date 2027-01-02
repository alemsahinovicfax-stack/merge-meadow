class_name JournalContents
extends ScrollContainer

## Tab Seasons (spec Journala § 4): sadržaj knjige. Zbir („Your Album N / M blooms kept", ★3, pune
## livade, Pip), dugme „N rewards waiting · Show" (→ Blooms, filter Rewards), najava festivala, pa
## grupe Events · Seasons · Theme packs s redom poglavlja po sezoni. Tap na red → Album na toj stranici
## (journal_season). Gradi se u komadima (`step`), redovi su HubPressable (radnja na puštanje).

signal page_requested(season_id: String)
signal rewards_requested

const PAD := Vector2(27.0, 11.0)          # 10 × 4 CSS
const SUM_H := 304.0
const SUM_BTN_H := 133.0
const ROW_GAP := 21.0
const SEC_TOP := 43.0
const SEC_H := 64.0
## Sličica poglavlja (journal.json „contents.thumb", 176 px): ne scena sezone — pravilo 7.
const THUMB_PATH := "res://assets/ui/redesign/journal/thumbs/%s.png"
const DIVIDER_H := 43.0
const THUMB := 176.0
const PIP_D := 197.0

var frame_style: JournalFrameStyle = JournalFrameStyle.from_key(JournalFrameStyle.KEY_BASE)
var _content: Control
var _sum: _Summary
var _rows: Array[_ChapterRow] = []
var _decor: Array[Control] = []
var _pages: Array[Dictionary] = []
var _queue: Array = []
var _built_key: String = ""


func _init() -> void:
	name = "Contents"
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	mouse_filter = Control.MOUSE_FILTER_PASS
	_content = Control.new()
	_content.name = "ContentsList"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	_sum = _Summary.new()
	_sum.contents = self
	_content.add_child(_sum)


func _ready() -> void:
	TouchScroller.attach(self)
	resized.connect(_layout)


## Novo stanje knjige. Isti raspored (iste sezone u istim grupama, ista faza festivala) → redovi se
## osvježe na mjestu (claim, NEW viđen: bez gradnje, pa tap na tab ne gradi u svom frejmu — pravilo 6).
## Drugačiji raspored → gradnja kroz step() (ili finish()).
func set_pages(pages: Array[Dictionary]) -> void:
	_pages = pages
	var key := _layout_key(pages)
	if key == _built_key:
		if not _queue.is_empty():
			return
		_sum.apply(UiJournal.book_totals(_pages))
		for r in _rows:
			var i := UiJournal.page_index(_pages, r.sid)
			if i >= 0:
				r.apply(_pages[i])
		_layout()
		return
	_built_key = key
	# Iz stabla odmah: raspored broji djecu sadržaja, a queue_free ih skida tek na kraju frejma.
	for c in _rows:
		_content.remove_child(c)
		c.queue_free()
	for c in _decor:
		_content.remove_child(c)
		c.queue_free()
	_rows.clear()
	_decor.clear()
	_queue.clear()
	_queue.append(["summary"])
	var phase := UiJournal.event_phase("")
	if phase == "before":
		_queue.append(["note"])
	var groups := [["Events", UiJournal.KIND_EVENT], ["Seasons", UiJournal.KIND_FREE], ["Theme packs", UiJournal.KIND_PAID]]
	if phase == "after":
		groups.push_back(groups.pop_front())
	for g in groups:
		var list: Array[Dictionary] = []
		for p in pages:
			if str(p["kind"]) == str(g[1]):
				list.append(p)
		if list.is_empty():
			continue
		_queue.append(["section", str(g[0]), list.size()])
		# Jedan red poglavlja po koraku pripreme (U4 FPS: tri reda su bila 7–12 ms toplo).
		for p in list:
			_queue.append(["rows", [p]])


func _layout_key(pages: Array[Dictionary]) -> String:
	var parts: PackedStringArray = [UiJournal.event_phase("")]
	for p in pages:
		parts.append("%s:%s" % [str(p["sid"]), str(p["kind"])])
	return ",".join(parts)


func step() -> bool:
	if _queue.is_empty():
		return true
	var job: Array = _queue.pop_front()
	match str(job[0]):
		"summary":
			_sum.apply(UiJournal.book_totals(_pages))
		"note":
			var n := _Note.new()
			n.text = UiJournal.event_text("announce_row", "Bloom Festival — from {start}").replace("{start}", _fest_start())
			_add_decor(n)
		"section":
			var d := _Section.new()
			d.contents = self
			d.title = str(job[1])
			d.count = int(job[2])
			_add_decor(d)
		"rows":
			for p in job[1]:
				var row := _ChapterRow.new()
				row.contents = self
				row.name = "Chapter_" + str(p["sid"])
				_content.add_child(row)
				row.apply(p)
				row.clicked.connect(func() -> void: page_requested.emit(row.sid))
				_rows.append(row)
	if _queue.is_empty():
		_layout()
	return _queue.is_empty()


func finish() -> void:
	while not step():
		pass


func is_built() -> bool:
	return _queue.is_empty()


func row_for(sid: String) -> Control:
	for r in _rows:
		if r.sid == sid:
			return r
	return null


func rewards_button() -> Control:
	return _sum.button


func _fest_start() -> String:
	var gs := UiJournal.gs()
	var f: Variant = gs.get("festival") if gs != null else null
	if f is Object and (f as Object).has_method("date_text"):
		return str((f as Object).call("date_text", "start"))
	return "Mar 18"


func _add_decor(c: Control) -> void:
	c.set_meta("order", _rows.size() + _decor.size())
	_content.add_child(c)
	_decor.append(c)


func _layout() -> void:
	if size.x < 10.0:
		return
	var w := size.x - PAD.x * 2.0
	var y := PAD.y
	_sum.position = Vector2(PAD.x, y)
	_sum.size = Vector2(w, _sum.height())
	y += _sum.size.y
	# Redoslijed u stablu = redoslijed na ekranu (dekor i redovi su dodavani redom).
	for c in _content.get_children():
		if c == _sum:
			continue
		var h := float(c.call("height"))
		c.position = Vector2(PAD.x, y)
		c.size = Vector2(w, h)
		y += h + (ROW_GAP if c is _ChapterRow else 0.0)
	y += 53.0
	_content.custom_minimum_size = Vector2(size.x, y)
	_content.size = _content.custom_minimum_size


class _Summary extends Control:
	var contents: JournalContents
	var button: JournalButton
	const WREATH := "res://assets/ui/home/meadow_wreath.svg"
	var _t: Dictionary = {}
	var _pip: Texture2D = null
	var _pip_path: String = ""
	var _wreath: Texture2D = null

	func _init() -> void:
		name = "Summary"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		button = JournalButton.make(JournalButton.KIND_GOLD, "", UiAssets.get_chrome_icon("icon_coin"))
		button.fixed_width = true
		button.name = "RewardsButton"
		button.visible = false
		add_child(button)
		button.clicked.connect(func() -> void: contents.rewards_requested.emit())

	func apply(t: Dictionary) -> void:
		_t = t
		var n := int(t.get("rewards", 0))
		button.visible = n > 0
		button.text = "%d rewards waiting · Show" % n
		# Pip i vijenac u pozadini (UiJournal.tex): prvi sinhroni load u koraku pripreme je bio 77 ms hladno,
		# 5,5 ms toplo (vijenac se dekodirao za svaku novu instancu).
		var key := UiPip.equipped_skin_key()
		_pip_path = UiPip.HUD_DIR % key
		if key.is_empty() or not UiJournal.res_exists(_pip_path):
			_pip_path = UiPip.HUD_DIR % "classic"
		_pip = UiJournal.tex(_pip_path)
		if _wreath == null:
			_wreath = UiJournal.tex(WREATH)
		queue_redraw()

	func height() -> float:
		return JournalContents.SUM_H + (JournalContents.SUM_BTN_H + 11.0 if button.visible else 0.0)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			button.size.x = size.x - 74.0
			button.position = Vector2(37.0, JournalContents.SUM_H - 21.0)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, Vector2(size.x, size.y - 11.0))
		draw_style_box(UiJournal.block_shadow_style(), Rect2(Vector2(0.0, 11.0), r.size))
		draw_style_box(UiJournal.block_style(), r)
		var x := 37.0
		var cap := UiStage.font(900, 35, 1.0, 0.09)
		cap.draw_string(get_canvas_item(), Vector2(x, 32.0 + UiStage.baseline(cap, 35, 0.0)), "YOUR ALBUM", HORIZONTAL_ALIGNMENT_LEFT, -1, 35, UiJournal.SUB_INK)
		var big := UiStage.font(900, 80, 1.05)
		var t := "%d / %d" % [int(_t.get("kept", 0)), int(_t.get("total", 0))]
		var by := 72.0
		big.draw_string(get_canvas_item(), Vector2(x, by + UiStage.baseline(big, 80, 0.0)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 80, UiJournal.INK)
		var sm := UiStage.font(800, 40)
		sm.draw_string(get_canvas_item(), Vector2(x + UiStage.text_w(big, 80, t) + 11.0, by + 30.0 + UiStage.baseline(sm, 40, 0.0)), UiJournal.T_KEPT,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 40, UiJournal.SUB_INK)
		var ry := by + 84.0 + 16.0
		var f := UiStage.font(800, 35)
		var flower := UiAssets.get_chrome_icon("icon_flower")
		var cx := x
		if flower != null:
			draw_texture_rect(flower, Rect2(Vector2(cx, ry), Vector2(48.0, 48.0)), false)
			cx += 59.0
		var s1 := "%s ★3 grown" % UiJournal.fmt(int(_t.get("crystals", 0)))
		f.draw_string(get_canvas_item(), Vector2(cx, ry + 6.0 + UiStage.baseline(f, 35, 0.0)), s1, HORIZONTAL_ALIGNMENT_LEFT, -1, 35, UiJournal.SUB_INK)
		cx += UiStage.text_w(f, 35, s1) + 32.0
		if _wreath == null:
			_wreath = UiJournal.tex_for_draw(self, WREATH)
		if _wreath != null:
			draw_texture_rect(_wreath, Rect2(Vector2(cx, ry), Vector2(64.0, 48.0)), false)
			cx += 75.0
		f.draw_string(get_canvas_item(), Vector2(cx, ry + 6.0 + UiStage.baseline(f, 35, 0.0)), "%d full meadows" % int(_t.get("meadows", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 35, UiJournal.SUB_INK)
		var pc := Vector2(size.x - 37.0 - JournalContents.PIP_D * 0.5, 32.0 + JournalContents.PIP_D * 0.5)
		draw_circle(pc, JournalContents.PIP_D * 0.5, Color("#CDEBFA"))
		draw_arc(pc, JournalContents.PIP_D * 0.5 - 3.0, 0.0, TAU, 48, Color(0.176, 0.204, 0.212, 0.2), 7.0, true)
		if _pip == null and not _pip_path.is_empty():
			_pip = UiJournal.tex_for_draw(self, _pip_path)
		if _pip != null:
			var ps := _pip.get_size()
			var k := (JournalContents.PIP_D - 21.0) / maxf(ps.x, ps.y)
			draw_texture_rect(_pip, Rect2(pc - ps * k * 0.5, ps * k), false)


class _Note extends Control:
	var text: String = ""

	func _init() -> void:
		name = "FestivalNote"
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func height() -> float:
		return 27.0 + 117.0

	func _draw() -> void:
		var r := Rect2(Vector2(0.0, 27.0), Vector2(size.x, 117.0))
		draw_style_box(UiJournal.ok_chip_style(37), r)
		var f := UiStage.font(850, 37)
		f.draw_string(get_canvas_item(), Vector2(32.0, r.get_center().y - 18.0 + UiStage.baseline(f, 37, 0.0)), text, HORIZONTAL_ALIGNMENT_LEFT, size.x - 64.0, 37, UiJournal.INK)


class _Section extends Control:
	var contents: JournalContents
	var title: String = ""
	var count: int = 0
	var _divider: Texture2D = null
	var _divider_path: String = ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		var path := contents.frame_style.divider_path()
		_divider_path = path
		_divider = UiJournal.tex(path)

	func height() -> float:
		return 37.0 + JournalContents.DIVIDER_H + JournalContents.SEC_TOP + JournalContents.SEC_H - 21.0

	func _draw() -> void:
		if _divider == null and not _divider_path.is_empty():
			_divider = UiJournal.tex_for_draw(self, _divider_path)
		if _divider != null:
			var dw := size.x * 0.86
			draw_texture_rect(_divider, Rect2(Vector2((size.x - dw) * 0.5, 37.0), Vector2(dw, JournalContents.DIVIDER_H)), false)
		var y := 37.0 + JournalContents.DIVIDER_H + JournalContents.SEC_TOP - 21.0
		var cap := UiStage.font(900, 35, 1.0, 0.09)
		cap.draw_string(get_canvas_item(), Vector2(11.0, y + UiStage.baseline(cap, 35, 0.0)), title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 35, UiJournal.SUB_INK)
		var f := UiStage.font(800, 35)
		var t := str(count)
		f.draw_string(get_canvas_item(), Vector2(size.x - 11.0 - UiStage.text_w(f, 35, t), y + UiStage.baseline(f, 35, 0.0)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 35, UiJournal.SUB_INK)


## Red poglavlja: sličica scene + cvijet, ime, slogan, napredak; desno broj nagrada / NEW / lokot / ✓ i ›.
class _ChapterRow extends HubPressable:
	var contents: JournalContents
	var sid: String = ""
	var _p: Dictionary = {}
	var _back: Texture2D = null
	var _back_path: String = ""
	var _flower: Texture2D = null
	var _down: bool = false

	func _init() -> void:
		tap_sfx = ""
		action_on_release = true

	func apply(p: Dictionary) -> void:
		_p = p
		sid = str(p["sid"])
		var path := JournalContents.THUMB_PATH % sid
		if str(p.get("kind", "")) == UiJournal.KIND_EVENT:
			path = UiJournal.event_asset("journal_header")
		# Sličica u pozadini, keš sesije (UiJournal.tex): sinhroni load 8 sličica je bio 9–12 ms koraka.
		_back_path = path
		_back = UiJournal.tex(path)
		var sig := UiJournal.signature_flower(p)
		_flower = FlowerAssets.get_texture(sig, 3) if not sig.is_empty() else null
		queue_redraw()

	func height() -> float:
		return UiJournal.CHAPTER_ROW_H

	func _apply_state() -> void:
		if _down != is_pressing():
			_down = is_pressing()
			pivot_offset = size * 0.5
			UiMotion.press(self, _down)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, Vector2(size.x, size.y - 11.0))
		draw_style_box(UiJournal.block_shadow_style(), Rect2(Vector2(0.0, 11.0), r.size))
		draw_style_box(UiJournal.block_style(), r)
		var playable := bool(_p.get("playable", true))
		var th := Rect2(Vector2(24.0, (r.size.y - JournalContents.THUMB) * 0.5), Vector2(JournalContents.THUMB, JournalContents.THUMB))
		draw_rect(th, UiJournal.scene_sky(sid))
		if _back == null and not _back_path.is_empty():
			_back = UiJournal.tex_for_draw(self, _back_path)
		if _back != null:
			draw_texture_rect(_back, th, false, Color.WHITE if playable else Color(0.85, 0.85, 0.85))
		if _flower != null:
			var fs := Vector2(107.0, 117.0)
			var ts := _flower.get_size()
			var k := minf(fs.x / ts.x, fs.y / ts.y)
			var d := ts * k
			draw_texture_rect(_flower, Rect2(Vector2(th.end.x - 5.0 - fs.x * 0.5 - d.x * 0.5, th.end.y - 3.0 - d.y), d), false,
				Color.WHITE if playable else Color(0.10, 0.10, 0.08, 0.4))
		draw_style_box(UiJournal.thumb_rim_style(), th)
		var x := th.end.x + 27.0
		var right := size.x - 27.0 - 160.0
		var nf := UiStage.font(900, UiJournal.BLOCK_TITLE_FONT, 1.12)
		nf.draw_string(get_canvas_item(), Vector2(x, 37.0 + UiStage.baseline(nf, UiJournal.BLOCK_TITLE_FONT, 0.0)),
			UiJournal.fit_line(nf, UiJournal.BLOCK_TITLE_FONT, str(_p.get("name", "")), right - x),
			HORIZONTAL_ALIGNMENT_LEFT, -1, UiJournal.BLOCK_TITLE_FONT, UiJournal.INK)
		var tf := UiStage.font(700, 35)
		tf.draw_string(get_canvas_item(), Vector2(x, 37.0 + 53.0 + UiStage.baseline(tf, 35, 0.0)), UiJournal.fit_line(tf, 35, _tag(), right - x),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 35, UiJournal.SUB_INK)
		_draw_progress(Vector2(x, 37.0 + 53.0 + 40.0 + 19.0 + 18.0), right - x)
		_draw_right(r)

	func _tag() -> String:
		if str(_p.get("kind", "")) == UiJournal.KIND_EVENT:
			if str(_p.get("phase", "")) == "after":
				return UiJournal.event_text("contents_row_after", "Rests until next year")
			return UiJournal.event_text("contents_row", "Mar 18 – Apr 7 · Nothing is lost")
		return str(_p.get("tagline", ""))

	func _draw_progress(at: Vector2, _w: float) -> void:
		var f := UiStage.font(900, 35)
		var status := str(_p.get("status", ""))
		var cy := at.y
		if bool(_p.get("playable", true)):
			var event := str(_p.get("kind", "")) == UiJournal.KIND_EVENT
			var done := UiJournal.event_grown() if event else int(_p.get("kept", 0))
			var total := maxi(1, int(_p.get("total", 0)))
			var x := _meter(at, float(done) / total, UiJournal.PINK_DEEP if event else UiJournal.MINT_DEEP) + 19.0
			f.draw_string(get_canvas_item(), Vector2(x, cy - 17.0 + UiStage.baseline(f, 35, 0.0)), "%d / %d" % [done, int(_p.get("total", 0))], HORIZONTAL_ALIGNMENT_LEFT, -1, 35, UiJournal.INK)
		elif status == "theme":
			UiStage.font(800, 35).draw_string(get_canvas_item(), Vector2(at.x, cy - 17.0 + UiStage.baseline(f, 35, 0.0)), "Theme pack · in the Shop", HORIZONTAL_ALIGNMENT_LEFT, -1, 35, UiJournal.SUB_INK)
		elif status == "ready":
			f.draw_string(get_canvas_item(), Vector2(at.x, cy - 17.0 + UiStage.baseline(f, 35, 0.0)), "Ready to unlock!", HORIZONTAL_ALIGNMENT_LEFT, -1, 35, UiJournal.OK_INK)
		else:
			var def := SeasonCatalog.get_def(sid)
			var need := maxi(1, def.t3_flowers_required if def != null else 1)
			var gs := UiJournal.gs()
			var have := int(gs.call("star3_flower_count_for_unlock", sid)) if gs != null else 0
			var x2 := _meter(at, float(have) / need, UiJournal.MINT_DEEP) + 19.0
			f.draw_string(get_canvas_item(), Vector2(x2, cy - 17.0 + UiStage.baseline(f, 35, 0.0)), "★3 %d / %d" % [mini(have, need), need], HORIZONTAL_ALIGNMENT_LEFT, -1, 35, UiJournal.INK)

	func _meter(at: Vector2, k: float, fill: Color) -> float:
		var r := Rect2(Vector2(at.x, at.y - 12.0), Vector2(155.0, 24.0))
		draw_style_box(UiJournal.meter_style(UiJournal.METER_BG), r)
		if k > 0.0:
			draw_style_box(UiJournal.meter_style(fill), Rect2(r.position, Vector2(maxf(r.size.y, r.size.x * clampf(k, 0.0, 1.0)), r.size.y)))
		return r.end.x

	func _draw_right(r: Rect2) -> void:
		var cy := r.get_center().y
		var x := size.x - 27.0
		UiHomeV3.draw_chevron(self, Vector2(x - 27.0, cy), 27.0, 7.0, false, Color(UiJournal.INK, 0.55))
		x -= 64.0
		var playable := bool(_p.get("playable", true))
		if not playable:
			var lock := UiAssets.get_chrome_icon("icon_lock_ink")
			if lock != null:
				draw_texture_rect(lock, Rect2(Vector2(x - 59.0, cy - 29.0), Vector2(59.0, 59.0)), false, Color(1, 1, 1, 0.8))
			x -= 69.0
		elif str(_p.get("kind", "")) != UiJournal.KIND_EVENT and int(_p.get("total", 0)) > 0 and int(_p.get("crystals", 0)) >= int(_p.get("total", 0)):
			UiJournal.draw_check(self, Vector2(x - 27.0, cy), 24.0, UiJournal.OK_INK)
			x -= 64.0
		var rewards := int(_p.get("rewards", 0))
		var badge := ""
		var fill := UiJournal.COIN_GOLD
		if rewards > 0:
			badge = str(rewards)
		elif int(_p.get("fresh", 0)) > 0 and playable:
			badge = "NEW"
			fill = UiJournal.NEW_PINK
		if not badge.is_empty():
			var f := UiStage.font(900, 35)
			var bw := maxf(64.0, UiStage.text_w(f, 35, badge) + 32.0)
			var br := Rect2(Vector2(x - bw, cy - 32.0), Vector2(bw, 64.0))
			draw_style_box(UiJournal.badge_style(fill), br)
			UiStage.draw_text_centered(self, f, 35, badge, br, UiJournal.INK)

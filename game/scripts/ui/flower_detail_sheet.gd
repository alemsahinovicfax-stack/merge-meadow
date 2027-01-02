extends Control

## U4-b (spec Journala § 6): detalj cvijeta preko stranice Journala. Hub zaglavlje i donji meni
## ostaju vidljivi i rade (b24 pregled #13): overlay je dijete školjke Journala i reže crtanje na nju.
##   vrh: „⌄" zatvori, „Country Bloom · 3 of 6", ručka;
##   hero: scena sezone (pečena u 1 sloj), meki sjaj, 16 čestica sezone (J1 A), okvir po rijetkosti,
##     foto-uglovi okvira Journala, veliki cvijet (stoji), znak rijetkosti, NEW / Week, strelice ‹ ›;
##   ime · pilule (rijetkost, sezona, Seed of the week) · T1 / T2 / T3 · Pipova bilješka ·
##   Grown / In stash / Seeds · gdje se nalazi; dno stoji: Collect · ✓ · uputa · festival.
## Otvaranje / zatvaranje kao sheet u igri (SheetSlide, UiWardrobe tajminzi); Reduce motion: odmah.
## Povlačenje vrha ili heroja (dok je sadržaj na vrhu) vuče sheet: > 160 px zatvara, kraće ga vrati.
## Esc / Android back zatvaraju gornji sheet („Not found yet" pa detalj).
## Dok sheet pokriva stranicu, školjka sakrije sve ispod (pravilo 5, signal cover_changed).
## Bez class_name (preload).

const FlowerNotes := preload("res://scripts/seasons/flower_notes.gd")
const DRAG_SCROLL := preload("res://scripts/ui/drag_scroll.gd")
const BLOCK_HUB_SWIPE_GROUP := "block_hub_swipe"
const OPEN_GROUP := "flower_detail_open"
const ART := "res://assets/ui/redesign/journal/"
const RARITY_KEYS := ["common", "rare", "epic"]

## „Collect N coins" iz detalja (školjka plati, pa zove show_claimed()).
signal claim_requested(type_id: String)
## Strelica na neotkriven cvijet: „Not found yet" kroz toast školjke (O5).
signal toast_requested(text: String)
## true = sheet stoji preko cijele stranice (školjka sakrije sadržaj ispod), false = stranica se vidi.
signal cover_changed(covered: bool)

# Mjere: CSS mockupa × 2,667 (stranica 405 → 1080).
const INSET_TOP := 21.0                 # 8
const INSET_SIDE := 16.0                # 6
const RADIUS := 59                      # 22
const EDGE := 5                         # 2
const TOP_H := 133.0                    # 50
const GRAB := Vector2(107.0, 13.0)      # 40 × 5
const GRAB_Y := 16.0                    # 6
const CLOSE := 128.0                    # 48
const CRUMB_FONT := 35                  # 13
const PAD_X := 32.0                     # 12
const PAD_BOTTOM := 37.0                # 14
const HERO_H := 635.0                   # 238
const HERO_H_SHORT := 523.0             # 196 (16:9)
const HERO_R := 48                      # 18
const HERO_EDGE := 7                    # 2,5
const ART_W := 587.0                    # 220
const ART_H := 475.0                    # 178
const ART_H_SHORT := 389.0              # 146
const ART_BOTTOM := 53.0                # 20
const PLATE := Vector2(400.0, 69.0)     # 150 × 26
const PLATE_BOTTOM := 37.0              # 14
const PORTRAIT := 501.0                 # 188
const PORTRAIT_SHORT := 400.0           # 150
const PORTRAIT_BOTTOM := 16.0           # 6
const GLOW := Vector2(747.0, 587.0)     # 280 × 220
const GLOW_BOTTOM := -80.0              # -30
const MARK := 69.0                      # 26
const MARK_AT := Vector2(80.0, 27.0)    # 30, 10
const TAG_H := 64.0                     # 24
const TAG_FONT := 32
const TAG_PAD := 21.0
const TAG_GAP := 13.0                   # 5
const NAV := 123.0                      # 46
const NAV_HIT := 8.0                    # 3 (meta 52)
const NAV_MARGIN := 21.0                # 8
const CORNER := 91.0                    # 34
const AMBIENT_CAP := 16                 # J1 A
const NAME_TOP := 32.0                  # 12
const NAME_FONT := 72                   # 27
const NAME_LINE := 78.0
const PILLS_TOP := 21.0                 # 8
const PILL_H := 80.0                    # 30
const PILL_FONT := 35                   # 13
const PILL_ICON := 53.0                 # 20
const PILL_PAD_L := 19.0                # 7
const PILL_PAD_R := 29.0                # 11
const PILL_GAP := 16.0                  # 6
const TIERS_TOP := 37.0                 # 14
const TIER_H := 261.0                   # 98
const TIER_GAP := 21.0                  # 8
const TIER_R := 37                      # 14
const TIER_WELL_H := 144.0              # 54
const TIER_ART := Vector2(149.0, 133.0) # 56 × 50
const NOTE_TOP := 43.0                  # 16
const NOTE_PAD := Vector4(165.0, 35.0, 35.0, 29.0)   # lijevo 62, gore 13, desno 13, dolje 11
const NOTE_FONT := 40                   # 15
const NOTE_LINE := 54.0                 # 1,36
const NOTE_SMALL := 35                  # 13
const PIP := 117.0                      # 44
const STATS_TOP := 32.0                 # 12
const STAT_H := 168.0
const STAT_ICON := 59.0                 # 22
const STAT_FONT := 56                   # 21
const FIND_TOP := 32.0                  # 12
const FIND_ROW := 69.0                  # 26
const FIND_GAP := 21.0                  # 8
const FIND_FONT := 37                   # 14
const CTA_PAD := Vector3(27.0, 32.0, 32.0)           # gore 10, strane 12, dolje 12
const CTA_H := 133.0                    # 50
const CTA_FONT := 37                    # 14
const SILHOUETTE := Color(0.10, 0.10, 0.08, 0.28)
const SHEET_EDGE := Color(0.102, 0.102, 0.078, 0.18)
const INFO_OK_EDGE := Color(0.373, 0.749, 0.604, 0.6)
const WELL_DIM := Color("#E8E5DF")
const TAPE := Color(1.0, 0.835, 0.42, 0.7)
const NOTE_BG := Color("#FFFDF8")
const MINT := Color("#A8E6CF")
const S_TIER := ["Seen", "Kept", "Crystal"]
const S_NOT_YET := "Not yet"
const S_CRUMB := "%s · %d of %d"
const S_FROM_PIP := "— from Pip's notes"
const S_GROWN := "Grown"
const S_STASH := "In stash"
const S_SEEDS := "Seeds"
const S_FOUND := "Found in %s runs and levels"
const S_FOUND_FEST := "Found in festival runs, any season"
const S_MERGE := "Merge seeds in the Arena: T1 → T2 → T3"
const S_WEEK_HINT := "Seed of the week: 1.5× this week"
const S_WEEK_PILL := "Seed of the week"
const S_COLLECT := "Collect %d coins"
const S_COLLECTED := "Crystal reward collected"
const S_GROW := "Grow a ★3 crystal to earn %d coins"
const S_FEST_DONE := "Counts toward festival looks · %d / %d"
const S_FEST_GROW := "Grow it to ★3 for festival looks · %d / %d"
const S_NOT_FOUND := "Not found yet"

## Stranice knjige (UiJournal.book_pages) — redoslijed cvijeća za „3 of 6" i strelice. Školjka ih da.
var pages: Array = []
var frame_style: JournalFrameStyle = JournalFrameStyle.from_key(JournalFrameStyle.KEY_BASE)
## Panel ispod (knjiga / lista): dok je sheet otvoren ne radi (TouchScroller gleda dodir u _input).
var paused_scroller: Node = null
## N-57: školjka kaže je li igrač u Journalu; van njega Back ne zatvara sheet (ide hubu). Prazno = uvijek.
var shell_active: Callable = Callable()

var _type_id: String = ""
var _is_open: bool = false
var _closing: bool = false
var _covered: bool = false
var _prewarming: bool = false
var _tween: Tween
var _step_tween: Tween
var _slide: SheetSlide
var _drag_y: float = 0.0
var _scrim: ColorRect
var _sheet: _Sheet
var _close: _Close
var _scroll: ScrollContainer
var _track: Control
var _body: _Body
var _spare: _Body
var _cta: _Cta
var _mystery: _Mystery
var _drag: _DragCatcher

func _ready() -> void:
	name = "FlowerDetailOverlay"
	z_index = 20
	clip_contents = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build()
	resized.connect(_on_resized)


# --- upiti (testovi, školjka) ---

func is_open() -> bool:
	return _is_open


func is_closing() -> bool:
	return _closing


func is_covering() -> bool:
	return _covered


func type_id() -> String:
	return _type_id


func sheet_node() -> Control:
	return _sheet


func close_button() -> Control:
	return _close


func scrim_node() -> ColorRect:
	return _scrim


func scroll_node() -> ScrollContainer:
	return _scroll


func body() -> Control:
	return _body


func hero() -> Control:
	return _body.hero if _body != null else null


func cta_node() -> Control:
	return _cta


func mystery() -> Control:
	return _mystery


func is_mystery_open() -> bool:
	return _mystery != null and _mystery.is_open()


func is_stepping() -> bool:
	return _step_tween != null and _step_tween.is_valid()


## Tekstovi koji se vide (testovi): ime, rijetkost, sezona, bilješka, Grown (broj), Found, dno.
func texts() -> Dictionary:
	if _body == null:
		return {}
	return {
		"name": _body.display_name, "rarity": UiPalette.rarity_name(_body.rarity), "season": _body.season_name,
		"note": _body.note, "grown": str(_body.stats[0]), "stash": str(_body.stats[1]), "seeds": str(_body.stats[2]),
		"found": _body.find_lines[0] if not _body.find_lines.is_empty() else "",
		"crumb": _sheet.crumb, "cta": _cta.text(),
	}


## Tier velike slike (odabrani) i koliko tierova je silueta (nisu uzgojeni).
func shown_tier() -> int:
	return _body.tier if _body != null else 0


func silhouette_count() -> int:
	return 3 - _body.owned if _body != null else 0


func sheet_height() -> float:
	return _sheet.size.y if _sheet != null else 0.0


func open_y() -> float:
	return INSET_TOP


## Centar portreta u heroju (kanvas) — odatle lete coini nagrade iz detalja.
func burst_origin() -> Vector2:
	var h := hero()
	if h == null:
		return get_global_transform_with_canvas() * (size * 0.5)
	return h.get_global_transform_with_canvas() * Vector2(h.size.x * 0.5, h.size.y - PORTRAIT_BOTTOM - _body.portrait_size() * 0.5)


## Tier za test / tap: veliki cvijet se zamijeni odmah (pop 1 → 1,06 → 1; RM bez popa).
func pick_tier(t: int) -> void:
	if _body != null:
		_body.pick_tier(t)


# --- otvaranje / zatvaranje ---

func open(type_id: String, animated: bool = true) -> void:
	var entry := _entry_for(type_id)
	if entry.is_empty() or str(entry.get("state", "locked")) == "locked":
		return
	_kill_tweens()
	if _mystery.is_open():
		_mystery.close(false)
	_type_id = type_id
	_is_open = true
	_closing = false
	_drag_y = 0.0
	visible = true
	_sheet.visible = true
	_scrim.visible = true
	_hold_page(true)
	_layout_sheet()
	_fill(_body, entry)
	_spare.visible = false
	_body.position = Vector2.ZERO
	_body.visible = true
	_scroll.scroll_vertical = 0
	_sheet.position.y = size.y if animated and not UiMotion.on() and is_inside_tree() else open_y()
	if animated:
		Sfx.play("ui_open")
	if animated and not UiMotion.on() and is_inside_tree():
		_scrim.modulate.a = 0.0
		_slide = SheetSlide.run(_sheet, size.y, open_y(), UiWardrobe.T_OPEN, _scrim, UiWardrobe.T_OPEN * 0.62)
		_slide.finished.connect(_on_slide_done)
	else:
		_scrim.modulate.a = 1.0
		_set_covered(true)


func _on_slide_done() -> void:
	_slide = null
	if _is_open and not _closing:
		_set_covered(true)


func close(animated: bool = true) -> void:
	if not _is_open or _closing:
		return
	_closing = true
	_kill_tweens()
	_set_covered(false)
	if animated:
		Sfx.play("ui_close")
	var travel := maxf(0.0, size.y - _sheet.position.y)
	var u := clampf(travel / maxf(1.0, size.y - open_y()), 0.0, 1.0)
	if not animated or UiMotion.on() or u <= 0.001 or not is_inside_tree():
		_finish_close()
		return
	_tween = create_tween().set_parallel()
	_tween.tween_property(_sheet, "position:y", size.y, UiWardrobe.T_CLOSE * u) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_property(_scrim, "modulate:a", 0.0, UiWardrobe.T_CLOSE * u)
	_tween.chain().tween_callback(_finish_close)


func _finish_close() -> void:
	_kill_tweens()
	_is_open = false
	_closing = false
	_drag_y = 0.0
	# Sheet i zastor se skriju (RM zatvaranje ih ne odveze dolje): „Not found yet" ne smije vidjeti stari sheet.
	_sheet.visible = false
	_scrim.visible = false
	_scrim.modulate.a = 0.0
	_body.release()
	_spare.release()
	if not _mystery.is_open():
		visible = false
		_hold_page(false)


func _kill_tweens() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	if _slide != null:
		SheetSlide.stop_on(_sheet)
		_slide = null
	if _step_tween != null and _step_tween.is_valid():
		_step_tween.kill()
		_end_step()
	_step_tween = null


## Panel ispod ne prima dodir i ne skrola; hub ne swipea (grupa). Vrati se kad nijedan sheet nije otvoren.
func _hold_page(on: bool) -> void:
	if on:
		add_to_group(OPEN_GROUP)
		add_to_group(BLOCK_HUB_SWIPE_GROUP)
	else:
		if is_in_group(OPEN_GROUP):
			remove_from_group(OPEN_GROUP)
		if is_in_group(BLOCK_HUB_SWIPE_GROUP):
			remove_from_group(BLOCK_HUB_SWIPE_GROUP)
	if paused_scroller != null and is_instance_valid(paused_scroller):
		paused_scroller.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


func _set_covered(on: bool) -> void:
	if _covered == on:
		return
	_covered = on
	cover_changed.emit(on)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	var back := event.is_action_pressed("ui_cancel")
	if not back and event is InputEventKey:
		var k := event as InputEventKey
		back = k.pressed and k.keycode == KEY_ESCAPE
	if back and _close_top():
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible and not SettingsScreen.is_open(get_tree()):
		# Q-02 (katalog #421): Back je iskorišten (zatvoren sheet), BackNav ne vodi stranicu huba na Home.
		if _close_top():
			SceneRouter.note_back_handled()


## Gornji sheet: „Not found yet" pa detalj. true = nešto je zatvoreno.
func _close_top() -> bool:
	if shell_active.is_valid() and not bool(shell_active.call()):
		return false
	if _mystery.is_open():
		_mystery.close(true)
		return true
	if _is_open and not _closing:
		close()
		return true
	return false


func _on_resized() -> void:
	if _sheet == null:
		return
	_layout_sheet()
	if _is_open and not _closing and _tween == null and _slide == null and _drag_y <= 0.0:
		_sheet.position.y = open_y()
	_mystery.relayout()


# --- povlačenje sheeta (vrh, ili hero dok je sadržaj na vrhu) ---

func _drag_zone_has(pos: Vector2) -> bool:
	if not _is_open or _closing or is_stepping():
		return false
	var sr := _sheet.get_global_rect()
	if Rect2(sr.position, Vector2(sr.size.x, TOP_H)).has_point(pos):
		return true
	var h := hero()
	return h != null and _scroll.scroll_vertical <= 2 and h.get_global_rect().has_point(pos)


func _drag_begin() -> void:
	_kill_tweens()
	_set_covered(false)
	var ts := _scroll.get_node_or_null("TouchScroller")
	if ts != null:
		ts.call("touch_scroller_yield", _drag)
	_sheet.propagate_call("cancel_press", [], false)


func _drag_to(dy: float) -> void:
	_drag_y = maxf(0.0, dy)
	_sheet.position.y = open_y() + _drag_y


func _release_drag() -> void:
	if _drag_y > float(UiWardrobe.DRAG_CLOSE_PX):
		close()
		return
	_drag_y = 0.0
	if UiMotion.on() or not is_inside_tree():
		_sheet.position.y = open_y()
		_set_covered(true)
		return
	_tween = create_tween()
	_tween.tween_property(_sheet, "position:y", open_y(), UiWardrobe.T_SNAP) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func() -> void:
		_tween = null
		if _is_open and not _closing:
			_set_covered(true))


## Za smoke testove: povlačenje sheeta za `dy` px pa otpuštanje.
func simulate_drag(dy: float) -> void:
	if not _is_open or _closing:
		return
	_drag_begin()
	_drag_to(dy)
	_release_drag()


# --- prethodni / sljedeći cvijet iste sezone ---

func roster() -> Array:
	var sid := SeedCatalog.season_id_for(_type_id)
	for p in pages:
		if str((p as Dictionary).get("sid", "")) == sid:
			return (p as Dictionary).get("entries", [])
	return []


func step(d: int) -> void:
	if not _is_open or _closing or is_stepping() or _drag_y > 0.0:
		return
	var list := roster()
	var i := _index_in(list, _type_id) + d
	if i < 0 or i >= list.size():
		return
	var next := list[i] as Dictionary
	if str(next.get("state", "locked")) == "locked":
		toast_requested.emit(S_NOT_FOUND)
		return
	Sfx.play("ui_swipe")
	_type_id = str(next.get("type_id", ""))
	var old := _body
	_body = _spare
	_spare = old
	_fill(_body, _entry_for(_type_id))
	_scroll.scroll_vertical = 0
	var w := _track.size.x + PAD_X
	_body.visible = true
	_body.position = Vector2(float(d) * w, 0.0)
	_step_tween = create_tween().set_parallel()
	_step_tween.tween_property(old, "position:x", -float(d) * w, UiMotion.dur(0.28)) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_step_tween.tween_property(_body, "position:x", 0.0, UiMotion.dur(0.28)) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_step_tween.chain().tween_callback(_end_step)


func _end_step() -> void:
	_step_tween = null
	if _spare != null:
		_spare.visible = false
		_spare.release()
	if _body != null:
		_body.position = Vector2.ZERO


static func _index_in(list: Array, id: String) -> int:
	for i in list.size():
		if str((list[i] as Dictionary).get("type_id", "")) == id:
			return i
	return -1


# --- nagrada iz detalja ---

## Školjka je upisala nagradu: dno → „✓ Crystal reward collected", veliki cvijet „popne" (RM: ne).
func show_claimed() -> void:
	if _body == null:
		return
	_body.entry["t3_claimable"] = false
	_cta.apply(_body)
	_body.hero.pop_art(1.18)


func _on_cta_collect() -> void:
	if _is_open and not _closing and bool(_body.entry.get("t3_claimable", false)):
		claim_requested.emit(_type_id)


# --- „Not found yet" (mali sheet, spec § 6.6) ---

## Priprema Journala (pravilo 14): sheet s pravim cvijetom za jedno crtanje ispod pokrova huba, da prvi
## tap ne plati glifove novih veličina, heroj i portret (U4-b A/B: prvi otvoren frejm 20–31 ms). Ne otvara:
## bez grupa, zvuka, pauze stranice i cover_changed. Školjka uključi `visible` za taj frejm, pa prewarm_end().
func prewarm_begin(type_id: String) -> bool:
	if _is_open or _mystery.is_open():
		return false
	var entry := _entry_for(type_id)
	if entry.is_empty() or str(entry.get("state", "locked")) == "locked":
		return false
	_prewarming = true
	_layout_sheet()
	_fill(_body, entry)
	_spare.visible = false
	_body.position = Vector2.ZERO
	_body.visible = true
	_scroll.scroll_vertical = 0
	_scrim.modulate.a = 1.0
	_scrim.visible = true
	_sheet.position.y = open_y()
	_sheet.visible = true
	return true


func prewarm_end() -> void:
	if not _prewarming:
		return
	_prewarming = false
	if _is_open:
		return
	_sheet.visible = false
	_scrim.visible = false
	_scrim.modulate.a = 0.0
	_body.release()


func open_mystery(type_id: String, animated: bool = true) -> void:
	if _is_open:
		return
	var entry := _entry_for(type_id)
	if entry.is_empty():
		return
	visible = true
	_hold_page(true)
	_mystery.open(entry, _season_page(SeedCatalog.season_id_for(type_id)), animated)


func _on_mystery_closed() -> void:
	if not _is_open:
		visible = false
		_hold_page(false)


func close_mystery(animated: bool = true) -> void:
	if _mystery.is_open():
		_mystery.close(animated)


# --- podaci ---

func _entry_for(type_id: String) -> Dictionary:
	for p in pages:
		for e in (p as Dictionary).get("entries", []):
			if str((e as Dictionary).get("type_id", "")) == type_id:
				return (e as Dictionary).duplicate()
	for e in GameState.get_collection_journal_entries():
		if str(e.get("type_id", "")) == type_id:
			return e.duplicate()
	return {}


func _season_page(sid: String) -> Dictionary:
	for p in pages:
		if str((p as Dictionary).get("sid", "")) == sid:
			return p as Dictionary
	return {}


func _fill(b: _Body, entry: Dictionary) -> void:
	var sid := SeedCatalog.season_id_for(str(entry.get("type_id", "")))
	var page := _season_page(sid)
	var list: Array = page.get("entries", [])
	var i := _index_in(list, str(entry.get("type_id", "")))
	b.apply(entry, page, _short())
	_sheet.crumb = S_CRUMB % [b.season_name, maxi(1, i + 1), maxi(1, list.size())] if not list.is_empty() else b.season_name
	_sheet.queue_redraw()
	_cta.apply(b)
	b.hero.set_nav(i > 0, i >= 0 and i < list.size() - 1)
	_track.custom_minimum_size = Vector2(0.0, b.custom_minimum_size.y)


func _short() -> bool:
	var vr := get_viewport_rect().size if is_inside_tree() else Vector2(1080.0, 2340.0)
	return vr.y / maxf(1.0, vr.x) < 1.9


# --- gradnja ---

func _build() -> void:
	_scrim = ColorRect.new()
	_scrim.name = "DetailScrim"
	_scrim.color = UiWardrobe.SCRIM
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_scrim.gui_input.connect(_on_scrim_input)
	_scrim.visible = false
	add_child(_scrim)

	_sheet = _Sheet.new()
	_sheet.name = "DetailSheet"
	_sheet.overlay = self
	_sheet.visible = false
	add_child(_sheet)

	_close = _Close.new()
	_close.name = "DetailClose"
	_close.size = Vector2(CLOSE, CLOSE)
	_close.position = Vector2(11.0, (TOP_H - CLOSE) * 0.5)
	_sheet.add_child(_close)
	_close.clicked.connect(func() -> void: close())

	_scroll = ScrollContainer.new()
	_scroll.name = "DetailScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_sheet.add_child(_scroll)
	TouchScroller.attach(_scroll)
	var pad := MarginContainer.new()
	pad.name = "DetailPad"
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", int(PAD_X))
	pad.add_theme_constant_override("margin_right", int(PAD_X))
	pad.add_theme_constant_override("margin_bottom", int(PAD_BOTTOM))
	_scroll.add_child(pad)
	_track = Control.new()
	_track.name = "DetailTrack"
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(_track)
	_body = _Body.new()
	_body.overlay = self
	_body.name = "DetailBody"
	_track.add_child(_body)
	_spare = _Body.new()
	_spare.overlay = self
	_spare.name = "DetailBodySpare"
	_spare.visible = false
	_track.add_child(_spare)
	_track.resized.connect(func() -> void:
		for b: _Body in [_body, _spare]:
			b.set_width(_track.size.x)
		_track.custom_minimum_size = Vector2(0.0, _body.custom_minimum_size.y))

	_cta = _Cta.new()
	_cta.name = "DetailCta"
	_cta.overlay = self
	_sheet.add_child(_cta)

	_mystery = _Mystery.new()
	_mystery.name = "MysterySheet"
	_mystery.overlay = self
	add_child(_mystery)
	_mystery.closed.connect(_on_mystery_closed)

	# Zadnje dijete: _input dobije dodir prije TouchScrollera detalja (obrnut red stabla).
	_drag = _DragCatcher.new()
	_drag.name = "DetailDrag"
	_drag.overlay = self
	add_child(_drag)


func _layout_sheet() -> void:
	# Prije prvog rasporeda: veličina prozora (nikad konstanta visine — visoki telefoni).
	var vr := get_viewport_rect().size if is_inside_tree() else Vector2(1080.0, 2340.0)
	var w := size.x if size.x >= 8.0 else vr.x
	var h := (size.y if size.y >= 8.0 else vr.y) - INSET_TOP
	_sheet.size = Vector2(w - INSET_SIDE * 2.0, h)
	_sheet.position.x = INSET_SIDE
	var cta_h := CTA_PAD.x + CTA_H + CTA_PAD.z
	_scroll.position = Vector2(0.0, TOP_H)
	_scroll.size = Vector2(_sheet.size.x, maxf(0.0, h - TOP_H - cta_h))
	_cta.position = Vector2(0.0, h - cta_h)
	_cta.size = Vector2(_sheet.size.x, cta_h)
	_cta.relayout()


func _on_scrim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_scrim.accept_event()
			if _is_open and not _mystery.is_open():
				close()


# --- pomoćno ---

## Teksture (u pozadini; dok se učitava, hero crta nebo sezone), gradijenti i prelom teksta.
class _Util:
	static var _glow_tex: GradientTexture2D = null
	static var _plate_tex: GradientTexture2D = null


	## Zajednički keš sesije Journala (UiJournal.tex, katalog #365): u pozadini, nikad ne blokira.
	static func tex(path: String) -> Texture2D:
		return UiJournal.tex(path)


	static func tex_pending(path: String) -> bool:
		return UiJournal.tex_pending(path)


	static func glow_texture() -> GradientTexture2D:
		if _glow_tex == null:
			var g := Gradient.new()
			g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
			g.colors = PackedColorArray([Color(1, 1, 1, 0.92), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
			_glow_tex = _radial(g)
		return _glow_tex


	static func plate_texture() -> GradientTexture2D:
		if _plate_tex == null:
			var g := Gradient.new()
			g.set_color(0, Color(0.102, 0.102, 0.078, 0.28))
			g.set_color(1, Color(0.102, 0.102, 0.078, 0.0))
			_plate_tex = _radial(g)
		return _plate_tex


	static func _radial(g: Gradient) -> GradientTexture2D:
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		return t


	static func wrap(text: String, f: Font, px: int, max_w: float) -> PackedStringArray:
		var out := PackedStringArray()
		var line := ""
		for word in text.split(" ", false):
			var cand := word if line.is_empty() else line + " " + word
			if line.is_empty() or UiStage.text_w(f, px, cand) <= max_w:
				line = cand
			else:
				out.append(line)
				line = word
		if not line.is_empty():
			out.append(line)
		return out


	static func box(fill: Color, radius: int, border: int = 0, edge: Color = Color.TRANSPARENT) -> StyleBoxFlat:
		return UiStage.box(fill, radius, border, edge)


# ── Dijelovi ──────────────────────────────────────────────────────────────────

## Papir sheeta (gornji uglovi), ručka i „Country Bloom · 3 of 6". Hvata dodir (ništa ne prolazi do stranice).
class _Sheet extends Control:
	var overlay: Node
	var crumb: String = ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		var fs: JournalFrameStyle = overlay.get("frame_style")
		var sb := UiStage.box(fs.paper, 0, 0)
		sb.corner_radius_top_left = RADIUS
		sb.corner_radius_top_right = RADIUS
		sb.border_width_left = EDGE
		sb.border_width_right = EDGE
		sb.border_width_top = EDGE
		sb.border_color = SHEET_EDGE
		draw_style_box(sb, Rect2(Vector2.ZERO, size + Vector2(0.0, float(RADIUS))))
		var g := Rect2(Vector2((size.x - GRAB.x) * 0.5, GRAB_Y), GRAB)
		draw_style_box(UiStage.box(Color(0.176, 0.204, 0.212, 0.2), int(GRAB.y * 0.5)), g)
		var f := UiStage.font(850, CRUMB_FONT)
		UiStage.draw_text_centered(self, f, CRUMB_FONT, crumb, Rect2(Vector2(CLOSE + 11.0, 0.0), Vector2(size.x - (CLOSE + 11.0) * 2.0, TOP_H)), UiJournal.SUB_INK)


## „⌄" (zatvori): ui_back na pritisak (CloseButton u igri), zatvaranje doda ui_close.
class _Close extends HubPressable:
	var _down: bool = false

	func _init() -> void:
		tap_sfx = "ui_back"

	func _apply_state() -> void:
		if _down != is_pressing():
			_down = is_pressing()
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5 + Vector2(0.0, 4.0 if _down else 0.0)
		var s := 21.0
		draw_polyline(PackedVector2Array([c + Vector2(-s, -s * 0.45), c + Vector2(0.0, s * 0.55), c + Vector2(s, -s * 0.45)]), UiJournal.INK, 7.0, true)


## Jedan cvijet: hero + sadržaj (crta se jednom, `_draw`). Dva tijela listaju (strelice).
class _Body extends Control:
	var overlay: Node
	var entry: Dictionary = {}
	var type_id: String = ""
	var display_name: String = ""
	var rarity: int = 1
	var owned: int = 1
	var tier: int = 1
	var sid: String = ""
	var season_name: String = ""
	var kind: String = ""
	var week: bool = false
	var note: String = ""
	var stats: Array[int] = [0, 0, 0]
	var find_lines: PackedStringArray = []
	var short: bool = false
	var hero: _Hero
	var _tiers: Array[_Tier] = []
	var _name_lines: PackedStringArray = []
	var _note_lines: PackedStringArray = []
	var _pills: Array[Dictionary] = []
	var _y: Dictionary = {}

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		hero = _Hero.new()
		hero.body = self
		hero.name = "DetailHero"
		add_child(hero)
		for t in [1, 2, 3]:
			var z := _Tier.new()
			z.name = "DetailTier%d" % t
			z.body = self
			z.tier = t
			add_child(z)
			z.clicked.connect(func() -> void: pick_tier(t))
			_tiers.append(z)

	func portrait_size() -> float:
		return PORTRAIT_SHORT if short else PORTRAIT

	func apply(p_entry: Dictionary, page: Dictionary, p_short: bool) -> void:
		entry = p_entry
		short = p_short
		type_id = str(entry.get("type_id", ""))
		display_name = str(entry.get("display_name", ""))
		rarity = clampi(int(entry.get("rarity", 1)), 1, 3)
		owned = clampi(UiJournal.filled_tiers(str(entry.get("state", "seen"))), 1, 3)
		tier = owned
		sid = SeedCatalog.season_id_for(type_id)
		var def := SeasonCatalog.get_def(sid)
		season_name = def.display_name if def != null else ""
		kind = str(page.get("kind", def.kind if def != null else ""))
		week = bool(entry.get("week_seed", false))
		note = FlowerNotes.note(type_id)
		var gs := UiJournal.gs()
		stats = [int(gs.call("star3_grown_count", type_id)),
			int((gs.get("garden_crystal_stash") as Dictionary).get(type_id, 0)),
			int((gs.get("seed_bag") as Dictionary).get(type_id, 0))]
		find_lines = PackedStringArray([S_FOUND_FEST if kind == UiJournal.KIND_EVENT else S_FOUND % season_name, S_MERGE])
		if week:
			find_lines.append(S_WEEK_HINT)
		# b24 pregled #11b: T1–T3 unaprijed (tap na tier ne učitava sinhrono).
		for t in [1, 2, 3]:
			FlowerAssets.prefetch([type_id], t)
		hero.apply()
		for z in _tiers:
			z.queue_redraw()
		set_width(size.x)

	func release() -> void:
		hero.release()

	func pick_tier(t: int) -> void:
		if t == tier or t < 1 or t > 3:
			return
		tier = t
		for z in _tiers:
			z.queue_redraw()
		hero.apply_art()
		hero.pop_art(1.06)

	func set_width(w: float) -> void:
		if w < 10.0 or type_id.is_empty():
			return
		size.x = w
		var hh := HERO_H_SHORT if short else HERO_H
		hero.position = Vector2.ZERO
		hero.size = Vector2(w, hh)
		hero.relayout()
		var y := hh + NAME_TOP
		_name_lines = _Util.wrap(display_name, UiStage.font(900, NAME_FONT, 1.08, -0.01), NAME_FONT, w - 6.0)
		if _name_lines.size() > 2:
			_name_lines = _name_lines.slice(0, 2)
		_y["name"] = y
		y += NAME_LINE * float(_name_lines.size()) + PILLS_TOP
		y = _layout_pills(y, w)
		y += TIERS_TOP
		var tw := (w - TIER_GAP * 2.0) / 3.0
		for i in 3:
			_tiers[i].position = Vector2(float(i) * (tw + TIER_GAP), y)
			_tiers[i].size = Vector2(tw, TIER_H)
		y += TIER_H + NOTE_TOP
		var nf := UiStage.font(750, NOTE_FONT)
		_note_lines = _Util.wrap("“%s”" % note, nf, NOTE_FONT, w - NOTE_PAD.x - NOTE_PAD.z) if not note.is_empty() else PackedStringArray()
		_y["note"] = y
		var note_h := NOTE_PAD.y + NOTE_LINE * float(_note_lines.size()) + 13.0 + float(NOTE_SMALL) + NOTE_PAD.w
		_y["note_h"] = maxf(note_h, PIP + 64.0)
		y += float(_y["note_h"]) + STATS_TOP
		_y["stats"] = y
		y += STAT_H + FIND_TOP
		_y["find"] = y
		y += FIND_ROW * float(find_lines.size()) + FIND_GAP * float(find_lines.size() - 1)
		custom_minimum_size = Vector2(0.0, y)
		size.y = y
		queue_redraw()

	func _layout_pills(y: float, w: float) -> float:
		_pills.clear()
		var f := UiStage.font(900, PILL_FONT)
		var specs: Array[Dictionary] = [
			{"text": UiPalette.rarity_name(rarity), "kind": "rarity"},
			{"text": season_name, "kind": "season"},
		]
		if week:
			specs.append({"text": S_WEEK_PILL, "kind": "week"})
		var x := 0.0
		for s in specs:
			var icon: bool = s["kind"] != "week"
			var pw := (PILL_PAD_L + PILL_ICON + 13.0 if icon else PILL_PAD_R) + UiStage.text_w(f, PILL_FONT, str(s["text"])) + PILL_PAD_R
			if x > 0.0 and x + pw > w:
				x = 0.0
				y += PILL_H + PILL_GAP
			s["rect"] = Rect2(Vector2(x, y), Vector2(pw, PILL_H))
			_pills.append(s)
			x += pw + PILL_GAP
		return y + PILL_H

	func _draw() -> void:
		if type_id.is_empty():
			return
		var ink := UiJournal.INK
		var fs: JournalFrameStyle = overlay.get("frame_style")
		# ime
		var nf := UiStage.font(900, NAME_FONT, 1.08, -0.01)
		var y := float(_y.get("name", 0.0))
		for line in _name_lines:
			draw_string(nf, Vector2(2.0, UiStage.baseline(nf, NAME_FONT, y)), line, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_FONT, ink)
			y += NAME_LINE
		# pilule
		var pf := UiStage.font(900, PILL_FONT)
		for p in _pills:
			var r: Rect2 = p["rect"]
			var k := str(p["kind"])
			var fill := Color("#FBF3E6")
			var edge := Color(0.176, 0.204, 0.212, 0.18)
			if k == "rarity":
				fill = UiPalette.rarity_bg_color(rarity).lerp(Color.WHITE, 0.25)
				edge = UiPalette.rarity_edge_color(rarity)
			elif k == "week":
				fill = MINT
				edge = UiJournal.MINT_DEEP
			draw_style_box(UiStage.box(fill, int(PILL_H * 0.5), EDGE, edge), r)
			var tx := r.position.x + PILL_PAD_R
			if k != "week":
				var ic := Rect2(Vector2(r.position.x + PILL_PAD_L, r.position.y + (PILL_H - PILL_ICON) * 0.5), Vector2(PILL_ICON, PILL_ICON))
				if k == "rarity":
					UiPalette.draw_rarity_mark(self, ic.get_center(), rarity, PILL_ICON * 0.8)
				else:
					var em := UiJournal.tex_for_draw(self, ART + "headers/%s/emblem.png" % sid)
					if em != null:
						draw_texture_rect(em, ic, false)
				tx = ic.end.x + 13.0
			draw_string(pf, Vector2(tx, UiStage.baseline(pf, PILL_FONT, r.position.y + (PILL_H - pf.get_height(PILL_FONT)) * 0.5)), str(p["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, PILL_FONT, ink)
		# Pipova bilješka
		var ny := float(_y.get("note", 0.0))
		var nh := float(_y.get("note_h", 0.0))
		var nr := Rect2(Vector2(0.0, ny), Vector2(size.x, nh))
		draw_style_box(UiStage.box(Color(0.102, 0.102, 0.078, 0.08), 37), Rect2(nr.position + Vector2(0.0, 8.0), nr.size))
		draw_style_box(UiStage.box(NOTE_BG, 37, EDGE, Color(0.176, 0.204, 0.212, 0.12)), nr)
		draw_set_transform(nr.position + Vector2(43.0 + 75.0, -24.0 + 24.0), deg_to_rad(-6.0))
		draw_style_box(UiStage.box(TAPE, 8), Rect2(Vector2(-75.0, -24.0), Vector2(149.0, 48.0)))
		draw_set_transform(Vector2.ZERO)
		var pip := UiPip.hud_texture(UiPip.equipped_skin_key())
		if pip != null:
			draw_texture_rect(pip, Rect2(nr.position + Vector2(27.0, 32.0), Vector2(PIP, PIP)), false)
		var qf := UiStage.font(750, NOTE_FONT)
		var ly := ny + NOTE_PAD.y
		for line in _note_lines:
			draw_string(qf, Vector2(NOTE_PAD.x, UiStage.baseline(qf, NOTE_FONT, ly + (NOTE_LINE - qf.get_height(NOTE_FONT)) * 0.5)), line, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE_FONT, ink)
			ly += NOTE_LINE
		var sf := UiStage.font(800, NOTE_SMALL)
		draw_string(sf, Vector2(NOTE_PAD.x, UiStage.baseline(sf, NOTE_SMALL, ly + 13.0)), S_FROM_PIP, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE_SMALL, UiJournal.SUB_INK)
		# brojke
		var sy := float(_y.get("stats", 0.0))
		var sw := (size.x - TIER_GAP * 2.0) / 3.0
		var labels := [S_GROWN, S_STASH, S_SEEDS]
		var icons := ["icon_flower", "icon_flower", "icon_seed"]
		var bf := UiStage.font(900, STAT_FONT, 1.1)
		var lf := UiStage.font(750, 35)
		for i in 3:
			var r := Rect2(Vector2(float(i) * (sw + TIER_GAP), sy), Vector2(sw, STAT_H))
			draw_style_box(UiStage.box(fs.well, 37), r)
			var num := str(stats[i])
			var nw := UiStage.text_w(bf, STAT_FONT, num)
			var row_w := STAT_ICON + 11.0 + nw
			var x0 := r.get_center().x - row_w * 0.5
			var icon := UiAssets.get_chrome_icon(icons[i])
			if icon != null:
				draw_texture_rect(icon, Rect2(Vector2(x0, r.position.y + 21.0 + (62.0 - STAT_ICON) * 0.5), Vector2(STAT_ICON, STAT_ICON)), false)
			draw_string(bf, Vector2(x0 + STAT_ICON + 11.0, UiStage.baseline(bf, STAT_FONT, r.position.y + 21.0)), num, HORIZONTAL_ALIGNMENT_LEFT, -1, STAT_FONT, ink)
			UiStage.draw_text_centered(self, lf, 35, labels[i], Rect2(Vector2(r.position.x, r.position.y + 21.0 + 62.0 + 8.0), Vector2(r.size.x, 40.0)), UiJournal.SUB_INK)
		# gdje se nalazi
		var fy := float(_y.get("find", 0.0))
		var ff := UiStage.font(800, FIND_FONT)
		var find_icons := ["icon_seed", "tab_arena", "icon_special"]
		for i in find_lines.size():
			var row := Rect2(Vector2(0.0, fy + float(i) * (FIND_ROW + FIND_GAP)), Vector2(size.x, FIND_ROW))
			var ib := Rect2(row.position, Vector2(FIND_ROW, FIND_ROW))
			draw_style_box(UiStage.box(fs.well, 24), ib)
			var ic := UiAssets.get_chrome_icon(find_icons[mini(i, 2)])
			if ic != null:
				draw_texture_rect(ic, ib.grow(-8.0), false)
			draw_string(ff, Vector2(ib.end.x + 27.0, UiStage.baseline(ff, FIND_FONT, row.position.y + (FIND_ROW - ff.get_height(FIND_FONT)) * 0.5)), find_lines[i], HORIZONTAL_ALIGNMENT_LEFT, size.x - ib.end.x - 27.0, FIND_FONT, ink)


## Hero: scena (1 sloj), sjaj, čestice, okvir po rijetkosti, veliki cvijet, znak, bedževi, strelice.
class _Hero extends Control:
	var body: _Body
	var _scene_path: String = ""
	var _ambient: SeasonAmbient
	var _portrait: TextureRect
	var _art: TextureRect
	var _mark: RarityMark
	var _over: _HeroOver
	var _prev: _Nav
	var _next: _Nav
	var _art_tween: Tween
	## U4-c: scena heroja još stiže (UiJournal.tex) / koje slike tiera (bit 1–3) se još učitavaju u pozadini.
	var _scene_wait: bool = false
	var _art_wait: int = 0
	## N-55: portret rijetkosti još stiže (UiJournal.tex); _process ga pita dok ne stigne.
	var _portrait_path: String = ""
	var _portrait_wait: bool = false
	## Scena koju je hero zadnji put nacrtao (null = samo nebo); testovi (N-55).
	var drawn_scene: Texture2D = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		_ambient = SeasonAmbient.new()
		_ambient.name = "DetailAmbient"
		_ambient.follow_reduce_motion = true
		_ambient.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_ambient)
		_portrait = TextureRect.new()
		_portrait.name = "Portrait"
		_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_portrait.modulate.a = 0.92
		add_child(_portrait)
		_art = TextureRect.new()
		_art.name = "DetailArt"
		_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		add_child(_art)
		_mark = RarityMark.new()
		_mark.mark_size = MARK
		add_child(_mark)
		_over = _HeroOver.new()
		_over.hero = self
		add_child(_over)
		_prev = _Nav.new()
		_prev.name = "NavPrev"
		_prev.dir = -1
		add_child(_prev)
		_next = _Nav.new()
		_next.name = "NavNext"
		_next.dir = 1
		add_child(_next)

	func _ready() -> void:
		var ov: Node = body.overlay
		_prev.clicked.connect(func() -> void: ov.call("step", -1))
		_next.clicked.connect(func() -> void: ov.call("step", 1))

	func apply() -> void:
		var sid := body.sid
		if body.kind == UiJournal.KIND_EVENT:
			_scene_path = UiJournal.event_asset("journal_header")
		else:
			_scene_path = ART + "hero/%s.png" % sid
		_scene_wait = _Util.tex(_scene_path) == null and _Util.tex_pending(_scene_path)
		_portrait_path = ART + "flower/portrait_%s.png" % RARITY_KEYS[body.rarity - 1]
		_portrait.texture = _Util.tex(_portrait_path)
		_portrait_wait = _portrait.texture == null and _Util.tex_pending(_portrait_path)
		_ambient.set_season(sid if UiSeasons.has_kit(sid) else "", AMBIENT_CAP)
		_ambient.visible = true
		_mark.rarity = body.rarity
		apply_art()
		set_process(_scene_wait or _portrait_wait or _art_wait != 0)
		_over.queue_redraw()
		queue_redraw()

	func release() -> void:
		_ambient.visible = false
		_scene_wait = false
		_portrait_wait = false
		_art_wait = 0
		set_process(false)

	## U4-c: tap ne čeka sliku. Dok slika tiera stiže u pozadini, veliki cvijet je T3 iz keša (hub ga učita za
	## svaki roster); kad stigne, _process je zamijeni u tom frejmu (i bunare T1–T3), bez praznog frejma.
	func apply_art() -> void:
		var has := body.owned >= body.tier
		_art.texture = art_texture(body.type_id, body.tier)
		_art.self_modulate = Color.WHITE if has else SILHOUETTE
		_art_wait = art_loading(body.type_id)
		if _art_wait != 0:
			set_process(true)

	static func art_texture(type_id: String, tier: int) -> Texture2D:
		var t := FlowerAssets.peek_texture(type_id, tier)
		if t == null and tier != 3:
			t = FlowerAssets.peek_texture(type_id, 3)
		return t

	static func art_loading(type_id: String) -> int:
		var m := 0
		for tier in [1, 2, 3]:
			if FlowerAssets.is_loading(type_id, tier):
				m |= 1 << tier
		return m

	## Neka slika tiera još stiže (testovi, bench).
	func is_art_waiting() -> bool:
		return _art_wait != 0

	func set_nav(prev_on: bool, next_on: bool) -> void:
		_prev.set_enabled(prev_on)
		_next.set_enabled(next_on)

	func pop_art(peak: float) -> void:
		if _art_tween != null and _art_tween.is_valid():
			_art_tween.kill()
		_art.scale = Vector2.ONE
		if UiMotion.on() or not is_inside_tree():
			return
		_art.pivot_offset = _art.size * 0.5
		_art_tween = create_tween()
		var up := 0.088 if peak < 1.1 else 0.12
		var down := 0.132 if peak < 1.1 else 0.2
		_art_tween.tween_property(_art, "scale", Vector2.ONE * UiMotion.peak(peak), up).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_art_tween.tween_property(_art, "scale", Vector2.ONE, down).set_trans(UiMotion.trans(Tween.TRANS_BACK)).set_ease(Tween.EASE_OUT)

	func relayout() -> void:
		_ambient.position = Vector2.ZERO
		_ambient.size = size
		var ps := body.portrait_size()
		_portrait.size = Vector2(ps, ps)
		_portrait.position = Vector2((size.x - ps) * 0.5, size.y - PORTRAIT_BOTTOM - ps)
		var ah := ART_H_SHORT if body.short else ART_H
		_art.size = Vector2(ART_W, ah)
		_art.position = Vector2((size.x - ART_W) * 0.5, size.y - ART_BOTTOM - ah)
		_art.pivot_offset = _art.size * 0.5
		_mark.size = Vector2(MARK, MARK)
		_mark.position = MARK_AT
		_over.position = Vector2.ZERO
		_over.size = size
		for n: _Nav in [_prev, _next]:
			n.size = Vector2(NAV, NAV)
		_prev.position = Vector2(NAV_MARGIN, (size.y - NAV) * 0.5)
		_next.position = Vector2(size.x - NAV_MARGIN - NAV, (size.y - NAV) * 0.5)
		queue_redraw()

	func _process(_delta: float) -> void:
		# N-55: tex_pending ostaje true dok neko ne pozove tex() (tek on pita status threada i preuzme
		# sliku), pa se pita svaki frejm. tex() nikad ne čeka.
		if _scene_wait and (_Util.tex(_scene_path) != null or not _Util.tex_pending(_scene_path)):
			_scene_wait = false
			queue_redraw()
		if _portrait_wait:
			var pt := _Util.tex(_portrait_path)
			if pt != null or not _Util.tex_pending(_portrait_path):
				_portrait_wait = false
				_portrait.texture = pt
		if _art_wait != 0:
			var m := art_loading(body.type_id)
			if m != _art_wait:
				apply_art()
				for z in body._tiers:
					z.queue_redraw()
		if not _scene_wait and not _portrait_wait and _art_wait == 0:
			set_process(false)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var t: Texture2D = _Util.tex(_scene_path)
		drawn_scene = t
		# Nebo samo dok se scena učitava: hero/{sezona}.png je neprozirna i pokrije cijeli hero (cover).
		# Festivalsko zaglavlje može imati providne dijelove, pa ispod njega nebo ostaje.
		if t == null or body.kind == UiJournal.KIND_EVENT:
			draw_rect(r, UiJournal.scene_sky(body.sid))
		if t != null:
			# object-fit: cover, object-position 50 % 58 %
			var ts := Vector2(t.get_size())
			var k := maxf(size.x / ts.x, size.y / ts.y)
			var src := size / k
			var off := Vector2((ts.x - src.x) * 0.5, (ts.y - src.y) * 0.58)
			draw_texture_rect_region(t, r, Rect2(off, src))
		var dark := bool(UiJournal.season_look(body.sid).get("dark", false))
		var glow := Rect2(Vector2((size.x - GLOW.x) * 0.5, size.y - GLOW.y - GLOW_BOTTOM), GLOW)
		draw_texture_rect(_Util.glow_texture(), glow, false, Color(1.0, 0.95, 0.75, 0.6) if dark else Color(1.0, 0.973, 0.941, 1.0))
		var plate := Rect2(Vector2((size.x - PLATE.x) * 0.5, size.y - PLATE_BOTTOM - PLATE.y), PLATE)
		draw_texture_rect(_Util.plate_texture(), plate, false)


## Bedževi NEW / Week, foto-uglovi okvira, maska zaobljenih uglova (papir) i ivica heroja.
class _HeroOver extends Control:
	var hero: _Hero
	## Foto-ugao zadnjeg crtanja (null = još stiže); testovi (N-55).
	var drawn_corner: Texture2D = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var b := hero.body
		var ov: Node = b.overlay
		var fs: JournalFrameStyle = ov.get("frame_style")
		var x := size.x - MARK_AT.x
		var f := UiStage.font(900, TAG_FONT, 1.0, 0.04)
		var tags: Array = []
		if bool(b.entry.get("is_new", false)):
			tags.append([JournalFlowerCard.S_NEW, JournalFlowerCard.TAG_NEW])
		if b.week:
			tags.append([JournalFlowerCard.S_WEEK, JournalFlowerCard.TAG_WEEK])
		tags.reverse()
		for tg in tags:
			var w := UiStage.text_w(f, TAG_FONT, str(tg[0])) + TAG_PAD * 2.0
			x -= w
			var r := Rect2(Vector2(x, MARK_AT.y), Vector2(w, TAG_H))
			draw_style_box(UiStage.box(tg[1] as Color, int(TAG_H * 0.5), 5, UiJournal.INK), r)
			UiStage.draw_text_centered(self, f, TAG_FONT, str(tg[0]), r, UiJournal.INK)
			x -= TAG_GAP
		# N-55: dok ugao stiže, tex_for_draw zakaže ponovno crtanje (inače ostaje bez uglova do ‹ ›).
		var corner: Texture2D = UiJournal.tex_for_draw(self, ART + "flower/photo_corner_%s.png" % fs.art_key())
		drawn_corner = corner
		if corner != null:
			var c := Vector2(CORNER, CORNER)
			draw_texture_rect(corner, Rect2(Vector2.ZERO, c), false)
			draw_texture_rect(corner, Rect2(Vector2(size.x, 0.0), Vector2(-CORNER, CORNER)), false)
			draw_texture_rect(corner, Rect2(Vector2(0.0, size.y), Vector2(CORNER, -CORNER)), false)
			draw_texture_rect(corner, Rect2(size, -c), false)
		# Maska: papir izvan zaobljenog pravougaonika (unutrašnji radijus = HERO_R), pa ivica.
		var m := 22
		var mask := StyleBoxFlat.new()
		mask.bg_color = Color.TRANSPARENT
		mask.draw_center = false
		mask.set_border_width_all(m)
		mask.border_color = fs.paper
		mask.set_corner_radius_all(HERO_R + m)
		mask.set_expand_margin_all(float(m))
		mask.anti_aliasing = true
		mask.corner_detail = 16
		draw_style_box(mask, Rect2(Vector2.ZERO, size))
		var edge := UiStage.box(Color.TRANSPARENT, HERO_R, HERO_EDGE, SHEET_EDGE)
		edge.draw_center = false
		draw_style_box(edge, Rect2(Vector2.ZERO, size))


## Strelica ‹ › (46 CSS, meta 52): lice 4 px dolje dok je prst na njoj; prvi / zadnji cvijet blijedo.
class _Nav extends HubPressable:
	var dir: int = 1
	var _down: bool = false

	func _init() -> void:
		tap_sfx = ""
		action_on_release = true

	func set_enabled(on: bool) -> void:
		disabled = not on
		modulate.a = 1.0 if on else 0.35
		queue_redraw()

	func _has_point(p: Vector2) -> bool:
		return Rect2(Vector2(-NAV_HIT, -NAV_HIT), size + Vector2(NAV_HIT, NAV_HIT) * 2.0).has_point(p)

	func _apply_state() -> void:
		if _down != is_pressing():
			_down = is_pressing()
			queue_redraw()

	func _draw() -> void:
		var dy := 4.0 if _down else 0.0
		var c := size * 0.5
		var rad := size.x * 0.5
		if not _down:
			draw_circle(c + Vector2(0.0, 8.0), rad, Color(0.102, 0.102, 0.078, 0.18), true, -1.0, true)
		draw_circle(c + Vector2(0.0, dy), rad, Color(1.0, 0.973, 0.941, 0.88), true, -1.0, true)
		draw_arc(c + Vector2(0.0, dy), rad - 2.5, 0.0, TAU, 40, Color(0.176, 0.204, 0.212, 0.22), 5.0, true)
		var s := 15.0
		var p := c + Vector2(float(dir) * 4.0, dy)
		draw_polyline(PackedVector2Array([p + Vector2(-float(dir) * s * 0.55, -s), p + Vector2(float(dir) * s * 0.45, 0.0), p + Vector2(-float(dir) * s * 0.55, s)]), UiJournal.INK, 7.0, true)


## T1 / T2 / T3: uzgojen = cvijet, nije = silueta i „Not yet"; odabrani ima ivicu i strelicu.
## Tap: ui_tap (na puštanje — u skrol listi detalja), skala 0,97 dok je prst dolje.
class _Tier extends HubPressable:
	var body: _Body
	var tier: int = 1

	func _init() -> void:
		action_on_release = true

	func _apply_state() -> void:
		UiMotion.press(self, is_pressing())

	func _draw() -> void:
		if body == null or body.type_id.is_empty():
			return
		var fs: JournalFrameStyle = body.overlay.get("frame_style")
		var has := body.owned >= tier
		var sel := body.tier == tier
		var r := Rect2(Vector2.ZERO, size)
		if sel:
			draw_style_box(UiStage.box(Color(0.102, 0.102, 0.078, 0.3), TIER_R), Rect2(Vector2(0.0, 8.0), size))
			var c := Vector2(size.x * 0.5, 0.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-19.0, 0.0), c + Vector2(0.0, -21.0), c + Vector2(19.0, 0.0)]), UiJournal.INK)
		draw_style_box(UiStage.box(Color.WHITE if sel else Color("#FBF3E6"), TIER_R, 7, UiJournal.INK if sel else Color(0.176, 0.204, 0.212, 0.14)), r)
		var well := Rect2(Vector2(13.0, 13.0), Vector2(size.x - 26.0, TIER_WELL_H))
		draw_style_box(UiStage.box(fs.well, 27), well)
		var t := _Hero.art_texture(body.type_id, tier)  # U4-c: bez čekanja (T3 dok tier stiže)
		if t != null:
			var ts := Vector2(t.get_size())
			var k := minf(TIER_ART.x / ts.x, TIER_ART.y / ts.y)
			var ds := ts * k
			draw_texture_rect(t, Rect2(Vector2(well.get_center().x - ds.x * 0.5, well.end.y - 8.0 - ds.y), ds), false, Color.WHITE if has else SILHOUETTE)
		var lf := UiStage.font(900, 37, 1.1)
		var sf := UiStage.font(750, 35, 1.1)
		var ink := UiJournal.INK if has else UiJournal.SOFT_INK
		var label := "T%d%s" % [tier, " ✦" if tier == 3 else ""]
		UiStage.draw_text_centered(self, lf, 37, label, Rect2(Vector2(0.0, well.end.y + 8.0), Vector2(size.x, 41.0)), ink)
		UiStage.draw_text_centered(self, sf, 35, S_TIER[tier - 1] if has else S_NOT_YET, Rect2(Vector2(0.0, well.end.y + 49.0), Vector2(size.x, 39.0)), UiJournal.SUB_INK if has else UiJournal.SOFT_INK)


## Dno (stoji): Collect N coins · ✓ Crystal reward collected · Grow a ★3… · festival.
class _Cta extends Control:
	var overlay: Node
	var _btn: JournalButton
	var _info: String = ""
	var _ok: bool = false
	var _icon: Texture2D = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _ready() -> void:
		_btn = JournalButton.make(JournalButton.KIND_GOLD, "", UiAssets.get_chrome_icon("icon_coin"), CTA_H, CTA_FONT)
		_btn.name = "CollectButton"
		_btn.tap_sfx = ""
		_btn.fixed_width = true
		_btn.visible = false
		add_child(_btn)
		_btn.clicked.connect(func() -> void: overlay.call("_on_cta_collect"))
		relayout()

	func button() -> JournalButton:
		return _btn

	func text() -> String:
		if _btn != null and _btn.visible:
			return _btn.text
		return ("✓ " if _ok else "") + _info

	func apply(b: _Body) -> void:
		if _btn == null:
			return
		var coins := int(b.entry.get("t3_reward", 0))
		if coins <= 0:
			coins = int(UiJournal.gs().call("journal_t3_reward", b.type_id))
		_btn.visible = false
		_ok = false
		_icon = null
		if b.kind == UiJournal.KIND_EVENT:
			var grown := 0
			var list: Array = overlay.call("roster")
			for e in list:
				if UiJournal.filled_tiers(str((e as Dictionary).get("state", ""))) >= 3:
					grown += 1
			_info = (S_FEST_DONE if b.owned >= 3 else S_FEST_GROW) % [grown, maxi(list.size(), 6)]
		elif bool(b.entry.get("t3_claimable", false)):
			_btn.text = S_COLLECT % coins
			_btn.visible = true
			_info = ""
		elif b.owned >= 3:
			_ok = true
			_info = S_COLLECTED
		else:
			_icon = UiAssets.get_chrome_icon("icon_coin")
			_info = S_GROW % coins
		relayout()
		queue_redraw()

	func relayout() -> void:
		if _btn == null:
			return
		_btn.size = Vector2(size.x - CTA_PAD.y * 2.0, CTA_H)
		_btn.position = Vector2(CTA_PAD.y, CTA_PAD.x)

	func _draw() -> void:
		var fs: JournalFrameStyle = overlay.get("frame_style")
		draw_rect(Rect2(Vector2.ZERO, size), fs.paper)
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 5.0)), Color(0.176, 0.204, 0.212, 0.08))
		if _btn != null and _btn.visible:
			return
		var r := Rect2(Vector2(CTA_PAD.y, CTA_PAD.x), Vector2(size.x - CTA_PAD.y * 2.0, CTA_H))
		if _ok:
			draw_style_box(UiStage.box(UiJournal.MINT_SOFT, 37, 5, INFO_OK_EDGE), r)
		else:
			draw_style_box(UiStage.box(fs.well, 37), r)
		var f := UiStage.font(850, CTA_FONT)
		var tw := UiStage.text_w(f, CTA_FONT, _info)
		var lead := 59.0 + 21.0 if (_ok or _icon != null) else 0.0
		var x := r.get_center().x - (lead + tw) * 0.5
		if _icon != null:
			draw_texture_rect(_icon, Rect2(Vector2(x, r.get_center().y - 29.5), Vector2(59.0, 59.0)), false)
		elif _ok:
			var c := Vector2(x + 29.5, r.get_center().y)
			draw_polyline(PackedVector2Array([c + Vector2(-17.0, 0.0), c + Vector2(-5.0, 12.0), c + Vector2(18.0, -13.0)]), UiJournal.OK_INK, 8.0, true)
		draw_string(f, Vector2(x + lead, UiStage.baseline(f, CTA_FONT, r.position.y + (CTA_H - f.get_height(CTA_FONT)) * 0.5)), _info, HORIZONTAL_ALIGNMENT_LEFT, -1, CTA_FONT, UiJournal.OK_INK if _ok else UiJournal.SUB_INK)


## „Not found yet": velika silueta, „???", uputa, „Got it" (sheet odozdo 0,32 s; zastor 0,22; RM odmah).
class _Mystery extends Control:
	signal closed
	var overlay: Node
	var _veil: ColorRect
	var _card: _MysteryCard
	var _btn: JournalButton
	var _open: bool = false
	var _tw: Tween

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		visible = false
		_veil = ColorRect.new()
		_veil.color = UiWardrobe.SCRIM
		_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_veil.mouse_filter = Control.MOUSE_FILTER_STOP
		_veil.gui_input.connect(_on_veil)
		add_child(_veil)
		_card = _MysteryCard.new()
		_card.name = "MysteryCard"
		add_child(_card)

	func _ready() -> void:
		_card.overlay = overlay
		_btn = JournalButton.make(JournalButton.KIND_PEACH, "Got it", null, CTA_H, CTA_FONT)
		_btn.name = "GotIt"
		_btn.fixed_width = true
		_card.add_child(_btn)
		_btn.clicked.connect(func() -> void: close(true))

	func is_open() -> bool:
		return _open

	func card() -> Control:
		return _card

	func got_it() -> Control:
		return _btn

	func open(entry: Dictionary, page: Dictionary, animated: bool) -> void:
		_kill()
		_open = true
		visible = true
		_card.apply(entry, page)
		relayout()
		var h := _card.size.y
		if animated:
			Sfx.play("ui_open")
		if animated and not UiMotion.on() and is_inside_tree():
			_veil.modulate.a = 0.0
			_card.position.y = size.y
			_tw = create_tween().set_parallel()
			_tw.tween_property(_veil, "modulate:a", 1.0, UiMotion.SHEET_SCRIM_BOOSTS_SEC)
			_tw.tween_property(_card, "position:y", size.y - h, UiMotion.SHEET_IN_SEC).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			_veil.modulate.a = 1.0
			_card.position.y = size.y - h

	func close(animated: bool) -> void:
		if not _open:
			return
		_open = false
		_kill()
		if animated:
			Sfx.play("ui_close")
		if not animated or UiMotion.on() or not is_inside_tree():
			_done()
			return
		_tw = create_tween().set_parallel()
		_tw.tween_property(_veil, "modulate:a", 0.0, UiMotion.SHEET_OUT_SEC)
		_tw.tween_property(_card, "position:y", size.y, UiMotion.SHEET_OUT_SEC).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_tw.chain().tween_callback(_done)

	func _done() -> void:
		_tw = null
		visible = false
		closed.emit()

	func _kill() -> void:
		if _tw != null and _tw.is_valid():
			_tw.kill()
		_tw = null

	func relayout() -> void:
		if _btn == null or size.x < 10.0:
			return
		_card.size.x = size.x - INSET_SIDE * 2.0
		_card.position.x = INSET_SIDE
		_card.relayout()
		_btn.size = Vector2(_card.size.x - 48.0 * 2.0, CTA_H)
		_btn.position = Vector2(48.0, _card.size.y - 43.0 - CTA_H)
		if _open and (_tw == null or not _tw.is_valid()):
			_card.position.y = size.y - _card.size.y

	func _on_veil(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_veil.accept_event()
				close(true)


class _MysteryCard extends Control:
	var overlay: Node
	var _id: String = ""
	var _hint: String = ""
	var _hint_lines: PackedStringArray = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func apply(entry: Dictionary, page: Dictionary) -> void:
		_id = str(entry.get("type_id", ""))
		var sid := SeedCatalog.season_id_for(_id)
		var def := SeasonCatalog.get_def(sid)
		var sname := def.display_name if def != null else ""
		_hint = "Keep playing %s runs to discover this bloom." % sname
		if str(page.get("status", "")) == "theme":
			_hint = "Part of the %s theme pack." % sname
		elif not bool(page.get("playable", true)):
			_hint = "Unlock %s to discover this bloom." % sname
		FlowerAssets.prefetch([_id], 3)

	func hint() -> String:
		return _hint

	func relayout() -> void:
		var f := UiStage.font(750, 37, 1.38)
		_hint_lines = _Util.wrap(hint(), f, 37, size.x - 96.0 - 32.0)
		var h := 43.0 + 11.0 + 320.0 + 27.0 + 64.0 + 5.0 + 40.0 + 21.0 + 51.0 * float(_hint_lines.size()) + 37.0 + CTA_H + 43.0
		size.y = h
		queue_redraw()

	func _draw() -> void:
		var fs: JournalFrameStyle = overlay.get("frame_style")
		var sb := UiStage.box(fs.paper, 0, 0)
		sb.corner_radius_top_left = RADIUS
		sb.corner_radius_top_right = RADIUS
		sb.border_width_left = EDGE
		sb.border_width_right = EDGE
		sb.border_width_top = EDGE
		sb.border_color = SHEET_EDGE
		draw_style_box(sb, Rect2(Vector2.ZERO, size + Vector2(0.0, float(RADIUS))))
		var well := Rect2(Vector2((size.x - 400.0) * 0.5, 54.0), Vector2(400.0, 320.0))
		draw_style_box(UiStage.box(WELL_DIM, 43), well)
		var t := FlowerAssets.get_texture(_id, 3)
		if t != null:
			var ts := Vector2(t.get_size())
			var k := minf(320.0 / ts.x, 283.0 / ts.y)
			var ds := ts * k
			draw_texture_rect(t, Rect2(Vector2(well.get_center().x - ds.x * 0.5, well.end.y - 16.0 - ds.y), ds), false, Color(0.10, 0.10, 0.08, 0.22))
		var y := well.end.y + 27.0
		UiStage.draw_text_centered(self, UiStage.font(900, 64), 64, "???", Rect2(Vector2(0.0, y), Vector2(size.x, 64.0)), UiJournal.INK)
		y += 64.0 + 5.0
		UiStage.draw_text_centered(self, UiStage.font(850, 40), 40, S_NOT_FOUND, Rect2(Vector2(0.0, y), Vector2(size.x, 40.0)), UiJournal.INK)
		y += 40.0 + 21.0
		var f := UiStage.font(750, 37, 1.38)
		for line in _hint_lines:
			UiStage.draw_text_centered(self, f, 37, line, Rect2(Vector2(0.0, y), Vector2(size.x, 51.0)), UiJournal.SUB_INK)
			y += 51.0


## Povlačenje sheeta prstom: zadnje dijete overlaya, pa vidi dodir prije TouchScrollera detalja.
## Gesta koja krene na vrhu (ili na heroju dok je sadržaj na vrhu) i ide dolje je povlačenje sheeta;
## ostalo ide skrolu. Emulirani miš (telefon) se ne gleda — gesta ide kroz touch.
class _DragCatcher extends Node:
	var overlay: Node
	var _cand: bool = false
	var _on: bool = false
	var _touch: bool = false
	var _start: Vector2 = Vector2.ZERO

	func _input(event: InputEvent) -> void:
		if overlay == null or not overlay.call("is_open"):
			_cand = false
			_on = false
			return
		if event is InputEventScreenTouch:
			var t := event as InputEventScreenTouch
			if t.index != 0:
				return
			if t.pressed:
				_press(t.position, true)
			else:
				_release()
		elif event is InputEventScreenDrag:
			var d := event as InputEventScreenDrag
			if d.index == 0 and _touch:
				_move(d.position)
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.device == InputEvent.DEVICE_ID_EMULATION or mb.button_index != MOUSE_BUTTON_LEFT:
				return
			if mb.pressed:
				_press(mb.position, false)
			else:
				_release()
		elif event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			if mm.device == InputEvent.DEVICE_ID_EMULATION or _touch:
				return
			if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
				_move(mm.position)

	func _press(pos: Vector2, touch: bool) -> void:
		_on = false
		_touch = touch
		_cand = bool(overlay.call("_drag_zone_has", pos))
		_start = pos

	func _move(pos: Vector2) -> void:
		if not _cand:
			return
		var d := pos - _start
		if not _on:
			if d.y <= DRAG_SCROLL.TAP_SLOP:
				if d.y < -DRAG_SCROLL.TAP_SLOP or absf(d.x) > DRAG_SCROLL.TAP_SLOP * 2.0:
					_cand = false
				return
			if d.y < absf(d.x) * 1.2:
				_cand = false
				return
			_on = true
			overlay.call("_drag_begin")
		overlay.call("_drag_to", d.y)
		get_viewport().set_input_as_handled()

	func _release() -> void:
		var was := _on
		_cand = false
		_on = false
		if was:
			overlay.call("_release_drag")

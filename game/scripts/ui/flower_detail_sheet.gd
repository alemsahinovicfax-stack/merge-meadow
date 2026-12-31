extends Control

## Build 24 (§ 8.6 · H5 + H7): detalj cvijeta u Journalu — sheet odozdo (porodica Ormara:
## UiWardrobe.sheet, scrim, grabber, Close). Tap na red otkrivenog cvijeta ga otvori:
##   velika slika najvišeg tiera koji igrač ima · tri mala T1 / T2 / T3 (neotkriven = silueta) ·
##   ime · rijetkost (boja) + sezona · jedna rečenica o cvijetu (data/journal/flower_notes.json) ·
##   „Grown: N" (★3 ikad uzgojeno) · „Found in <sezona> runs" · Close.
## Zatvaranje: Close, tap na scrim, povlačenje dolje > DRAG_CLOSE_PX i Android back / Esc — sheet,
## ne Journal. Dok je otvoren, skrol liste ispod (TouchScroller) i swipe huba stoje.
## Pod-plan: docs/06-production/build-24/journal-sezona.md. Bez class_name (preload).

const FlowerNotes := preload("res://scripts/seasons/flower_notes.gd")
const BloomIcon := preload("res://scripts/ui/collection_bloom_icon.gd")
const BLOCK_HUB_SWIPE_GROUP := "block_hub_swipe"
const OPEN_GROUP := "flower_detail_open"

const PAD_TOP := 64
const PAD_BOTTOM := 28
const SIDE := 24
const ART_BOX := 380
const ART := 330
const TIER_SLOT := 132
const TIER_ART := 108
const TIER_GAP := 28
const NAME_PX := 60
const META_PX := 38
const PILL_PX := 34
const PILL_H := 56
const NOTE_PX := 44
const NOTE_LINE := 54
const NOTE_W := 940
const STAT_PX := 38
const GAP := 22
## Neotkriveni tier: crtež kao silueta (kao cvijet koji fali na kartici sezone).
const SILHOUETTE := Color(0, 0, 0, 0.28)
const S_GROWN := "Grown: %d"
const S_FOUND := "Found in %s runs"

var _type_id: String = ""
var _is_open: bool = false
var _closing: bool = false
var _tween: Tween
var _slide: SheetSlide
var _drag_on: bool = false
var _drag_start: float = 0.0
var _drag_y: float = 0.0
## TouchScroller liste ispod: dok je sheet otvoren ne smije skrolati (scrim pokriva listu, a
## TouchScroller gleda dodir u _input, prije GUI-ja).
var paused_scroller: Node = null

var _scrim: ColorRect
var _sheet: Panel
var _body: VBoxContainer
var _art_box: Panel
var _art: Control
var _tier_frames: Array[Panel] = []
var _tier_icons: Array[Control] = []
var _name: Label
var _pill: PanelContainer
var _pill_label: Label
var _season: Label
var _note: Label
var _grown: Label
var _found: Label
var _close: Control


func _ready() -> void:
	name = "FlowerDetailOverlay"
	z_index = 20
	# Build 24 pregled #13: sheet klizi odozdo — dio ispod dna stranice (otvaranje, zatvaranje,
	# vučenje dolje) se ne crta preko trake tabova. Scrim i sheet su unutar stranice, pa rez ništa
	# drugo ne skriva (katalog #86).
	clip_contents = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build()


func is_open() -> bool:
	return _is_open


func is_closing() -> bool:
	return _closing


func type_id() -> String:
	return _type_id


func sheet_node() -> Panel:
	return _sheet


func close_button() -> Control:
	return _close


func scrim_node() -> ColorRect:
	return _scrim


## Tekstovi koji se vide (testovi): ime, rijetkost, sezona, rečenica, Grown, Found.
func texts() -> Dictionary:
	return {
		"name": _name.text, "rarity": _pill_label.text, "season": _season.text,
		"note": _note.text if _note.visible else "", "grown": _grown.text, "found": _found.text,
	}


## Tier velike slike i koliko malih tierova je silueta (testovi).
func shown_tier() -> int:
	return int(_art.get("plant_tier")) if _art != null else 0


func silhouette_count() -> int:
	var n := 0
	for icon in _tier_icons:
		if icon.modulate == SILHOUETTE:
			n += 1
	return n


func sheet_height() -> float:
	return _sheet.size.y if _sheet != null else 0.0


func open_y() -> float:
	return size.y - sheet_height()


# ── Otvaranje / zatvaranje ────────────────────────────────────────────────────

func open(type_id: String, animated: bool = true) -> void:
	var entry := _entry_for(type_id)
	if entry.is_empty() or str(entry.get("state", "locked")) == "locked":
		return
	_kill_tween()
	_type_id = type_id
	_is_open = true
	_closing = false
	_drag_on = false
	_fill(entry)
	visible = true
	add_to_group(OPEN_GROUP)
	add_to_group(BLOCK_HUB_SWIPE_GROUP)
	if paused_scroller != null and is_instance_valid(paused_scroller):
		paused_scroller.process_mode = Node.PROCESS_MODE_DISABLED
	_sheet.size = Vector2(size.x if size.x >= 8.0 else UiHomeV3.PAGE.x, _sheet_h())
	if animated and not GameState.reduce_motion and is_inside_tree():
		Sfx.play("ui_open")
		_slide = SheetSlide.run(_sheet, size.y, open_y(), UiWardrobe.T_OPEN, _scrim, UiWardrobe.T_OPEN * 0.62)
		_slide.finished.connect(func() -> void: _slide = null)
	else:
		if animated:
			Sfx.play("ui_open")
		_sheet.position.y = open_y()
		_scrim.modulate.a = 1.0


func close(animated: bool = true) -> void:
	if not _is_open or _closing:
		return
	_closing = true
	_kill_tween()
	if animated:
		Sfx.play("ui_close")
	var travel := maxf(0.0, size.y - _sheet.position.y)
	var u := clampf(travel / maxf(1.0, sheet_height()), 0.0, 1.0)
	if not animated or GameState.reduce_motion or u <= 0.001 or not is_inside_tree():
		_finish_close()
		return
	_tween = create_tween().set_parallel()
	_tween.tween_property(_sheet, "position:y", size.y, UiWardrobe.T_CLOSE * u) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_property(_scrim, "modulate:a", 0.0, UiWardrobe.T_CLOSE * u)
	_tween.chain().tween_callback(_finish_close)


func _finish_close() -> void:
	_kill_tween()
	_is_open = false
	_closing = false
	_drag_on = false
	visible = false
	if is_in_group(OPEN_GROUP):
		remove_from_group(OPEN_GROUP)
	if is_in_group(BLOCK_HUB_SWIPE_GROUP):
		remove_from_group(BLOCK_HUB_SWIPE_GROUP)
	if paused_scroller != null and is_instance_valid(paused_scroller):
		paused_scroller.process_mode = Node.PROCESS_MODE_INHERIT


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	if _slide != null:
		SheetSlide.stop_on(_sheet)
		_slide = null


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open or _closing or event.is_echo():
		return
	var back := event.is_action_pressed("ui_cancel")
	if not back and event is InputEventKey:
		var k := event as InputEventKey
		back = k.pressed and k.keycode == KEY_ESCAPE
	if back:
		get_viewport().set_input_as_handled()
		close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _is_open and not SettingsScreen.is_open(get_tree()):
		SceneRouter.note_back_handled()
		close()
	elif what == NOTIFICATION_RESIZED and _sheet != null and _is_open and not _closing and _tween == null and _slide == null:
		_sheet.size.x = size.x
		_sheet.position.y = open_y()


# ── Sadržaj ───────────────────────────────────────────────────────────────────

func _entry_for(type_id: String) -> Dictionary:
	for e in GameState.get_collection_journal_entries():
		if str(e.get("type_id", "")) == type_id:
			return e
	return {}


func _fill(entry: Dictionary) -> void:
	var state := str(entry.get("state", "seen"))
	var filled := maxi(1, UiJournal.filled_tiers(state))
	var rarity := clampi(int(entry.get("rarity", 1)), 1, 3)
	_art_box.add_theme_stylebox_override("panel", UiPalette.rarity_frame_style(rarity, 48, 4, true))
	_art.call("apply", _type_id, filled, false)
	for i in 3:
		var tier := i + 1
		var on := tier <= filled
		var kind := ("crystal" if tier == 3 else "bloom") if on else "empty"
		_tier_frames[i].add_theme_stylebox_override("panel", UiJournal.tier_frame_style(kind))
		_tier_icons[i].call("apply", _type_id, tier, false)
		_tier_icons[i].modulate = Color.WHITE if on else SILHOUETTE
	_name.text = str(entry.get("display_name", ""))
	_pill_label.text = UiPalette.rarity_name(rarity)
	var pill := StyleBoxFlat.new()
	pill.bg_color = UiPalette.rarity_bg_color(rarity)
	pill.border_color = UiPalette.rarity_edge_color(rarity)
	pill.set_border_width_all(3)
	pill.set_corner_radius_all(PILL_H / 2)
	pill.content_margin_left = 22
	pill.content_margin_right = 22
	pill.anti_aliasing = true
	_pill.add_theme_stylebox_override("panel", pill)
	var sid := SeedCatalog.season_id_for(_type_id)
	var def := SeasonCatalog.get_def(sid)
	var season_name := def.display_name if def != null else ""
	_season.text = season_name
	var note := FlowerNotes.note(_type_id)
	_note.text = note
	_note.visible = not note.is_empty()
	_grown.text = S_GROWN % GameState.star3_grown_count(_type_id)
	_found.text = S_FOUND % season_name if not season_name.is_empty() else ""
	_found.visible = not season_name.is_empty()


func _sheet_h() -> float:
	return ceilf(float(PAD_TOP) + _body.get_combined_minimum_size().y + float(PAD_BOTTOM))


func _build() -> void:
	_scrim = ColorRect.new()
	_scrim.name = "DetailScrim"
	_scrim.color = UiWardrobe.SCRIM
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_scrim.gui_input.connect(_on_scrim_input)
	add_child(_scrim)

	_sheet = Panel.new()
	_sheet.name = "DetailSheet"
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_sheet.mouse_default_cursor_shape = Control.CURSOR_DRAG
	_sheet.add_theme_stylebox_override("panel", UiWardrobe.sheet())
	_sheet.size = Vector2(UiHomeV3.PAGE.x, 1200.0)
	_sheet.position = Vector2(0.0, maxf(size.y, float(UiHomeV3.PAGE.y)))
	_sheet.gui_input.connect(_on_sheet_input)
	_sheet.draw.connect(_draw_grabber)
	add_child(_sheet)

	_body = VBoxContainer.new()
	_body.name = "DetailBody"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.alignment = BoxContainer.ALIGNMENT_BEGIN
	_body.add_theme_constant_override("separation", GAP)
	_body.anchor_right = 1.0
	_body.offset_left = SIDE
	_body.offset_right = -SIDE
	_body.offset_top = PAD_TOP
	_sheet.add_child(_body)

	# Velika slika: okvir u boji rijetkosti, crtež najvišeg tiera koji igrač ima.
	var art_row := CenterContainer.new()
	art_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(art_row)
	_art_box = Panel.new()
	_art_box.name = "ArtBox"
	_art_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_box.custom_minimum_size = Vector2(ART_BOX, ART_BOX)
	art_row.add_child(_art_box)
	_art = BloomIcon.new()
	_art.name = "DetailArt"
	_art.position = Vector2((ART_BOX - ART) * 0.5, (ART_BOX - ART) * 0.5)
	_art.size = Vector2(ART, ART)
	_art_box.add_child(_art)

	# Tri mala tiera.
	var tiers := HBoxContainer.new()
	tiers.name = "DetailTiers"
	tiers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tiers.alignment = BoxContainer.ALIGNMENT_CENTER
	tiers.add_theme_constant_override("separation", TIER_GAP)
	_body.add_child(tiers)
	for tier in [1, 2, 3]:
		var frame := Panel.new()
		frame.name = "DetailTier%d" % tier
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.custom_minimum_size = Vector2(TIER_SLOT, TIER_SLOT)
		tiers.add_child(frame)
		var icon: Control = BloomIcon.new()
		icon.name = "TierIcon"
		icon.position = Vector2((TIER_SLOT - TIER_ART) * 0.5, (TIER_SLOT - TIER_ART) * 0.5)
		icon.size = Vector2(TIER_ART, TIER_ART)
		frame.add_child(icon)
		_tier_frames.append(frame)
		_tier_icons.append(icon)

	_name = _label("DetailName", 900, NAME_PX, UiJournal.INK)
	_body.add_child(_name)

	var meta := HBoxContainer.new()
	meta.name = "DetailMeta"
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta.alignment = BoxContainer.ALIGNMENT_CENTER
	meta.add_theme_constant_override("separation", 20)
	_body.add_child(meta)
	_pill = PanelContainer.new()
	_pill.name = "RarityPill"
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill.custom_minimum_size.y = PILL_H
	meta.add_child(_pill)
	_pill_label = _label("RarityText", 900, PILL_PX, UiJournal.INK, false)
	_pill_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pill.add_child(_pill_label)
	_season = _label("DetailSeason", 800, META_PX, UiJournal.SUB_INK, false)
	_season.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_season.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	meta.add_child(_season)

	_note = Label.new()
	_note.name = "DetailNote"
	UiStage.style(_note, 800, NOTE_PX, UiJournal.INK, float(NOTE_LINE) / float(NOTE_PX))
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(NOTE_W, NOTE_LINE * 2)
	_note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(_note)

	_grown = _label("DetailGrown", 800, STAT_PX, UiJournal.SUB_INK)
	_body.add_child(_grown)
	_found = _label("DetailFound", 800, STAT_PX, UiJournal.SUB_INK)
	_body.add_child(_found)

	var close_wrap := MarginContainer.new()
	close_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_wrap.add_theme_constant_override("margin_top", 6)
	_body.add_child(close_wrap)
	_close = WardrobeSheet.CloseButton.new()
	_close.name = "DetailClose"
	_close.custom_minimum_size = Vector2(0, UiWardrobe.CLOSE_H)
	_close.connect("tapped", close)
	close_wrap.add_child(_close)


## `trim`: puna širina reda (VBox) skraćuje predug tekst. U HBoxu (pilula, sezona) bez trima —
## Label s overrunom javlja minimalnu širinu samo „…", pa bi ga red stisnuo.
func _label(node_name: String, weight: int, px: int, color: Color, trim: bool = true) -> Label:
	var l := Label.new()
	l.name = node_name
	UiStage.style(l, weight, px, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if trim:
		UiTextLayout.ellipsize(l)
	return l


func _draw_grabber() -> void:
	var g := Vector2(UiWardrobe.GRABBER)
	var r := Rect2(Vector2((_sheet.size.x - g.x) * 0.5, 23.0), g)
	_sheet.draw_style_box(UiStage.box(UiWardrobe.GRABBER_FILL, int(g.y / 2.0)), r)


func _on_scrim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_scrim.accept_event()
			close()


## Povlačenje sheeta dolje (bilo gdje na njemu, osim Close): > DRAG_CLOSE_PX zatvara, inače se
## vrati. Samo miš — na telefonu stiže emuliran iz dodira (kao Ormar).
func _on_sheet_input(event: InputEvent) -> void:
	if _closing or not _is_open:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		_sheet.accept_event()
		if mb.pressed:
			_drag_on = true
			_drag_start = mb.global_position.y
			_drag_y = 0.0
			_kill_tween()
		elif _drag_on:
			_drag_on = false
			_release_drag()
	elif event is InputEventMouseMotion and _drag_on:
		var mm := event as InputEventMouseMotion
		_sheet.accept_event()
		var k := get_global_transform_with_canvas().get_scale().y
		_drag_y = maxf(0.0, (mm.global_position.y - _drag_start) / maxf(0.001, k))
		_sheet.position.y = open_y() + _drag_y


func _release_drag() -> void:
	if _drag_y > float(UiWardrobe.DRAG_CLOSE_PX):
		close()
		return
	_kill_tween()
	if GameState.reduce_motion or not is_inside_tree():
		_sheet.position.y = open_y()
		return
	_tween = create_tween()
	_tween.tween_property(_sheet, "position:y", open_y(), UiWardrobe.T_SNAP) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func() -> void: _tween = null)


## Za smoke testove: povlačenje sheeta za `dy` px pa otpuštanje.
func simulate_drag(dy: float) -> void:
	if not _is_open or _closing:
		return
	_drag_y = maxf(0.0, dy)
	_sheet.position.y = open_y() + _drag_y
	_release_drag()

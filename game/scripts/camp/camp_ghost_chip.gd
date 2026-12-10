class_name CampGhostChip
extends Control

## FIX-TEL-9d · „duh" čip: cvijet koji boost traži, a nema ga u Campu nijednog. Iste mjere kao
## CampStashChip (489 × 176), ali bez podloge rariteta: isprekidan obrub, silueta crteža u
## isprekidanom okviru, ime, „Not in your Camp" i pilula „0 / N". Privremen — nestane s oznakom;
## ne bira se i ne prodaje. Ne ide u CrystalGrid (broj na tabu ostaje broj stvarnih vrsta).

const NAME_PX := 38
const NOTE_PX := 28
const FRAME_BORDER := 3.0

var _type_id: String = ""
var _display_name: String = ""
var _need: int = 0
var _art: Control
var _name_label: Label
var _note_label: Label
var _pill: PanelContainer
var _pill_label: Label


func _init() -> void:
	name = "GhostChip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = UiCamp.CHIP_SIZE
	size = UiCamp.CHIP_SIZE


func setup(type_id: String, display_name: String, need: int) -> CampGhostChip:
	_type_id = type_id
	_display_name = display_name
	_need = need
	_ensure_children()
	_name_label.text = display_name
	_pill_label.text = "0 / %d" % need
	_art.queue_redraw()
	queue_redraw()
	return self


func get_type_id() -> String:
	return _type_id


func get_pill_text() -> String:
	return _pill_label.text if _pill_label != null else ""


func get_note_text() -> String:
	return _note_label.text if _note_label != null else ""


func play_attention() -> void:
	var ring := CampMissingFx.ensure_ring(self, UiPalette.CORNER_RADIUS_PANEL)
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	CampMissingFx.blink_in(ring)
	CampMissingFx.shake(self)


func stop_attention(animated: bool = false) -> void:
	CampMissingFx.stop_shake(self)
	CampMissingFx.fade_out(CampMissingFx.ring_of(self), animated)


func has_attention() -> bool:
	return CampMissingFx.has_ring(self)


func _frame_rect() -> Rect2:
	var side := float(UiCamp.CHIP_ART_FRAME)
	var x := float(UiCamp.CHIP_PAD) + 2.0
	return Rect2(x, (UiCamp.CHIP_SIZE.y - side) * 0.5, side, side)


func _ensure_children() -> void:
	if _art != null:
		return
	var frame := _frame_rect()
	_art = Control.new()
	_art.name = "Silhouette"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.position = frame.position
	_art.size = frame.size
	# Silueta: crtež cvijeta pomnožen u tamno providno (self_modulate ne dira djecu).
	_art.self_modulate = UiCamp.GHOST_SILHOUETTE
	_art.draw.connect(func() -> void:
		if not _type_id.is_empty():
			UiPopups.draw_flower(_art, _art.size * 0.5, _type_id, 3, float(UiCamp.CHIP_ART_FLOWER))
	)
	add_child(_art)

	var body_x := frame.end.x + float(UiCamp.CHIP_PAD)
	var body_w := UiCamp.CHIP_SIZE.x - body_x - float(UiCamp.CHIP_PAD) - 2.0
	_name_label = Label.new()
	_name_label.name = "GhostName"
	_name_label.clip_text = true
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name_label.position = Vector2(body_x, 14.0)
	_name_label.size = Vector2(body_w, 48.0)
	UiCamp.style_label(_name_label, NAME_PX, UiCamp.alpha(UiCamp.INK, 0.62), UiCamp.HEAVY, 1.05)
	add_child(_name_label)

	_note_label = Label.new()
	_note_label.name = "GhostNote"
	_note_label.text = UiCamp.S_GHOST_NOTE
	_note_label.position = Vector2(body_x, 64.0)
	_note_label.size = Vector2(body_w, 36.0)
	UiCamp.style_label(_note_label, NOTE_PX, UiCamp.alpha(UiCamp.INK, 0.55))
	add_child(_note_label)

	_pill = PanelContainer.new()
	_pill.name = "GhostPill"
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill.add_theme_stylebox_override("panel", UiCamp.count_pill_style())
	_pill.position = Vector2(body_x, UiCamp.CHIP_SIZE.y - 16.0 - float(UiCamp.PILL_H))
	_pill.custom_minimum_size = Vector2(0, UiCamp.PILL_H)
	add_child(_pill)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	_pill.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(UiCamp.PILL_ICON, UiCamp.PILL_ICON)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = UiAssets.get_chrome_icon("icon_flower")
	row.add_child(icon)
	_pill_label = Label.new()
	_pill_label.name = "GhostCount"
	_pill_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pill_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiCamp.style_label(_pill_label, UiCamp.FONT_COUNT, UiCamp.INK)
	row.add_child(_pill_label)


func _draw() -> void:
	var full := Rect2(Vector2.ZERO, size)
	var fill := StyleBoxFlat.new()
	fill.bg_color = UiCamp.GHOST_FILL
	fill.set_corner_radius_all(UiPalette.CORNER_RADIUS_PANEL)
	fill.corner_detail = 12
	draw_style_box(fill, full)
	var w := UiCamp.GHOST_EDGE_W
	_dashed_round_rect(full.grow(-w * 0.5), float(UiPalette.CORNER_RADIUS_PANEL), w)
	_dashed_round_rect(_frame_rect().grow(-FRAME_BORDER * 0.5), float(UiCamp.CHIP_ART_FRAME_RADIUS), FRAME_BORDER)


## Isprekidan zaobljen pravougaonik: crtice na ravnim ivicama, puni lukovi u uglovima.
func _dashed_round_rect(r: Rect2, radius: float, width: float) -> void:
	var rad := minf(radius, minf(r.size.x, r.size.y) * 0.5)
	var col := UiCamp.GHOST_INK
	var tl := r.position
	var br := r.end
	_dashed_line(Vector2(tl.x + rad, tl.y), Vector2(br.x - rad, tl.y), col, width)
	_dashed_line(Vector2(br.x, tl.y + rad), Vector2(br.x, br.y - rad), col, width)
	_dashed_line(Vector2(br.x - rad, br.y), Vector2(tl.x + rad, br.y), col, width)
	_dashed_line(Vector2(tl.x, br.y - rad), Vector2(tl.x, tl.y + rad), col, width)
	draw_arc(Vector2(tl.x + rad, tl.y + rad), rad, PI, PI * 1.5, 10, col, width, true)
	draw_arc(Vector2(br.x - rad, tl.y + rad), rad, PI * 1.5, TAU, 10, col, width, true)
	draw_arc(Vector2(br.x - rad, br.y - rad), rad, 0.0, PI * 0.5, 10, col, width, true)
	draw_arc(Vector2(tl.x + rad, br.y - rad), rad, PI * 0.5, PI, 10, col, width, true)


## Crtice raspoređene simetrično: ivica počinje i završava pola crtice od luka.
func _dashed_line(a: Vector2, b: Vector2, col: Color, width: float) -> void:
	var length := a.distance_to(b)
	if length < 1.0:
		return
	var dir := (b - a) / length
	var period := UiCamp.GHOST_DASH + UiCamp.GHOST_GAP
	var n := maxi(1, int(floor((length + UiCamp.GHOST_GAP) / period)))
	var used := n * UiCamp.GHOST_DASH + (n - 1) * UiCamp.GHOST_GAP
	var t := (length - used) * 0.5
	for _i in n:
		draw_line(a + dir * t, a + dir * (t + UiCamp.GHOST_DASH), col, width, true)
		t += period

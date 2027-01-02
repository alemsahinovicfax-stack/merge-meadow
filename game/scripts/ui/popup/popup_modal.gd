class_name PopupModal
extends Control

## Pop-up sistem · Modal (design_handoff_popups § Sistem): scrim + krem panel 984 (radius 48, rub 4,
## tvrda sjena 14) centriran u `area`, padding 92 / 48 / 48 / 48, gap 36. ModalPlate h 112 s naslovom
## 56/900 sjedi na gornjem rubu (pola iznad), boja kaže ton: reward zlatna · success mint · fail roze ·
## decision RIM. Ulaz 0,9 → 1 + alpha (220 ms back-out), scrim fade 220 ms.
## `dismiss_on_scrim` = tap van zatvara (poklon); pauza, kraj runa i „need seeds" samo dugmetom.

signal scrim_tapped
signal closed

const PLATE_LIFT := 52.0
## Svi modali su u ovoj grupi — Auto Merge u Areni pauzira tajmer dok je bilo koji otvoren
## (boost-auto-merge.md § pravilo 5).
const GROUP := "popup_modal"
## Build 24 · § 12.6 (I5): razmak naslov → čvor na kraju ploče (motiv plaćene teme).
const PLATE_TAIL_GAP := 16.0

var title: String = ""
var tone: String = "decision"
## Ikona lijevo od naslova na ploči (kraj Endlessa: prstenovi / trofej), gap 16.
var plate_icon: Texture2D = null
var plate_icon_size := Vector2.ZERO
## Mali čvor desno od naslova (motiv plaćene teme na ekranu plijena); null = nema.
var plate_tail: Control = null
var on_run: bool = false
var dismiss_on_scrim: bool = false
## Prostor za scrim i centriranje (hub: stranica, run: cijeli ekran). Prazno = cijeli roditelj.
var area: Rect2 = Rect2()

var scrim: ColorRect
## Držač panela i pločice — skalira se u ulazu/izlazu.
var box: Control
var panel: PanelContainer
var content: VBoxContainer
var plate: Control

var _tween: Tween


func _init() -> void:
	name = "PopupModal"
	add_to_group(GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrim = ColorRect.new()
	scrim.name = "PopupScrim"
	scrim.color = UiPopups.SCRIM
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim.gui_input.connect(_on_scrim_input)
	add_child(scrim)
	box = Control.new()
	box.name = "ModalBox"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	panel = PanelContainer.new()
	panel.name = "ModalPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_child(panel)
	content = VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", UiPopups.MODAL_GAP)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(content)
	plate = Control.new()
	plate.name = "ModalPlate"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.draw.connect(_draw_plate)
	box.add_child(plate)
	panel.minimum_size_changed.connect(_layout)
	visible = false


func setup(p_title: String, p_tone: String, p_on_run: bool = false) -> PopupModal:
	title = p_title
	tone = p_tone
	on_run = p_on_run
	var sb := UiPopups.modal_panel(on_run)
	sb.content_margin_top = UiPopups.MODAL_PAD.x
	sb.content_margin_right = UiPopups.MODAL_PAD.y
	sb.content_margin_bottom = UiPopups.MODAL_PAD.z
	sb.content_margin_left = UiPopups.MODAL_PAD.w
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size.x = UiPopups.MODAL_W
	plate.queue_redraw()
	return self


func set_title(p_title: String, p_tone: String = "") -> void:
	title = p_title
	if not p_tone.is_empty():
		tone = p_tone
	plate.queue_redraw()
	_layout()


func clear_content() -> void:
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()


func is_open() -> bool:
	return visible


## Ima li otvoren (vidljiv na ekranu) modal bilo gdje u stablu.
static func any_open(tree: SceneTree) -> bool:
	if tree == null:
		return false
	for node in tree.get_nodes_in_group(GROUP):
		var modal := node as PopupModal
		if modal != null and modal.is_open() and modal.is_visible_in_tree():
			return true
	return false


func open(animated: bool = true) -> void:
	visible = true
	_layout()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not animated or not is_inside_tree():
		scrim.modulate.a = 1.0
		box.scale = Vector2.ONE
		box.modulate.a = 1.0
		return
	Sfx.play("ui_open")
	scrim.modulate.a = 0.0
	box.pivot_offset = box.size * 0.5
	box.scale = Vector2.ONE * UiMotion.from_scale(0.9)
	box.modulate.a = 0.0
	# Reduce motion (audit b24): ulaz ~55 % vremena, kao UiPopups.tween_modal_in.
	var sec := UiMotion.dur(UiPopups.ANIM.modal_in)
	_tween = create_tween().set_parallel()
	_tween.tween_property(scrim, "modulate:a", 1.0, sec)
	_tween.tween_property(box, "scale", Vector2.ONE, sec).set_trans(UiMotion.trans(Tween.TRANS_BACK)).set_ease(Tween.EASE_OUT)
	_tween.tween_property(box, "modulate:a", 1.0, sec)


func close(animated: bool = true) -> void:
	if not visible:
		return
	if animated and is_inside_tree():
		Sfx.play("ui_close")
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not animated or not is_inside_tree():
		visible = false
		closed.emit()
		return
	box.pivot_offset = box.size * 0.5
	# Reduce motion (audit b24): izlaz ~55 % vremena, bez skale (kao UiPopups.tween_modal_out).
	var sec := UiMotion.dur(UiPopups.ANIM.modal_out)
	_tween = create_tween().set_parallel()
	_tween.tween_property(box, "scale", Vector2.ONE * UiMotion.from_scale(0.96), sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_property(box, "modulate:a", 0.0, sec)
	_tween.tween_property(scrim, "modulate:a", 0.0, sec)
	_tween.chain().tween_callback(func() -> void:
		visible = false
		closed.emit()
	)


func panel_rect() -> Rect2:
	return Rect2(box.position, panel.size)


func _area() -> Rect2:
	if area.size.x > 1.0:
		return area
	return Rect2(Vector2.ZERO, size)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()


func _layout() -> void:
	var a := _area()
	scrim.position = a.position
	scrim.size = a.size
	var ps := panel.get_combined_minimum_size()
	ps.x = maxf(ps.x, UiPopups.MODAL_W)
	panel.size = ps
	panel.position = Vector2.ZERO
	box.size = ps
	box.position = Vector2(
		roundf(a.position.x + (a.size.x - ps.x) * 0.5),
		roundf(a.position.y + (a.size.y - ps.y) * 0.5 + PLATE_LIFT * 0.5)
	)
	var pw := _plate_w()
	plate.position = Vector2((ps.x - pw) * 0.5, -PLATE_LIFT)
	plate.size = Vector2(pw, UiPopups.PLATE_H)
	if plate_tail != null and is_instance_valid(plate_tail):
		var ts := plate_tail.custom_minimum_size
		plate_tail.size = ts
		plate_tail.position = Vector2(roundf(pw - UiPopups.PLATE_PAD_X - ts.x), roundf((UiPopups.PLATE_H - ts.y) * 0.5))
	plate.queue_redraw()


func _plate_w() -> float:
	return UiPopups.text_w(900, UiPopups.PLATE_TITLE, title) + UiPopups.PLATE_PAD_X * 2.0 + _icon_w() + _tail_w()


func _icon_w() -> float:
	return plate_icon_size.x + 16.0 if plate_icon != null else 0.0


func set_plate_icon(tex: Texture2D, icon_size: Vector2) -> void:
	plate_icon = tex
	plate_icon_size = icon_size
	plate.queue_redraw()
	_layout()


func _tail_w() -> float:
	if plate_tail == null or not is_instance_valid(plate_tail):
		return 0.0
	return plate_tail.custom_minimum_size.x + PLATE_TAIL_GAP


## Čvor na kraju ploče, desno od naslova (veličina = custom_minimum_size). Stari se oslobodi;
## null skloni čvor.
func set_plate_tail(node: Control) -> void:
	if node == plate_tail:
		_layout()
		return
	if plate_tail != null and is_instance_valid(plate_tail):
		plate_tail.queue_free()
	plate_tail = node
	if node != null:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if node.get_parent() != plate:
			plate.add_child(node)
	plate.queue_redraw()
	_layout()


func _draw_plate() -> void:
	if title.is_empty():
		return
	var r := Rect2(Vector2.ZERO, plate.size)
	plate.draw_style_box(UiPopups.modal_plate(tone), r)
	if plate_icon == null:
		# Čvor na kraju (motiv) ima svoje mjesto desno — naslov se centrira u ostatku.
		var text_r := Rect2(r.position, Vector2(r.size.x - _tail_w(), r.size.y))
		UiPopups.draw_text_centered(plate, 900, UiPopups.PLATE_TITLE, title, text_r, UiPopups.OUTLINE)
		return
	var x := UiPopups.PLATE_PAD_X
	plate.draw_texture_rect(plate_icon, Rect2(Vector2(x, r.get_center().y - plate_icon_size.y * 0.5), plate_icon_size), false)
	x += plate_icon_size.x + 16.0
	UiPopups.draw_text(plate, 900, UiPopups.PLATE_TITLE, title, Vector2(x, r.get_center().y - UiPopups.PLATE_TITLE * 0.5), UiPopups.OUTLINE)


func _on_scrim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		# Telefon: emulirani miš prati svaki dodir — tap ide samo kroz touch.
		scrim.accept_event()
		return
	var tapped := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		tapped = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		tapped = (event as InputEventScreenTouch).pressed
	if not tapped:
		return
	scrim.accept_event()
	scrim_tapped.emit()
	if dismiss_on_scrim:
		close()


## Red dugmadi (gap 24); svako dugme se širi podjednako.
static func button_row(buttons: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for b in buttons:
		var c := b as Control
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(c)
	return row


## Vodoravno centrirani držač za Control fiksne širine (tray, red pločica).
static func centered(child: Control) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(child)
	return cc

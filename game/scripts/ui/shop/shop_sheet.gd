class_name ShopSheet
extends Control

## Shop · generički sheet odozdo (U0a) — za U2 (pop-up stavke Looksa), U3a (Merge Hint) i U3b
## (Boosts, i iz Boosts sheeta na Homeu). Pravila (_konzistentnost.md § 10, K3, P12, fps-budzet § 9):
##   · ulaz 0,32 s CUBIC OUT kroz SheetSlide (2 topla frejma, korak ≤ 1/30 s) + `ui_open`;
##     veo 0 → 1 za 0,198 s (kao Ormar); izlaz 0,28 s CUBIC IN × preostali put.
##     Reduce motion: trajanja kroz UiMotion.dur (~55 %), povratak poslije kratkog povlačenja odmah.
##   · zatvaranje: tap na veo, povlačenje ručke / zaglavlja dolje > 160 px igre, Esc / ui_cancel /
##     Android Back — svi samo `ui_close`; X pušta `ui_back` na tap, pa `ui_close`.
##   · dok je otvoren: grupa `block_hub_swipe` (swipe huba ne krade gestu) i `shop_sheet_open`;
##     liste ispod ne skrolaju (N-37): TouchScroller čita dodir u _input, prije veoa, pa sheet od
##     open() do kraja zatvaranja ugasi _input svakom TouchScrolleru u `scroll_root` (podrazumijevano
##     roditelj sheeta — školjka / ekran) osim onih u sebi; liste u `body` rade normalno;
##   · open() usred zatvaranja okrene sheet nazad gore (iz trenutnog položaja), ne gubi se;
##     `under` (dio ekrana koji panel POTPUNO pokriva) je `visible = false` čim je sheet otvoren do
##     kraja (pravilo 5), vraća se čim krene povlačenje ili zatvaranje. Uz providan veo `under` je
##     samo ono što je ispod neprozirnog panela — inače ostavi null.
##   · sadržaj (`body`) paket gradi UNAPRIJED, dok se gradi Shop (pravilo 6); open() samo pokaže.
## Upotreba: `var s := ShopSheet.new(); s.sheet_h = 1240; host.add_child(s)` (školjka: open_sheet /
## add_sheet), sadržaj u `s.body`, pa `s.open()`. Signali: opened · closing · closed.

signal opened
signal closing
signal closed

const T_IN := 0.32
const T_OUT := 0.28
## Veo prati sheet kao u Ormaru: T_IN × 0,62.
const T_VEIL := 0.198
const T_SNAP := 0.18
const DRAG_CLOSE_PX := 160.0
## Zona povlačenja na vrhu panela (ručka + zaglavlje).
const HEAD_H := 120.0
const HANDLE := Vector2(120.0, 12.0)
const CLOSE_D := 96.0
const BLOCK_HUB_SWIPE_GROUP := "block_hub_swipe"
const OPEN_GROUP := "shop_sheet_open"

## Visina panela od dna roditelja (px igre); stranica je viša na visokim telefonima — nikad 1633.
var sheet_h: float = 1200.0
var veil_color: Color = UiShopV2.VEIL_SHEET
var panel_fill: Color = UiShopV2.CREAM
var with_close_button: bool = true
var under: CanvasItem
## Stablo čije liste (TouchScroller) stoje dok je sheet otvoren; null = roditelj sheeta.
var scroll_root: Node

var panel: Control
## Zona povlačenja (vrh panela).
var head: Control
## Sadržaj paketa (ispod zone povlačenja), gradi se unaprijed.
var body: Control
var close_button: HubPressable

var _veil: ColorRect
var _open: bool = false
var _closing: bool = false
var _tween: Tween
var _slide: SheetSlide
var _drag_on: bool = false
var _drag_start: float = 0.0
var _drag_y: float = 0.0
var _under_hidden: bool = false
var _paused_scrollers: Array[Node] = []


func _init() -> void:
	name = "ShopSheet"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_veil = ColorRect.new()
	_veil.name = "SheetVeil"
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	_veil.gui_input.connect(_on_veil_input)
	add_child(_veil)
	panel = _Panel.new()
	panel.name = "SheetPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	head = Control.new()
	head.name = "SheetHead"
	head.mouse_filter = Control.MOUSE_FILTER_STOP
	head.gui_input.connect(_on_head_input)
	panel.add_child(head)
	body = Control.new()
	body.name = "SheetBody"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(body)


func _ready() -> void:
	_veil.color = veil_color
	_veil.modulate.a = 0.0
	(panel as _Panel).fill = panel_fill
	if with_close_button:
		close_button = _CloseX.new()
		close_button.name = "SheetClose"
		panel.add_child(close_button)
		close_button.clicked.connect(close)
	_layout()
	panel.position.y = size.y


func open_y() -> float:
	return size.y - sheet_h


func is_open() -> bool:
	return _open


func is_closing() -> bool:
	return _closing


## Potpuno otvoren: ulaz (klizanje ili vraćanje usred zatvaranja) je gotov, panel stoji, ništa se ne vuče
## (kao SeasonSheet.is_fully_open). Na sporom FPS-u SheetSlide traje duže od T_IN (MAX_STEP po frejmu),
## pa X i dugmad do tada još putuju — testovi tapkaju tek kad je ovo true.
func is_fully_open() -> bool:
	return _open and not _closing and _tween == null and _slide == null and not _drag_on


## Pokaži (sadržaj je već izgrađen). `animated = false`: odmah na mjestu, bez zvuka.
## Usred zatvaranja: nazad gore iz trenutnog položaja (tap na istu karticu odmah poslije zatvaranja).
func open(animated: bool = true) -> void:
	if _open and _closing:
		_reopen(animated)
		return
	if _open:
		return
	_open = true
	_closing = false
	_drag_on = false
	visible = true
	add_to_group(OPEN_GROUP)
	add_to_group(BLOCK_HUB_SWIPE_GROUP)
	_pause_scrollers()
	_layout()
	_kill()
	if animated:
		Sfx.play("ui_open")
		_slide = SheetSlide.run(panel, size.y, open_y(), T_IN, _veil, T_VEIL)
		_slide.finished.connect(_on_open_done)
	else:
		panel.position.y = open_y()
		_veil.modulate.a = 1.0
		_on_open_done()


func _on_open_done() -> void:
	_slide = null
	if not _open or _closing:
		return
	_tween = null
	_hide_under()
	opened.emit()


## Zatvaranje u toku → nazad: trajanje × preostali put (kao close() usred ulaza), veo nazad na 1.
## Grupe i ugašene liste ostaju (skidaju se tek u _finish_close).
func _reopen(animated: bool) -> void:
	_kill()
	_closing = false
	_drag_on = false
	visible = true
	# Tap na otvaranje uvijek čuje `ui_open`, i kad zatvaranje još nije ni krenulo.
	if animated:
		Sfx.play("ui_open")
	var left := clampf((panel.position.y - open_y()) / maxf(1.0, sheet_h), 0.0, 1.0)
	if not animated or left <= 0.001:
		panel.position.y = open_y()
		_veil.modulate.a = 1.0
		_on_open_done()
		return
	_tween = create_tween().set_parallel()
	_tween.tween_property(panel, "position:y", open_y(), UiMotion.dur(T_IN * left)) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_veil, "modulate:a", 1.0, UiMotion.dur(T_VEIL * left))
	_tween.chain().tween_callback(_on_open_done)


## Zatvori (veo, povlačenje, Esc / Back, X). Prihvata zatvaranje usred ulaza: tween iz trenutnog
## položaja, trajanje × preostali put.
func close(animated: bool = true) -> void:
	if not _open or _closing:
		return
	if animated:
		Sfx.play("ui_close")
	_closing = true
	_drag_on = false
	_show_under()
	closing.emit()
	_kill()
	var travel := maxf(0.0, size.y - panel.position.y)
	var u := clampf(travel / maxf(1.0, sheet_h), 0.0, 1.0)
	if not animated or u <= 0.001:
		_finish_close()
		return
	var sec := UiMotion.dur(T_OUT * u)
	_tween = create_tween().set_parallel()
	_tween.tween_property(panel, "position:y", size.y, sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_property(_veil, "modulate:a", 0.0, sec)
	_tween.chain().tween_callback(_finish_close)


func _finish_close() -> void:
	_kill()
	_open = false
	_closing = false
	_drag_on = false
	visible = false
	panel.position.y = size.y
	if is_in_group(OPEN_GROUP):
		remove_from_group(OPEN_GROUP)
	if is_in_group(BLOCK_HUB_SWIPE_GROUP):
		remove_from_group(BLOCK_HUB_SWIPE_GROUP)
	_resume_scrollers()
	closed.emit()


# --- liste ispod (N-37) ---


## Ugasi _input TouchScrollerima ispod (i inerciju koja možda još klizi). Jednom po otvaranju.
## Pretraga je Godotov find_children (C++; TouchScroller.attach ih zove „TouchScroller", interni su):
## obilazak u GDScriptu kroz izgrađen Shop je trajao ~2,6–3,1 ms u frejmu tapa.
func _pause_scrollers() -> void:
	if not _paused_scrollers.is_empty():
		return
	var root := scroll_root if scroll_root != null else get_parent()
	if root == null:
		return
	for found in root.find_children("TouchScroller", "", true, false):
		var scroller := found as Node
		if not scroller is TouchScroller or is_ancestor_of(scroller) or not scroller.is_processing_input():
			continue
		scroller.set_process_input(false)
		scroller.set_process(false)
		_paused_scrollers.append(scroller)


func _resume_scrollers() -> void:
	for scroller in _paused_scrollers:
		if is_instance_valid(scroller):
			scroller.set_process_input(true)
	_paused_scrollers.clear()


## Liste koje sheet trenutno drži (testovi).
func paused_scroller_count() -> int:
	return _paused_scrollers.size()


func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	if _slide != null:
		SheetSlide.stop_on(panel)
		_slide = null


func _hide_under() -> void:
	if under == null or not is_instance_valid(under) or _under_hidden or not under.visible:
		return
	under.visible = false
	_under_hidden = true


func _show_under() -> void:
	if not _under_hidden:
		return
	_under_hidden = false
	if under != null and is_instance_valid(under):
		under.visible = true


func is_under_hidden() -> bool:
	return _under_hidden


# --- ulaz ---


func _on_veil_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_veil.accept_event()
			close()


func _on_head_input(event: InputEvent) -> void:
	if _closing or not _open:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		head.accept_event()
		if mb.pressed:
			_drag_on = true
			_drag_start = mb.global_position.y
			_drag_y = 0.0
			_kill()
			_show_under()
		elif _drag_on:
			_drag_on = false
			_release_drag()
	elif event is InputEventMouseMotion and _drag_on:
		var mm := event as InputEventMouseMotion
		head.accept_event()
		var k := get_global_transform_with_canvas().get_scale().y
		_drag_y = maxf(0.0, (mm.global_position.y - _drag_start) / maxf(0.001, k))
		panel.position.y = open_y() + _drag_y


## Pušteno: > 160 px zatvara (samo `ui_close`), inače nazad 0,18 s CUBIC OUT (RM: odmah).
func _release_drag() -> void:
	if _drag_y > DRAG_CLOSE_PX:
		close()
		return
	_kill()
	if UiMotion.on():
		panel.position.y = open_y()
		_hide_under()
		return
	_tween = create_tween()
	_tween.tween_property(panel, "position:y", open_y(), T_SNAP).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func() -> void:
		_tween = null
		_hide_under()
	)


## Za testove: povlačenje za `dy` px igre pa puštanje (isti put kao prst).
func simulate_drag(dy: float) -> void:
	if not _open or _closing:
		return
	_kill()
	_show_under()
	_drag_y = maxf(0.0, dy)
	panel.position.y = open_y() + _drag_y
	_release_drag()


func _unhandled_input(event: InputEvent) -> void:
	if not _open or _closing or event.is_echo():
		return
	var back := event.is_action_pressed("ui_cancel")
	if not back and event is InputEventKey:
		var k := event as InputEventKey
		back = k.pressed and k.keycode == KEY_ESCAPE
	if back:
		get_viewport().set_input_as_handled()
		close()


func _exit_tree() -> void:
	# Sheet obrisan / skinut dok je otvoren: liste ispod ne smiju ostati ugašene.
	_resume_scrollers()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _open and not _closing and not SettingsScreen.is_open(get_tree()):
		# Q-02 (BackNav, katalog #242): Back je iskorišten — BackNav ne smije još i na Home / izlaz.
		SceneRouter.note_back_handled()
		close()
	elif what == NOTIFICATION_RESIZED and panel != null:
		_layout()
		if is_fully_open():
			panel.position.y = open_y()


func _layout() -> void:
	if panel == null:
		return
	# Panel ide RADIUS ispod dna: donji uglovi se ne vide.
	panel.size = Vector2(size.x, sheet_h + float(UiShopV2.RADIUS_SHEET))
	head.position = Vector2.ZERO
	head.size = Vector2(size.x, HEAD_H)
	body.position = Vector2(0.0, HEAD_H)
	body.size = Vector2(size.x, maxf(0.0, sheet_h - HEAD_H))
	if close_button != null:
		close_button.size = Vector2(CLOSE_D, CLOSE_D)
		close_button.position = Vector2(size.x - 32.0 - CLOSE_D, 24.0)


## Panel: krem, gornji uglovi radius 64, ivica 6 tinte (kit `ui.sheet`), ručka na vrhu.
class _Panel:
	extends Control

	var fill: Color = UiShopV2.CREAM

	func _draw() -> void:
		var s := UiShopV2.box(fill, UiShopV2.RADIUS_SHEET, UiShopV2.SHEET_EDGE)
		s.corner_radius_bottom_left = 0
		s.corner_radius_bottom_right = 0
		draw_style_box(s, Rect2(Vector2.ZERO, size))
		var h := Rect2(Vector2((size.x - ShopSheet.HANDLE.x) * 0.5, 24.0), ShopSheet.HANDLE)
		draw_style_box(UiShopV2.box(Color(UiShopV2.INK, 0.25), int(ShopSheet.HANDLE.y * 0.5)), h)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()


## X (96): `ui_back` na tap (tap_sfx), pa zatvaranje pusti `ui_close`.
class _CloseX:
	extends HubPressable

	func _init() -> void:
		tap_sfx = "ui_back"

	func _apply_state() -> void:
		queue_redraw()

	func _draw() -> void:
		var down := 3.0 if is_pressing() else 0.0
		var c := size * 0.5 + Vector2(0.0, down)
		var r := minf(size.x, size.y) * 0.5 - 4.0
		draw_circle(c, r, UiShopV2.CARD)
		draw_arc(c, r, 0.0, TAU, 40, UiShopV2.INK, 4.0, true)
		var a := r * 0.38
		draw_line(c + Vector2(-a, -a), c + Vector2(a, a), UiShopV2.INK, 6.0, true)
		draw_line(c + Vector2(a, -a), c + Vector2(-a, a), UiShopV2.INK, 6.0, true)

class_name LooksFilterMenu
extends Control

## Shop › Looks · meni filtera (U2-a, spec § 1.2): 214 CSS širok, opcije 48: „All looks" (default) ·
## „Not yours yet" · „Yours". Otvara se odmah (mali meni, nije sheet), `ui_tap` na opciju; tap van menija
## ga zatvori bez promjene. Izabrana opcija ima kvačicu. Stranica ga drži iznad liste i zatvara ga i
## na skrol.

signal picked(filter: int)
signal dismissed

const OPTIONS: Array[String] = [UiShopLooks.S_FILTER_ALL, UiShopLooks.S_FILTER_NOT_YOURS, UiShopLooks.S_FILTER_YOURS]
const RADIUS := 40

var current: int = 0
var _catcher: Control
var _panel: Control
var _rows: Array[_Option] = []


func _init() -> void:
	name = "LooksFilterMenu"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_catcher = Control.new()
	_catcher.name = "MenuCatcher"
	_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_catcher.gui_input.connect(_on_catcher_input)
	add_child(_catcher)
	_panel = Control.new()
	_panel.name = "MenuPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.size = Vector2(UiShopLooks.MENU_W, UiShopLooks.MENU_ROW * OPTIONS.size() + 16.0)
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	for i in OPTIONS.size():
		var row := _Option.new()
		row.name = "Option_%d" % i
		row.index = i
		row.text = OPTIONS[i]
		row.action_on_release = true
		row.position = Vector2(8.0, 8.0 + UiShopLooks.MENU_ROW * i)
		row.size = Vector2(UiShopLooks.MENU_W - 16.0, UiShopLooks.MENU_ROW)
		_panel.add_child(row)
		row.clicked.connect(_on_pick.bind(i))
		_rows.append(row)


## Otvori ispod `anchor` (globalni pravougaonik dugmeta Filter), desno poravnato; `cover` = globalni
## pravougaonik koji hvata tap van menija (vidljiva stranica).
func open_at(anchor: Rect2, cover: Rect2) -> void:
	_catcher.global_position = cover.position
	_catcher.size = cover.size
	_panel.global_position = Vector2(anchor.end.x - _panel.size.x, anchor.end.y + 12.0)
	for row in _rows:
		row.selected = row.index == current
		row.queue_redraw()
	visible = true


func close() -> void:
	if not visible:
		return
	visible = false
	dismissed.emit()


func is_open() -> bool:
	return visible


## N-66: Back dok je meni otvoren zatvori samo meni (kao ShopSheet, Q-02): BackNav ne ide na Home.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible and not SettingsScreen.is_open(get_tree()):
		SceneRouter.note_back_handled()
		close()


func get_option(i: int) -> Control:
	return _rows[i] if i >= 0 and i < _rows.size() else null


func _on_pick(i: int) -> void:
	current = i
	visible = false
	picked.emit(i)


func _on_catcher_input(event: InputEvent) -> void:
	var pressed := false
	if event is InputEventMouseButton:
		pressed = (event as InputEventMouseButton).pressed
	elif event is InputEventScreenTouch:
		pressed = (event as InputEventScreenTouch).pressed
	if pressed:
		accept_event()
		close()


func _draw_panel() -> void:
	var r := Rect2(Vector2.ZERO, _panel.size)
	_panel.draw_style_box(UiShopV2.box(Color(0.102, 0.102, 0.078, 0.22), RADIUS), Rect2(Vector2(0.0, 10.0), r.size))
	_panel.draw_style_box(UiShopV2.box(UiShopV2.CREAM, RADIUS, 4, UiShopV2.INK), r)


class _Option:
	extends HubPressable

	var index: int = 0
	var text: String = ""
	var selected: bool = false

	func _apply_state() -> void:
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if is_pressing():
			draw_style_box(UiShopV2.box(UiShopV2.GOLD_SOFT, 28), r.grow(-4.0))
		var px := 42.0
		UiHomeV3.draw_text(self, 800, px, text, Vector2(36.0, (size.y - px) * 0.5), UiShopV2.INK)
		if selected:
			var c := Vector2(size.x - 52.0, size.y * 0.5)
			draw_polyline(PackedVector2Array([c + Vector2(-14, 0), c + Vector2(-4, 11), c + Vector2(16, -12)]), UiShopV2.OK_INK, 7.0, true)

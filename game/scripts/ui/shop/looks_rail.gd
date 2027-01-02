class_name LooksRail
extends Control

## Shop › Looks · meni kategorija (U2, spec § 1.2; vlasnik 31. 12.): pilula po slotu iz cosmetics.json
## (ikona slota u krem krugu + ime) i dugme Filter desno. Aktivna pilula (ink, krem tekst) = kategorija koja
## se vidi; roza tačka na pilulici kategorije s NEW stavkama. Kad filter nije „All looks": dugme zlatno +
## tačka. Stranica traku drži zalijepljenu ispod tende (tada dobije tvrdu sjenu) i pokaže samo izabranu
## kategoriju; traka samo javlja izbor (`section_picked`).
## Pilule su u vodoravnom ScrollContaineru: kad ih bude više nego što stane, traka se skrola prstom
## (TouchScroller.attach_rail — tek tada, jer traka u `block_hub_swipe` gasi swipe huba s nje).
## Dugmad: HubPressable s radnjom na puštanje (O2), `ui_tap`.

signal section_picked(slot: String)
signal filter_pressed

const PILLS_GAP_TO_FILTER := 16.0
## Krug broja na pilulici (Ormar · Trail, 20 CSS).
const COUNT_D := 53.0

var _scroll: ScrollContainer
var _row: HBoxContainer
var _filter: _FilterButton
var _pills: Dictionary = {}
var _active: String = ""
var _stuck: bool = false
## Ormar (redizajn 2027-01): isti meni bez dugmeta Filter — pilule dobiju cijelu širinu.
var show_filter: bool = true:
	set(value):
		show_filter = value
		if _filter != null:
			_filter.visible = value
		_layout()


func _init() -> void:
	name = "LooksRail"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(UiShopV2.CARD_W, UiShopLooks.RAIL_ROW_H)
	size = custom_minimum_size
	_scroll = ScrollContainer.new()
	_scroll.name = "PillScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_scroll)
	_row = HBoxContainer.new()
	_row.name = "Pills"
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", int(UiShopLooks.PILL_GAP))
	_scroll.add_child(_row)
	_filter = _FilterButton.new()
	_filter.name = "FilterButton"
	_filter.action_on_release = true
	add_child(_filter)
	_filter.clicked.connect(func() -> void: filter_pressed.emit())
	_layout()


func set_slots(slots: Array) -> void:
	for c in _row.get_children():
		c.queue_free()
	_pills.clear()
	_layout()
	# Meni mora pokazati sve kategorije bez skrola (vlasnik 31. 12.): pilule se stisnu dok ne stanu
	# (puna → zbijena → bez ikone); skrol trake ostaje samo kao rezerva.
	var labels: Array[String] = []
	for s in slots:
		labels.append(str((s as Dictionary).get("title", (s as Dictionary).get("id", ""))))
	var extra := (COUNT_D + 8.0) * float(_count_room.size())
	var fit := fit_level(labels, _scroll.size.x - extra)
	for s in slots:
		var slot := str((s as Dictionary).get("id", ""))
		var pill := _Pill.new()
		pill.name = "Pill_%s" % slot
		pill.count_room = _count_room
		pill.slot = slot
		pill.label = str((s as Dictionary).get("title", slot))
		pill.icon = UiWardrobe.icon(str((s as Dictionary).get("icon", "")))
		pill.fit = fit
		pill.action_on_release = true
		_row.add_child(pill)
		pill.clicked.connect(_on_pill.bind(slot))
		_pills[slot] = pill
	if _active.is_empty() and not slots.is_empty():
		_active = str((slots[0] as Dictionary).get("id", ""))
	_sync_pills()
	_layout()
	# Više pilula nego što stane: traka se skrola prstom (tek tada u block_hub_swipe).
	_row.reset_size()
	if _row.get_combined_minimum_size().x > _scroll.size.x + 1.0:
		TouchScroller.attach_rail(_scroll)


## Stepen zbijanja pilula: 0 puna (mockup: ikona 85, font 40), 1 zbijena (ikona 64, font 34), 2 bez ikone.
const FIT_ICON: Array[float] = [85.0, 64.0, 0.0]
const FIT_FONT: Array[int] = [40, 34, 34]
const FIT_PAD: Array[float] = [21.0, 12.0, 24.0]
const FIT_GAP: Array[float] = [14.0, 10.0, 0.0]


static func pill_w(label: String, fit: int) -> float:
	var ic := FIT_ICON[fit]
	var pad := FIT_PAD[fit]
	var gap := FIT_GAP[fit]
	return ceilf(pad + ic + gap + UiHomeV3.text_w(800, FIT_FONT[fit], label) + pad * 1.4)


static func fit_level(labels: Array[String], room: float) -> int:
	for fit in FIT_ICON.size():
		var w := UiShopLooks.PILL_GAP * float(maxi(0, labels.size() - 1))
		for l in labels:
			w += pill_w(l, fit)
		if w <= room:
			return fit
	return FIT_ICON.size() - 1


func pills_fit() -> bool:
	_row.reset_size()
	return _row.get_combined_minimum_size().x <= _scroll.size.x + 1.0


func set_active(slot: String) -> void:
	if slot == _active or not _pills.has(slot):
		return
	_active = slot
	_sync_pills()
	var pill := _pills[slot] as Control
	# Aktivna pilula u vidljivom dijelu trake (kad se traka skrola).
	if pill.position.x < _scroll.scroll_horizontal:
		_scroll.scroll_horizontal = int(pill.position.x)
	elif pill.position.x + pill.size.x > _scroll.scroll_horizontal + _scroll.size.x:
		_scroll.scroll_horizontal = int(pill.position.x + pill.size.x - _scroll.size.x)


func active_slot() -> String:
	return _active


func set_dot(slot: String, on: bool) -> void:
	var pill := _pills.get(slot) as _Pill
	if pill != null and pill.dot != on:
		pill.dot = on
		pill.queue_redraw()


func has_dot(slot: String) -> bool:
	var pill := _pills.get(slot) as _Pill
	return pill != null and pill.dot


## Broj na pilulici (Ormar · Trail: koliko je ukrasa uključeno); 0 = bez broja. Mjesto za broj se drži
## od set_slots (count_room), pa promjena broja ne pomjera pilule.
func set_count(slot: String, n: int) -> void:
	var pill := _pills.get(slot) as _Pill
	if pill != null and pill.count != n:
		pill.count = n
		pill.queue_redraw()


func get_count(slot: String) -> int:
	var pill := _pills.get(slot) as _Pill
	return pill.count if pill != null else 0


## Pilule koje će nositi broj (prije set_slots): dobiju mjesto za krug broja.
func reserve_count(slots: Array) -> void:
	_count_room.clear()
	for s in slots:
		_count_room.append(str(s))


var _count_room: Array[String] = []


func set_filter_on(on: bool) -> void:
	_filter.on = on
	_filter.queue_redraw()


func is_filter_on() -> bool:
	return _filter.on


func set_stuck(on: bool) -> void:
	if _stuck == on:
		return
	_stuck = on
	queue_redraw()


func is_stuck() -> bool:
	return _stuck


func get_pill(slot: String) -> Control:
	return _pills.get(slot) as Control


func get_filter_button() -> Control:
	return _filter


func _on_pill(slot: String) -> void:
	set_active(slot)
	section_picked.emit(slot)


func _sync_pills() -> void:
	for slot in _pills:
		var pill := _pills[slot] as _Pill
		pill.active = slot == _active
		pill.queue_redraw()


func _layout() -> void:
	var h := UiShopLooks.RAIL_H
	var y := (UiShopLooks.RAIL_ROW_H - h) * 0.5
	_filter.position = Vector2(size.x - UiShopLooks.FILTER_W, y)
	_filter.size = Vector2(UiShopLooks.FILTER_W, h)
	_scroll.position = Vector2(0.0, y - 6.0)
	var room := size.x - UiShopLooks.FILTER_W - PILLS_GAP_TO_FILTER if show_filter else size.x
	_scroll.size = Vector2(room, h + 12.0)


func _draw() -> void:
	if not _stuck:
		return
	# Zalijepljena traka: papir stranice preko cijele širine ekrana + tvrda sjena (0 3 0, 10 %).
	var r := Rect2(Vector2(-float(UiShopV2.PAGE_PAD_X), -10.0), Vector2(size.x + UiShopV2.PAGE_PAD_X * 2.0, size.y + 10.0))
	draw_rect(Rect2(r.position + Vector2(0.0, UiShopLooks.RAIL_SHADOW_Y), r.size), Color(0.102, 0.102, 0.078, 0.10))
	draw_rect(r, UiShopV2.PAGE)


## Pilula sekcije: 44 CSS visoka (dodir 48 kroz red trake), ikona u krem krugu, ime 15/800.
class _Pill:
	extends HubPressable

	var slot: String = ""
	var label: String = ""
	var icon: Texture2D
	var active: bool = false
	var dot: bool = false
	var fit: int = 0
	var count: int = 0
	var count_room: Array[String] = []

	func _ready() -> void:
		super()
		var w := LooksRail.pill_w(label, fit)
		if count_room.has(slot):
			w += LooksRail.COUNT_D + 8.0
		custom_minimum_size = Vector2(w, UiShopLooks.RAIL_H + 12.0)

	func _apply_state() -> void:
		queue_redraw()

	func _draw() -> void:
		var down := 4.0 if is_pressing() else 0.0
		var h := UiShopLooks.RAIL_H
		var r := Rect2(Vector2(0.0, 6.0 + down), Vector2(size.x, h))
		var fill := UiShopV2.INK if active else UiShopV2.CREAM
		var edge := UiShopV2.INK if active else Color(UiShopV2.INK, 0.3)
		if not active:
			draw_style_box(UiShopV2.box(Color(0.102, 0.102, 0.078, 0.12), roundi(h * 0.5)), Rect2(r.position + Vector2(0.0, 6.0 - down), r.size))
		draw_style_box(UiShopV2.box(fill, roundi(h * 0.5), 4, edge), r)
		var ic := LooksRail.FIT_ICON[fit]
		var pad := LooksRail.FIT_PAD[fit]
		var font := LooksRail.FIT_FONT[fit]
		var tx := r.position.x + pad
		if ic > 0.0:
			var c := Vector2(r.position.x + pad * 0.5 + ic * 0.5, r.get_center().y)
			draw_circle(c, ic * 0.5, UiShopV2.CREAM)
			if icon != null:
				draw_texture_rect(icon, Rect2(c - Vector2(ic, ic) * 0.36, Vector2(ic, ic) * 0.72), false)
			tx = c.x + ic * 0.5 + LooksRail.FIT_GAP[fit]
		var col := UiShopV2.CREAM if active else UiShopV2.INK
		UiHomeV3.draw_text(self, 800, font, label, Vector2(tx, r.get_center().y - font * 0.5), col)
		if count > 0 and count_room.has(slot):
			var cc := Vector2(r.end.x - pad * 0.9 - LooksRail.COUNT_D * 0.5, r.get_center().y)
			draw_circle(cc, LooksRail.COUNT_D * 0.5, UiShopLooks.MINT)
			draw_arc(cc, LooksRail.COUNT_D * 0.5, 0.0, TAU, 28, UiShopV2.INK, 3.0, true)
			var n := str(count)
			var nw := UiHomeV3.text_w(900, 32, n)
			UiHomeV3.draw_text(self, 900, 32, n, Vector2(cc.x - nw * 0.5, cc.y - 16.0), UiShopV2.INK)
		if dot:
			draw_circle(Vector2(r.end.x - 18.0, r.position.y + 16.0), 11.0, UiShopLooks.NEW_DOT)
			draw_arc(Vector2(r.end.x - 18.0, r.position.y + 16.0), 11.0, 0.0, TAU, 20, UiShopV2.INK, 3.0, true)


## Dugme Filter 48 × 44 CSS (ikona lijevka); zlatno + tačka kad filter nije „All looks".
class _FilterButton:
	extends HubPressable

	var on: bool = false

	func _apply_state() -> void:
		queue_redraw()

	func _draw() -> void:
		var down := 4.0 if is_pressing() else 0.0
		var r := Rect2(Vector2(0.0, down), Vector2(size.x, size.y))
		draw_style_box(UiShopV2.box(Color(0.102, 0.102, 0.078, 0.18), 34), Rect2(Vector2(0.0, 6.0), size))
		draw_style_box(UiShopV2.box(UiShopLooks.GOLD if on else UiShopV2.CREAM, 34, 4, UiShopV2.INK), r)
		# Lijevak: trapez + cijev.
		var c := r.get_center()
		var funnel := PackedVector2Array([
			c + Vector2(-30, -22), c + Vector2(30, -22), c + Vector2(8, 4), c + Vector2(8, 24), c + Vector2(-8, 16), c + Vector2(-8, 4)
		])
		draw_colored_polygon(funnel, UiShopV2.INK)
		if on:
			draw_circle(Vector2(r.end.x - 16.0, r.position.y + 16.0), 11.0, UiShopLooks.NEW_DOT)
			draw_arc(Vector2(r.end.x - 16.0, r.position.y + 16.0), 11.0, 0.0, TAU, 20, UiShopV2.INK, 3.0, true)

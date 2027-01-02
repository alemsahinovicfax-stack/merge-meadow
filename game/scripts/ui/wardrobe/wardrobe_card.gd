class_name WardrobeCard
extends HubPressable

## Ormar · kartica tvoje stvari (redizajn 2027-01, mockup `.wd-card`, garderoba-plan § 3.4):
## izlog iz Looksa (ShopLookWindow: pečena bina skina s Pipom u pozi, ili ItemPreview za Meadow / Album),
## ime do 2 reda bez skraćivanja, dugme „Wear" (breskva) ili „✓ Wearing" (blijedo). Cijela kartica je
## dugme (radnja na puštanje, O2): tap = obuci odmah — zvuk i snimanje vodi Ormar. Oznaka NEW (roza) gore
## u sredini luka dok se Ormar ne zatvori; značka nošenja gore desno. Pritisak: skala 0,97 za 0,08 s (O7).

signal wear_tapped(item_id: String)

const TAG_Z := UiPip.HOST_LIFT + 14
const T_PRESS := 0.08

var slot_id: String = ""
## "" = osnovna stvar slota (Classic Pip, Season colors, Plain Album).
var item_id: String = ""
var title: String = ""
var worn: bool = false
var is_new: bool = false
var window: ShopLookWindow

var _lines: PackedStringArray = PackedStringArray()
var _tags: Control
var _press_tween: Tween


func _init() -> void:
	tap_sfx = ""
	action_on_release = true
	custom_minimum_size = UiWardrobe.CARD3
	size = custom_minimum_size
	window = ShopLookWindow.new()
	window.name = "LookWindow"
	window.position = Vector2(UiWardrobe.CARD3_PAD, UiWardrobe.CARD3_PAD)
	window.size = Vector2(UiWardrobe.CARD3.x - UiWardrobe.CARD3_PAD * 2.0, UiWardrobe.CARD3_WINDOW_H)
	add_child(window)
	_tags = Control.new()
	_tags.name = "CardTags"
	_tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tags.z_index = TAG_Z
	_tags.position = window.position
	_tags.size = window.size
	_tags.draw.connect(_draw_tags)
	add_child(_tags)
	clicked.connect(func() -> void: wear_tapped.emit(item_id))


func setup(p_slot: String, p_item: String, p_worn: bool, p_new: bool) -> void:
	slot_id = p_slot
	item_id = p_item
	is_new = p_new
	if p_item.is_empty():
		title = str(CosmeticCatalog.get_slot_def(p_slot).get("default_title", ""))
	else:
		title = CosmeticCatalog.get_title(p_item)
	var px := UiWardrobe.CARD3_NAME_PX
	_lines = UiStage.balance_lines(title, UiStage.font(900, px), px, UiWardrobe.CARD3.x - UiWardrobe.CARD3_PAD * 2.0 - 8.0)
	if _lines.size() > 2:
		var rest := " ".join(_lines.slice(1))
		_lines = PackedStringArray([_lines[0], UiShopLooks.ellipsize(rest, 900, px, UiWardrobe.CARD3.x - 28.0)])
	window.default_slot = p_slot
	worn = not p_worn
	set_worn(p_worn)


func set_worn(on: bool) -> void:
	if worn == on and window.item_id == item_id and not window.kind.is_empty():
		return
	worn = on
	window.configure(item_id, _fill())
	queue_redraw()
	_tags.queue_redraw()


func set_new(on: bool) -> void:
	if is_new == on:
		return
	is_new = on
	_tags.queue_redraw()


func is_default() -> bool:
	return item_id.is_empty()


## Upravo obučeno: izlog skoči (Pip `stage_hop`; Meadow / Album kao ItemPreview).
func show_worn() -> void:
	window.hop()


func name_lines() -> PackedStringArray:
	return _lines


func _fill() -> Color:
	return UiShopV2.CARD_YOURS if worn else UiShopV2.CARD


func _apply_state() -> void:
	if _press_tween != null and _press_tween.is_valid():
		_press_tween.kill()
	pivot_offset = size * 0.5
	var goal := Vector2.ONE * (UiShopV2.PRESS_SCALE if is_pressing() else 1.0)
	if not is_inside_tree():
		scale = goal
		return
	_press_tween = create_tween()
	_press_tween.tween_property(self, "scale", goal, T_PRESS).set_trans(Tween.TRANS_LINEAR)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	UiHomeV3.draw_panel(self, r, _fill(), UiWardrobe.CARD3_RADIUS, 4.0, UiShopV2.INK if worn else Color(UiShopV2.INK, 0.35),
		UiShopV2.SHADOW_CARD_Y * 0.6, UiShopV2.SHADOW_CARD)
	if worn:
		# Nošeno: prsten breskve unutar ruba (mockup `.wd-card.is-worn`).
		var ring := UiStage.box(Color.TRANSPARENT, UiWardrobe.CARD3_RADIUS - 4, 6, UiShopLooks.PEACH)
		ring.draw_center = false
		draw_style_box(ring, r.grow(-4.0))
	var px := float(UiWardrobe.CARD3_NAME_PX)
	var y := UiWardrobe.CARD3_PAD + UiWardrobe.CARD3_WINDOW_H + 12.0
	for line in _lines:
		UiHomeV3.draw_text(self, 900, px, line, Vector2(UiWardrobe.CARD3_PAD + 6.0, y), UiShopV2.INK)
		y += UiWardrobe.CARD3_NAME_LINE
	_draw_button()


## Dugme na dnu kartice (samo crtež — tap ide na cijelu karticu).
func _draw_button() -> void:
	var h := UiWardrobe.CARD3_BUTTON_H
	var b := Rect2(Vector2(UiWardrobe.CARD3_PAD + 4.0, size.y - UiWardrobe.CARD3_PAD - 4.0 - h), Vector2(size.x - UiWardrobe.CARD3_PAD * 2.0 - 8.0, h))
	var px := 34.0
	if worn:
		draw_style_box(UiShopV2.box(UiShopLooks.PEACH.lerp(Color.WHITE, 0.62), roundi(h * 0.5), 3, Color(UiShopV2.INK, 0.35)), b)
		var tw := UiHomeV3.text_w(900, px, UiWardrobe.WEARING_TEXT)
		var x := b.get_center().x - (tw + 34.0) * 0.5
		var cy := b.get_center().y
		draw_polyline(PackedVector2Array([Vector2(x + 2.0, cy + 1.0), Vector2(x + 10.0, cy + 9.0), Vector2(x + 24.0, cy - 7.0)]), UiShopV2.INK, 5.0, true)
		UiHomeV3.draw_text(self, 900, px, UiWardrobe.WEARING_TEXT, Vector2(x + 34.0, cy - px * 0.5), UiShopV2.INK)
		return
	draw_style_box(UiShopV2.box(Color(0.102, 0.102, 0.078, 0.18), roundi(h * 0.5)), Rect2(b.position + Vector2(0.0, 5.0), b.size))
	draw_style_box(UiShopV2.box(UiShopLooks.PEACH, roundi(h * 0.5), 3, UiShopV2.INK), b)
	var w := UiHomeV3.text_w(900, px, UiWardrobe.WEAR_TEXT)
	UiHomeV3.draw_text(self, 900, px, UiWardrobe.WEAR_TEXT, Vector2(b.get_center().x - w * 0.5, b.get_center().y - px * 0.5), UiShopV2.INK)


func _draw_tags() -> void:
	if is_new:
		UiShopLooks.draw_new_pill(_tags, Vector2(_tags.size.x * 0.5, 32.0), 26.0)
	if worn:
		UiShopLooks.draw_worn_badge(_tags, Vector2(_tags.size.x - 40.0, 40.0), 56.0)


## Za smokeove: isti put kao pravi tap (zvuk + signal).
func simulate_tap() -> void:
	if not disabled:
		_emit_clicked()

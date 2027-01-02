class_name WardrobeMoreCard
extends HubPressable

## Ormar · put u Shop (redizajn 2027-01, mockup `.wd-more`): isprekidana kartica na kraju mreže.
##   uska (1 ćelija): ikona Shopa u zlatnom krugu, „+4", „more in the Shop";
##   široka (2 ćelije, kad imaš samo osnovnu stvar — prazno stanje): „8 Pip looks in the Shop",
##   „Looks you get there show up here.", dugme „See them ›".
## Tap → Ormar `shop_requested(slot, "")` → Shop › Looks, ista kategorija. Ništa se ovdje ne prodaje.

signal shop_tapped(slot_id: String)

var slot_id: String = ""
var count: int = 0
var wide: bool = false
## Trail: red preko cijele širine (ispod prekidača).
var row: bool = false

var _icon: Texture2D


func _init() -> void:
	action_on_release = true
	clicked.connect(func() -> void: shop_tapped.emit(slot_id))


func setup(p_slot: String, n: int, p_wide: bool, p_row: bool = false) -> void:
	slot_id = p_slot
	count = n
	wide = p_wide
	row = p_row
	_icon = UiWardrobe.icon(UiWardrobe.ICON_SHOP)
	if row:
		custom_minimum_size = Vector2(UiWardrobe.CARD3.x * 3.0 + UiWardrobe.GRID3_GAP * 2.0, UiWardrobe.TRAIL_ROW_H * 0.82)
	elif wide:
		custom_minimum_size = Vector2(UiWardrobe.CARD3.x * 2.0 + UiWardrobe.GRID3_GAP, UiWardrobe.CARD3.y)
	else:
		custom_minimum_size = UiWardrobe.CARD3
	size = custom_minimum_size
	queue_redraw()


func _apply_state() -> void:
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if is_pressing():
		draw_style_box(UiStage.box(UiWardrobe.PRESSED_TINT, UiWardrobe.CARD3_RADIUS), r)
	UiHomeV3.draw_dashed_round_rect(self, r, float(UiWardrobe.CARD3_RADIUS), 4.0, UiWardrobe.DASH_EDGE)
	if row:
		_draw_row(r)
	elif wide:
		_draw_wide(r)
	else:
		_draw_narrow(r)


func _disc(c: Vector2, d: float) -> void:
	draw_circle(c, d * 0.5, UiShopLooks.GOLD)
	draw_arc(c, d * 0.5, 0.0, TAU, 36, UiShopV2.INK, 4.0, true)
	if _icon != null:
		var s := d * 0.58
		draw_texture_rect(_icon, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false)


func _draw_narrow(r: Rect2) -> void:
	var c := r.get_center()
	_disc(Vector2(c.x, r.position.y + 140.0), 128.0)
	var n := "+%d" % count
	var px := 64.0
	var w := UiHomeV3.text_w(900, px, n)
	UiHomeV3.draw_text(self, 900, px, n, Vector2(c.x - w * 0.5, r.position.y + 230.0), UiShopV2.INK)
	var f := UiStage.font(800, 32)
	var y := r.position.y + 312.0
	for line in UiStage.balance_lines(UiWardrobe.MORE_LINE, f, 32, r.size.x - 40.0):
		var lw := UiHomeV3.text_w(800, 32, line)
		UiHomeV3.draw_text(self, 800, 32.0, line, Vector2(c.x - lw * 0.5, y), UiShopV2.INK_SUB)
		y += 38.0


func _draw_wide(r: Rect2) -> void:
	_disc(Vector2(r.position.x + 120.0, r.get_center().y - 40.0), 150.0)
	var x := r.position.x + 230.0
	var w := r.size.x - 230.0 - 28.0
	var y := r.position.y + 96.0
	var f := UiStage.font(900, 46)
	for line in UiStage.balance_lines(WardrobeRules.more_title(slot_id, count), f, 46, w):
		UiHomeV3.draw_text(self, 900, 46.0, line, Vector2(x, y), UiShopV2.INK)
		y += 52.0
	y += 12.0
	var f2 := UiStage.font(800, 32)
	for line in UiStage.balance_lines(UiWardrobe.MORE_SUB, f2, 32, w):
		UiHomeV3.draw_text(self, 800, 32.0, line, Vector2(x, y), UiShopV2.INK_SUB)
		y += 40.0
	y += 20.0
	var cta := UiWardrobe.MORE_CTA
	var cw := UiHomeV3.text_w(900, 34, cta) + 56.0
	var b := Rect2(Vector2(x, y), Vector2(cw, 80.0))
	draw_style_box(UiShopV2.box(UiShopV2.INK, 40), b)
	UiHomeV3.draw_text(self, 900, 34.0, cta, Vector2(b.position.x + 28.0, b.get_center().y - 17.0), UiShopV2.CREAM)


func _draw_row(r: Rect2) -> void:
	_disc(Vector2(r.position.x + 90.0, r.get_center().y), 104.0)
	var x := r.position.x + 170.0
	UiHomeV3.draw_text(self, 900, 40.0, WardrobeRules.more_title(slot_id, count), Vector2(x, r.get_center().y - 44.0), UiShopV2.INK)
	UiHomeV3.draw_text(self, 800, 30.0, UiWardrobe.TRAIL_MORE_SUB, Vector2(x, r.get_center().y + 8.0), UiShopV2.INK_SUB)
	var cta := UiWardrobe.MORE_CTA
	var cw := UiHomeV3.text_w(900, 32, cta) + 48.0
	var b := Rect2(Vector2(r.end.x - 28.0 - cw, r.get_center().y - 36.0), Vector2(cw, 72.0))
	draw_style_box(UiShopV2.box(UiShopV2.INK, 36), b)
	UiHomeV3.draw_text(self, 900, 32.0, cta, Vector2(b.position.x + 24.0, b.get_center().y - 16.0), UiShopV2.CREAM)


## Za smokeove: isti put kao pravi tap (zvuk + signal).
func simulate_tap() -> void:
	if not disabled:
		_emit_clicked()

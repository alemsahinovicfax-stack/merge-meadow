class_name ShopToast
extends Control

## Shop · toast (U0a, iz shop_screen `_Toast`): pilula sistema s mint ✓ (PopupToast, design_handoff_popups
## S1), centrirana u svom okviru. Tih (bez zvuka), jedan po jedan — novi tekst odmah zamijeni stari.
## Alfa 0,2 ulaz · 1,6 drži · 0,25 izlaz, linearno; isto i uz Reduce motion (nema pomaka ni skale).
## Položaj (K4): podrazumijevano svoj okvir `home_rect` (školjka: stari TOAST_RECT, „bottom");
## `show_text(t, above)` s pravougaonikom (koordinate roditelja) stavi toast iznad njega —
## npr. iznad bine sheeta u Looksu.

const T_IN := 0.2
const T_OUT := 0.25
## Razmak između toasta i elementa iznad kojeg stoji.
const GAP_ABOVE := 24.0

var text: String = ""
var home_rect: Rect2 = Rect2()
var _tw: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Podrazumijevano mjesto i veličina okvira (K4 „bottom").
func set_home(rect: Rect2) -> void:
	home_rect = rect
	position = rect.position
	size = rect.size


func show_text(t: String, above: Rect2 = Rect2()) -> void:
	_place(above)
	text = t
	visible = true
	modulate.a = 0.0
	queue_redraw()
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "modulate:a", 1.0, T_IN)
	_tw.tween_interval(UiShopV2.T_TOAST)
	_tw.tween_property(self, "modulate:a", 0.0, T_OUT)
	_tw.tween_callback(hide)


func is_showing() -> bool:
	return visible


func get_text() -> String:
	return text if visible else ""


func _place(above: Rect2) -> void:
	var box := home_rect.size if home_rect.has_area() else size
	if not above.has_area():
		if home_rect.has_area():
			position = home_rect.position
			size = home_rect.size
		return
	size = box
	position = Vector2(above.get_center().x - box.x * 0.5, above.position.y - GAP_ABOVE - box.y)


## S1 · toast sistema (design_handoff_popups): pilula s mint ✓, centrirana u svom okviru.
func _draw() -> void:
	var w := PopupToast.pill_width(text, true)
	PopupToast.draw_pill(self, Rect2((size.x - w) * 0.5, (size.y - UiPopups.TOAST_H) * 0.5, w, UiPopups.TOAST_H), text, null, "check")

class_name JournalButton
extends HubPressable

## Dugme Journala (kit `.jr-btn`): gold (Collect), peach (Unlock / Wreath), mint, ghost (See it on Home,
## See in the Shop). Lice ide 4 px dolje dok je prst na njemu, sjena nestane (kao dugmad kita).
## Radnja na puštanje (O2), i u skrol listi i van nje. Crta se jednom po promjeni stanja.

const KIND_GOLD := "gold"
const KIND_PEACH := "peach"
const KIND_MINT := "mint"
const KIND_GHOST := "ghost"

const FILL := {
	"gold": Color("#FFD56B"), "peach": Color("#FFB88C"), "mint": Color("#A8E6CF"), "ghost": Color("#FFF8F0"),
}
const EDGE := {
	"gold": Color("#D6A82F"), "peach": Color("#E08A5C"), "mint": Color("#5FB98E"), "ghost": Color(0.176, 0.204, 0.212, 0.3),
}
const RADIUS := 37
const BORDER := 7
const SHADOW := 11.0
const SHADOW_GHOST := 8.0
const ICON := 59.0
const GAP := 16.0
const PAD_X := 37.0
const COUNT_H := 59.0
const COUNT_FONT := 35

var kind: String = KIND_GHOST:
	set(value):
		kind = value
		queue_redraw()
var text: String = "":
	set(value):
		text = value
		_refit()
var icon: Texture2D = null:
	set(value):
		icon = value
		_refit()
var font_px: int = UiJournal.BTN_FONT
## Ne prati tekst: širinu postavlja roditelj (široko dugme).
var fixed_width: bool = false
var _down: bool = false


func _init() -> void:
	action_on_release = true
	mouse_filter = Control.MOUSE_FILTER_STOP


static func make(p_kind: String, p_text: String, p_icon: Texture2D = null, height: float = UiJournal.BTN_H, px: int = UiJournal.BTN_FONT) -> JournalButton:
	var b := JournalButton.new()
	b.kind = p_kind
	b.font_px = px
	b.icon = p_icon
	b.size.y = height
	b.custom_minimum_size.y = height
	b.text = p_text
	return b


func content_width() -> float:
	var w := UiStage.text_w(UiStage.font(900, font_px), font_px, text)
	if icon != null:
		w += ICON + GAP
	return w + PAD_X * 2.0


func _refit() -> void:
	if not fixed_width:
		size.x = content_width()
		custom_minimum_size.x = size.x
	queue_redraw()


func _apply_state() -> void:
	var d := is_pressing() and not disabled
	if _down != d:
		_down = d
		queue_redraw()


func _draw() -> void:
	var sh := SHADOW_GHOST if kind == KIND_GHOST else SHADOW
	var face_h := size.y - sh
	var dy := sh * 0.4 if _down else 0.0
	if not _down:
		draw_style_box(_box("sh" + kind, Color(0.102, 0.102, 0.078, 0.16 if kind == KIND_GHOST else 0.28), 0, Color.TRANSPARENT), Rect2(Vector2(0.0, sh), Vector2(size.x, face_h)))
	var face := Rect2(Vector2(0.0, dy), Vector2(size.x, face_h))
	draw_style_box(_box(kind, FILL.get(kind, FILL[KIND_GHOST]), BORDER, EDGE.get(kind, EDGE[KIND_GHOST])), face)
	var font := UiStage.font(900, font_px)
	var tw := UiStage.text_w(font, font_px, text)
	var total := tw + (ICON + GAP if icon != null else 0.0)
	var x := (size.x - total) * 0.5
	if icon != null:
		draw_texture_rect(icon, Rect2(Vector2(x, face.position.y + (face_h - ICON) * 0.5), Vector2(ICON, ICON)), false)
		x += ICON + GAP
	var ink := UiJournal.INK if not disabled else Color(UiJournal.INK, 0.45)
	UiStage.draw_text_centered(self, font, font_px, text, Rect2(Vector2(x, face.position.y), Vector2(tw, face_h)), ink)


static var _boxes: Dictionary = {}


static func _box(key: String, fill: Color, border: int, edge: Color) -> StyleBoxFlat:
	if _boxes.has(key):
		return _boxes[key] as StyleBoxFlat
	var sb := UiStage.box(fill, RADIUS, border, edge)
	_boxes[key] = sb
	return sb

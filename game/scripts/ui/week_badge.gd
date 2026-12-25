class_name WeekBadge
extends Control

## Build 24 · E3 — mali bedž sjemenke sedmice: `This week` u Journalu, `Week` na pločici korpe
## (dizajn-sljedeci-talas § 8.4 ekrani 4 i 5). Isti stil svuda: pilula #FFE8B8 (kao oblačić i
## naljepnica „This week“), rub 3 ink, tekst 900. Art kasnije iz cd-brief-ui-paket § 3.2.

const S_THIS_WEEK := "This week"
const S_WEEK := "Week"
const FILL := Color("#FFE8B8")
const INK := Color("#1a1a14")
const BORDER := 3.0
const PAD_X := 14.0

var text: String = S_THIS_WEEK:
	set(value):
		text = value
		_fit()
var font_px: int = 26:
	set(value):
		font_px = value
		_fit()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit()


func _fit() -> void:
	custom_minimum_size = badge_size(text, font_px)
	size = custom_minimum_size
	queue_redraw()


static func badge_size(p_text: String, px: int) -> Vector2:
	var h := float(px) + 16.0
	return Vector2(ceilf(UiHomeV3.text_w(900, px, p_text, 0.0, true) + PAD_X * 2.0), h)


## Crta bedž s gornjim lijevim uglom u `at` (za _draw pločica koje nisu Control stablo).
static func draw_at(ci: CanvasItem, at: Vector2, p_text: String, px: int) -> Vector2:
	var sz := badge_size(p_text, px)
	var r := sz.y * 0.5
	var sb := StyleBoxFlat.new()
	sb.bg_color = FILL
	sb.set_corner_radius_all(int(r))
	sb.set_border_width_all(int(BORDER))
	sb.border_color = INK
	sb.corner_detail = 12
	sb.anti_aliasing = true
	ci.draw_style_box(sb, Rect2(at, sz))
	UiHomeV3.draw_text(ci, 900, px, p_text, at + Vector2(PAD_X, (sz.y - float(px)) * 0.5), INK, 0.0, true)
	return sz


func _draw() -> void:
	draw_at(self, Vector2.ZERO, text, font_px)

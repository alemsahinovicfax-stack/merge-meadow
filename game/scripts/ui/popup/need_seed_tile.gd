class_name NeedSeedTile
extends Control

## A3 · pločica u „You need more seeds!" (design_handoff_popups): 264 × 244, bijela, rub 3 ink 18 %,
## radius 32; crtež sjemena iz igre i 4 tačke napretka (44 × 22, mint = imaš) umjesto teksta „n/4".
## FIX-TEL-8d: crtež stoji na disku boje rariteta vrste (UiPalette: plava / ljubičasta / zlatna).

const SET_SIZE := 4
const ART_BOX := 124.0   # 8d: unutar diska 164 (bilo 168 bez diska)
const ART_CY := 92.0
const DOTS_Y := 190.0
const DOT_GAP := 10.0
const DISC := 164.0
const DISC_BORDER := 4

var type_id: String = ""
var have: int = 0
var rarity: int = 1
var _disc_style: StyleBoxFlat


func setup(p_type: String, p_have: int) -> NeedSeedTile:
	type_id = p_type
	have = p_have
	rarity = SeedCatalog.rarity(p_type)
	_disc_style = UiPalette.rarity_frame_style(rarity, int(DISC * 0.5), DISC_BORDER)
	name = "NeedSeedTile_%s" % p_type
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(UiPopups.NEED_TILE)
	add_to_group(UiPalette.RARITY_MARK_GROUP)
	queue_redraw()
	return self


func get_type_id() -> String:
	return type_id


func get_rarity() -> int:
	return rarity


func get_disc_color() -> Color:
	return _disc_style.bg_color if _disc_style != null else Color.TRANSPARENT


func get_count_label_text() -> String:
	return "%d/%d" % [mini(have, SET_SIZE), SET_SIZE]


func _draw() -> void:
	draw_style_box(UiPopups.need_tile(), Rect2(Vector2.ZERO, size))
	if _disc_style != null:
		var c := Vector2(size.x * 0.5, ART_CY)
		draw_style_box(_disc_style, Rect2(c - Vector2(DISC, DISC) * 0.5, Vector2(DISC, DISC)))
	UiPopups.draw_flower(self, Vector2(size.x * 0.5, ART_CY), type_id, 1, ART_BOX)
	if _disc_style != null:
		# Build 24 · K10: znak rijetkosti na rubu diska.
		var disc := Rect2(Vector2(size.x * 0.5, ART_CY) - Vector2(DISC, DISC) * 0.5, Vector2(DISC, DISC))
		UiPalette.draw_rarity_mark(self, UiPalette.rarity_mark_center_on_disc(disc), rarity, UiPalette.RARITY_MARK_SIZE)
	var dot := Vector2(UiPopups.NEED_DOT)
	var w := dot.x * SET_SIZE + DOT_GAP * (SET_SIZE - 1)
	var x := (size.x - w) * 0.5
	for i in SET_SIZE:
		draw_style_box(UiPopups.need_dot(i < have), Rect2(Vector2(x, DOTS_Y), dot))
		x += dot.x + DOT_GAP

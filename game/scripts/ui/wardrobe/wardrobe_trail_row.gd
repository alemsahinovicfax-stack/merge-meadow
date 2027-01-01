class_name WardrobeTrailRow
extends HubPressable

## Ormar · Trail red (redizajn 2027-01, mockup `.wd-row`, garderoba-plan § 3.5): sličica ukrasa na nebu i
## travi (ItemPreview „trail"), ime 42/900, stanje 30/800 („On · shows in runs" / „Off"; sezonski:
## „On · Frost Orchard runs") i prekidač desno — isti kao u Settingsu (UiSettings: 168 × 96, dugme 76,
## mint / #E3DCD3, 0,15 s; Reduce motion: odmah). Cijeli red je dugme (radnja na puštanje, O2): tap
## javlja `toggled_to`, a stanje se mijenja tek kad Ormar potvrdi (set_on) — WardrobeTrail drži istinu.

signal toggled_to(item_id: String, on: bool)

var item_id: String = ""
var on: bool = false
var season_title: String = ""
var thumb: ItemPreview

var _knob: float = 0.0
var _tween: Tween


func _init() -> void:
	tap_sfx = ""
	action_on_release = true
	custom_minimum_size = Vector2(UiWardrobe.CARD3.x * 3.0 + UiWardrobe.GRID3_GAP * 2.0, UiWardrobe.TRAIL_ROW_H)
	size = custom_minimum_size
	thumb = ItemPreview.new()
	thumb.name = "DecorThumb"
	thumb.preview_size = ItemPreview.SIZE_THUMB
	add_child(thumb)
	clicked.connect(func() -> void: toggled_to.emit(item_id, not on))


func setup(p_item: String, p_on: bool, p_season_title: String) -> void:
	item_id = p_item
	season_title = p_season_title
	var t := (UiWardrobe.TRAIL_ROW_H - UiWardrobe.TRAIL_THUMB) * 0.5
	thumb.position = Vector2(t, t)
	thumb.size = Vector2(UiWardrobe.TRAIL_THUMB, UiWardrobe.TRAIL_THUMB)
	thumb.set_frame(3.0, 26.0, Color(UiShopV2.INK, 0.6), _fill_for(p_on))
	var season := WardrobeTrail.season_of(p_item)
	thumb.configure("trail", CosmeticCatalog.get_look(p_item), {}, season if not season.is_empty() else UiShopLooks.home_season(p_item))
	set_on(p_on, false)


func set_on(p_on: bool, animated: bool = true) -> void:
	on = p_on
	thumb.set_frame(3.0, 26.0, Color(UiShopV2.INK, 0.6), _fill_for(on))
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var goal := 1.0 if on else 0.0
	if not animated or not is_inside_tree() or UiMotion.on():
		_set_knob(goal)
		return
	_tween = create_tween()
	_tween.tween_method(_set_knob, _knob, goal, UiSettings.TOGGLE_SEC).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func state_text() -> String:
	return WardrobeRules.trail_state_text(on, season_title)


func _set_knob(v: float) -> void:
	_knob = v
	queue_redraw()


func _fill_for(p_on: bool) -> Color:
	return UiShopV2.CARD_YOURS if p_on else UiShopV2.CARD


func _apply_state() -> void:
	queue_redraw()


func _draw() -> void:
	var down := 3.0 if is_pressing() else 0.0
	var r := Rect2(Vector2(0.0, down), size)
	UiHomeV3.draw_panel(self, r, _fill_for(on), 40.0, 4.0, UiShopV2.INK if on else Color(UiShopV2.INK, 0.35),
		0.0 if down > 0.0 else 6.0, UiShopV2.SHADOW_CARD)
	var x := UiWardrobe.TRAIL_ROW_H + 8.0
	UiHomeV3.draw_text(self, 900, 42.0, CosmeticCatalog.get_title(item_id), Vector2(x, r.position.y + 40.0), UiShopV2.INK)
	var col := UiShopV2.OK_INK if on else UiShopV2.INK_SUB
	UiHomeV3.draw_text(self, 800, 30.0, state_text(), Vector2(x, r.position.y + 98.0), col)
	_draw_toggle(Rect2(Vector2(size.x - 32.0 - UiSettings.TOGGLE.x, r.position.y + (size.y - UiSettings.TOGGLE.y) * 0.5), UiSettings.TOGGLE))


func _draw_toggle(t: Rect2) -> void:
	var fill := UiSettings.OFF.lerp(UiSettings.ON, _knob)
	draw_style_box(UiStage.box(fill, int(t.size.y * 0.5), 4, UiShopV2.INK), t)
	var d := float(UiSettings.KNOB_D)
	var x0 := t.position.x + float(UiSettings.KNOB_INSET)
	var x1 := t.end.x - float(UiSettings.KNOB_INSET) - d
	var c := Vector2(lerpf(x0, x1, _knob) + d * 0.5, t.get_center().y)
	draw_circle(c, d * 0.5, UiSettings.THUMB)
	draw_arc(c, d * 0.5, 0.0, TAU, 32, UiShopV2.INK, 3.0, true)
	if _knob > 0.5:
		var a := Color(UiShopV2.INK, (_knob - 0.5) * 2.0)
		draw_polyline(PackedVector2Array([c + Vector2(-13, 1), c + Vector2(-4, 10), c + Vector2(13, -9)]), a, 6.0, true)


## Za smokeove: isti put kao pravi tap (zvuk + signal).
func simulate_tap() -> void:
	if not disabled:
		_emit_clicked()

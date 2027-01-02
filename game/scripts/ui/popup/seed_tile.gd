class_name SeedTile
extends HubPressable

## FIX-TEL-8e · pločica u sheetu korpe: 328 × 400, radius 32, bijela s blagim rubom.
## Gore ploča crteža 292 × 216 u BOJI RARITETA (UiPalette: plava 1 · ljubičasta 2 · zlatna 3) s
## pravim T3 crtežom 184 (PlantIcon, isti kao korpa na polju); ime 38/900 (do dva reda);
## FIX-TEL-9g: bez „N in bag" (vlasnik: nepotrebno) — samo izabrana pločica dolje ima mint čip
## „+20%" (isti kao na korpi na polju). Bez zvjezdica i bez zlatnog okvira za svaku vrstu.
## Izabrana: debeli ink rub 6 + mint ✓ 64 na uglu ploče + čip bonusa. Zaključana: siva ploča s katancem.
## Tap = izbor (zaključana ne reaguje).

const PICKER_ICON := preload("res://scripts/ui/home_basket_picker_icon.gd")
const PLATE := Rect2(18, 18, 292, 216)
const ART := 184.0
const NAME_TOP := 250.0
const NAME_PX := 38
const NAME_MAX_W := 296.0
const BONUS_PX := 32
const BONUS_H := 50.0
const BONUS_PAD := 22.0
const BONUS_BOTTOM := 22.0
const CHECK := 64.0

var type_id: String = ""
var display_name: String = ""
var rarity: int = 1
var locked: bool = false
var chosen: bool = false
## Bonus korpe u % na čipu izabrane pločice; 0 = bez čipa.
var bonus_pct: int = 0
## Ime vrste (bez zvjezdica) — smoke testovi ga čitaju.
var label_text: String = ""
## Build 24 · E3: sjemenka sedmice — bedž „Week“ u donjem lijevom uglu ploče (gornji lijevi je
## za znak rijetkosti, gornji desni za ✓).
var week: bool = false
const WEEK_PX := 26
const WEEK_INSET := 10.0

var _icon: Control


func setup(p_type: String, p_name: String, p_rarity: int, p_locked: bool, p_chosen: bool, p_bonus_pct: int = 0) -> SeedTile:
	type_id = p_type
	display_name = p_name
	rarity = clampi(p_rarity, 1, 3)
	locked = p_locked
	chosen = p_chosen and not p_locked
	bonus_pct = maxi(0, p_bonus_pct)
	label_text = p_name
	name = "SeedTile_%s" % p_type
	set_meta("seed_type_id", p_type)
	set_meta("rarity", rarity)
	add_to_group(UiPalette.RARITY_MARK_GROUP)
	custom_minimum_size = Vector2(UiPopups.SEED_TILE)
	disabled = locked
	if _icon == null and not locked:
		_icon = PICKER_ICON.new()
		_icon.name = "PlantIcon"
		_icon.set("icon_side", ART)
		_icon.set("type_id", p_type)
		add_child(_icon)
	_layout_icon()
	queue_redraw()
	return self


func set_week(on: bool) -> SeedTile:
	week = on and not locked
	queue_redraw()
	return self


func is_locked() -> bool:
	return locked


func is_chosen() -> bool:
	return chosen


## Tekst čipa ispod imena („+20%") — samo na izabranoj pločici; smoke ga čita.
func bonus_text() -> String:
	if not chosen or locked or bonus_pct <= 0:
		return ""
	return UiPopups.S_BASKET_TILE_BONUS % bonus_pct


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout_icon()


func _plate_rect(dy: float = 0.0) -> Rect2:
	var p := PLATE
	p.size.x = size.x - PLATE.position.x * 2.0
	p.position.y += dy
	return p


func _layout_icon() -> void:
	if _icon == null:
		return
	var dy := 4.0 if is_pressing() and not locked else 0.0
	_icon.position = _plate_rect(dy).get_center() - Vector2(ART, ART) * 0.5
	_icon.size = Vector2(ART, ART)


func _apply_state() -> void:
	_layout_icon()
	queue_redraw()


func _draw() -> void:
	var state := "locked" if locked else ("chosen" if chosen else "open")
	var dy := 4.0 if is_pressing() and not locked else 0.0
	draw_style_box(UiPopups.seed_tile(state), Rect2(Vector2(0, dy), size))
	var plate := _plate_rect(dy)
	draw_style_box(UiPopups.seed_frame(locked, rarity), plate)
	if not locked:
		# Build 24 · K10: znak rijetkosti u gornjem lijevom uglu ploče (crtež je u sredini, ne pokriva ga).
		UiPalette.draw_rarity_mark(self, UiPalette.rarity_mark_center_in_rect(plate), rarity, UiPalette.RARITY_MARK_SIZE)
	if locked:
		UiPopups.draw_icon(self, UiPopups.icon("icon_lock"), plate.get_center(), 80.0)
	var ink := UiPopups.INK_SOFT if locked else UiPopups.OUTLINE
	var lines := UiPopups.wrap_lines(900, NAME_PX, display_name, NAME_MAX_W)
	var y := NAME_TOP + dy + (0.0 if lines.size() > 1 else 20.0)
	for line in lines:
		var lw := UiPopups.text_w(900, NAME_PX, line)
		UiPopups.draw_text(self, 900, NAME_PX, line, Vector2((size.x - lw) * 0.5, y), ink)
		y += NAME_PX + 2.0
	var bonus := bonus_text()
	if not bonus.is_empty():
		var tw := UiPopups.text_w(900, BONUS_PX, bonus)
		var chip := Rect2((size.x - tw) * 0.5 - BONUS_PAD, size.y - BONUS_BOTTOM - BONUS_H + dy, tw + BONUS_PAD * 2.0, BONUS_H)
		draw_style_box(UiPopups._box(UiPopups.MINT, int(BONUS_H / 2.0), 3), chip)
		UiPopups.draw_text(self, 900, BONUS_PX, bonus, Vector2(chip.position.x + BONUS_PAD, chip.get_center().y - BONUS_PX * 0.5), UiPopups.OUTLINE)
	if week:
		var bh := WeekBadge.badge_size(WeekBadge.S_WEEK, WEEK_PX).y
		WeekBadge.draw_at(self, Vector2(plate.position.x + WEEK_INSET, plate.end.y - bh - WEEK_INSET), WeekBadge.S_WEEK, WEEK_PX)
	if chosen:
		var c := Vector2(plate.end.x - 14.0, plate.position.y + 14.0)
		draw_style_box(UiPopups._box(UiPopups.MINT, int(CHECK / 2.0), 4), Rect2(c - Vector2(CHECK, CHECK) * 0.5, Vector2(CHECK, CHECK)))
		UiPopups.draw_check(self, c, 34.0, UiPopups.OUTLINE, 6.0)

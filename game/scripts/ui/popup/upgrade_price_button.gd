class_name UpgradePriceButton
extends HubPressable

## FIX-TEL-8e · dugme cijene boosta (sheet nadogradnji). Dugme 300 × 132, ispod njega red „Need …".
## [disk boje RARITETA cvijeta (UiPalette) s crtežom T3] „×N" iznad coin cijene.
## Stanja: can (peach, tvrda sjena) · short (sivo; ono što fali na rozoj pilulici + „Need 8 ✿ · 150 ◎"
## ispod) · max (mint, ✓ Max, bez sjene) · done (mint ✓ Done, kratko poslije kupovine).
## Boja dugmeta NE prati tier ni raritet — raritet nosi samo disk iza cvijeta.

const BTN_H := 132.0
const HINT_GAP := 10.0
const HINT_H := 36.0
const DISC := 100.0
const ART := 86.0
const GAP := 16.0
const COUNT_PX := 46
const COIN_PX := 36
const COIN_ICON := 34.0
const HINT_PX := 30
const HINT_ICON := 32.0
const SHORT_PILL := Color("#FFCCD5")

const STATE_CAN := "can"
const STATE_SHORT := "short"
const STATE_MAX := "max"
const STATE_DONE := "done"

var state: String = STATE_CAN
## „×10" / „Max" / „Done" — smoke testovi čitaju `label`.
var label: String = ""
var flower_type: String = ""
var flower_rarity: int = 2
var coin_text: String = ""
var need_flowers: int = 0
var need_coins: int = 0

var _nudge: Tween = null
var _nudge_x0: float = 0.0


func _ready() -> void:
	super()
	tap_sfx = ""
	add_to_group(UiPalette.RARITY_MARK_GROUP)
	custom_minimum_size = Vector2(UiPopups.UPGRADE_BTN.x, BTN_H + HINT_GAP + HINT_H)


## Cijena: `need_*` > 0 znači da toga fali (dugme sivo, ali tap i dalje javlja „ne može").
func set_price(p_flower: String, p_rarity: int, flower_cost: int, coin_cost: int, p_need_flowers: int, p_need_coins: int) -> void:
	flower_type = p_flower
	flower_rarity = p_rarity
	label = "×%d" % flower_cost
	coin_text = str(coin_cost)
	need_flowers = maxi(0, p_need_flowers)
	need_coins = maxi(0, p_need_coins)
	state = STATE_CAN if need_flowers == 0 and need_coins == 0 else STATE_SHORT
	disabled = false
	queue_redraw()


func set_max() -> void:
	_set_final(STATE_MAX, UiPopups.S_UPGRADE_MAX)


func set_done() -> void:
	_set_final(STATE_DONE, UiPopups.S_UPGRADE_DONE)


func _set_final(p_state: String, p_label: String) -> void:
	state = p_state
	label = p_label
	need_flowers = 0
	need_coins = 0
	coin_text = ""
	disabled = true
	queue_redraw()


func has_hint() -> bool:
	return state == STATE_SHORT


func hint_text() -> String:
	if not has_hint():
		return ""
	var parts: PackedStringArray = []
	if need_flowers > 0:
		parts.append("%d flowers" % need_flowers)
	if need_coins > 0:
		parts.append("%d coins" % need_coins)
	return "Need %s" % " + ".join(parts)


## Tap na sivo dugme: shake (uz „denied" zvuk iz main_menu). FIX-TEL-9d: isti obrazac kao Shop
## „fali coina" (−12 / 12 / −8 / 8 / 0, 0,32 s; ranije ±8 / 0,18 s) — vidi se da se završi prije
## prelaza u Camp. Vraća trajanje shakea (0 = nije ga bilo: Reduce motion ili van stabla).
func nudge() -> float:
	if not UiMotion.fx() or not is_inside_tree():
		return 0.0
	if _nudge != null and _nudge.is_valid():
		_nudge.kill()
		position.x = _nudge_x0
	_nudge_x0 = position.x
	_nudge = create_tween()
	var step := UiCamp.T_MISSING_SHAKE / float(UiCamp.MISSING_SHAKE.size())
	for dx in UiCamp.MISSING_SHAKE:
		_nudge.tween_property(self, "position:x", _nudge_x0 + dx, step)
	return UiCamp.T_MISSING_SHAKE


func button_rect() -> Rect2:
	var top := 0.0 if has_hint() else (size.y - BTN_H) * 0.5
	return Rect2(0.0, top, size.x, BTN_H)


func _apply_state() -> void:
	queue_redraw()


func _draw() -> void:
	var r := button_rect()
	var press := is_pressing() and not disabled
	if press:
		r.position.y += 6.0
	var sb: StyleBoxFlat
	match state:
		STATE_CAN:
			sb = UiPopups.button("primary")
		STATE_SHORT:
			sb = UiPopups.button("disabled")
		_:
			sb = UiPopups.button("done")
	if press:
		sb = UiPopups.button_pressed(sb)
	draw_style_box(sb, r)
	var ink := UiPopups.OUTLINE
	if state == STATE_MAX or state == STATE_DONE:
		var lw := UiPopups.text_w(900, 46, label)
		var cw := 40.0 + 14.0 + lw
		var x0 := r.position.x + (r.size.x - cw) * 0.5
		var cy0 := r.get_center().y
		UiPopups.draw_check(self, Vector2(x0 + 20.0, cy0), 40.0, ink, 7.0)
		UiPopups.draw_text(self, 900, 46, label, Vector2(x0 + 54.0, cy0 - 23.0), ink)
		return
	_draw_price(r, ink)
	if has_hint():
		_draw_hint(Rect2(0.0, BTN_H + HINT_GAP, size.x, HINT_H))


## Raspored cijene: disk cvijeta, x kolone brojeva, centar ikone coina (lokalno, bez pritiska).
func _price_layout(r: Rect2) -> Dictionary:
	var w_count := UiPopups.text_w(900, COUNT_PX, label)
	var w_coin := COIN_ICON + 6.0 + UiPopups.text_w(900, COIN_PX, coin_text)
	var col_w := maxf(w_count, w_coin)
	var x := r.position.x + (r.size.x - (DISC + GAP + col_w)) * 0.5
	var cy := r.get_center().y
	var col_x := x + DISC + GAP
	var y2 := cy + 8.0
	return {
		"disc": Rect2(x, cy - DISC * 0.5, DISC, DISC), "col_x": col_x, "w_count": w_count,
		"w_coin": w_coin, "coin": Vector2(col_x + COIN_ICON * 0.5, y2 + (COIN_PX - COIN_ICON) * 0.5 + 1.0 + COIN_ICON * 0.5),
	}


## Build 24 #17: odakle polijeću cvjetići i coin pri kupovini (lokalne koordinate dugmeta).
func flower_point() -> Vector2:
	return (_price_layout(button_rect())["disc"] as Rect2).get_center()


func coin_point() -> Vector2:
	return _price_layout(button_rect())["coin"]


func _draw_price(r: Rect2, ink: Color) -> void:
	var lay := _price_layout(r)
	var w_count: float = lay["w_count"]
	var w_coin: float = lay["w_coin"]
	var cy := r.get_center().y
	var disc: Rect2 = lay["disc"]
	draw_style_box(UiPalette.rarity_frame_style(flower_rarity, int(DISC * 0.5), 4), disc)
	UiPopups.draw_flower(self, disc.get_center(), flower_type, 3, ART)
	# Build 24 · K10: znak rijetkosti na rubu diska (mala pločica: 24).
	UiPalette.draw_rarity_mark(self, UiPalette.rarity_mark_center_on_disc(disc), flower_rarity, UiPalette.RARITY_MARK_SMALL)
	var x: float = lay["col_x"]
	var y1 := cy - 48.0
	if need_flowers > 0:
		_pill(Rect2(x - 10.0, y1 - 2.0, w_count + 20.0, COUNT_PX + 6.0))
	UiPopups.draw_text(self, 900, COUNT_PX, label, Vector2(x, y1), ink)
	var y2 := cy + 8.0
	if need_coins > 0:
		_pill(Rect2(x - 10.0, y2 - 4.0, w_coin + 20.0, COIN_PX + 8.0))
	var coin := UiAssets.get_chrome_icon("icon_coin")
	if coin:
		draw_texture_rect(coin, Rect2(Vector2(x, y2 + (COIN_PX - COIN_ICON) * 0.5 + 1.0), Vector2(COIN_ICON, COIN_ICON)), false)
	UiPopups.draw_text(self, 900, COIN_PX, coin_text, Vector2(x + COIN_ICON + 6.0, y2), ink)


## „Need 8 [cvijet] · 150 [coin]" — ikone kažu čega fali, broj koliko.
func _draw_hint(r: Rect2) -> void:
	var ink := UiPopups.INK_SOFT
	var segs: Array = []   # [tekst | ikona]
	segs.append("Need")
	if need_flowers > 0:
		segs.append(str(need_flowers))
		segs.append("@flower")
	if need_coins > 0:
		if need_flowers > 0:
			segs.append("·")
		segs.append(str(need_coins))
		segs.append("@coin")
	var space := 8.0
	var total := 0.0
	for s in segs:
		total += (HINT_ICON if str(s).begins_with("@") else UiPopups.text_w(900, HINT_PX, str(s))) + space
	total -= space
	var x := r.position.x + (r.size.x - total) * 0.5
	var cy := r.get_center().y
	for s in segs:
		var t := str(s)
		if t == "@flower":
			var d := Rect2(x, cy - HINT_ICON * 0.5, HINT_ICON, HINT_ICON)
			draw_style_box(UiPalette.rarity_frame_style(flower_rarity, int(HINT_ICON * 0.5), 2), d)
			UiPopups.draw_flower(self, d.get_center(), flower_type, 3, HINT_ICON * 0.86)
			x += HINT_ICON + space
		elif t == "@coin":
			var coin := UiAssets.get_chrome_icon("icon_coin")
			if coin:
				draw_texture_rect(coin, Rect2(Vector2(x, cy - HINT_ICON * 0.5), Vector2(HINT_ICON, HINT_ICON)), false)
			x += HINT_ICON + space
		else:
			UiPopups.draw_text(self, 900, HINT_PX, t, Vector2(x, cy - HINT_PX * 0.5), ink)
			x += UiPopups.text_w(900, HINT_PX, t) + space


func _pill(rect: Rect2) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = SHORT_PILL
	s.set_corner_radius_all(int(rect.size.y * 0.5))
	s.anti_aliasing = true
	draw_style_box(s, rect)

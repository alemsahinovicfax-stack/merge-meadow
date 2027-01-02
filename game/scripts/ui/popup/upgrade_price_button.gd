class_name UpgradePriceButton
extends HubPressable

## FIX-TEL-8e · dugme cijene boosta na Home Boosts sheetu (jedan tap kupuje — odluka 15).
## Krug 8 (U3b, vlasnik 2026-12-29: „da izgleda kao u Shopu"): lice je ISTO kao Shop dugme traka —
## BoostBuyButton.draw_face (zlatna pilula, disk cvijeta + broj │ coin + cijena; fali = ravno, ikone
## blijede; Max = svijetla mint „✓ Max"; kupljeno = mint „✓ Lv N" + prsten). Puna širina kolone kartice.
## API ostaje (testovi i main_menu): state can / short / max / done, `label` („×10" / „Max" / …),
## need_flowers / need_coins, has_hint / hint_text, nudge(), flower_point / coin_point (let #17).
## Red „Need …" više nije ispod dugmeta: šta fali kartica crta kao isprekidani chip „2 / 5" (Camp ghost).

const FACE_H := 122.0
const FONT_PX := 48.0

const STATE_CAN := "can"
const STATE_SHORT := "short"
const STATE_MAX := "max"
const STATE_DONE := "done"

var state: String = STATE_CAN
## „×10" / „Max" / „Lv 2" — smoke testovi čitaju `label`.
var label: String = ""
var flower_type: String = ""
var flower_rarity: int = 2
var flower_cost: int = 0
var coin_cost: int = 0
var coin_text: String = ""
var need_flowers: int = 0
var need_coins: int = 0

var _nudge: Tween = null
var _nudge_x0: float = 0.0
var _ring_k: float = -1.0
var _ring_tween: Tween = null


func _ready() -> void:
	super()
	tap_sfx = ""
	add_to_group(UiPalette.RARITY_MARK_GROUP)
	custom_minimum_size = Vector2(UiPopups.UPGRADE_BTN.x, FACE_H + UiCoinPrice.SHADOW_Y + 2.0)


## Cijena: `need_*` > 0 znači da toga fali (dugme sivo, ali tap i dalje javlja „ne može").
func set_price(p_flower: String, p_rarity: int, p_flower_cost: int, p_coin_cost: int, p_need_flowers: int, p_need_coins: int) -> void:
	var p_need_f := maxi(0, p_need_flowers)
	var p_need_c := maxi(0, p_need_coins)
	var p_state := STATE_CAN if p_need_f == 0 and p_need_c == 0 else STATE_SHORT
	if state == p_state and flower_type == p_flower and flower_cost == p_flower_cost and coin_cost == p_coin_cost \
			and need_flowers == p_need_f and need_coins == p_need_c and not disabled:
		return
	flower_type = p_flower
	flower_rarity = p_rarity
	flower_cost = p_flower_cost
	coin_cost = p_coin_cost
	label = "×%d" % p_flower_cost
	coin_text = str(p_coin_cost)
	need_flowers = p_need_f
	need_coins = p_need_c
	state = p_state
	disabled = false
	queue_redraw()


func set_max() -> void:
	_set_final(STATE_MAX, UiPopups.S_UPGRADE_MAX)


## Kupljeno jednim tapom: „✓ Lv N" (kao Shop) + prsten 0,42 s; `p_label` prazan = „Done".
func set_done(p_label: String = "") -> void:
	var was := state
	_set_final(STATE_DONE, p_label if not p_label.is_empty() else UiPopups.S_UPGRADE_DONE)
	if was == STATE_DONE:
		return
	if _ring_tween != null and _ring_tween.is_valid():
		_ring_tween.kill()
	_ring_k = -1.0
	if UiMotion.fx() and is_inside_tree():
		_ring_tween = create_tween()
		_ring_tween.tween_method(func(k: float) -> void:
			_ring_k = k
			queue_redraw()
		, 0.0, 1.0, UiCoinPrice.T_RING).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_ring_tween.tween_callback(func() -> void:
			_ring_k = -1.0
			queue_redraw()
		)


func _set_final(p_state: String, p_label: String) -> void:
	if state == p_state and label == p_label and disabled:
		return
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
## „fali coina" (−12 / 12 / −8 / 8 / 0, 0,32 s) — vidi se da se završi prije prelaza u Camp.
## Vraća trajanje shakea (0 = nije ga bilo: Reduce motion ili van stabla).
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


## Lice dugmeta (bez spuštanja na pritisak).
func button_rect() -> Rect2:
	return Rect2(0.0, 0.0, size.x, FACE_H)


func _apply_state() -> void:
	queue_redraw()


func _face_mode() -> String:
	match state:
		STATE_SHORT:
			return BoostBuyButton.FACE_SHORT
		STATE_MAX:
			return BoostBuyButton.FACE_MAX
		STATE_DONE:
			return BoostBuyButton.FACE_BOUGHT
	return BoostBuyButton.FACE_BUY


func _draw() -> void:
	var r := button_rect()
	var mode := _face_mode()
	var flat := mode == BoostBuyButton.FACE_SHORT or mode == BoostBuyButton.FACE_MAX
	if flat:
		r.position.y += UiCoinPrice.DOWN_Y
	elif is_pressing() and not disabled:
		r.position.y += 4.0
	var have := flower_cost - need_flowers
	var text := label if mode == BoostBuyButton.FACE_MAX or mode == BoostBuyButton.FACE_BOUGHT else ""
	BoostBuyButton.draw_face(self, r, mode, flower_type, flower_cost, have, coin_cost, text, FONT_PX,
		Vector2(0.0, UiCoinPrice.SHADOW_Y))
	if _ring_k >= 0.0 and _ring_k < 1.0:
		var rr := r.size.y * lerpf(UiCoinPrice.RING_FROM, UiCoinPrice.RING_TO, _ring_k)
		draw_arc(r.get_center(), maxf(1.0, rr - UiCoinPrice.RING_BORDER * 0.5), 0.0, TAU, 48,
			Color(UiCoinPrice.RING, 1.0 - _ring_k), UiCoinPrice.RING_BORDER, true)


## Build 24 #17: odakle polijeću cvjetići i coin pri kupovini (lokalne koordinate dugmeta).
func flower_point() -> Vector2:
	return BoostBuyButton.face_points(button_rect(), flower_cost, coin_cost, FONT_PX)[0]


func coin_point() -> Vector2:
	return BoostBuyButton.face_points(button_rect(), flower_cost, coin_cost, FONT_PX)[1]

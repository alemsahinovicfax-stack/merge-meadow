class_name ShopBuyButton
extends HubPressable

## Shop v2 · BuyButton (design_handoff_shop_v2 § Stanja dugmeta): jedno dugme po kartici koje
## nosi cijenu i kupuje. h 120, min 280, radius 60, rub 4 ink; raste sa sadržajem.
##   coins.buy · coins.confirm · coins.short · money.buy · money.busy · money.dim · play · owned
## Pritisak: y +4, sjena 8 → 4. Promjena stanja: scale 1 → 1,06 → 1 (0,22 s). coins.short:
## drhtaj (−12 / 12 / −8 / 8 / 0, 0,32 s). money.busy: tri tačke — jedini loop u Shopu.
## Coin cijena (design_handoff_ads_only · coin_price.json): sa `size_key` (S sezona, M Looks i
## Boosters) dugme je fiksne širine u svim stanjima i crta ga UiCoinPrice — potvrda = SVG kvačica
## umjesto novčića + traka 3 s; kupovina = mint „✓ Yours" + prsten 0,42 s (0,6 s), pa kupljeno.
## Redizajn (U0a): stanja iz 4 speca su opt-in i samo uz `size_key` — coins.buy_flowers, home,
## wear, wearing, take_off, yours, max, na, unlock, locked, progress, done (UiShopV2.*_STATE) i
## `confirm_mint` (potvrda mint, kit v1: Looks / Boosters; Seasons ostaje ink). na / locked se
## ponašaju kao coins.short (drhtaj, `ui_denied`, `short_tapped` — stranica kaže zašto).
## Dugme čija radnja pušta svoj zvuk: `tap_sfx = ""` (ili stanje koje je već tiho).

signal short_tapped

const COIN_ICON := 60.0
const PAD_COIN := Vector2(30, 40)   # lijevo, desno
const PAD_MONEY := 44.0
const GAP := 14.0
const CHECK_W := 30.0
const DOT := 20.0

var state: String = UiShopV2.MONEY_BUY
var price: String = ""
var owned_label: String = "Yours"
## Premium Looks kartica: kupljen a nenošen skin — tap na „✓ Yours" ga obuče.
var owned_tappable: bool = false
## Potvrda u mint boji (kit v1) umjesto ink sa zlatnom kvačicom.
var confirm_mint: bool = false
## Dugme na kartici koja se tapka (ShopCard.tappable, Looks): dok dugme ništa ne radi („✓ Wearing"),
## dodir prolazi do kartice ispod (otvori pop-up) — tap na karticu nikad nije mrtav (vlasnik 31. 12.:
## „kad kliknem … ništa se ne dešava"). Podrazumijevano false: ostale kartice kao prije.
var pass_when_idle: bool = false:
	set(v):
		pass_when_idle = v
		_sync_pass()
## Dodatno za lica redizajna: `flower_tex` + `flowers` (coins.buy_flowers), `done` + `total` (progress).
var extra: Dictionary = {}
## UiCoinPrice veličina (S / M / L); prazno = stara širina po sadržaju (Support, samo IAP).
var size_key: String = "":
	set(v):
		size_key = v
		_fit()
		queue_redraw()

var _coin_tex: Texture2D
var _press_k: float = 0.0
var _shake_x: float = 0.0
var _pop_tween: Tween
var _shake_tween: Tween
var _dot_t: float = 0.0
var _bar_k: float = 0.0
var _bar_tween: Tween
var _ring_k: float = -1.0
var _buying: bool = false
var _buy_tween: Tween
var _knob_k: float = 0.0
var _knob_tween: Tween


func _ready() -> void:
	super()
	_sync_pass()
	_coin_tex = UiAssets.get_chrome_icon("icon_coin")
	custom_minimum_size = Vector2(UiShopV2.BUTTON_MIN_W, UiShopV2.BUTTON_H + UiShopV2.SHADOW_BUTTON_Y)
	_fit()
	set_process(false)


## Postavi stanje; `pop` = kratki skok skale kad se stanje stvarno promijeni.
func configure(p_state: String, p_price: String, p_owned_label: String = "Yours", pop: bool = true) -> void:
	var changed := p_state != state
	var bought := changed and state == UiShopV2.COINS_CONFIRM \
		and p_state in [UiShopV2.OWNED_STATE, UiShopV2.PLAY_STATE, UiShopV2.WEAR_STATE, UiShopV2.WEARING_STATE,
			UiShopV2.YOURS_STATE, UiShopV2.MAX_STATE, UiShopV2.HOME_STATE, UiShopV2.SWITCH_OFF_STATE,
			UiShopV2.SWITCH_ON_STATE]
	var switch_from := state in _SWITCH and p_state in _SWITCH and changed
	state = p_state
	price = p_price
	owned_label = p_owned_label
	disabled = not is_tappable()
	_sync_pass()
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_tappable() else Control.CURSOR_ARROW
	_fit()
	set_process(state == UiShopV2.MONEY_BUSY)
	if changed:
		_sync_confirm_bar()
	if bought and not size_key.is_empty() and is_inside_tree():
		_play_buying()
	if changed and pop and is_inside_tree():
		_pop()
	_sync_knob(switch_from)
	queue_redraw()


## pass_when_idle: ugašeno dugme ne hvata miš ni prst (kartica ispod ih dobije); inače kao HubPressable._ready.
func _sync_pass() -> void:
	if not is_inside_tree():
		return
	if pass_when_idle and disabled:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		mouse_filter = Control.MOUSE_FILTER_PASS if _in_scroll else Control.MOUSE_FILTER_STOP


## Stanja redizajna koja su tap (ostala: wearing, yours, max, progress, done — ništa).
const _TAPPABLE_V2: Array[String] = [UiShopV2.COINS_BUY_FLOWERS, UiShopV2.HOME_STATE, UiShopV2.WEAR_STATE,
	UiShopV2.TAKE_OFF_STATE, UiShopV2.NA_STATE, UiShopV2.UNLOCK_STATE, UiShopV2.LOCKED_STATE,
	UiShopV2.SWITCH_OFF_STATE, UiShopV2.SWITCH_ON_STATE]
## Trail v2: prekidač On / Off u dugmetu (kružić klizi UiSettings.TOGGLE_SEC; uz Reduce motion skoči).
const _SWITCH: Array[String] = [UiShopV2.SWITCH_OFF_STATE, UiShopV2.SWITCH_ON_STATE]
## Odbijen tap (kao coins.short): drhtaj + `ui_denied` + `short_tapped`.
const _DENIED: Array[String] = [UiShopV2.COINS_SHORT_STATE, UiShopV2.NA_STATE, UiShopV2.LOCKED_STATE]


## Traka potvrde: puna kad se uđe u coins.confirm, skupi se za T_CONFIRM_TIMEOUT.
func _sync_confirm_bar() -> void:
	if _bar_tween != null and _bar_tween.is_valid():
		_bar_tween.kill()
	_bar_k = 0.0
	if state != UiShopV2.COINS_CONFIRM or size_key.is_empty():
		return
	_bar_k = 1.0
	if is_inside_tree():
		_bar_tween = create_tween()
		_bar_tween.tween_method(_set_bar, 1.0, 0.0, UiShopV2.T_CONFIRM_TIMEOUT)


func _set_bar(k: float) -> void:
	_bar_k = k
	queue_redraw()


## Kupljeno iz potvrde: 0,6 s mint „✓ Yours" + prsten (0,42 s), pa krajnje stanje.
## Reduce motion (audit b24): bez prstena koji se širi; „✓ Yours" ostaje isto vrijeme.
func _play_buying() -> void:
	if _buy_tween != null and _buy_tween.is_valid():
		_buy_tween.kill()
	_buying = true
	_buy_tween = create_tween()
	if UiMotion.fx():
		_ring_k = 0.0
		_buy_tween.tween_method(_set_ring, 0.0, 1.0, UiCoinPrice.T_RING).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_buy_tween.tween_interval(UiCoinPrice.T_BUYING - UiCoinPrice.T_RING)
	else:
		_ring_k = -1.0
		_buy_tween.tween_interval(UiCoinPrice.T_BUYING)
	_buy_tween.tween_callback(func() -> void:
		_buying = false
		_ring_k = -1.0
		queue_redraw()
	)


func _set_ring(k: float) -> void:
	_ring_k = k
	queue_redraw()


func is_buying() -> bool:
	return _buying


## N-65: dugme dobije drugu stvar (pop-up ‹ ›) — „✓ Yours" prošle kupovine ne prelazi na nju.
func reset_buying() -> void:
	if _buy_tween != null and _buy_tween.is_valid():
		_buy_tween.kill()
	_buy_tween = null
	_buying = false
	_ring_k = -1.0
	# Druga stvar: kružić prekidača stoji tamo gdje je njeno stanje (ne klizi od prošle stvari).
	_sync_knob(false)
	queue_redraw()


## Stanje lica u UiCoinPrice rječniku; "" = staro crtanje (money.busy / money.dim).
func coin_face() -> String:
	if _buying:
		return UiCoinPrice.BUYING
	match state:
		UiShopV2.COINS_BUY:
			return UiCoinPrice.BUY
		UiShopV2.COINS_SHORT_STATE:
			return UiCoinPrice.SHORT
		UiShopV2.COINS_CONFIRM:
			return UiCoinPrice.CONFIRM_MINT if confirm_mint else UiCoinPrice.CONFIRM
		UiShopV2.OWNED_STATE:
			return UiCoinPrice.OWNED
		UiShopV2.PLAY_STATE:
			return UiCoinPrice.PLAY
		UiShopV2.MONEY_BUY:
			return UiCoinPrice.EUR
		UiShopV2.COINS_BUY_FLOWERS:
			return UiCoinPrice.BUY_FLOWERS
		UiShopV2.HOME_STATE:
			return UiCoinPrice.HOME
		UiShopV2.WEAR_STATE:
			return UiCoinPrice.WEAR
		UiShopV2.WEARING_STATE:
			return UiCoinPrice.WEARING
		UiShopV2.TAKE_OFF_STATE:
			return UiCoinPrice.TAKE_OFF
		UiShopV2.SWITCH_OFF_STATE:
			return UiCoinPrice.SWITCH_OFF
		UiShopV2.SWITCH_ON_STATE:
			return UiCoinPrice.SWITCH_ON
		UiShopV2.YOURS_STATE, UiShopV2.MAX_STATE:
			return UiCoinPrice.YOURS
		UiShopV2.NA_STATE:
			return UiCoinPrice.NA
		UiShopV2.UNLOCK_STATE:
			return UiCoinPrice.UNLOCK
		UiShopV2.LOCKED_STATE:
			return UiCoinPrice.LOCKED
		UiShopV2.PROGRESS_STATE:
			return UiCoinPrice.PROGRESS
		UiShopV2.DONE_STATE:
			return UiCoinPrice.DONE
	return ""


## Da li tap nešto radi (coins.short reaguje drhtajem, pa je i on dodirljiv).
func is_tappable() -> bool:
	if state == UiShopV2.OWNED_STATE:
		return owned_tappable
	return state in [UiShopV2.COINS_BUY, UiShopV2.COINS_CONFIRM, UiShopV2.COINS_SHORT_STATE,
		UiShopV2.MONEY_BUY, UiShopV2.PLAY_STATE] or state in _TAPPABLE_V2


func shake() -> void:
	# FIX-TEL-6b: Reduce motion — bez tresenja (zvuk i poruka ostaju).
	if not UiMotion.fx():
		return
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_shake_tween = create_tween()
	var step := UiShopV2.T_SHAKE / 5.0
	for x in [-12.0, 12.0, -8.0, 8.0, 0.0]:
		_shake_tween.tween_method(_set_shake, _shake_x, x, step)


func _set_shake(x: float) -> void:
	_shake_x = x
	queue_redraw()


## coins.short: tap drhti i javi „fali coina" — istim putem kao svaki tap (HubPressable),
## pa u skrolu okida tek na puštanje i povlačenje preko dugmeta skrola listu.
func _emit_clicked() -> void:
	if state in _DENIED:
		shake()
		Sfx.play("ui_denied")
		short_tapped.emit()
		return
	super()


## Potvrda coin kupovine i „Owned → obuci" puštaju svoj zvuk (coins_spend / wear); Play svoj.
## Redizajn: Open on Home = `ui_play`; Wear / Take off puštaju `wear` iz radnje; `tap_sfx = ""`
## utiša i ostala stanja (dugme čija radnja ima svoj zvuk).
func _tap_sound() -> String:
	match state:
		UiShopV2.COINS_CONFIRM, UiShopV2.OWNED_STATE, UiShopV2.WEAR_STATE, UiShopV2.TAKE_OFF_STATE, \
				UiShopV2.SWITCH_OFF_STATE, UiShopV2.SWITCH_ON_STATE:
			return ""
		UiShopV2.PLAY_STATE, UiShopV2.HOME_STATE:
			return "ui_play"
	return "ui_tap" if not tap_sfx.is_empty() else ""


## Položaj kružića prekidača: klizi kad se prekidač prebaci (off ↔ on), inače stoji na kraju stanja.
func _sync_knob(slide: bool) -> void:
	var goal := 1.0 if state == UiShopV2.SWITCH_ON_STATE else 0.0
	if _knob_tween != null and _knob_tween.is_valid():
		_knob_tween.kill()
	_knob_tween = null
	if not slide or not is_inside_tree() or not UiMotion.fx():
		_knob_k = goal
		return
	_knob_tween = create_tween()
	_knob_tween.tween_method(_set_knob, _knob_k, goal, UiSettings.TOGGLE_SEC) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_knob(k: float) -> void:
	_knob_k = k
	queue_redraw()


## Kružić prekidača (0 lijevo … 1 desno) — za testove.
func knob_k() -> float:
	return _knob_k


func _apply_state() -> void:
	_press_k = 1.0 if is_pressing() else 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_dot_t = fmod(_dot_t + delta, UiShopV2.T_BUSY_DOT)
	queue_redraw()


func _pop() -> void:
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	pivot_offset = Vector2(size.x * 0.5, UiShopV2.BUTTON_H * 0.5)
	_pop_tween = create_tween()
	_pop_tween.tween_property(self, "scale", Vector2.ONE * UiMotion.peak(1.06), UiShopV2.T_POP * 0.4).set_trans(UiMotion.trans(Tween.TRANS_BACK)).set_ease(
		Tween.EASE_OUT
	)
	_pop_tween.tween_property(self, "scale", Vector2.ONE, UiShopV2.T_POP * 0.6).set_trans(UiMotion.trans(Tween.TRANS_BACK)).set_ease(
		Tween.EASE_OUT
	)


func _price_px() -> int:
	return UiShopV2.price_font_px(price)


func _fit() -> void:
	if not size_key.is_empty():
		custom_minimum_size = UiCoinPrice.footprint(size_key)
		update_minimum_size()
		return
	var w := 0.0
	match state:
		UiShopV2.COINS_BUY, UiShopV2.COINS_SHORT_STATE:
			w = PAD_COIN.x + COIN_ICON + GAP + UiHomeV3.text_w(900, 52, price, 0.0, true) + PAD_COIN.y
		UiShopV2.COINS_CONFIRM:
			w = 34.0 + CHECK_W + GAP + COIN_ICON + GAP + UiHomeV3.text_w(900, 52, price, 0.0, true) + PAD_COIN.y
		UiShopV2.MONEY_BUY, UiShopV2.MONEY_DIM:
			w = PAD_MONEY * 2.0 + UiHomeV3.text_w(900, _price_px(), price, 0.0, true)
		UiShopV2.MONEY_BUSY:
			w = PAD_MONEY * 2.0 + DOT * 3.0 + GAP * 2.0
		UiShopV2.PLAY_STATE:
			w = 40.0 + 44.0 + GAP + UiHomeV3.text_w(900, 52, UiShopV2.S_PLAY) + 44.0
		_:
			w = 36.0 + CHECK_W + GAP + UiHomeV3.text_w(900, 48, owned_label) + 40.0
	custom_minimum_size = Vector2(maxf(UiShopV2.BUTTON_MIN_W, ceilf(w)), UiShopV2.BUTTON_H + UiShopV2.SHADOW_BUTTON_Y)
	update_minimum_size()


func _draw() -> void:
	if not size_key.is_empty() and not coin_face().is_empty():
		var face := coin_face()
		var label := price
		if face in [UiCoinPrice.OWNED, UiCoinPrice.BUYING]:
			label = owned_label if face == UiCoinPrice.OWNED else UiShopV2.S_YOURS
		elif state == UiShopV2.MAX_STATE:
			label = "Max"
		elif face in [UiCoinPrice.HOME, UiCoinPrice.WEAR, UiCoinPrice.WEARING, UiCoinPrice.TAKE_OFF,
				UiCoinPrice.YOURS, UiCoinPrice.NA, UiCoinPrice.UNLOCK, UiCoinPrice.LOCKED, UiCoinPrice.DONE,
				UiCoinPrice.SWITCH_OFF, UiCoinPrice.SWITCH_ON]:
			# Podrazumijevani owned_label („Yours") = tekst lica (S_HOME, S_WEAR…); inače owned_label.
			label = "" if owned_label == UiShopV2.S_YOURS else owned_label
		var ex := extra
		if face in [UiCoinPrice.SWITCH_OFF, UiCoinPrice.SWITCH_ON]:
			ex = extra.duplicate()
			ex["knob"] = _knob_k
		UiCoinPrice.draw(self, Vector2(_shake_x, 0.0), size_key, face, label, _press_k, _bar_k, _ring_k, ex)
		return
	var w := custom_minimum_size.x
	var flat := state in [UiShopV2.COINS_SHORT_STATE, UiShopV2.MONEY_DIM, UiShopV2.OWNED_STATE, UiShopV2.MONEY_BUSY]
	var down := 8.0 if state == UiShopV2.MONEY_BUSY else _press_k * 4.0
	var h := UiCoinPrice.button_size(size_key).y if not size_key.is_empty() else float(UiShopV2.BUTTON_H)
	var rect := Rect2(Vector2(_shake_x, down), Vector2(w, h))
	if not flat:
		draw_style_box(
			UiShopV2.box(UiShopV2.SHADOW_BUTTON, UiShopV2.RADIUS_BUTTON),
			Rect2(Vector2(_shake_x, UiShopV2.SHADOW_BUTTON_Y), rect.size)
		)
	draw_style_box(UiShopV2.button_style(state), rect)
	var ink := UiShopV2.button_ink(state)
	var cy := rect.position.y + UiShopV2.BUTTON_H * 0.5
	match state:
		UiShopV2.COINS_BUY, UiShopV2.COINS_SHORT_STATE:
			var x := rect.position.x + PAD_COIN.x
			_coin(Vector2(x, cy), 1.0 if state == UiShopV2.COINS_BUY else 0.55)
			UiHomeV3.draw_text(self, 900, 52, price, Vector2(x + COIN_ICON + GAP, cy - 26.0), ink, 0.0, true)
		UiShopV2.COINS_CONFIRM:
			var x := rect.position.x + 34.0
			_check(Vector2(x + CHECK_W * 0.5, cy), UiShopV2.COINS)
			x += CHECK_W + GAP
			_coin(Vector2(x, cy), 1.0)
			UiHomeV3.draw_text(self, 900, 52, price, Vector2(x + COIN_ICON + GAP, cy - 26.0), ink, 0.0, true)
		UiShopV2.MONEY_BUY, UiShopV2.MONEY_DIM:
			var px := _price_px()
			var tw := UiHomeV3.text_w(900, px, price, 0.0, true)
			UiHomeV3.draw_text(self, 900, px, price, Vector2(rect.position.x + (w - tw) * 0.5, cy - px * 0.5), ink, 0.0, true)
		UiShopV2.MONEY_BUSY:
			var span := DOT * 3.0 + GAP * 2.0
			var x0 := rect.position.x + (w - span) * 0.5 + DOT * 0.5
			for i in 3:
				var phase := fmod(_dot_t / UiShopV2.T_BUSY_DOT - float(i) * 0.15 / UiShopV2.T_BUSY_DOT + 1.0, 1.0)
				var a := 0.3 + 0.7 * (0.5 - 0.5 * cos(phase * TAU))
				draw_circle(Vector2(x0 + float(i) * (DOT + GAP), cy), DOT * 0.5, Color(UiShopV2.INK, a))
		UiShopV2.PLAY_STATE:
			var label := UiShopV2.S_PLAY
			var tw := 44.0 + GAP + UiHomeV3.text_w(900, 52, label)
			var x := rect.position.x + (w - tw) * 0.5
			draw_colored_polygon(PackedVector2Array([
				Vector2(x, cy - 22.0), Vector2(x + 38.0, cy), Vector2(x, cy + 22.0)
			]), ink)
			UiHomeV3.draw_text(self, 900, 52, label, Vector2(x + 44.0 + GAP, cy - 26.0), ink)
		_:
			var tw := CHECK_W + GAP + UiHomeV3.text_w(900, 48, owned_label)
			var x := rect.position.x + (w - tw) * 0.5
			_check(Vector2(x + CHECK_W * 0.5, cy), ink)
			UiHomeV3.draw_text(self, 900, 48, owned_label, Vector2(x + CHECK_W + GAP, cy - 24.0), ink)


func _coin(left_center: Vector2, alpha: float) -> void:
	if _coin_tex == null:
		draw_circle(left_center + Vector2(COIN_ICON * 0.5, 0.0), COIN_ICON * 0.5, Color(UiShopV2.COINS, alpha))
		return
	draw_texture_rect(
		_coin_tex, Rect2(left_center - Vector2(0.0, COIN_ICON * 0.5), Vector2(COIN_ICON, COIN_ICON)), false,
		Color(1, 1, 1, alpha)
	)


func _check(c: Vector2, col: Color) -> void:
	var pts := PackedVector2Array([c + Vector2(-13, 1), c + Vector2(-4, 10), c + Vector2(13, -9)])
	draw_polyline(pts, col, 7.0, true)
	draw_circle(pts[0], 3.5, col)
	draw_circle(pts[1], 3.5, col)
	draw_circle(pts[2], 3.5, col)

class_name UpgradeCard
extends PanelContainer

## FIX-TEL-8e · kartica boosta u Home Boosts sheetu (Magnet / Loot Boost / Twin Seeds / Auto Merge).
## Krug 8 (U3b, vlasnik 2026-12-29: „da izgleda kao u Shopu i Journalu"): Shop kartica traka u modu
## „home" — ista bijela kartica (UiShopV2.card_style), lijevo ISTA pečena vinjeta kao na Shop kartici
## (BoostTrackCard keš, isječak oko radnje, oznaka „Lv 2" / „Off", ▶), desno ime 52 + 4 crtice nivoa,
## efekat „Reach 150 → 205" (ili isprekidani chip „2 / 5" kad fali, kao Camp ghost) i Shop dugme cijene
## (UpgradePriceButton = BoostBuyButton.draw_face) preko cijele kolone.
## Gradi se iz koda (main_menu._build_upgrade_card) — scena drži samo kontejner „Cards".
## API ostaje (testovi, main_menu): title / desc / button, BoostIcon / Desc / LevelPips / Effect, apply(),
## effect_text(), level_text(), play_buy_flight() (#17: cvjetići odlete do crtice novog nivoa).

signal buy_pressed(kind: String)
## U3b: tap na karticu VAN dugmeta cijene → pregled traka (BoostTrackSheet, otvoren s Homea).
## Radnja na puštanje; pomak > TAP_SLOP poništava tap; dodir na cijenu kartica ne vidi (dugme ga uzme).
signal preview_requested(kind: String)

const DRAG_SCROLL := preload("res://scripts/ui/drag_scroll.gd")

## Preload (ne class_name) — nova skripta nije u kešu klasa dok editor ne uradi import.
const PriceButtonScript := preload("res://scripts/ui/popup/upgrade_price_button.gd")

## Ikona boosta (pločica) — zaglavlje pregleda i rezerva vinjete dok se peče.
const ICON := 120.0
## Vinjeta kartice (isječak Shop vinjete 980 × 300) i kolona teksta.
const VIS := Vector2(332, 240)
const COPY_GAP := 28.0
const TOP_H := 56.0
const EFFECT_H := 52.0
const NAME_PX := 52
const DASH := Vector2(40, 20)
const DASH_GAP := 8.0
const DASH_ON := Color("#7FC9AC")
const TAG_H := 56.0
const TAG_PX := 30
const PLAY_D := 60.0
## Isječak Shop vinjete po traku: x centra i širina (px vinjete) — radnja pozornice u sredini.
const CROP := {
	"automerge": Vector2(534, 417), "magnet": Vector2(640, 417),
	"loot": Vector2(484, 444), "twin": Vector2(484, 417),
}
## Chip „fali" (Camp ghost „0 / 5"): bijel, isprekidan roze rub, broj koji imaš roze.
const NEED_EDGE := Color("#EF5D7A")
const NEED_INK := Color("#D04A64")
const NEED_H := 56.0
const NEED_PX := 34
## Imena žive u UiCamp (FIX-TEL-9e: Camp ih piše u upozorenju „Magnet needs N more of these").
const NAMES := UiCamp.BOOST_NAMES
const DESCS := {
	"magnet": "Pulls nearby pickups to Pip",
	"loot": "More coins & seeds every run",
	"twin": "A seed can drop as a pair",
	"automerge": "Merges a matching pair for you",
}
## Podloga ikone po boostu — tople neutralne nijanse, daleko od boja rariteta.
## Auto Merge: svijetla „povjetarac" tirkizna (boost-auto-merge.md) — ni plava ★1 ni mint Twina.
const ICON_BG := {
	"magnet": Color("#FDE3DE"), "loot": Color("#F1E6DA"), "twin": Color("#E2F3E8"),
	"automerge": Color("#DCF0F0"),
}
## Ikona Auto Merge je SVG (isti crtež i u znački Arene) — ostale tri su nacrtane u kodu.
const AUTO_MERGE_ICON := "icon_auto_merge"
const AUTO_MERGE_ICON_SIDE := 100.0
const MAGNET_RED := Color("#E8665A")
const MAGNET_TIP := Color("#DCE3E8")
const SACK := Color("#D9A066")
const SACK_TIE := Color("#9B6A3C")
const NEXT_PILL := Color("#A8E6CF")
## Build 24 #17 (D6): pri kupovini 3–5 cvjetića iz cijene i jedan coin odlete od dugmeta do
## crtice novog nivoa (0,45 s, razmak 0,05 s); crtica se upali kad stignu i „popne" 1 → 1,2 → 1
## (0,2 s). Reduce motion: bez leta, crtica se samo upali.
const FLY_FLOWERS_MIN := 3
const FLY_FLOWERS_MAX := 5
const FLY_SPREAD := 0.12
const FLY_HOLD := 0.03
const FLY_TIME := 0.30
const FLY_STAGGER := 0.05
const FLY_FLOWER_PX := 58.0
const FLY_COIN_PX := 44.0
const FLY_POP := 0.2
const FLY_POP_SEC := 0.2
const PLANT_DRAW := preload("res://scripts/visual/camp_plant_draw.gd")

var kind: String = ""
var level: int = 0
var max_level: int = 4
var flash: bool = false
var effect_prefix: String = ""
var effect_now: String = ""
var effect_next: String = ""
## Sezona čiji se nivoi crtaju (ključ vinjete) — main_menu je postavi prije apply().
var season_id: String = ""

var title: Label
var desc: Label
var button: PriceButtonScript
var _glyph: Control
var _pips: Control
var _effect: Control
var _vig_tex: Texture2D = null
var _yours_style: int = -1
var _pop: float = 1.0
var _pop_tween: Tween = null
## Crtica koja „pop"-uje i koliko (0,35 bez leta; 0,2 kad stigne let).
var _pop_index: int = -1
var _pop_amp: float = 0.35
var _tap_down: bool = false
var _tap_travel: float = 0.0
## Globalni y kartice na pritisak: sheet povučen ispod prsta (kartica se pomjerila) = nije tap.
var _tap_y: float = 0.0
## Let nadogradnje: koliko leta (cvjetići, coin) još nije stiglo i koja crtica ih čeka.
var _fly_pending: int = 0
var _fly_index: int = -1
var _scatter: ScatterBurst = null
var _pip_target: Control = null
## Testovi: koliko je letova pušteno / komada poslano (cvjetići + coin).
var flights_played: int = 0
var last_flight_pieces: int = 0
## Testovi: Time.get_ticks_msec() kad je zadnji let krenuo (trajanje leta bez kašnjenja dodira).
var flight_started_ms: int = -1


func setup(p_kind: String) -> UpgradeCard:
	kind = p_kind
	# U3b: kartica vidi tap (pregled), ali ga PUŠTA dalje (PASS): povlačenje sheeta preko kartice
	# (main_menu._on_sheet_drag na panelu) i skrol rade kao prije.
	mouse_filter = Control.MOUSE_FILTER_PASS
	gui_input.connect(_on_card_input)
	custom_minimum_size = Vector2(UiShopV2.CARD_W, 0)
	_apply_card_style(false)
	var row := HBoxContainer.new()
	row.name = "Inner"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", int(COPY_GAP))
	add_child(row)

	# Vinjeta (ime ostaje „BoostIcon": testovi traže taj čvor; dok se vinjeta peče crta ikonu boosta).
	_glyph = Control.new()
	_glyph.name = "BoostIcon"
	_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glyph.custom_minimum_size = VIS
	_glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_glyph.draw.connect(_draw_vignette)
	row.add_child(_glyph)

	var copy := VBoxContainer.new()
	copy.name = "Copy"
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.add_theme_constant_override("separation", 0)
	row.add_child(copy)

	var top := HBoxContainer.new()
	top.name = "Top"
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.custom_minimum_size = Vector2(0, TOP_H)
	top.add_theme_constant_override("separation", 12)
	copy.add_child(top)
	title = _label("Title", 900, NAME_PX, UiShopV2.INK)
	title.text = str(NAMES.get(kind, kind))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(title)
	_pips = Control.new()
	_pips.name = "LevelPips"
	_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pips.custom_minimum_size = Vector2(4.0 * DASH.x + 3.0 * DASH_GAP + 8.0, TOP_H)
	_pips.draw.connect(_draw_pips)
	top.add_child(_pips)
	# Nevidljiva meta leta = crtica novog nivoa (ScatterBurst leti do centra Controla).
	_pip_target = Control.new()
	_pip_target.name = "FlyTarget"
	_pip_target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pip_target.size = DASH
	_pips.add_child(_pip_target)

	# Opis: vinjeta i pregled pričaju šta boost radi; tekst ostaje (pristupačnost, testovi).
	desc = _label("Desc", 800, 30, UiShopV2.INK_SUB)
	desc.text = str(DESCS.get(kind, ""))
	desc.visible = false
	copy.add_child(desc)

	_effect = Control.new()
	_effect.name = "Effect"
	_effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_effect.custom_minimum_size = Vector2(0, EFFECT_H)
	_effect.draw.connect(_draw_effect)
	# Chip „fali" crta disk cvijeta sa znakom rijetkosti — prekidač ga mora precrtati.
	_effect.add_to_group(UiPalette.RARITY_MARK_GROUP)
	copy.add_child(_effect)

	button = PriceButtonScript.new()
	button.name = "PriceButton"
	button.size_flags_horizontal = Control.SIZE_FILL
	button.clicked.connect(func() -> void: buy_pressed.emit(kind))
	copy.add_child(button)
	return self


func _apply_card_style(yours: bool) -> void:
	var k := 1 if yours else 0
	if _yours_style == k:
		return
	_yours_style = k
	add_theme_stylebox_override("panel", UiShopV2.card_style(yours))


## Tap van cijene: `ui_tap` na puštanje (pa sheet pusti `ui_open`). Emulirani miš (telefon) se
## preskače — tap ide samo kroz touch, kao HubPressable.
func _on_card_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION or mb.button_index != MOUSE_BUTTON_LEFT:
			return
		_card_tap(mb.pressed)
	elif event is InputEventScreenTouch:
		_card_tap((event as InputEventScreenTouch).pressed)
	elif event is InputEventScreenDrag and _tap_down:
		_tap_moved((event as InputEventScreenDrag).relative.length())
	elif event is InputEventMouseMotion and _tap_down and (event as InputEventMouseMotion).device != InputEvent.DEVICE_ID_EMULATION:
		_tap_moved((event as InputEventMouseMotion).relative.length())


func _card_tap(pressed: bool) -> void:
	if pressed:
		_tap_down = true
		_tap_travel = 0.0
		_tap_y = global_position.y
	elif _tap_down:
		_tap_down = false
		if SceneRouter.is_input_blocked() or absf(global_position.y - _tap_y) > DRAG_SCROLL.TAP_SLOP:
			return
		Sfx.play("ui_tap")
		preview_requested.emit(kind)


func _tap_moved(d: float) -> void:
	_tap_travel += d
	if _tap_travel > DRAG_SCROLL.TAP_SLOP:
		_tap_down = false


## TouchScroller (propagate_call): gesta je postala skrol — kartica ne otvara pregled.
func cancel_press() -> void:
	_tap_down = false


func _label(n: String, weight: int, px: int, color: Color) -> Label:
	var l := Label.new()
	l.name = n
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", UiPopups.font(weight, px))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	return l


## Stanje kartice. `prefix`/`now`/`next` = efekat („Reach", „95", „150"); next prazan = max.
## Kupljeno (flash): dugme pokaže „✓ Lv N" kao u Shopu; kartica se ne prefarbava.
func apply(p_level: int, p_max: int, p_flash: bool, prefix: String, now: String, next: String) -> void:
	var popped := p_flash and not flash
	level = p_level
	max_level = p_max
	flash = p_flash
	effect_prefix = prefix
	effect_now = now
	effect_next = next
	_apply_card_style(level >= max_level)
	if popped and _fly_pending <= 0:
		_play_pop(level - 1, 0.35, UiPopups.ANIM.upgrade_flash)
	_take_vignette()
	_pips.queue_redraw()
	_effect.queue_redraw()
	_glyph.queue_redraw()


## Sezona nivoa (ključ vinjete). Poziva main_menu prije apply().
func set_season(p_season: String) -> void:
	season_id = p_season


## Jedan komad pečenja vinjete (dijeli keš i red s Shop karticom, ≤ 1 komad po frejmu za sve).
## true = vinjeta ovog nivoa je spremna (ili pozornice nema).
func prewarm_step() -> bool:
	if kind.is_empty() or season_id.is_empty():
		return true
	if not BoostTrackCard.vignette_step(self, kind, level, season_id):
		return false
	_take_vignette()
	return true


func has_vignette() -> bool:
	return _vig_tex != null


## Vinjeta iz keša; dok se novi nivo peče ostaje stara (nema praznog okvira).
func _take_vignette() -> void:
	if season_id.is_empty() or not BoostTrackCard.is_vignette_done(kind, level, season_id):
		return
	var tex := BoostTrackCard.cached_vignette(kind, level, season_id)
	if tex != _vig_tex and tex != null:
		_vig_tex = tex
		_glyph.queue_redraw()


func _exit_tree() -> void:
	BoostTrackCard.drop_bakes_of(self)


## Tekst efekta jednim redom (testovi / pristupačnost).
func effect_text() -> String:
	if effect_next.is_empty():
		return "%s %s" % [effect_prefix, effect_now]
	return "%s %s → %s" % [effect_prefix, effect_now, effect_next]


func level_text() -> String:
	return "Lv %d / %d" % [level, max_level]


func _play_pop(index: int, amp: float, sec: float) -> void:
	if _pop_tween:
		_pop_tween.kill()
	_pop_index = index
	_pop_amp = amp
	if not UiMotion.fx() or not is_inside_tree():
		_pop = 1.0
		_pips.queue_redraw()
		return
	_pop = 0.0
	_pop_tween = create_tween()
	_pop_tween.tween_method(func(v: float) -> void:
		_pop = v
		_pips.queue_redraw()
	, 0.0, 1.0, sec)


## Build 24 #17: kupljen nivo `new_level` (1..max) platila je `flower_count` cvjetova vrste
## `flower_type`. Pusti let od dugmeta cijene do tačke nivoa; false = bez leta (Reduce motion,
## nema teksture) — tada apply() pop-uje tačku kao i prije. Pozovi PRIJE apply(…, flash).
func play_buy_flight(new_level: int, flower_type: String, flower_count: int) -> bool:
	if not UiMotion.fx() or not is_inside_tree() or new_level < 1:
		return false
	var flower := PLANT_DRAW.cropped_texture(flower_type, 3)
	var coin := UiAssets.get_chrome_icon("icon_coin")
	if flower == null or coin == null:
		return false
	if _scatter == null:
		_scatter = ScatterBurst.new()
		_scatter.name = "BuyFlight"
		_scatter.spread_time = FLY_SPREAD
		_scatter.hold_time = FLY_HOLD
		_scatter.fly_time = FLY_TIME
		_scatter.stagger = FLY_STAGGER
		add_child(_scatter)
		_scatter.prewarm(FLY_FLOWERS_MAX + 1)
		_scatter.piece_arrived.connect(_on_fly_arrived)
	_scatter.clear()
	_fly_index = new_level - 1
	_pip_target.position = _pip_center(_fly_index) - _pip_target.size * 0.5
	var xf := button.get_global_transform_with_canvas()
	var n := clampi(flower_count, FLY_FLOWERS_MIN, FLY_FLOWERS_MAX)
	_fly_pending = 2
	var sent := _scatter.play(xf * button.flower_point(), flower, n, _pip_target, FLY_FLOWER_PX, "flower", false)
	sent += _scatter.play(xf * button.coin_point(), coin, 1, _pip_target, FLY_COIN_PX, "coin", false)
	flights_played += 1
	last_flight_pieces = sent
	flight_started_ms = Time.get_ticks_msec()
	_pips.queue_redraw()
	# Rezerva: ako komadi ne stignu (sheet zatvoren usred leta, bazen prazan), tačka se ipak upali.
	get_tree().create_timer(flight_time(n) + 0.3).timeout.connect(_fly_fallback.bind(flights_played))
	return true


func _fly_fallback(flight: int) -> void:
	if flight == flights_played and _fly_pending > 0:
		_fly_pending = 0
		_play_pop(_fly_index, FLY_POP, FLY_POP_SEC)


func is_flying() -> bool:
	return _fly_pending > 0


## Ukupno trajanje leta od n cvjetića (zadnji stigne) — testovi.
static func flight_time(n: int) -> float:
	return FLY_SPREAD + FLY_HOLD + FLY_STAGGER * float(clampi(n, FLY_FLOWERS_MIN, FLY_FLOWERS_MAX) - 1) + FLY_TIME


func _on_fly_arrived(_tag: Variant, _index: int, last: bool) -> void:
	if not last or _fly_pending <= 0:
		return
	_fly_pending -= 1
	if _fly_pending == 0:
		_play_pop(_fly_index, FLY_POP, FLY_POP_SEC)


func _pip_center(i: int) -> Vector2:
	var x0 := _pips.size.x - (4.0 * DASH.x + 3.0 * DASH_GAP)
	return Vector2(x0 + DASH.x * 0.5 + i * (DASH.x + DASH_GAP), TOP_H * 0.5)


static func _ring(canvas: CanvasItem, c: Vector2, r: float, fill: Color, edge: Color, w: float) -> void:
	canvas.draw_circle(c, r, fill, true, -1.0, true)
	canvas.draw_arc(c, r - w * 0.5, 0.0, TAU, 40, edge, w, true)


## 4 crtice nivoa kao na Shop kartici (46 × 22 tamo, 40 × 20 ovdje); uključene mint.
func _draw_pips() -> void:
	for i in max_level:
		var c := _pip_center(i)
		var sz := DASH
		# Crtica novog nivoa se upali tek kad let stigne (#17).
		var lit := i < level and not (_fly_pending > 0 and i == _fly_index)
		if lit and i == _pop_index:
			sz *= 1.0 + _pop_amp * sin(PI * _pop)
		var r := Rect2(c - sz * 0.5, sz)
		_pips.draw_style_box(UiShopV2.box(DASH_ON if lit else UiShopV2.DISC, int(sz.y * 0.5), UiShopV2.BORDER), r)


## „Reach 150 → [205]"; max: „Reach 260 Top level". Fali: isprekidan chip „2 / 5" (cvijet) i / ili
## „300 / 500" (coini) desno — Camp ghost jezik; kad fale oboje, chipovi zauzmu red.
func _draw_effect() -> void:
	var cy := EFFECT_H * 0.5
	var chips := _need_chips()
	var chips_w := 0.0
	for ch: Dictionary in chips:
		chips_w += float(ch["w"]) + 10.0
	var x := 0.0
	if chips.size() < 2:
		x = _draw_effect_text(cy)
	var cx := _effect.size.x - chips_w + 10.0
	for ch: Dictionary in chips:
		_draw_need_chip(Rect2(cx, cy - NEED_H * 0.5, float(ch["w"]), NEED_H), ch)
		cx += float(ch["w"]) + 10.0


func _draw_effect_text(cy: float) -> float:
	var x := 0.0
	var sub := UiShopV2.INK_SUB
	var ink := UiShopV2.INK
	UiHomeV3.draw_text(_effect, 800, 34, effect_prefix, Vector2(x, cy - 17.0), sub)
	x += UiHomeV3.text_w(800, 34, effect_prefix) + 12.0
	UiHomeV3.draw_text(_effect, 900, 40, effect_now, Vector2(x, cy - 20.0), ink)
	x += UiHomeV3.text_w(900, 40, effect_now) + 14.0
	if effect_next.is_empty():
		UiHomeV3.draw_text(_effect, 800, 32, UiBoosts.S_TOP_LEVEL_SHORT, Vector2(x + 4.0, cy - 16.0), sub)
		return x + UiHomeV3.text_w(800, 32, UiBoosts.S_TOP_LEVEL_SHORT)
	# Strelica (crtež, ne glif) pa nova vrijednost u mint pilulici s ink rubom.
	var a0 := Vector2(x, cy)
	var a1 := Vector2(x + 30.0, cy)
	_effect.draw_line(a0, a1, ink, 4.0, true)
	_effect.draw_polyline(PackedVector2Array([a1 + Vector2(-10, -9), a1, a1 + Vector2(-10, 9)]), ink, 4.0, true)
	x += 30.0 + 12.0
	var tw := UiHomeV3.text_w(900, 38, effect_next)
	var pill := Rect2(x, cy - 25.0, tw + 36.0, 50.0)
	_effect.draw_style_box(UiShopV2.box(NEXT_PILL, 25, UiShopV2.BORDER), pill)
	UiHomeV3.draw_text(_effect, 900, 38, effect_next, Vector2(x + 18.0, cy - 19.0), ink)
	return pill.end.x


## Šta fali (iz dugmeta cijene): [{kind: flower|coin, have, need, w}].
func _need_chips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if button == null or button.state != button.STATE_SHORT:
		return out
	if button.need_flowers > 0:
		var have := button.flower_cost - button.need_flowers
		out.append(_chip("flower", have, button.flower_cost))
	if button.need_coins > 0:
		out.append(_chip("coin", button.coin_cost - button.need_coins, button.coin_cost))
	return out


func _chip(p_kind: String, have: int, need: int) -> Dictionary:
	var a := UiCoinPrice.price_text(maxi(0, have))
	var b := " / %s" % UiCoinPrice.price_text(need)
	var w := 10.0 + 46.0 + 8.0 + UiHomeV3.text_w(900, NEED_PX, a, 0.0, true) + UiHomeV3.text_w(900, NEED_PX, b, 0.0, true) + 20.0
	return {"kind": p_kind, "a": a, "b": b, "w": w}


func _draw_need_chip(r: Rect2, ch: Dictionary) -> void:
	_effect.draw_style_box(UiShopV2.box(UiShopV2.CARD, int(r.size.y * 0.5)), r)
	_dashed_pill(_effect, r.grow(-2.0), NEED_EDGE, 4.0, 12.0)
	var cy := r.get_center().y
	var ic := Vector2(r.position.x + 10.0 + 23.0, cy)
	if str(ch["kind"]) == "flower":
		BoostBuyButton.draw_flower_disc(_effect, ic, button.flower_type, 0.6)
	else:
		var coin := UiAssets.get_chrome_icon("icon_coin")
		if coin != null:
			_effect.draw_texture_rect(coin, Rect2(ic - Vector2(21, 21), Vector2(42, 42)), false)
	var x := r.position.x + 10.0 + 46.0 + 8.0
	UiHomeV3.draw_text(_effect, 900, NEED_PX, str(ch["a"]), Vector2(x, cy - NEED_PX * 0.5 - 1.0), NEED_INK, 0.0, true)
	x += UiHomeV3.text_w(900, NEED_PX, str(ch["a"]), 0.0, true)
	UiHomeV3.draw_text(_effect, 900, NEED_PX, str(ch["b"]), Vector2(x, cy - NEED_PX * 0.5 - 1.0), UiShopV2.INK, 0.0, true)


## Isprekidan rub pilule (StyleBox nema isprekidan rub): ravne strane + polukrugovi u komadima.
static func _dashed_pill(c: CanvasItem, r: Rect2, col: Color, w: float, dash: float) -> void:
	var rad := r.size.y * 0.5
	var x0 := r.position.x + rad
	var x1 := r.end.x - rad
	c.draw_dashed_line(Vector2(x0, r.position.y + w * 0.5), Vector2(x1, r.position.y + w * 0.5), col, w, dash, true, true)
	c.draw_dashed_line(Vector2(x0, r.end.y - w * 0.5), Vector2(x1, r.end.y - w * 0.5), col, w, dash, true, true)
	var rr := rad - w * 0.5
	var n := maxi(2, int(PI * rr / (dash * 2.0)))
	for side in [-1.0, 1.0]:
		var cc := Vector2(x0 if side < 0.0 else x1, r.get_center().y)
		var base := PI * 0.5 if side < 0.0 else -PI * 0.5
		for i in n:
			var a0 := base + PI * float(i) / float(n)
			c.draw_arc(cc, rr, a0, a0 + PI / float(n) * 0.5, 4, col, w, true)


## Vinjeta: isječak pečene Shop vinjete (isti frejm pozornice) + okvir, oznaka nivoa, ▶.
func _draw_vignette() -> void:
	var vis := Rect2(Vector2.ZERO, VIS)
	var bg := UiBoosts.ARENA_BG if kind == "automerge" else UiBoosts.RUN_BG
	_glyph.draw_rect(vis, bg)
	if _vig_tex != null:
		var crop: Vector2 = CROP.get(kind, Vector2(490, 417))
		var vh := UiBoosts.VIGNETTE.y
		var k := vis.size.x / crop.y
		var src := Rect2(crop.x - crop.y * 0.5, 0.0, crop.y, vh)
		var dst := Rect2(vis.position, Vector2(vis.size.x, vh * k))
		if dst.size.y >= vis.size.y:
			# Viša od okvira: uzmi srednji pojas izvora.
			var sh := vis.size.y / k
			src = Rect2(src.position.x, (vh - sh) * 0.5, crop.y, sh)
			dst = vis
		else:
			dst.position.y = (vis.size.y - dst.size.y) * 0.5
		src.position.x = clampf(src.position.x, 0.0, UiBoosts.VIGNETTE.x - src.size.x)
		_glyph.draw_texture_rect_region(_vig_tex, dst, src)
	else:
		var box := Rect2(vis.get_center() - Vector2(ICON, ICON) * 0.5, Vector2(ICON, ICON))
		draw_boost_icon(_glyph, kind, box, UiShopV2.BORDER)
	var yours := level >= max_level
	ShopCard.draw_frame_masked(_glyph, vis, UiShopV2.RADIUS_PREVIEW, UiShopV2.BORDER, UiShopV2.CARD_YOURS if yours else UiShopV2.CARD)
	# Oznaka nivoa: „Lv 2" mint / „Off" krem.
	var text := "Lv %d" % level if level > 0 else UiBoosts.S_OFF
	var tw := UiHomeV3.text_w(900, TAG_PX, text) + 36.0
	var tag := Rect2(Vector2(12, 12), Vector2(tw, TAG_H))
	_glyph.draw_style_box(UiShopV2.box(UiBoosts.OWNED if level > 0 else UiShopV2.DISC, int(TAG_H * 0.5), UiShopV2.BORDER), tag)
	UiHomeV3.draw_text(_glyph, 900, TAG_PX, text, Vector2(tag.position.x + 18.0, tag.get_center().y - TAG_PX * 0.5 - 1.0), UiShopV2.INK)
	# ▶ = tap otvara pregled (kao „▶ Preview" na Shop kartici, u malom).
	var pc := vis.end - Vector2(12.0 + PLAY_D * 0.5, 12.0 + PLAY_D * 0.5)
	_glyph.draw_circle(pc, PLAY_D * 0.5, UiShopV2.INK, true, -1.0, true)
	_glyph.draw_colored_polygon(PackedVector2Array([
		pc + Vector2(-7, -13), pc + Vector2(14, 0), pc + Vector2(-7, 13)
	]), UiShopV2.DISC)


## Ikona boosta (pločica + crtež) u `box` — Home kartica i zaglavlje pregleda (U3b, BoostTrackSheet).
## Crtež je napravljen za pločicu 120 i crta se u toj veličini, u sredini pločice.
static func draw_boost_icon(g: CanvasItem, p_kind: String, box: Rect2, border: int = 3) -> void:
	g.draw_style_box(UiPopups._box(ICON_BG.get(p_kind, UiPopups.WARM_WHITE), 34, border), box)
	var c := box.get_center()
	match p_kind:
		"magnet":
			_draw_magnet(g, c + Vector2(0, 8))
		"loot":
			_draw_sack(g, c + Vector2(-4, 4))
		"automerge":
			_draw_auto_merge(g, c)
		_:
			_draw_twin(g, c)


## Potkovica-magnet okrenuta nagore + tri crtice privlačenja iznad.
static func _draw_magnet(g: CanvasItem, c: Vector2) -> void:
	var ink := UiPopups.OUTLINE
	var r := 22.0
	var leg := 20.0
	var pts := PackedVector2Array()
	pts.append(Vector2(c.x - r, c.y - leg))
	for i in 17:
		var a := PI - PI * float(i) / 16.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	pts.append(Vector2(c.x + r, c.y - leg))
	g.draw_polyline(pts, ink, 26.0, true)
	g.draw_polyline(pts, MAGNET_RED, 18.0, true)
	for sx in [-1.0, 1.0]:
		var tip := Rect2(Vector2(c.x + sx * r - 13.0, c.y - leg - 16.0), Vector2(26.0, 16.0))
		g.draw_rect(tip, MAGNET_TIP)
		g.draw_rect(tip, ink, false, 3.0)
	for i in 3:
		var x := c.x - 22.0 + 22.0 * float(i)
		var y0 := c.y - leg - 28.0 - (6.0 if i == 1 else 0.0)
		g.draw_line(Vector2(x, y0), Vector2(x, y0 - 10.0), ink, 4.0, true)


## Vreća plijena s coinom ispred.
static func _draw_sack(g: CanvasItem, c: Vector2) -> void:
	var ink := UiPopups.OUTLINE
	var body_c := c + Vector2(0, 10)
	_ring(g, body_c, 30.0, SACK, ink, 3.0)
	var neck := PackedVector2Array([
		c + Vector2(-12, -22), c + Vector2(12, -22), c + Vector2(20, -36), c + Vector2(-20, -36)
	])
	g.draw_colored_polygon(neck, SACK)
	g.draw_polyline(neck + PackedVector2Array([neck[0]]), ink, 3.0, true)
	g.draw_rect(Rect2(c + Vector2(-15, -24), Vector2(30, 8)), SACK_TIE)
	g.draw_rect(Rect2(c + Vector2(-15, -24), Vector2(30, 8)), ink, false, 2.5)
	var coin := UiAssets.get_chrome_icon("icon_coin")
	if coin:
		g.draw_texture_rect(coin, Rect2(c + Vector2(10, 8), Vector2(40, 40)), false)


## Dvije sjemenke (ikona sjemena iz igre), malo nagnute jedna prema drugoj.
static func _draw_twin(g: CanvasItem, c: Vector2) -> void:
	var tex := UiAssets.get_chrome_icon("icon_seed")
	if tex == null:
		_ring(g, c + Vector2(-14, 4), 18.0, Color("#C9A26B"), UiPopups.OUTLINE, 3.0)
		_ring(g, c + Vector2(14, -4), 18.0, Color("#C9A26B"), UiPopups.OUTLINE, 3.0)
		return
	var side := 62.0
	for spec in [[Vector2(-17, 6), -0.32], [Vector2(17, -6), 0.32]]:
		g.draw_set_transform(c + (spec[0] as Vector2), float(spec[1]), Vector2.ONE)
		g.draw_texture_rect(tex, Rect2(Vector2(-side, -side) * 0.5, Vector2(side, side)), false)
	g.draw_set_transform_matrix(Transform2D.IDENTITY)


## Dvije sjemenke u vrtlogu dvije strelice (assets/ui/arena/icon_auto_merge.svg). Bez teksture (test
## prije importa) — dva kruga i luk, da kartica nikad nije prazna.
static func _draw_auto_merge(g: CanvasItem, c: Vector2) -> void:
	var tex := UiAssets.get_arena_icon(AUTO_MERGE_ICON)
	if tex != null:
		var side := AUTO_MERGE_ICON_SIDE
		g.draw_texture_rect(tex, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), false)
		return
	g.draw_arc(c, 40.0, PI * 1.15, PI * 1.8, 20, UiPopups.OUTLINE, 6.0, true)
	g.draw_arc(c, 40.0, PI * 0.15, PI * 0.8, 20, UiPopups.OUTLINE, 6.0, true)
	_ring(g, c + Vector2(-16, 4), 15.0, Color("#F2D39B"), UiPopups.OUTLINE, 3.0)
	_ring(g, c + Vector2(16, 4), 15.0, Color("#F2D39B"), UiPopups.OUTLINE, 3.0)

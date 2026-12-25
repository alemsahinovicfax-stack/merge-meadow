class_name UpgradeCard
extends PanelContainer

## FIX-TEL-8e · kartica boosta u sheetu nadogradnji (Magnet / Loot Boost / Twin Seeds / Auto Merge).
## [ikona boosta 120] [ime 50 · opis jednim redom 30 · 4 tačke nivoa + „Lv 2 / 4" · efekat
## sada → poslije (nova vrijednost u mint pilulici)] [UpgradePriceButton 300].
## Gradi se iz koda (main_menu._build_upgrade_card) — scena drži samo kontejner „Cards".
## Ikone su nacrtane u kodu; boje ikona su neutralne (ne plava / ljubičasta / zlatna rariteta).

signal buy_pressed(kind: String)

## Preload (ne class_name) — nova skripta nije u kešu klasa dok editor ne uradi import.
const PriceButtonScript := preload("res://scripts/ui/popup/upgrade_price_button.gd")

const ICON := 120.0
const PIP := 34.0
const PIP_GAP := 12.0
const PIPS_H := 40.0
const EFFECT_H := 54.0
const COPY_W := 500.0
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
## tačke novog nivoa (0,45 s, razmak 0,05 s); tačka se upali kad stignu i „popne" 1 → 1,2 → 1
## (0,2 s). Reduce motion: bez leta, tačka se samo upali.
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

var title: Label
var desc: Label
var button: PriceButtonScript
var _glyph: Control
var _pips: Control
var _effect: Control
var _pop: float = 1.0
var _pop_tween: Tween = null
## Tačka koja „pop"-uje i koliko (0,35 bez leta, kao prije; 0,2 kad stigne let).
var _pop_index: int = -1
var _pop_amp: float = 0.35
## Let nadogradnje: koliko leta (cvjetići, coin) još nije stiglo i koja tačka ih čeka.
var _fly_pending: int = 0
var _fly_index: int = -1
var _scatter: ScatterBurst = null
var _pip_target: Control = null
## Testovi: koliko je letova pušteno / komada poslano (cvjetići + coin).
var flights_played: int = 0
var last_flight_pieces: int = 0


func setup(p_kind: String) -> UpgradeCard:
	kind = p_kind
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(UiPopups.UPGRADE_CARD.x, 0)
	add_theme_stylebox_override("panel", UiPopups.upgrade_card(false))
	var row := HBoxContainer.new()
	row.name = "Inner"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 24)
	add_child(row)

	_glyph = Control.new()
	_glyph.name = "BoostIcon"
	_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glyph.custom_minimum_size = Vector2(ICON, ICON)
	_glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_glyph.draw.connect(_draw_glyph)
	row.add_child(_glyph)

	var copy := VBoxContainer.new()
	copy.name = "Copy"
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.add_theme_constant_override("separation", 4)
	row.add_child(copy)

	title = _label("Title", 900, 50, UiPopups.OUTLINE)
	title.text = str(NAMES.get(kind, kind))
	copy.add_child(title)
	desc = _label("Desc", 800, 30, UiPopups.INK_SOFT)
	desc.text = str(DESCS.get(kind, ""))
	desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	desc.custom_minimum_size.x = COPY_W
	copy.add_child(desc)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.add_child(gap)

	_pips = Control.new()
	_pips.name = "LevelPips"
	_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pips.custom_minimum_size = Vector2(0, PIPS_H)
	_pips.draw.connect(_draw_pips)
	copy.add_child(_pips)
	# Nevidljiva meta leta = tačka novog nivoa (ScatterBurst leti do centra Controla).
	_pip_target = Control.new()
	_pip_target.name = "FlyTarget"
	_pip_target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pip_target.size = Vector2(PIP, PIP)
	_pips.add_child(_pip_target)

	_effect = Control.new()
	_effect.name = "Effect"
	_effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_effect.custom_minimum_size = Vector2(0, EFFECT_H)
	_effect.draw.connect(_draw_effect)
	copy.add_child(_effect)

	button = PriceButtonScript.new()
	button.name = "PriceButton"
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.clicked.connect(func() -> void: buy_pressed.emit(kind))
	row.add_child(button)
	return self


func _label(n: String, weight: int, px: int, color: Color) -> Label:
	var l := Label.new()
	l.name = n
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", UiPopups.font(weight, px))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	return l


## Stanje kartice. `prefix`/`now`/`next` = efekat („Reach", „95", „150"); next prazan = max.
func apply(p_level: int, p_max: int, p_flash: bool, prefix: String, now: String, next: String) -> void:
	var popped := p_flash and not flash
	level = p_level
	max_level = p_max
	flash = p_flash
	effect_prefix = prefix
	effect_now = now
	effect_next = next
	add_theme_stylebox_override("panel", UiPopups.upgrade_card(flash))
	if popped and _fly_pending <= 0:
		_play_pop(level - 1, 0.35, UiPopups.ANIM.upgrade_flash)
	_pips.queue_redraw()
	_effect.queue_redraw()
	_glyph.queue_redraw()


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
	return Vector2(PIP * 0.5 + 2.0 + i * (PIP + PIP_GAP), PIPS_H * 0.5)


func _ring(canvas: CanvasItem, c: Vector2, r: float, fill: Color, edge: Color, w: float) -> void:
	canvas.draw_circle(c, r, fill, true, -1.0, true)
	canvas.draw_arc(c, r - w * 0.5, 0.0, TAU, 40, edge, w, true)


func _draw_pips() -> void:
	var cy := PIPS_H * 0.5
	var ink := UiPopups.OUTLINE
	for i in max_level:
		var c := _pip_center(i)
		var r := PIP * 0.5
		# Tačka novog nivoa se upali tek kad let stigne (#17).
		var lit := i < level and not (_fly_pending > 0 and i == _fly_index)
		if lit:
			if i == _pop_index:
				r *= 1.0 + _pop_amp * sin(PI * _pop)
			_ring(_pips, c, r, UiPopups.MINT, ink, 3.0)
			# Mali odsjaj — puna tačka izgleda „upaljeno", ne kao prazno polje.
			_pips.draw_circle(c + Vector2(-r * 0.32, -r * 0.32), r * 0.2, Color(1, 1, 1, 0.75), true, -1.0, true)
		else:
			_ring(_pips, c, r, UiPopups.WARM_WHITE, Color(ink, 0.28), 3.0)
	var tx := 2.0 + max_level * (PIP + PIP_GAP) + 6.0
	UiPopups.draw_text(_pips, 900, 30, level_text(), Vector2(tx, cy - 15.0), UiPopups.INK_SOFT)


func _draw_effect() -> void:
	var cy := EFFECT_H * 0.5
	var x := 0.0
	UiPopups.draw_text(_effect, 800, 30, effect_prefix, Vector2(x, cy - 15.0), UiPopups.INK_SOFT)
	x += UiPopups.text_w(800, 30, effect_prefix) + 12.0
	var maxed := effect_next.is_empty()
	var now_color := UiPopups.OUTLINE if maxed else UiPopups.INK_SOFT
	UiPopups.draw_text(_effect, 900 if maxed else 800, 38, effect_now, Vector2(x, cy - 19.0), now_color)
	x += UiPopups.text_w(900 if maxed else 800, 38, effect_now) + 14.0
	if maxed:
		return
	# Strelica (crtež, ne glif) pa nova vrijednost u mint pilulici s ink rubom.
	var a0 := Vector2(x, cy)
	var a1 := Vector2(x + 30.0, cy)
	_effect.draw_line(a0, a1, UiPopups.OUTLINE, 4.0, true)
	_effect.draw_polyline(PackedVector2Array([a1 + Vector2(-10, -9), a1, a1 + Vector2(-10, 9)]), UiPopups.OUTLINE, 4.0, true)
	x += 30.0 + 14.0
	var tw := UiPopups.text_w(900, 38, effect_next)
	var pill := Rect2(x, cy - 25.0, tw + 32.0, 50.0)
	var sb := UiPopups._box(NEXT_PILL, 25, 3)
	_effect.draw_style_box(sb, pill)
	UiPopups.draw_text(_effect, 900, 38, effect_next, Vector2(x + 16.0, cy - 19.0), UiPopups.OUTLINE)


func _draw_glyph() -> void:
	var g := _glyph
	var box := Rect2(Vector2.ZERO, Vector2(ICON, ICON))
	g.draw_style_box(UiPopups._box(ICON_BG.get(kind, UiPopups.WARM_WHITE), 34, 3), box)
	var c := box.get_center()
	match kind:
		"magnet":
			_draw_magnet(g, c + Vector2(0, 8))
		"loot":
			_draw_sack(g, c + Vector2(-4, 4))
		"automerge":
			_draw_auto_merge(g, c)
		_:
			_draw_twin(g, c)


## Potkovica-magnet okrenuta nagore + tri crtice privlačenja iznad.
func _draw_magnet(g: CanvasItem, c: Vector2) -> void:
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
func _draw_sack(g: CanvasItem, c: Vector2) -> void:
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
func _draw_twin(g: CanvasItem, c: Vector2) -> void:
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
func _draw_auto_merge(g: CanvasItem, c: Vector2) -> void:
	var tex := UiAssets.get_arena_icon(AUTO_MERGE_ICON)
	if tex != null:
		var side := AUTO_MERGE_ICON_SIDE
		g.draw_texture_rect(tex, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), false)
		return
	g.draw_arc(c, 40.0, PI * 1.15, PI * 1.8, 20, UiPopups.OUTLINE, 6.0, true)
	g.draw_arc(c, 40.0, PI * 0.15, PI * 0.8, 20, UiPopups.OUTLINE, 6.0, true)
	_ring(g, c + Vector2(-16, 4), 15.0, Color("#F2D39B"), UiPopups.OUTLINE, 3.0)
	_ring(g, c + Vector2(16, 4), 15.0, Color("#F2D39B"), UiPopups.OUTLINE, 3.0)

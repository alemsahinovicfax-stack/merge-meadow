extends Node2D

## Build 24 (docs/06-production/build-24/run.md): efekti zlatnog grma, niza grmova, tijesnog
## izbjegavanja i niza korpe, u FlyLayeru runa (HUD prostor = prostor svijeta, 1080 širine).
## - Naljepnice u stilu headera (UiRun.sticker_style: boja, debeo tamni rub, tvrda sjena, sjaj)
##   iznad Pipa: iskoče, stoje, dignu se i nestanu; više istovremenih se slaže naviše.
## - Iskrice (fx_frames.sparkle, rasterizovane oštro iz SvgSource): krug oko Pipa za „Close!" (6)
##   i zlatni prasak za zlatni grm (8).
## - Najava zlatnog grma: iskra ispod headera iznad šava dok grm ne uđe u ekran.
## - Niz korpe: puls čipa sjemena 1 → 1,12 → 1 (0,35 s) i mint odsjaj preko njega.
## Sve je u bazenu napravljenom jednom (start runa); kad miruje, sve je sakriveno i ništa se ne crta.
## Reduce motion: samo naljepnice, mirne (bez iskoka i dizanja); bez iskrica, najava miruje, bez pulsa.

const STICKERS := 3
const STICKER_FONT := 40
const STICKER_PAD := Vector2(28, 6)
## Centar naljepnice iznad centra Pipa; sljedeća istovremena ide još STICKER_STACK naviše.
const STICKER_ABOVE := 190.0
## Iznad ScatterBurst (z 40): coini i cvijet zlatnog grma lete ispod natpisa, ne preko njega.
const FX_Z := 45
const STICKER_STACK := 78.0
const STICKER_EDGE := 20.0
const STICKER_POP := 0.6
const STICKER_IN := 0.14
const STICKER_OUT := 0.22
const STICKER_RISE := 24.0
## Build 24 pregled #8: naljepnica preko prepreke (koja ide prema Pipu) postane providna do ove
## vrijednosti, pa igrač vidi prepreku kroz nju (run § 5: „ne preko prepreke ispred“).
const STICKER_SEE_THROUGH := 0.3
## Trajanje naljepnica (s), boje.
const LIFE_GOLDEN := 0.9
const LIFE_COMBO := 0.8
const LIFE_CLOSE := 0.6
const LIFE_BASKET := 0.8
const FILL_GOLDEN := UiRun.STICKER_COIN
const FILL_COMBO := Color("#FFF8F0")
const FILL_CLOSE := UiRun.STICKER_PAUSE
const FILL_BASKET := UiRun.STICKER_SEED

## Iskrice: rasterizacija SVG-a (29 px) × 3 — oštre i kad se prikažu 40–60 px.
const FX_RASTER := 3.0
const CLOSE_SPARKS := 6
const CLOSE_R := Vector2(56, 112)
const CLOSE_SEC := 0.4
const CLOSE_PX := 40.0
const CLOSE_TINT := Color(1.0, 0.97, 0.82)
const GOLD_SPARKS := 8
const GOLD_R := Vector2(40, 160)
const GOLD_SEC := 0.45
const GOLD_PX := 54.0
const GOLD_TINT := Color(1.0, 0.84, 0.3)
## Najava: iskra ispod headera.
const HERALD_PX := 64.0
const HERALD_PULSE := 1.25
const HERALD_PERIOD := 0.5
## Niz korpe.
const PULSE_PEAK := 1.12
const PULSE_SEC := 0.35
const GLOW_GROW := 10.0
const GLOW_SEC := 0.45
const GLOW_ALPHA := 1.0
const GLOW_RIM := 8
const GLOW_SOFT := 14

static var _fx_cache: Dictionary = {}

var _stickers: Array[_Sticker] = []
var _styles: Dictionary = {}
var _close_sparks: Array[Sprite2D] = []
var _gold_sparks: Array[Sprite2D] = []
var _close_tw: Tween
var _gold_tw: Tween
var herald: Sprite2D
var _herald_tw: Tween
var _glow: Panel
var _glow_tw: Tween
var _view_w: float = 1080.0

## Šta je prikazano (testovi): tekstovi naljepnica redom i brojači efekata.
var sticker_log: Array[String] = []
var close_played: int = 0
var golden_played: int = 0
var basket_played: int = 0


## Jedna naljepnica: PanelContainer (stil headera) s Labelom; tween po prikazu.
class _Sticker:
	extends PanelContainer

	var label: Label
	var tween: Tween
	var slot: int = 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false
		label = Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_override("font", UiPopups.font(900, STICKER_FONT))
		label.add_theme_font_size_override("font_size", STICKER_FONT)
		label.add_theme_color_override("font_color", UiRun.INK)
		label.add_theme_constant_override("outline_size", 0)
		add_child(label)
		draw.connect(func() -> void: UiRun.draw_sticker_gloss(self, size))

	func is_live() -> bool:
		return visible and tween != null and tween.is_valid()


func _init() -> void:
	name = "BonusFx"
	z_index = FX_Z
	for i in STICKERS:
		var s := _Sticker.new()
		s.name = "Sticker%d" % i
		s.z_index = 1  # iznad iskrica i najave (ista grana, kasnija djeca)
		add_child(s)
		_stickers.append(s)
	for fill in [FILL_GOLDEN, FILL_COMBO, FILL_CLOSE, FILL_BASKET]:
		var st := UiRun.sticker_style(fill)
		st.content_margin_left = STICKER_PAD.x
		st.content_margin_right = STICKER_PAD.x
		st.content_margin_top = STICKER_PAD.y
		st.content_margin_bottom = STICKER_PAD.y
		_styles[fill.to_html()] = st
	var spark := fx_texture("sparkle")
	# Kap znoja (RunProgressRail.worry) — raster na startu runa, ne u trenutku „Close!".
	fx_texture("sweat")
	for i in CLOSE_SPARKS:
		_close_sparks.append(_sprite("CloseSpark%d" % i, spark))
	for i in GOLD_SPARKS:
		_gold_sparks.append(_sprite("GoldSpark%d" % i, spark))
	herald = _sprite("GoldenHerald", spark)
	herald.modulate = GOLD_TINT
	herald.scale = Vector2.ONE * _px_scale(spark, HERALD_PX)
	_glow = Panel.new()
	_glow.name = "BasketGlow"
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Odsjaj je svijetli mint rub s mekom sjenom oko čipa — broj na čipu ostaje čitljiv.
	var g := StyleBoxFlat.new()
	g.draw_center = false
	g.border_color = UiRun.STICKER_LEVEL
	g.set_border_width_all(GLOW_RIM)
	g.shadow_color = Color(UiRun.STICKER_LEVEL, 0.7)
	g.shadow_size = GLOW_SOFT
	g.set_corner_radius_all(UiRun.STICKER_RADIUS + int(GLOW_GROW))
	_glow.add_theme_stylebox_override("panel", g)
	_glow.visible = false
	add_child(_glow)


func _sprite(node_name: String, tex: Texture2D) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = node_name
	s.texture = tex
	s.visible = false
	add_child(s)
	return s


static func _px_scale(tex: Texture2D, px: float) -> float:
	return 1.0 if tex == null else px / maxf(1.0, float(tex.get_width()))


## Oštra tekstura Pip fx sličice (sparkle, sweat …) iz SVG teksta (SvgSource — radi i u exportu).
static func fx_texture(id: String, raster: float = FX_RASTER) -> Texture2D:
	var key := "%s@%.2f" % [id, raster]
	if _fx_cache.has(key):
		return _fx_cache[key]
	var path := "res://assets/pip/fx/%s.svg" % id
	var tex: Texture2D = null
	var svg := SvgSource.read(path)
	if not svg.is_empty():
		var img := Image.new()
		if img.load_svg_from_string(svg, raster) == OK and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	if tex == null and ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_fx_cache[key] = tex
	return tex


func set_view_width(w: float) -> void:
	_view_w = maxf(1.0, w)


# --- naljepnice ---

## Naljepnica `text` iznad Pipa (`pip` = centar Pipa, HUD prostor), `life` s.
func show_sticker(text: String, fill: Color, life: float, pip: Vector2) -> void:
	var s := _take_sticker()
	if s.tween != null and s.tween.is_valid():
		s.tween.kill()
	s.slot = _free_slot(s)
	s.add_theme_stylebox_override("panel", _styles.get(fill.to_html(), _styles[FILL_COMBO.to_html()]))
	s.label.text = text
	var sz := s.get_combined_minimum_size()
	s.size = sz
	s.pivot_offset = sz * 0.5
	var cx := clampf(pip.x, sz.x * 0.5 + STICKER_EDGE, _view_w - sz.x * 0.5 - STICKER_EDGE)
	var cy := pip.y - STICKER_ABOVE - STICKER_STACK * float(s.slot)
	s.position = Vector2(cx, cy) - sz * 0.5
	s.modulate.a = 1.0
	_set_see_through(s, false)
	s.scale = Vector2.ONE * UiMotion.from_scale(STICKER_POP)
	s.visible = true
	s.queue_redraw()
	var tw := create_tween()
	tw.tween_property(s, "scale", Vector2.ONE, UiMotion.dur(STICKER_IN)).set_trans(UiMotion.trans(Tween.TRANS_BACK)).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(0.0, life - STICKER_IN - STICKER_OUT))
	tw.tween_property(s, "modulate:a", 0.0, STICKER_OUT)
	if UiMotion.fx():
		tw.parallel().tween_property(s, "position:y", s.position.y - STICKER_RISE, STICKER_OUT).set_ease(Tween.EASE_IN)
	tw.tween_callback(s.hide)
	s.tween = tw
	sticker_log.append(text)


func _take_sticker() -> _Sticker:
	for s in _stickers:
		if not s.is_live():
			return s
	# Sve zauzete: najstarija (najniži slot) ustupa mjesto.
	var oldest := _stickers[0]
	for s in _stickers:
		if s.slot < oldest.slot:
			oldest = s
	return oldest


func _free_slot(me: _Sticker) -> int:
	var used := {}
	for s in _stickers:
		if s != me and s.is_live():
			used[s.slot] = true
	var k := 0
	while used.has(k):
		k += 1
	return k


## #8: naljepnice koje se sijeku s nekom preprekom (HUD prostor) postanu providne, ostale pune.
## Zove se svaki frejm runa dok ima vidljivih naljepnica (has_live_sticker).
func see_through(obstacle_rects: Array[Rect2]) -> void:
	for s in _stickers:
		if not s.visible:
			continue
		var r := Rect2(s.position, s.size)
		var hit := false
		for o in obstacle_rects:
			if r.intersects(o):
				hit = true
				break
		_set_see_through(s, hit)


func has_live_sticker() -> bool:
	for s in _stickers:
		if s.visible:
			return true
	return false


## Providnost naljepnice (self_modulate panela i teksta — modulate:a vodi tween nestajanja).
func sticker_alpha(index: int) -> float:
	return _stickers[index].self_modulate.a if index >= 0 and index < _stickers.size() else 1.0


func _set_see_through(s: _Sticker, on: bool) -> void:
	var a := STICKER_SEE_THROUGH if on else 1.0
	if is_equal_approx(s.self_modulate.a, a):
		return
	s.self_modulate.a = a
	s.label.self_modulate.a = a


## Žive naljepnice (testovi): tekstovi vidljivih.
func live_stickers() -> Array[String]:
	var out: Array[String] = []
	for s in _stickers:
		if s.is_live():
			out.append(s.label.text)
	return out


## Pravougaonici vidljivih naljepnica (HUD prostor; testovi preklapanja).
func sticker_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for s in _stickers:
		if s.is_live():
			out.append(Rect2(s.position, s.size))
	return out


# --- efekti ---

## B1: zlatni grm pokupljen — naljepnica + zlatni prasak iskrica.
func play_golden(at: Vector2, pip: Vector2, text: String) -> void:
	golden_played += 1
	show_sticker(text, FILL_GOLDEN, LIFE_GOLDEN, pip)
	if UiMotion.fx():
		_gold_tw = _burst(_gold_sparks, _gold_tw, at, GOLD_R, GOLD_SEC, GOLD_PX, GOLD_TINT, 0.2)


## B2: kombo niz (Bush ×2 / ×3).
func play_combo(pip: Vector2, text: String) -> void:
	show_sticker(text, FILL_COMBO, LIFE_COMBO, pip)


## B10: tijesno izbjegavanje — krug iskrica oko Pipa + „Close!".
func play_close(pip: Vector2, text: String) -> void:
	close_played += 1
	show_sticker(text, FILL_CLOSE, LIFE_CLOSE, pip)
	if UiMotion.fx():
		_close_tw = _burst(_close_sparks, _close_tw, pip, CLOSE_R, CLOSE_SEC, CLOSE_PX, CLOSE_TINT, 0.0)


## B11: niz korpe — puls čipa sjemena, mint odsjaj, naljepnica.
func play_basket(pip: Vector2, text: String, chip: Control) -> void:
	basket_played += 1
	show_sticker(text, FILL_BASKET, LIFE_BASKET, pip)
	if not UiMotion.fx() or chip == null or not is_instance_valid(chip):
		return
	chip.pivot_offset = chip.size * 0.5
	var old: Tween = chip.get_meta("basket_pulse") if chip.has_meta("basket_pulse") else null
	if old != null and old.is_valid():
		old.kill()
	var t := chip.create_tween()
	t.tween_property(chip, "scale", Vector2.ONE * PULSE_PEAK, PULSE_SEC * 0.4).set_ease(Tween.EASE_OUT)
	t.tween_property(chip, "scale", Vector2.ONE, PULSE_SEC * 0.6).set_ease(Tween.EASE_IN)
	chip.set_meta("basket_pulse", t)
	var r := chip.get_global_rect().grow(GLOW_GROW)
	_glow.position = r.position
	_glow.size = r.size
	_glow.modulate.a = GLOW_ALPHA
	_glow.visible = true
	if _glow_tw != null and _glow_tw.is_valid():
		_glow_tw.kill()
	_glow_tw = create_tween()
	_glow_tw.tween_property(_glow, "modulate:a", 0.0, GLOW_SEC).set_ease(Tween.EASE_IN)
	_glow_tw.tween_callback(_glow.hide)


## Krug iskrica: od r.x do r.y oko `center`, rastu pa nestanu; jedan Tween za sve.
func _burst(pool: Array[Sprite2D], old: Tween, center: Vector2, r: Vector2, sec: float, px: float, tint: Color, turn: float) -> Tween:
	if old != null and old.is_valid():
		old.kill()
	var tw := create_tween().set_parallel(true)
	var n := pool.size()
	for i in n:
		var sp := pool[i]
		var dir := Vector2.from_angle(TAU * float(i) / float(n) - PI * 0.5 + turn)
		var k := _px_scale(sp.texture, px)
		sp.position = center + dir * r.x
		sp.scale = Vector2.ONE * k * 0.4
		sp.rotation = 0.0
		sp.modulate = tint
		sp.visible = true
		tw.tween_property(sp, "position", center + dir * r.y, sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "scale", Vector2.ONE * k, sec * 0.4).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "rotation", 0.9, sec)
		tw.tween_property(sp, "modulate:a", 0.0, sec * 0.5).set_delay(sec * 0.5)
	tw.chain().tween_callback(_hide_all_in.bind(pool))
	return tw


func _hide_all_in(pool: Array[Sprite2D]) -> void:
	for sp in pool:
		sp.visible = false


# --- najava zlatnog grma ---

func show_herald(at: Vector2) -> void:
	herald.position = at
	if herald.visible:
		return
	herald.visible = true
	var k := _px_scale(herald.texture, HERALD_PX)
	herald.scale = Vector2.ONE * k
	if _herald_tw != null and _herald_tw.is_valid():
		_herald_tw.kill()
	if not UiMotion.idle_loops():
		return
	_herald_tw = create_tween().set_loops()
	_herald_tw.tween_property(herald, "scale", Vector2.ONE * k * HERALD_PULSE, HERALD_PERIOD * 0.5).set_trans(Tween.TRANS_SINE)
	_herald_tw.tween_property(herald, "scale", Vector2.ONE * k, HERALD_PERIOD * 0.5).set_trans(Tween.TRANS_SINE)


func hide_herald() -> void:
	if _herald_tw != null and _herald_tw.is_valid():
		_herald_tw.kill()
	herald.visible = false


func is_herald_visible() -> bool:
	return herald.visible


## Vidljivi dijelovi (budžet / testovi): naljepnice, iskrice, najava, odsjaj.
func live_parts() -> int:
	var n := live_stickers().size()
	for sp in _close_sparks + _gold_sparks:
		if sp.visible:
			n += 1
	if herald.visible:
		n += 1
	if _glow.visible:
		n += 1
	return n


func live_sparks() -> int:
	var n := 0
	for sp in _close_sparks + _gold_sparks:
		if sp.visible:
			n += 1
	return n


## Novi run / Revive: sve stane i sakrije se.
func clear() -> void:
	for t in [_close_tw, _gold_tw, _herald_tw, _glow_tw]:
		if t != null and (t as Tween).is_valid():
			(t as Tween).kill()
	for s in _stickers:
		if s.tween != null and s.tween.is_valid():
			s.tween.kill()
		s.visible = false
		_set_see_through(s, false)
	for sp in _close_sparks + _gold_sparks:
		sp.visible = false
	herald.visible = false
	_glow.visible = false

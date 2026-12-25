class_name GuideOverlay
extends Control

## FIX-TEL-6e (2026-12-08): jedna lekcija vodiča preko cijelog ekrana (CanvasLayer 95, dijete
## scene / stranice koja je pokreće — umire s njom).
##   · scrim (UiPopups.SCRIM) s rupom-reflektorom oko cilja i krem obrubom;
##   · kartica u stilu oblačića sistema (design_handoff_popups): naslov 52/900, tekst 40/700,
##     tačkice koraka, „Skip" i „Next" / „Got it" (PopupButton);
##   · ruka (crtana ovdje): tap, swipe lijevo-desno, prevlačenje A → B. S Reduce motion stoji.
## Korak (Dictionary):
##   title, text          — kratko (naslov ≤ 4 riječi, tekst ≤ 2 rečenice)
##   target: Callable     — vraća Rect2 u koordinatama viewporta (prazan = bez reflektora)
##   gesture: String      — "", "tap", "swipe", "drag"
##   drag_to: Callable    — Vector2 kraj prevlačenja (za "drag"; početak je centar targeta)
##   wait: String         — "button" (Next) ili "action" (čeka action: Callable → bool)
##   pause: bool          — "button" korak pauzira stablo (igra stoji dok igrač čita)
##   through: bool        — područje: dodir u reflektoru prolazi, tap završi korak (Next ostaje)
##   next: bool           — „tap" / „swipe" korak ipak ima Next (tap nešto troši)
##   button: String       — tekst dugmeta (default „Next", zadnji korak „Got it")
##   round: bool          — jedan okrugao cilj (Pip, Nibbs, stvar u runu): reflektor je krug / pilula
##   radius: float|Callable — više okruglih stvari (par sjemenki): radijus jedne; ugao izreza je
##                          koncentričan s njom (pilula preko dijagonalnog para bi je odsjekla)
## Build 21 (10h T5): korak „tap" s ciljem — dodir u reflektoru prolazi do dugmeta ispod (Play, cvijet,
## tab) i ujedno završi korak (zadnji korak = kraj lekcije). Ranije je ruka pokazivala tap koji ne radi.
## Build 22 (P11-B, želja vlasnika): korak „tap" / „swipe" s ciljem NEMA dugme Next / Got it — igrač
## tapne / povuče ono na šta reflektor pokazuje (oznaka „Your turn!", Skip ostaje; `next: true` vrati
## dugme). `through: true` = područje (lista, tabovi, kartica): dodir prolazi i tap završi korak, Next
## ostaje. Bez cilja na ekranu dugme se vrati (da se ne zaglavi). Pomjeren prst (skrol) nije tap.
## Kad igrač ode sa stranice huba, lekcija se skloni i sljedeći put nastavi (GuideHub.tick → leave()).
## Build 22 P13 (vlasnik: „ukazivanje ima zakrivljene uglove a ne samo da bude flat kvadrat"): izrez u
## zatamnjenju, meki sjaj i obrub dijele isti radijus (hole_radius): mali cilj je krug / pilula, veći
## zaobljen pravougaonik do HOLE_R_SAFE (ugao cilja nikad ne ode u mrak), `round` uvijek krug / pilula.

signal finished(id: String, skipped: bool)

const LAYER := 95
const CARD_W := 900.0
const CARD_PAD := Vector2(44, 40)
const TITLE_PX := 52
const BODY_PX := 40
const GAP := 18.0
const FOOT_H := 132.0
const HOLE_PAD := 18.0
const HOLE_R := 30
## P13: najveći radijus koji ne reže pravougaoni cilj: (r − HOLE_PAD)·√2 ≤ r ⇒ r ≤ HOLE_PAD·(2 + √2).
const HOLE_R_SAFE := 61.0
const RING_W := 6
## P13: meki sjaj oko obruba (krem, prema van blijedi do 0).
const GLOW_W := 30.0
const GLOW_A := 0.32
const EDGE := 32.0
const SPOT_GAP := 36.0
const S_NEXT := "Next"
const S_DONE := "Got it"
const S_SKIP := "Skip"
const S_TRY := "Your turn!"
const HAND_SEC := {"tap": 1.2, "swipe": 2.2, "drag": 1.8}
## Tap u reflektoru: prst se smije pomjeriti najviše ovoliko (inače je skrol / potez, ne tap).
const TAP_SLOP := 36.0

var id: String = ""
var steps: Array = []
var step_i: int = -1

var _layer: CanvasLayer
var _card: Control
var _next: PopupButton
var _skip: Control
var _t: float = 0.0
var _hole := Rect2()
var _card_rect := Rect2()
var _paused_tree: bool = false
var _done: bool = false
## Dodir je počeo u reflektoru (tap-through: pušten u reflektoru = korak gotov).
var _hole_press: bool = false
var _hole_press_at := Vector2.ZERO


static func start(host: Node, p_id: String, p_steps: Array) -> GuideOverlay:
	var layer := CanvasLayer.new()
	layer.name = "GuideLayer"
	layer.layer = LAYER
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(layer)
	var o := GuideOverlay.new()
	o.id = p_id
	o.steps = p_steps
	o._layer = layer
	layer.add_child(o)
	o._go(0)
	return o


func _init() -> void:
	name = "GuideOverlay"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_card = Control.new()
	_card.name = "GuideCard"
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.draw.connect(_draw_card)
	add_child(_card)
	_next = PopupButton.new()
	_next.name = "GuideNext"
	_card.add_child(_next)
	_next.clicked.connect(_on_next)
	_skip = _SkipLink.new()
	_skip.name = "GuideSkip"
	_card.add_child(_skip)
	(_skip as _SkipLink).tapped.connect(_on_skip)


func _ready() -> void:
	get_viewport().size_changed.connect(_layout)


func is_running() -> bool:
	return not _done


func current() -> Dictionary:
	return steps[step_i] if step_i >= 0 and step_i < steps.size() else {}


func step_title() -> String:
	return str(current().get("title", ""))


func hole() -> Rect2:
	return _hole


func card_rect() -> Rect2:
	return _card_rect


## Test: „Next" kao da je igrač tapnuo.
func press_next() -> void:
	_on_next()


func skip() -> void:
	_on_skip()


func _go(i: int) -> void:
	_set_pause(false)
	step_i = i
	if step_i >= steps.size():
		_finish(false)
		return
	var s := current()
	var action := str(s.get("wait", "button")) == "action"
	# Korak „action": dodir prolazi do igre (kartica i dalje prima svoj Skip).
	mouse_filter = Control.MOUSE_FILTER_IGNORE if action else Control.MOUSE_FILTER_STOP
	_next.visible = not action
	if not action:
		_next.configure("primary", str(s.get("button", S_DONE if step_i == steps.size() - 1 else S_NEXT)))
	# P11-B: korak „tap" čeka tap na cilj — Skip je izlaz ako igrač ne želi.
	_skip.visible = step_i < steps.size() - 1 or action or _wants_action(s)
	_t = 0.0
	if not action and bool(s.get("pause", false)):
		_set_pause(true)
	Sfx.play("ui_toast")
	_layout()
	set_process(true)
	# Prvi korak: cijeli overlay uđe (fade). Sljedeći: scrim ostaje, mijenja se samo kartica.
	var node: CanvasItem = self if step_i == 0 else _card
	if UiMotion.on():
		node.modulate.a = 1.0
	else:
		node.modulate.a = 0.0
		create_tween().tween_property(node, "modulate:a", 1.0, 0.18)


func _on_next() -> void:
	if _done:
		return
	Sfx.play("ui_tap")
	_go(step_i + 1)


## P11-B: dodir u reflektoru prolazi do cilja ispod: gesta „tap" / „swipe" ili `through: true`
## (područje: lista, traka tabova, kartica — tap u njemu radi svoje i završi korak).
func _passes(s: Dictionary) -> bool:
	if str(s.get("wait", "button")) == "action" or not s.get("target") is Callable:
		return false
	var g := str(s.get("gesture", ""))
	return g == "tap" or g == "swipe" or bool(s.get("through", false))


## P11-B: korak bez dugmeta Next / Got it — igrač tapne / povuče ono na šta reflektor pokazuje.
## `next: true` vrati dugme (tap nešto troši, npr. Sell all — igrač smije i samo pročitati).
func _wants_action(s: Dictionary) -> bool:
	var g := str(s.get("gesture", ""))
	return _passes(s) and (g == "tap" or g == "swipe") and not bool(s.get("next", false))


## P11-B: dugme samo kad korak ne čeka radnju na cilju koji je na ekranu (bez cilja se vrati).
func _sync_next() -> void:
	var action := str(current().get("wait", "button")) == "action"
	_next.visible = not action and not waits_for_target_tap()


## Korak čeka tap / swipe na cilj: nema dugmeta Next / Got it („Your turn!", Skip ostaje).
func waits_for_target_tap() -> bool:
	return tap_through() and _wants_action(current())


## Čvor koji je pokrenuo lekciju (stranica huba, sheet, scena).
func host() -> Node:
	return _layer.get_parent() if _layer != null and is_instance_valid(_layer) else null


## P11-B: igrač je otišao sa stranice lekcije (tab, swipe, kartica koja vodi drugdje). Lekcija
## se skloni bez „viđeno" i sljedeći put krene od ovog koraka (Guide.resume). Ako je odvede tap na
## cilj (prst još dolje ili zadnji korak već viđen), korak je odrađen.
func leave() -> void:
	if _done:
		return
	# Prst je još na cilju: dugme huba (HubPressable) okida na PRITISAK, pa tab / kartica odvede
	# na drugu stranicu prije puštanja — taj tap je radnja koraka (korak gotov).
	var by_tap := _hole_press and tap_through()
	var nxt := step_i + 1 if by_tap else step_i
	if nxt >= steps.size():
		_finish(false)
		return
	if nxt >= 0:
		Guide.resume[id] = str((steps[nxt] as Dictionary).get("title", ""))
	_finish(false, false)


## Dodir u reflektoru ide do cilja ispod (tap / swipe / područje; ne „action" — tamo prolazi sve).
func tap_through() -> bool:
	if _done or step_i < 0 or step_i >= steps.size() or _hole.size == Vector2.ZERO:
		return false
	return _passes(current())


func _tap_hole() -> Rect2:
	return _hole.grow(HOLE_PAD)


func _has_point(point: Vector2) -> bool:
	if tap_through() and _tap_hole().has_point(point):
		return false
	return Rect2(Vector2.ZERO, size).has_point(point)


## Vidi dodir prije GUI-ja (ne troši ga): pritisak i puštanje u reflektoru = igrač je tapnuo cilj.
func _input(event: InputEvent) -> void:
	if not tap_through():
		_hole_press = false
		return
	var pos: Vector2
	var pressed: bool
	if event is InputEventScreenTouch:
		pos = (event as InputEventScreenTouch).position
		pressed = (event as InputEventScreenTouch).pressed
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		# Telefon: emulirani miš prati svaki dodir — broji se samo touch.
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		pos = (event as InputEventMouseButton).position
		pressed = (event as InputEventMouseButton).pressed
	else:
		return
	var inside := _tap_hole().has_point(pos)
	if pressed:
		_hole_press = inside
		_hole_press_at = pos
	elif _hole_press:
		_hole_press = false
		var moved := pos.distance_to(_hole_press_at) > TAP_SLOP
		# Swipe: počeo u reflektoru = radnja (pušten bilo gdje). Tap / područje: pušten u
		# reflektoru bez pomjeranja (skrol liste nije tap).
		var swipe := str(current().get("gesture", "")) == "swipe"
		if (swipe and (moved or inside)) or (not swipe and inside and not moved):
			# Zadnji korak: viđeno ODMAH — tap može odvesti u drugu scenu (Play, Endless) prije
			# odgođenog poziva (P11-B). Korak se pomjeri odgođeno, da dodir prvo stigne do cilja.
			if step_i == steps.size() - 1:
				Guide.mark(id)
				Guide.resume.erase(id)
			call_deferred("_on_hole_tap", step_i)


## `at` = korak u kojem je tap počeo: dupli događaj (miš + dodir) ne preskače dva koraka.
func _on_hole_tap(at: int) -> void:
	if _done or at != step_i:
		return
	_go(step_i + 1)


func _on_skip() -> void:
	if _done:
		return
	Sfx.play("ui_back")
	# Build 23 (T16): koja lekcija i na kojem koraku igrač preskače (Analytics, jednom po lekciji).
	var analytics := get_node_or_null("/root/Analytics")
	if analytics != null and analytics.has_method("note_guide_skip"):
		analytics.call("note_guide_skip", id, step_i + 1, steps.size())
	_finish(true)


func _finish(skipped: bool, mark_seen: bool = true) -> void:
	if _done:
		return
	_done = true
	_set_pause(false)
	if mark_seen:
		Guide.mark(id)
		Guide.resume.erase(id)
	if Guide.active == self:
		Guide.active = null
	finished.emit(id, skipped)
	if _layer != null and is_instance_valid(_layer):
		_layer.queue_free()


func _set_pause(on: bool) -> void:
	if not is_inside_tree():
		_paused_tree = false
		return
	if on and not get_tree().paused:
		get_tree().paused = true
		_paused_tree = true
	elif not on and _paused_tree:
		get_tree().paused = false
		_paused_tree = false


func _exit_tree() -> void:
	if _paused_tree and is_inside_tree():
		get_tree().paused = false
	_paused_tree = false
	if Guide.active == self:
		Guide.active = null


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	var s := current()
	if str(s.get("wait", "button")) == "action":
		var act: Variant = s.get("action")
		if act is Callable and (act as Callable).is_valid() and bool((act as Callable).call()):
			Sfx.play("ui_toggle_on")
			_go(step_i + 1)
			return
	# Cilj se može pomjeriti (skrol, Pip u runu) — reflektor ga prati.
	var r := _target_rect(s)
	if not r.is_equal_approx(_hole):
		_layout()
	queue_redraw()


func _view() -> Vector2:
	return get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1080, 1920)


func _target_rect(s: Dictionary) -> Rect2:
	var cb: Variant = s.get("target")
	if cb is Callable and (cb as Callable).is_valid():
		var r: Variant = (cb as Callable).call()
		if r is Rect2:
			return r
	return Rect2()


func _layout() -> void:
	if not is_inside_tree() or step_i < 0 or step_i >= steps.size():
		return
	var v := _view()
	position = Vector2.ZERO
	size = v
	var s := current()
	_hole = _target_rect(s)
	var inset := SafeAreaHelper.get_insets(get_viewport())
	var w := minf(CARD_W, v.x - EDGE * 2.0)
	var h := _card_height(s, w)
	var x := (v.x - w) * 0.5
	var top_min := inset.x + EDGE
	var bottom_max := v.y - inset.z - EDGE
	var y: float
	if _hole.size == Vector2.ZERO:
		y = v.y * 0.42 - h * 0.5
	else:
		var hr := _hole.grow(HOLE_PAD)
		var below := hr.end.y + SPOT_GAP
		var above := hr.position.y - SPOT_GAP - h
		# Ispod cilja ako stane, inače iznad; ako ni jedno — gdje ima više mjesta.
		if below + h <= bottom_max and (hr.get_center().y < v.y * 0.55 or above < top_min):
			y = below
		elif above >= top_min:
			y = above
		else:
			y = below if (bottom_max - hr.end.y) > (hr.position.y - top_min) else above
	y = clampf(y, top_min, maxf(top_min, bottom_max - h))
	_card_rect = Rect2(x, y, w, h)
	_card.position = _card_rect.position
	_card.size = _card_rect.size
	var bw := 300.0
	_next.custom_minimum_size = Vector2(bw, UiPopups.button_height(false))
	_next.size = _next.custom_minimum_size
	_next.position = Vector2(w - CARD_PAD.x - bw, h - CARD_PAD.y - _next.size.y)
	_skip.size = Vector2(200, 96)
	_skip.position = Vector2(CARD_PAD.x - 16.0, h - CARD_PAD.y - _next.size.y * 0.5 - 48.0)
	_sync_next()
	_card.queue_redraw()
	queue_redraw()


func _text_h(weight: int, px: int, text: String, w: float) -> float:
	if text.is_empty():
		return 0.0
	var f := UiPopups.font(weight, px)
	return f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w, px).y


func _card_height(s: Dictionary, w: float) -> float:
	var tw := w - CARD_PAD.x * 2.0
	return CARD_PAD.y + _text_h(900, TITLE_PX, str(s.get("title", "")), tw) + GAP \
		+ _text_h(700, BODY_PX, str(s.get("text", "")), tw) + GAP + FOOT_H + CARD_PAD.y * 0.5


func _draw() -> void:
	var v := size
	var col := UiPopups.SCRIM
	if _hole.size == Vector2.ZERO:
		draw_rect(Rect2(Vector2.ZERO, v), col)
	else:
		var h := _hole.grow(HOLE_PAD)
		var r := hole_radius(h, bool(current().get("round", false)), _content_radius(current()))
		var detail := corner_detail(r)
		_draw_scrim_around(h, r, detail, v, col)
		_draw_glow(h, r, detail)
		var ring := UiPopups._box(Color.TRANSPARENT, roundi(r), RING_W, UiPopups.WARM_WHITE)
		ring.draw_center = false
		ring.corner_detail = detail
		draw_style_box(ring, h)
	_draw_hand()


## P13: radijus reflektora za već prošireni izrez `h` (vidi zaglavlje). Krug / pilula = pola kraće strane.
static func hole_radius(h: Rect2, is_round: bool = false, content_r: float = 0.0) -> float:
	var half := minf(h.size.x, h.size.y) * 0.5
	if content_r > 0.0:
		return minf(half, content_r + HOLE_PAD)
	return half if is_round else minf(half, HOLE_R_SAFE)


func _content_radius(s: Dictionary) -> float:
	var v: Variant = s.get("radius", 0.0)
	if v is Callable:
		v = (v as Callable).call() if (v as Callable).is_valid() else 0.0
	return float(v) if (v is float or v is int) else 0.0


static func corner_detail(r: float) -> int:
	return clampi(int(r / 5.0), 6, 24)


## Tačke zaobljenog pravougaonika redom TL → TR → BR → BL (isti uglovi za svaki radijus, pa se
## unutrašnja i vanjska kontura sjaja poklapaju tačka po tačka).
static func rounded_outline(h: Rect2, r: float, detail: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var centers := [Vector2(h.position.x + r, h.position.y + r), Vector2(h.end.x - r, h.position.y + r),
		h.end - Vector2(r, r), Vector2(h.position.x + r, h.end.y - r)]
	var starts := [PI, PI * 1.5, 0.0, PI * 0.5]
	for k in 4:
		for i in detail + 1:
			var a: float = float(starts[k]) + PI * 0.5 * float(i) / float(detail)
			pts.append(centers[k] + Vector2(cos(a), sin(a)) * r)
	return pts


## Zatamnjenje oko izreza: 4 pravougaonika van `h` + 4 ugla od ugla pravougaonika do luka. Luk je
## pola obruba unutra, pa nazubljeni rub poligona leži ispod (neprozirnog) obruba.
func _draw_scrim_around(h: Rect2, r: float, detail: int, v: Vector2, col: Color) -> void:
	draw_rect(Rect2(0, 0, v.x, maxf(0.0, h.position.y)), col)
	draw_rect(Rect2(0, h.end.y, v.x, maxf(0.0, v.y - h.end.y)), col)
	draw_rect(Rect2(0, h.position.y, maxf(0.0, h.position.x), h.size.y), col)
	draw_rect(Rect2(h.end.x, h.position.y, maxf(0.0, v.x - h.end.x), h.size.y), col)
	if r < 1.0:
		return
	var fr := maxf(0.0, r - float(RING_W) * 0.5)
	var corners := [h.position, Vector2(h.end.x, h.position.y), h.end, Vector2(h.position.x, h.end.y)]
	var starts := [PI, PI * 1.5, 0.0, PI * 0.5]
	var signs := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for k in 4:
		var corner: Vector2 = corners[k]
		var c: Vector2 = corner + (signs[k] as Vector2) * r
		var a0: float = starts[k]
		var poly := PackedVector2Array([corner, c + Vector2(cos(a0), sin(a0)) * r])
		for i in detail + 1:
			var a := a0 + PI * 0.5 * float(i) / float(detail)
			poly.append(c + Vector2(cos(a), sin(a)) * fr)
		poly.append(c + Vector2(cos(a0 + PI * 0.5), sin(a0 + PI * 0.5)) * r)
		draw_colored_polygon(poly, col)


## Meki sjaj: traka od obruba prema van (GLOW_W), krem GLOW_A → 0, isti radijus + širina.
func _draw_glow(h: Rect2, r: float, detail: int) -> void:
	var inner := rounded_outline(h, r, detail)
	var outer := rounded_outline(h.grow(GLOW_W), r + GLOW_W, detail)
	var n := inner.size()
	var pts := PackedVector2Array()
	pts.append_array(inner)
	pts.append_array(outer)
	var cols := PackedColorArray()
	cols.resize(n * 2)
	var c_in := Color(UiPopups.WARM_WHITE, GLOW_A)
	var c_out := Color(UiPopups.WARM_WHITE, 0.0)
	for i in n:
		cols[i] = c_in
		cols[n + i] = c_out
	var idx := PackedInt32Array()
	for i in n:
		var j := (i + 1) % n
		idx.append_array([i, n + i, n + j, i, n + j, j])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)


# ── kartica ──────────────────────────────────────────────────────────────────

func _draw_card() -> void:
	var s := current()
	var r := Rect2(Vector2.ZERO, _card.size)
	var sb := UiPopups._box(UiPopups.WARM_WHITE, 40, 4)
	sb.shadow_color = UiPopups.DROP
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(0, 10)
	_card.draw_style_box(sb, r)
	var tw := r.size.x - CARD_PAD.x * 2.0
	var y := CARD_PAD.y
	var title := str(s.get("title", ""))
	var tf := UiPopups.font(900, TITLE_PX)
	_card.draw_multiline_string(tf, Vector2(CARD_PAD.x, y + tf.get_ascent(TITLE_PX)), title,
		HORIZONTAL_ALIGNMENT_LEFT, tw, TITLE_PX, -1, UiPopups.OUTLINE)
	y += _text_h(900, TITLE_PX, title, tw) + GAP
	var body := str(s.get("text", ""))
	var bf := UiPopups.font(700, BODY_PX)
	_card.draw_multiline_string(bf, Vector2(CARD_PAD.x, y + bf.get_ascent(BODY_PX)), body,
		HORIZONTAL_ALIGNMENT_LEFT, tw, BODY_PX, -1, UiPopups.INK_SOFT)
	# Tačkice koraka (iznad podnožja, desno od Skip / lijevo od Next).
	var n := steps.size()
	if n > 1:
		var dot := 14.0
		var gap := 12.0
		var total := n * dot + (n - 1) * gap
		# U redu podnožja, između „Skip" i dugmeta (ne preko teksta).
		var dx := r.size.x * 0.5 - total * 0.5 - 40.0
		var dy := r.size.y - CARD_PAD.y - UiPopups.button_height(false) * 0.5
		for i in n:
			var c := UiPopups.OUTLINE if i == step_i else Color(UiPopups.OUTLINE, 0.22)
			_card.draw_circle(Vector2(dx + dot * 0.5 + i * (dot + gap), dy), dot * 0.5, c)
	if str(s.get("wait", "button")) == "action" or waits_for_target_tap():
		var px := 44
		var txt := S_TRY
		var w := UiPopups.text_w(900, px, txt)
		var pill := Rect2(r.size.x - CARD_PAD.x - w - 48.0, r.size.y - CARD_PAD.y - 88.0, w + 48.0, 80.0)
		_card.draw_style_box(UiPopups._box(UiPopups.MINT, 40, 3), pill)
		UiPopups.draw_text(_card, 900, px, txt, Vector2(pill.position.x + 24.0, pill.get_center().y - px * 0.5), UiPopups.OUTLINE)


# ── ruka ─────────────────────────────────────────────────────────────────────

func _hand_tip() -> Vector2:
	var s := current()
	var g := str(s.get("gesture", ""))
	if g.is_empty() or _hole.size == Vector2.ZERO:
		return Vector2.INF
	var c := _hole.get_center()
	var still := UiMotion.on()
	match g:
		"tap":
			return c
		"swipe":
			if still:
				return c
			var k := fmod(_t, float(HAND_SEC.swipe)) / float(HAND_SEC.swipe)
			var x := sin(k * TAU) * 190.0
			return c + Vector2(x, 0.0)
		"drag":
			var to: Variant = Vector2.INF
			var cb: Variant = s.get("drag_to")
			if cb is Callable and (cb as Callable).is_valid():
				to = (cb as Callable).call()
			if not (to is Vector2) or to == Vector2.INF:
				return c
			var from: Vector2 = s.get("drag_from").call() if s.get("drag_from") is Callable else c
			if still:
				return from
			var k := fmod(_t, float(HAND_SEC.drag)) / float(HAND_SEC.drag)
			var e := clampf((k - 0.15) / 0.6, 0.0, 1.0)
			e = e * e * (3.0 - 2.0 * e)
			return from.lerp(to as Vector2, e)
	return c


func _draw_hand() -> void:
	var tip := _hand_tip()
	if tip == Vector2.INF:
		return
	var s := current()
	var g := str(s.get("gesture", ""))
	var still := UiMotion.on()
	var press := 0.0
	if g == "tap" and not still:
		var k := fmod(_t, float(HAND_SEC.tap)) / float(HAND_SEC.tap)
		press = UiLevels.bell(k, 0.25, 0.55)
	elif g == "drag" and not still:
		var k2 := fmod(_t, float(HAND_SEC.drag)) / float(HAND_SEC.drag)
		press = 1.0 if k2 > 0.1 and k2 < 0.8 else 0.0
	elif g == "swipe" and not still:
		press = 1.0
	# Trag / strelice.
	if g == "swipe":
		var c := _hole.get_center()
		_draw_arrow(c + Vector2(-110, 150), c + Vector2(-250, 150))
		_draw_arrow(c + Vector2(110, 150), c + Vector2(250, 150))
	elif g == "drag" and s.get("drag_to") is Callable:
		var to: Vector2 = (s.get("drag_to") as Callable).call()
		var from: Vector2 = s.get("drag_from").call() if s.get("drag_from") is Callable else _hole.get_center()
		if to != Vector2.INF:
			_draw_dashed(from, to)
			draw_circle(to, 22.0, Color(UiPopups.WARM_WHITE, 0.85))
			draw_arc(to, 22.0, 0.0, TAU, 32, UiPopups.OUTLINE, 4.0)
	if press > 0.0:
		var rr := 30.0 + 26.0 * press
		draw_arc(tip, rr, 0.0, TAU, 40, Color(UiPopups.WARM_WHITE, 0.9 * press), 6.0)
	var sc := 1.0 - 0.08 * press
	_draw_finger(tip, sc)


func _draw_finger(tip: Vector2, sc: float) -> void:
	var ink := UiPopups.OUTLINE
	var fill := UiPopups.WARM_WHITE
	var o := tip + Vector2(16, 18) * sc
	# Kažiprst: kapsula od vrha nadolje-desno.
	var fw := 44.0 * sc
	var fl := 104.0 * sc
	var finger := Rect2(o + Vector2(-fw * 0.5, 0.0), Vector2(fw, fl))
	var palm := Rect2(o + Vector2(-fw * 0.5 - 6.0 * sc, fl * 0.62), Vector2(fw + 64.0 * sc, 92.0 * sc))
	draw_style_box(UiPopups._box(fill, int(34.0 * sc), 5, ink), palm)
	draw_style_box(UiPopups._box(fill, int(fw * 0.5), 5, ink), finger)
	# Nokat.
	draw_arc(o + Vector2(0, fw * 0.42), fw * 0.22, PI * 1.1, PI * 1.9, 12, Color(ink, 0.45), 3.0)
	# Pregibi ostalih prstiju na dlanu.
	for i in 3:
		var px := palm.position.x + fw + 6.0 * sc + float(i) * 18.0 * sc
		draw_line(Vector2(px, palm.position.y + 10.0 * sc), Vector2(px, palm.position.y + 34.0 * sc), Color(ink, 0.5), 3.0)


func _draw_arrow(a: Vector2, b: Vector2) -> void:
	var col := UiPopups.WARM_WHITE
	draw_line(a, b, col, 10.0)
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	draw_colored_polygon(PackedVector2Array([b + d * 22.0, b + n * 22.0, b - n * 22.0]), col)


func _draw_dashed(a: Vector2, b: Vector2) -> void:
	var l := a.distance_to(b)
	if l < 1.0:
		return
	var d := (b - a) / l
	var x := 0.0
	while x < l:
		draw_line(a + d * x, a + d * minf(l, x + 24.0), Color(UiPopups.WARM_WHITE, 0.9), 8.0)
		x += 40.0


class _SkipLink extends Control:
	signal tapped
	var _down := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		var pressed := false
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			pressed = (event as InputEventMouseButton).pressed
		elif event is InputEventScreenTouch:
			pressed = (event as InputEventScreenTouch).pressed
		else:
			return
		accept_event()
		if pressed:
			_down = true
		elif _down:
			_down = false
			tapped.emit()

	func _draw() -> void:
		UiPopups.draw_text(self, 900, 40, GuideOverlay.S_SKIP, Vector2(16, size.y * 0.5 - 20.0), UiPopups.INK_SOFT)

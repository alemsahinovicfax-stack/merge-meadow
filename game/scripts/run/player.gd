extends Area2D

## Pip u runu: potez po stazama (dodir / miš) i kolizije s pickupima, grmom i preprekama.
## FIX-TEL-9b (2026-12-10) — potez se okida TOKOM prevlačenja, ne tek kad prst digne
## (prije: 66–350 ms od praga do poteza, „sljedeće skakanje malo čeka"; sada ≤ 1 frejm):
##  · prst pređe SWIPE_THRESHOLD od sidra, pretežno vodoravno → potez odmah;
##  · svaki prst (index dodira) ima svoje sidro → drugi swipe se prima odmah, i s dva palca;
##  · isti prst, isti smjer: još CHAIN_PX od tačke zadnjeg poteza = još jedna staza, ali tek kad
##    Pip sleti (staza po stazu). Build 21 (10c): put tokom skoka se BROJI (sidro stoji na tački
##    poteza) — ako ga je prst već prešao, korak čeka i okine u trenutku slijetanja (i kad prst
##    stoji); prst dignut prije slijetanja briše korak → brz flick = JEDNA staza, prst koji ostane
##    dolje i nastavi = dvije;
##  · povratak SWIPE_THRESHOLD od najdalje tačke = potez nazad (cik-cak), odmah;
##  · puštanje je samo zadnji uzorak istog poteza (ne okida drugi put); emulirani miš se ignoriše.
## Plan i mjerenje: docs/06-production/plan-fix-tel-9b-staze.md (bench run_lane_swipe_bench).

signal lane_changed(new_lane: int)
signal hit_obstacle

## px baze — širina je uvijek 1080 (visoki telefon raste samo u visinu) → ≈ 3,3 mm na ekranu
## širokom ~70 mm. Ispod toga je drhtaj palca ili tap.
const SWIPE_THRESHOLD := 50.0
## Nastavak ISTOG prevlačenja u istom smjeru, mjereno od tačke zadnjeg poteza → još jedna staza
## (kad Pip sleti). Build 21 (10c): 200 → 70 px (≈ 4,7 mm) — druga staza traži skoro isto malo
## kao okret nazad (SWIPE_THRESHOLD); lijeva → desna ≈ 120 px umjesto 370–610. Bench u
## docs/06-production/build-21/P09-10c-staze.md.
const CHAIN_PX := 70.0
## Pipova animacija lane_left / lane_right je složena na ovaj tween (animations.json).
const LANE_TWEEN_DURATION := 0.12
const LANE_COUNT := 3
## Miš na kompjuteru je „prst" s ovim indexom (dodiri su 0, 1, 2 …).
const MOUSE_POINTER := -1
## Pređeni put (_sweep_collect): šta Pip kupi tijelom — prepreke namjerno ne.
const SWEEP_GROUPS := [RewardBush.GROUP, "pickup"]
## Korak po fizičkom frejmu ispod kojeg area_entered sigurno ništa ne preskoči: najuža zona
## preklapanja je sjeme (Pip 56 + krug 2 × 26 = 108 px), coin 128, grm 176. Jedan potez na
## 60 FPS je ≤ 75 px/frejm → provjera puta radi samo pri ulančanom potezu ili zastoju frejma.
const SWEEP_MIN_PX := 100.0
## Najdalje od centra do ruba oblika koji se kupi, po osi (grm 120 × 160 → 80) + rezerva.
const SWEEP_REACH := 140.0


## Jedan prst (ili miš) na ekranu.
class SwipeStroke:
	## Odavde se mjeri sljedeći potez (pritisak, pa tačka zadnjeg poteza).
	var anchor: Vector2
	## Najdalja tačka u smjeru zadnjeg poteza — od nje se mjeri povratak.
	var peak: Vector2
	## Smjer zadnjeg poteza ovog prsta: +1 desno, −1 lijevo, 0 = još nijedan.
	var dir: int = 0
	## Zadnji uzorak prsta (korak na čekanju okida s ove tačke).
	var last: Vector2
	## Build 21 (10c): prst je prešao CHAIN_PX u istom smjeru dok Pip još skače → sljedeća staza
	## u trenutku slijetanja, ako je prst i tada dolje i toliko daleko.
	var pending: bool = false

	func _init(at: Vector2) -> void:
		anchor = at
		peak = at
		last = at


var lane_index: int = 1
var lane_x_positions: Array[float] = []
## Početak zadnjeg dodira — stari put `_handle_swipe` (guide_smoke, fix_tel6_smoke).
var _touch_start: Vector2 = Vector2.ZERO
var _input_enabled: bool = true
var _lane_tween: Tween
var _magnet_radius: float = 0.0
## index prsta (miš = MOUSE_POINTER) → SwipeStroke dok je prst dolje.
var _strokes: Dictionary = {}
## x Pipa u prošlom fizičkom frejmu — pređeni put za grm / pickupe (_sweep_collect).
var _sweep_from_x: float = 0.0

@onready var _magnet_field: Area2D = get_node_or_null("MagnetField")
@onready var _pip_visual: Node2D = $PipVisual
@onready var _body: CollisionShape2D = get_node_or_null("CollisionShape2D")


func _ready() -> void:
	add_to_group("player")
	area_entered.connect(_on_area_entered)
	if _magnet_field:
		_magnet_field.area_entered.connect(_on_magnet_area_entered)
	if _pip_visual and _pip_visual.has_method("set_magnet_radius"):
		_pip_visual.set_magnet_radius(_magnet_radius)
	_sweep_from_x = position.x


func _physics_process(_delta: float) -> void:
	# Rezerva za korak na čekanju (glavni put je kraj tweena, _on_landed).
	if not _strokes.is_empty():
		_fire_pending()
	var x := position.x
	if absf(x - _sweep_from_x) >= SWEEP_MIN_PX:
		_sweep_collect(_sweep_from_x, x)
	_sweep_from_x = x


func _input(event: InputEvent) -> void:
	if not _input_enabled:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_stroke_begin(touch.index, touch.position)
		else:
			_stroke_end(touch.index, touch.position, touch.canceled)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_stroke_move(drag.index, drag.position)
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		# Telefon uz svaki dodir šalje i emulirani miš — potez ide samo kroz touch (katalog #60).
		if mouse.device == InputEvent.DEVICE_ID_EMULATION or mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			_stroke_begin(MOUSE_POINTER, mouse.position)
		else:
			_stroke_end(MOUSE_POINTER, mouse.position, mouse.canceled)
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if motion.device == InputEvent.DEVICE_ID_EMULATION or (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			return
		_stroke_move(MOUSE_POINTER, motion.position)


func setup_lanes(positions: Array[float]) -> void:
	lane_x_positions = positions
	reset_lane()


func reset_lane() -> void:
	lane_index = 1
	_apply_lane(false)


func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled
	if not enabled:
		# Prst koji je bio dolje (pauza, kraj runa) ne nastavlja potez poslije.
		_strokes.clear()


func set_magnet_radius(radius: float) -> void:
	_magnet_radius = radius
	if _magnet_field:
		var shape := _magnet_field.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape and shape.shape is CircleShape2D:
			(shape.shape as CircleShape2D).radius = radius
	if _pip_visual and _pip_visual.has_method("set_magnet_radius"):
		_pip_visual.set_magnet_radius(radius)


func _apply_lane(animate: bool) -> void:
	if lane_x_positions.size() < LANE_COUNT:
		return

	var target_x := lane_x_positions[lane_index]
	if _lane_tween and _lane_tween.is_valid():
		_lane_tween.kill()

	if not animate:
		position.x = target_x
		# Teleport (start runa, promjena ekrana) ne kupi ništa usput.
		_sweep_from_x = target_x
		return

	# Novi potez usred starog kreće s trenutne x (tween uzme početnu vrijednost na startu).
	_lane_tween = create_tween()
	_lane_tween.tween_property(self, "position:x", target_x, LANE_TWEEN_DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_lane_tween.finished.connect(_fire_pending)


## Jedna staza u smjeru dir (+1 desno, −1 lijevo). U zid — ništa (ni signal, ni zvuk).
func _step(dir: int) -> bool:
	var next := clampi(lane_index + dir, 0, LANE_COUNT - 1)
	if next == lane_index:
		return false
	lane_index = next
	_apply_lane(true)
	lane_changed.emit(lane_index)
	return true


func _stroke_begin(pointer: int, at: Vector2) -> void:
	_strokes[pointer] = SwipeStroke.new(at)
	_touch_start = at


func _stroke_move(pointer: int, at: Vector2) -> void:
	var s: SwipeStroke = _strokes.get(pointer)
	if s == null:
		return
	s.last = at
	if s.dir != 0:
		if (at.x - s.peak.x) * float(s.dir) > 0.0:
			s.peak = at
		# Povratak od najdalje tačke = potez nazad (cik-cak bez dizanja prsta), odmah i usred skoka;
		# briše korak na čekanju.
		var back := (s.peak.x - at.x) * float(s.dir)
		if back >= SWIPE_THRESHOLD and back >= absf(at.y - s.peak.y):
			_stroke_step(s, -s.dir, at)
			return
		# Pip još leti na stazu: put se broji od tačke poteza, ali sljedeća staza čeka slijetanje.
		if _landing():
			s.pending = _chain_reached(s, at)
			return
	var d := at - s.anchor
	# Prvi potez: prag. Nastavak u istom smjeru (poslije slijetanja): CHAIN_PX.
	var need := SWIPE_THRESHOLD if s.dir == 0 else CHAIN_PX
	var dir := 1 if d.x > 0.0 else -1
	if absf(d.x) >= need and absf(d.x) >= absf(d.y) and (s.dir == 0 or dir == s.dir):
		_stroke_step_forward(s, dir, at, need)
	elif absf(d.y) >= SWIPE_THRESHOLD and absf(d.y) > absf(d.x):
		# Pretežno vertikalno — nije potez; sidro klizne za prstom (vodoravni nastavak kreće ispočetka).
		s.anchor = at
		s.peak = at


## Pip još klizi na stazu zadnjeg poteza (tween 0,12 s).
func _landing() -> bool:
	return _lane_tween != null and _lane_tween.is_valid() and _lane_tween.is_running()


## Prst je od tačke zadnjeg poteza prešao CHAIN_PX u istom smjeru, pretežno vodoravno.
func _chain_reached(s: SwipeStroke, at: Vector2) -> bool:
	var d := at - s.anchor
	return d.x * float(s.dir) >= CHAIN_PX and absf(d.x) >= absf(d.y)


## Pip je sletio: korak na čekanju (prst i dalje dolje i dovoljno daleko) → sljedeća staza.
## Jedna staza po slijetanju — novi skok opet čeka.
func _fire_pending() -> void:
	if _landing() or not _input_enabled:
		return
	for pointer in _strokes:
		var s: SwipeStroke = _strokes[pointer]
		if not s.pending:
			continue
		s.pending = false
		if _chain_reached(s, s.last):
			_stroke_step_forward(s, s.dir, s.last, CHAIN_PX)
			return


## Potez naprijed: sidro ide na tačku gdje je prst PREŠAO prag (sidro + need), ne na uzorak —
## brz prst (rijetki uzorci, 40+ px po frejmu) ne plaća više za sljedeću stazu (Build 21, 10c).
func _stroke_step_forward(s: SwipeStroke, dir: int, at: Vector2, need: float) -> void:
	var base_x := s.anchor.x
	_stroke_step(s, dir, at)
	s.anchor = Vector2(base_x + float(dir) * need, at.y)


## Smjer se pamti i kad je zid (nema staze): povratak iz zida onda okida odmah.
func _stroke_step(s: SwipeStroke, dir: int, at: Vector2) -> void:
	s.pending = false
	s.dir = dir
	s.anchor = at
	s.peak = at
	_step(dir)


## Puštanje = zadnji uzorak istog poteza (mjeri se od već pomjerenog sidra → ne okida drugi put).
## Gesta bez ijednog drag uzorka i dalje da jedan potez. Otkazan dodir se samo zaboravi.
func _stroke_end(pointer: int, at: Vector2, canceled: bool) -> void:
	if not canceled:
		_stroke_move(pointer, at)
	_strokes.erase(pointer)


## Stari put (testovi: guide_smoke, fix_tel6_smoke): cijela gesta od _touch_start do end_pos
## kao jedan potez.
func _handle_swipe(end_pos: Vector2) -> void:
	var delta := end_pos - _touch_start
	if absf(delta.x) < SWIPE_THRESHOLD or absf(delta.x) < absf(delta.y):
		return
	_step(1 if delta.x > 0.0 else -1)


## FIX-TEL-9b: između dva fizička frejma Pip može preletjeti šav ili cijelu stazu (potez za
## potezom, zastoj frejma na sporom telefonu), pa grm na šavu ili coin u stazi kroz koju samo
## protrči padne između dva uzorka area_entered. Put tijela od prošle do sadašnje x se provjeri
## ručno. Prepreke NE — ostaju na area_entered (brži potez ne uvodi novi način pada).
func _sweep_collect(from_x: float, to_x: float) -> void:
	if _body == null or _body.disabled or not (_body.shape is RectangleShape2D) or not is_inside_tree():
		return
	var now := _rect_of(_body, _body.shape as RectangleShape2D)
	var shift := Vector2(from_x - to_x, 0.0)
	var parent := get_parent() as Node2D
	if parent != null:
		shift = parent.global_transform.basis_xform(shift)
	var path := now.merge(Rect2(now.position + shift, now.size))
	# Grubo sito po centru (jeftino) — oblik se računa samo za ono što je blizu puta.
	var near := path.grow(SWEEP_REACH)
	for group in SWEEP_GROUPS:
		for node in get_tree().get_nodes_in_group(group):
			var area := node as Area2D
			if area == null or not near.has_point(area.global_position):
				continue
			if area.is_queued_for_deletion() or not area.monitorable or not area.has_method("collect"):
				continue
			if _overlaps(area, path):
				area.collect()


## Da li ijedan oblik područja dodiruje pravougaonik (globalne koordinate).
func _overlaps(area: Area2D, path: Rect2) -> bool:
	for i in area.get_child_count():
		var cs := area.get_child(i) as CollisionShape2D
		if cs == null or cs.disabled or cs.shape == null:
			continue
		if cs.shape is RectangleShape2D:
			if path.intersects(_rect_of(cs, cs.shape as RectangleShape2D)):
				return true
		elif cs.shape is CircleShape2D:
			var t := cs.global_transform
			var r := (cs.shape as CircleShape2D).radius * maxf(absf(t.get_scale().x), absf(t.get_scale().y))
			var near := Vector2(clampf(t.origin.x, path.position.x, path.end.x), clampf(t.origin.y, path.position.y, path.end.y))
			if near.distance_squared_to(t.origin) < r * r:
				return true
		elif path.intersects(cs.global_transform * cs.shape.get_rect()):
			return true
	return false


static func _rect_of(cs: CollisionShape2D, shape: RectangleShape2D) -> Rect2:
	var t := cs.global_transform
	var size := shape.size * t.get_scale().abs()
	return Rect2(t.origin - size * 0.5, size)


func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("pickup") and area.has_method("collect"):
		area.collect()
	elif area.is_in_group(RewardBush.GROUP) and area.has_method("collect"):
		# Grm stoji na šavu: tijelo Pipa ga dotakne samo dok prelazi u susjednu stazu.
		area.collect()
	elif area.is_in_group("obstacle"):
		hit_obstacle.emit()


## Magnet vuče samo „pickup" grupu — grm (Run HUD v2) ignoriše.
func _on_magnet_area_entered(area: Area2D) -> void:
	if area.is_in_group("pickup") and area.has_method("collect"):
		area.collect()

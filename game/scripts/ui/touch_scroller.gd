class_name TouchScroller
extends Node

## Skrol prstom preko CIJELE liste (FIX-TEL 2026-11) — dijete ScrollContainera.
## Godotov ScrollContainer skrola na dodir samo kad dodir stigne do njega; kartice i dugmad
## ga pojedu, pa je Shop skrolao samo između kartica. Ovaj čvor gleda dodir u _input (isti
## obrazac kao SwipePager), prije GUI-ja:
##   pritisak u listi → prati; pomak > TAP_SLOP i pretežno po osi liste → skrol (lista prati prst,
##   dugmad pod prstom dobiju cancel_press, ostatak geste GUI ne vidi); puštanje → inercija.
## Tap (bez pomaka) prolazi netaknut do dugmeta. Radi i mišem na kompjuteru, pa se testira
## headless (touch_scroll_smoke, touch_rail_smoke).
##
## Dva načina (K2: jedan TouchScroller za sve, plan-ugradnje § 6.2):
##   · `attach(scroll)` — vertikalna lista (kao do sada). Pretežno vodoravan pomak ostaje SwipePageru.
##   · `attach_rail(scroll)` — vodoravna traka (sekcije u Looksu, sezone u Journalu). Pretežno
##     uspravan pomak ostaje listi oko nje. Traka je u grupi `block_hub_swipe`, pa gesta koja krene
##     na traci nikad ne postane swipe huba — ni na krajevima trake.
## Ugniježđeno (traka u listi): onaj koji prvi krene skrolati javi drugima da puste gestu.

const DRAG_SCROLL := preload("res://scripts/ui/drag_scroll.gd")
## Os liste mora biti bar ovoliko puta veća od druge ose (inače gesta pripada nekom drugom).
const AXIS_DOMINANCE := 1.2
const FLING_MIN := 240.0        # px/s ispod kojeg nema inercije
const FLING_MAX := 6000.0
const FLING_FRICTION := 4.5     # 1/s — brzina pada eksponencijalno
## Grupa koju SwipePager pita prije swipea huba (swipe_pager.gd, BLOCK_HUB_SWIPE_GROUP).
const BLOCK_HUB_SWIPE_GROUP := "block_hub_swipe"

var _scroll: ScrollContainer
## true = vodoravna traka (attach_rail).
var _horizontal: bool = false
var _active: bool = false
var _scrolling: bool = false
var _from_touch: bool = false
var _start: Vector2 = Vector2.ZERO
var _start_scroll: float = 0.0
var _last_pos: float = 0.0
var _last_t: float = 0.0
var _vel: float = 0.0
var _fling: float = 0.0
var _fling_pos: float = 0.0


static func attach(scroll: ScrollContainer) -> TouchScroller:
	var existing := scroll.get_node_or_null("TouchScroller") as TouchScroller
	if existing != null:
		return existing
	var ts := TouchScroller.new()
	ts.name = "TouchScroller"
	scroll.add_child(ts, false, Node.INTERNAL_MODE_BACK)
	return ts


## Vodoravna traka u listi ili na stranici huba. Traka sama uključi vodoravni skrol i isključi
## uspravni; swipe huba ne kreće s nje (grupa `block_hub_swipe`).
static func attach_rail(scroll: ScrollContainer) -> TouchScroller:
	var ts := attach(scroll)
	ts._horizontal = true
	if scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_to_group(BLOCK_HUB_SWIPE_GROUP)
	return ts


func _ready() -> void:
	_scroll = get_parent() as ScrollContainer
	set_process(false)


func is_scrolling() -> bool:
	return _scrolling


func is_rail() -> bool:
	return _horizontal


func _usable() -> bool:
	if _scroll == null or not _scroll.is_visible_in_tree() or SceneRouter.is_input_blocked():
		return false
	var mode := _scroll.horizontal_scroll_mode if _horizontal else _scroll.vertical_scroll_mode
	return mode != ScrollContainer.SCROLL_MODE_DISABLED


func _axis(v: Vector2) -> float:
	return v.x if _horizontal else v.y


func _cross(v: Vector2) -> float:
	return v.y if _horizontal else v.x


func _get_value() -> int:
	return _scroll.scroll_horizontal if _horizontal else _scroll.scroll_vertical


func _set_value(v: int) -> void:
	if _horizontal:
		_scroll.scroll_horizontal = v
	else:
		_scroll.scroll_vertical = v


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.index != 0:
			return
		if touch.pressed:
			_begin(touch.position, true)
		else:
			_end()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == 0 and _active and _from_touch:
			_move(drag.position)
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		# Telefon šalje i emulirani miš uz svaki dodir — gesta ide samo kroz touch.
		if mouse.device == InputEvent.DEVICE_ID_EMULATION or mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			_begin(mouse.position, false)
		else:
			_end()
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if motion.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if _active and not _from_touch and (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_move(motion.position)


func _begin(pos: Vector2, from_touch: bool) -> void:
	_active = false
	_scrolling = false
	# Samo vidljivi dio: traka u listi odskrolana van liste ne hvata dodir (N-41).
	if not _usable() or not DRAG_SCROLL.visible_at(_scroll, pos):
		return
	# Dodir zaustavlja inerciju prošle geste.
	_fling = 0.0
	set_process(false)
	_active = true
	_from_touch = from_touch
	_start = pos
	_start_scroll = float(_get_value())
	_last_pos = _axis(pos)
	_last_t = Time.get_ticks_msec() / 1000.0
	_vel = 0.0


func _move(pos: Vector2) -> void:
	if not _scrolling:
		var d := pos - _start
		var along := absf(_axis(d))
		var across := absf(_cross(d))
		if along <= DRAG_SCROLL.TAP_SLOP:
			if across > DRAG_SCROLL.TAP_SLOP * 2.0:
				_active = false  # gesta po drugoj osi (swipe huba, lista oko trake, traka u listi)
			return
		if along < across * AXIS_DOMINANCE:
			_active = false
			return
		_scrolling = true
		# Dugme pod prstom ne smije kliknuti na kraju povlačenja.
		_scroll.propagate_call("cancel_press", [], false)
		_claim_gesture()
	var now := Time.get_ticks_msec() / 1000.0
	var dt := now - _last_t
	var p := _axis(pos)
	if dt > 0.0005:
		_vel = lerpf(_vel, (p - _last_pos) / dt, 0.6)
		_last_pos = p
		_last_t = now
	_set_value(int(roundf(_start_scroll - (p - _axis(_start)))))
	get_viewport().set_input_as_handled()


## Ova lista je preuzela gestu: TouchScrolleri oko nje (lista oko trake) i u njoj (trake u listi)
## je puste, da ne skrolaju dvije ose odjednom ako prst kasnije skrene.
func _claim_gesture() -> void:
	_scroll.propagate_call("touch_scroller_yield", [self], false)
	var node := _scroll.get_parent()
	while node != null:
		if node is ScrollContainer:
			var other := node.get_node_or_null("TouchScroller") as TouchScroller
			if other != null:
				other.touch_scroller_yield(self)
		node = node.get_parent()


## Drugi TouchScroller je preuzeo gestu (propagate_call / _claim_gesture).
func touch_scroller_yield(by: Node) -> void:
	if by == self or not _active:
		return
	_active = false
	_scrolling = false


func _end() -> void:
	if not _active:
		return
	_active = false
	if not _scrolling:
		return
	_scrolling = false
	# Puštanje NE gutamo: GUI i ScrollContainer moraju vidjeti kraj dodira. Dugme pod prstom
	# je već dobilo cancel_press, pa na puštanje ne klikne.
	# Prst je stajao prije puštanja → bez inercije.
	if Time.get_ticks_msec() / 1000.0 - _last_t > 0.08:
		return
	if absf(_vel) >= FLING_MIN:
		_fling = clampf(-_vel, -FLING_MAX, FLING_MAX)
		_fling_pos = float(_get_value())
		set_process(true)


func _process(delta: float) -> void:
	if absf(_fling) < 30.0 or _scroll == null:
		_fling = 0.0
		set_process(false)
		return
	# Neko drugi je pomjerio listu (skok na slot, promjena taba) — inercija staje.
	if absi(_get_value() - int(roundf(_fling_pos))) > 1:
		_fling = 0.0
		set_process(false)
		return
	_fling_pos += _fling * delta
	_fling *= exp(-FLING_FRICTION * delta)
	var before := _get_value()
	_set_value(int(roundf(_fling_pos)))
	# Kraj liste: ScrollContainer je stegnuo vrijednost.
	if _get_value() == before and absf(_fling_pos - float(before)) > 2.0:
		_fling = 0.0

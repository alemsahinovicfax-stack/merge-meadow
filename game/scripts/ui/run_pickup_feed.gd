extends Control

## R2 · Poruka „[sjeme] +1 Ime" ispod SeedChipa (Run HUD v2: centar x 806, y 214 → lokalno 344,
## korak 80, najviše 2, 1,4 s). Dodir sa Pipom i rasipanje do brojača radi PickupFx / RunBushFx
## (FIX-TEL-8a); poruka iskoči kad zadnji komad stigne do čipa. Bez pozadine: goli crtež sjemena
## + tekst s obrubom (FloatPop.with_seed).
## Build 23 (B9, docs/06-production/build-23/male-stavke.md): ista poruka sa zlatnim natpisom
## iznad — „New seed!" kad je vrsta prvi put pokupljena. Natpis drži 2,2 s; poruke se slažu po
## stvarnoj visini.
## Build 23 (B15): isti zlatni natpis za Endless cilj — „Goal 2:00!" + „[coin] +100".

const TOAST_LIFE := 1.4
const NEWS_LIFE := 2.2
const MAX_TOASTS := 2
const STEP := 80.0
const CENTER_X := 344.0
const NAME_PX := 56.0
## Razmak ispod poruke (STEP − visina obične poruke).
const ROW_GAP := STEP - NAME_PX

const S_NEW_SEED := "New seed!"
const EndlessGoalsScript := preload("res://scripts/economy/endless_goals.gd")

var _toasts: Array[Control] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Pickup (PickupFx) i grm (RunBushFx), kad komadi stignu: poruka s imenom; `is_new` (B9) doda
## natpis „New seed!".
func push_seed_toast(type_id: String, amount: int = 1, is_new: bool = false) -> void:
	var flower_name: String = GameState.SEED_DISPLAY_NAMES.get(type_id, type_id.capitalize())
	var pop := FloatPop.new().setup("+%d" % maxi(1, amount), false, null, NAME_PX)
	pop.with_seed(type_id, flower_name)
	if is_new:
		Sfx.play("discover")
		_push(NewsToast.new().setup(S_NEW_SEED, pop), NEWS_LIFE)
	else:
		_push(pop, TOAST_LIFE)


## B15: Endless cilj pređen u runu (jednom po cilju) — „Goal 2:00!" iznad „[coin] +100".
func push_goal_toast(goal_sec: int, coins: int) -> void:
	var pop := FloatPop.new().setup("+%d" % coins, false, UiAssets.get_chrome_icon("icon_coin"), NAME_PX)
	Sfx.play("unlock")
	_push(NewsToast.new().setup(EndlessGoalsScript.S_RUN_TOAST % UiLevels.clock(float(goal_sec)), pop), NEWS_LIFE)


## Imena sjemena u porukama koje se vide (testovi).
func get_toast_texts() -> PackedStringArray:
	var out: PackedStringArray = []
	for t in _toasts:
		if not is_instance_valid(t):
			continue
		var pop := t as FloatPop
		if t is NewsToast:
			pop = (t as NewsToast).pop
		if pop != null:
			out.append(pop.seed_name)
	return out


## Natpisi („New seed!", „Goal 1:00!") poruka koje se vide (testovi).
func get_news_captions() -> PackedStringArray:
	var out: PackedStringArray = []
	for t in _toasts:
		if is_instance_valid(t) and t is NewsToast:
			out.append((t as NewsToast).caption)
	return out


func _push(pop: Control, life: float) -> void:
	while _toasts.size() >= MAX_TOASTS:
		var old: Control = _toasts.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	add_child(pop)
	_toasts.append(pop)
	_layout_toasts()
	pop.scale = Vector2.ONE * UiMotion.from_scale(0.6)
	var tw := pop.create_tween()
	tw.tween_property(pop, "scale", Vector2.ONE, 0.12).set_trans(UiMotion.trans(Tween.TRANS_BACK)).set_ease(Tween.EASE_OUT)
	tw.tween_interval(life)
	tw.tween_property(pop, "modulate:a", 0.0, 0.12)
	tw.tween_callback(_drop_toast.bind(pop))


func _drop_toast(pop: Control) -> void:
	_toasts.erase(pop)
	if is_instance_valid(pop):
		pop.queue_free()
	_layout_toasts()


func _layout_toasts() -> void:
	var y := 0.0
	var right := size.x if size.x > 8.0 else 440.0
	for t in _toasts:
		if not is_instance_valid(t):
			continue
		var x := minf(CENTER_X - t.size.x * 0.5, right - t.size.x)
		t.position = Vector2(x, y)
		t.pivot_offset = t.size * 0.5
		y += t.size.y + ROW_GAP


## Zlatni natpis (40/900, tamni obrub) iznad obične poruke (FloatPop), oba centrirana.
class NewsToast extends Control:
	const CAPTION_PX := 40.0
	const CAPTION_GAP := 2.0

	var caption: String = ""
	var pop: FloatPop = null

	func _init() -> void:
		name = "NewsToast"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 50

	func setup(p_caption: String, p_pop: FloatPop) -> NewsToast:
		caption = p_caption
		pop = p_pop
		pop.z_index = 0
		add_child(pop)
		var cw := caption_width()
		size = Vector2(ceilf(maxf(cw, pop.size.x)), CAPTION_PX + CAPTION_GAP + pop.size.y)
		pop.position = Vector2((size.x - pop.size.x) * 0.5, CAPTION_PX + CAPTION_GAP)
		pivot_offset = size * 0.5
		queue_redraw()
		return self

	func caption_width() -> float:
		return UiPopups.text_w(900, CAPTION_PX, caption) + UiPopups.POP_STROKE

	func _draw() -> void:
		var x := (size.x - caption_width()) * 0.5 + UiPopups.POP_STROKE * 0.5
		UiPopups.draw_text_outlined(self, 900, CAPTION_PX, caption, Vector2(x, 0.0), UiPopups.pop_color(false), 8.0)

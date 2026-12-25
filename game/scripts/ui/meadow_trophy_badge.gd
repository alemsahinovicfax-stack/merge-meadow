class_name MeadowTrophyBadge
extends HubPressable

## Build 23 · D3 — vijenac pune livade na polju sezone (gore u sredini, ispod imena sezone).
## Lovorov vijenac (assets/ui/home/meadow_wreath.svg) + potpisni ★3 cvijet sezone u sredini; dok
## nagrada nije uzeta ispod je pilula „Claim ⦿ 300" (boja Play dugmeta). Tap bilo gdje na bedž =
## claim (MainMenu._on_meadow_trophy_clicked). Poslije claima vijenac ostaje, miran, i ne prima
## dodir. Crta se jednom (_draw) — nema _process ni petlje; jedini pokret je ulaz (pop_in) i
## kratki odskok na claim, oba kroz UiMotion (Reduce motion: samo fade).
## Plan: docs/06-production/build-23/ember-fen-trofej.md § D3.

const WREATH_PATH := "res://assets/ui/home/meadow_wreath.svg"
## viewBox SVG-a i centar kruga vijenca (scripts/art/meadow_wreath_gen.py: W, H, CX, CY).
const WREATH_VB := Vector2(400.0, 292.0)
const RING_CENTER_VB := Vector2(200.0, 118.0)
## Cvijet u sredini vijenca (u jedinicama SVG-a) — unutar prstena lišća.
const FLOWER_VB := 150.0
const WREATH_W := 250.0
const PILL_H := 64.0
const PILL_GAP := 2.0
const PILL_FONT := 34.0
const PILL_ICON := 38.0
const PILL_PAD_X := 26.0
const PILL_ICON_GAP := 10.0
const PILL_BORDER := 4.0
const PILL_SHADOW_Y := 6.0
const S_CLAIM := "Claim"
const POP_SEC := 0.45
const POP_FROM := 0.6
const CLAIM_BOUNCE := 1.08
const CLAIM_SEC := 0.28

var season_id: String = ""
var claimable: bool = false

## Sezone čiji je vijenac (sa claimom) već ušao u ovoj sesiji — ulaz se ne ponavlja.
static var _presented: Dictionary = {}
static var _wreath_tex: Texture2D = null

var _flower: Texture2D = null
var _fx_tween: Tween = null
var _pill_a: float = 1.0


func _init() -> void:
	tap_sfx = ""


func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP if claimable else Control.MOUSE_FILTER_IGNORE


static func wreath_texture() -> Texture2D:
	if _wreath_tex == null and ResourceLoader.exists(WREATH_PATH):
		_wreath_tex = load(WREATH_PATH) as Texture2D
	return _wreath_tex


static func was_presented(sid: String) -> bool:
	return _presented.has(sid)


static func mark_presented(sid: String) -> void:
	_presented[sid] = true


## Test / dev: zaboravi koje su sezone već imale ulaz.
static func reset_presented() -> void:
	_presented.clear()


## Sezona i stanje: claimable = nagrada još nije uzeta (pilula + dodir).
func setup(sid: String, can_claim: bool) -> void:
	var changed := sid != season_id or can_claim != claimable
	if sid != season_id:
		# Druga sezona: ulaz prethodne (prepare_pop, alpha 0) je otkazan — bez ovoga je novi vijenac
		# ostajao nevidljiv do kraja sesije (greske-katalog #134).
		_kill_fx()
	season_id = sid
	claimable = can_claim
	_flower = null
	var type_id := str(GameState.star3_type_id_for_season(sid)) if not sid.is_empty() else ""
	if not type_id.is_empty():
		_flower = FlowerAssets.get_texture(type_id, 3)
	mouse_filter = Control.MOUSE_FILTER_STOP if claimable else Control.MOUSE_FILTER_IGNORE
	if changed:
		_pill_a = 1.0
	custom_minimum_size = layout_size()
	size = custom_minimum_size
	pivot_offset = Vector2(size.x * 0.5, wreath_h() * 0.5)
	queue_redraw()


func wreath_h() -> float:
	return WREATH_W * WREATH_VB.y / WREATH_VB.x


func layout_size() -> Vector2:
	var w := maxf(WREATH_W, pill_size().x)
	var h := wreath_h() + ((PILL_GAP + PILL_H + PILL_SHADOW_Y) if claimable else 0.0)
	return Vector2(ceilf(w), ceilf(h))


func pill_size() -> Vector2:
	var w := PILL_PAD_X * 2.0 + UiHomeV3.text_w(900, PILL_FONT, S_CLAIM) + PILL_ICON_GAP * 2.0 + PILL_ICON \
		+ UiHomeV3.text_w(900, PILL_FONT, str(MeadowTrophyDomain.COINS), 0.0, true)
	return Vector2(ceilf(w), PILL_H)


func pill_rect() -> Rect2:
	var ps := pill_size()
	return Rect2(Vector2((size.x - ps.x) * 0.5, wreath_h() + PILL_GAP), ps)


func wreath_rect() -> Rect2:
	return Rect2(Vector2((size.x - WREATH_W) * 0.5, 0.0), Vector2(WREATH_W, wreath_h()))


## Lokalno središte pilule (odatle lete coini claima); bez pilule središte vijenca.
func pill_center() -> Vector2:
	return pill_rect().get_center() if claimable else wreath_rect().get_center()


func is_animating() -> bool:
	return _fx_tween != null and _fx_tween.is_valid() and _fx_tween.is_running()


func _apply_state() -> void:
	queue_redraw()


func _draw() -> void:
	var wr := wreath_rect()
	var k := WREATH_W / WREATH_VB.x
	if _flower != null:
		var fs := FLOWER_VB * k
		var c := wr.position + RING_CENTER_VB * k
		draw_texture_rect(_flower, Rect2(c - Vector2(fs, fs) * 0.5, Vector2(fs, fs)), false)
	var tex := wreath_texture()
	if tex != null:
		draw_texture_rect(tex, wr, false)
	if not claimable or _pill_a <= 0.0:
		return
	var pr := pill_rect()
	var a := _pill_a
	var fill := UiPalette.PEACH_EDGE if is_pressing() else UiPalette.PEACH
	UiHomeV3.draw_panel(
		self, pr, Color(fill, a), PILL_H * 0.5, PILL_BORDER, Color(UiHomeV3.INK, a), PILL_SHADOW_Y,
		Color(UiHomeV3.BTN_SHADOW, UiHomeV3.BTN_SHADOW.a * a)
	)
	var x := pr.position.x + PILL_PAD_X
	var ty := pr.position.y + (PILL_H - PILL_FONT) * 0.5
	var ink := Color(UiHomeV3.INK, a)
	UiHomeV3.draw_text(self, 900, PILL_FONT, S_CLAIM, Vector2(x, ty), ink)
	x += UiHomeV3.text_w(900, PILL_FONT, S_CLAIM) + PILL_ICON_GAP
	var coin := UiAssets.get_chrome_icon("icon_coin")
	if coin != null:
		draw_texture_rect(coin, Rect2(x, pr.position.y + (PILL_H - PILL_ICON) * 0.5, PILL_ICON, PILL_ICON), false, Color(1, 1, 1, a))
	x += PILL_ICON + PILL_ICON_GAP
	UiHomeV3.draw_text(self, 900, PILL_FONT, str(MeadowTrophyDomain.COINS), Vector2(x, ty), ink, 0.0, true)


## Prije ulaza: nevidljiv (bedž već stoji na mjestu, samo alpha 0).
func prepare_pop() -> void:
	_kill_fx()
	modulate.a = 0.0
	scale = Vector2.ONE * UiMotion.from_scale(POP_FROM)


## Ulaz kad se livada upravo napunila: skala 0,6 → 1 (odskok) + alpha, jednom po sezoni u sesiji.
func pop_in() -> void:
	_kill_fx()
	mark_presented(season_id)
	modulate.a = 0.0
	scale = Vector2.ONE * UiMotion.from_scale(POP_FROM)
	Sfx.play("discover")
	_fx_tween = create_tween().set_parallel(true)
	_fx_tween.tween_property(self, "modulate:a", 1.0, UiMotion.dur(POP_SEC * 0.6))
	_fx_tween.tween_property(self, "scale", Vector2.ONE, UiMotion.dur(POP_SEC)) \
		.set_trans(UiMotion.trans(Tween.TRANS_BACK)).set_ease(Tween.EASE_OUT)


## Claim je uspio: pilula nestane, vijenac kratko odskoči; poslije toga bedž ne prima dodir.
func play_claimed() -> void:
	_kill_fx()
	claimable = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 1.0
	scale = Vector2.ONE
	_fx_tween = create_tween()
	_fx_tween.tween_method(_set_pill_a, 1.0, 0.0, UiMotion.dur(CLAIM_SEC * 0.7))
	if UiMotion.fx():
		var up := Vector2.ONE * UiMotion.peak(CLAIM_BOUNCE)
		_fx_tween.parallel().tween_property(self, "scale", up, CLAIM_SEC * 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_fx_tween.tween_property(self, "scale", Vector2.ONE, CLAIM_SEC * 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fx_tween.finished.connect(_on_claim_fx_done, CONNECT_ONE_SHOT)


func _set_pill_a(v: float) -> void:
	_pill_a = v
	queue_redraw()


func _on_claim_fx_done() -> void:
	_fx_tween = null
	# Pilula je otišla: bedž je sada samo vijenac (manja visina, centar ostaje gore).
	setup(season_id, false)


func _kill_fx() -> void:
	if _fx_tween != null and _fx_tween.is_valid():
		_fx_tween.kill()
	_fx_tween = null
	_pill_a = 1.0 if claimable else 0.0
	modulate.a = 1.0
	scale = Vector2.ONE

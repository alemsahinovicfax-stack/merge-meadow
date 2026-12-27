class_name SeasonFieldFlower
extends Control

## Decorative meadow bloom. IGNORE; not an arena chip.
## Season Kit (design_handoff_seasons, faza 2 § Odlučeno 4): Pip njuši → cvijet 1 → 1,08 → 1
## i −4° (0,3 s) + 3 čestice OBLIKA ambijenta sezone; novo izraslo mjesto → rast 0 → 1,12 → 1
## (0,42 s); njihanje ±3° postavlja SeasonField (jedna petlja za sve cvjetove).
## Skala čvora = layout (rect kartice u prelazu) × rast × naklon; pivot = sredina dna.
## FPS b24: sjena i crtež cvijeta su u sloju „Art" (Node2D, interni prvi child, dijeli materijal
## cvijeta) koji se nacrta jednom. Njihanje / rast / naklon mijenjaju rotation i scale Controla, a
## Control se na to precrta svaki frejm (Godot 4.7) — ranije je to značilo nov StyleBox sjene i
## crtež cvijeta po frejmu za svaki cvijet u polju.

## Berba (naklon + latice + rast izdanka) je gotova ili prekinuta — polje tada smije graditi iznova.
signal pick_finished

const PLANT_DRAW := preload("res://scripts/visual/camp_plant_draw.gd")
const PUFF_LIGHT := [Color("#FFEAA7"), Color("#B98A2E")]
const PUFF_DARK := [Color("#EDEBFF"), Color("#4A5290")]
const PUFF_BORDER := 3.0

var type_id: String = ""
var plant_tier: int = 3
## Sjena ispod cvijeta (tamni kit: rgba(0,0,10,.32)).
var shadow_color: Color = UiHomeField.FLOWER_SHADOW
var dark_kit: bool = false
## Season Kit: vidljivi crtež (odrez) puni mjesto po dužoj strani, dno na dnu kutije
## (crop(type, 3, size, bottom) u SeasonScreen.dc.html). false = draw_fitted_plant.
var crop_fill: bool = false
## Prvi sloj ambijenta sezone (UiSeasons.ambient_layers) — oblik i boje čestica njuškanja.
var puff_layer: Dictionary = {}
## Berba (FIX-TEL-7c): ubrani cvijet je sivi ★1 izdanak, pa ★2, pa opet ★3.
## FIX-TEL-8b: plant_tier / grey su LOGIKA (postave se odmah na berbu); crtež prati
## _shown_tier / _shown_grey, koje animacija berbe prebaci usred naklona. Svaki prekid
## animacije (_kill_fx) i njen kraj (_end_fx) primijene logičko stanje na crtež — ranije je
## sivo stanje dolazilo tek iz callbacka tweena, pa ga je Pipovo njuškanje znalo „ubiti".
var grey: bool = false
var _picking: bool = false
var _shown_tier: int = 3
var _shown_grey: bool = false
## Izdanak i pupoljak su niži od cvijeta (pivot = baza).
const TIER_SCALE := {1: 0.72, 2: 0.86, 3: 1.0}
## Rast izdanka na kraju berbe.
const PICK_GROW_SEC := 0.32
## Build 21 (10e): naklon berbe — na njegovom kraju cvijet postaje siv izdanak (ranije tek poslije
## latica, 0,8 s: kod brzog tapkanja polje je izgledalo kao da kasni).
const PICK_BOW_SEC := 0.22
## FIX-HOME-1 (2026-12-17, želja vlasnika): ★3 cvijet spreman za berbu „zove" na tap — topli sjaj
## iza glave diše, 3 iskrice oko glave trepere, a svakih ~4 s cvijet kratko zaigra (±5°, 1 → 1,06 → 1).
## Pali ga SeasonField samo dok polje prima tapove (set_ready_cue_allowed). Sjaj i iskrice animira GPU
## (CUE_*_SHADER; faza iz položaja na ekranu, pa cvjetovi ne trepere u taktu) — 0 CPU po frejmu.
## Igru i pojavu / nestanak vodi petlja polja (tick_ready, ista kao njihanje).
## Reduce motion: sjaj i iskrice stoje mirno (bez shadera), bez igre.
## Mjere su dio stranice mjesta (side); glava je na CUE_HEAD_Y visine kutije (kao _flower_head u polju).
const CUE_FADE_SEC := 0.35
const CUE_HEAD_Y := 0.32
const CUE_GLOW_D := 1.05
const CUE_GLOW_STILL_A := 0.55
const CUE_SPARK_R: Array[float] = [0.085, 0.105, 0.075]
const CUE_SPARK_AT: Array[Vector2] = [Vector2(-0.36, -0.12), Vector2(0.34, -0.24), Vector2(0.27, 0.15)]
## Razmak faza tri iskrice istog cvijeta (dio ciklusa).
const CUE_SPARK_OFFSET: Array[float] = [0.0, 0.33, 0.66]
const CUE_SPARK_STILL := 0.8
const WIGGLE_EVERY := 4.2
const WIGGLE_STEP := 0.7
const WIGGLE_SEC := 0.6
const WIGGLE_DEG := 5.0
const WIGGLE_SCALE := 0.06
## Sjaj i iskrice: topli na svijetlim sezonama, hladni na tamnim.
const CUE_GLOW_LIGHT := Color("#FFE38A")
const CUE_GLOW_DARK := Color("#E4E0FF")
const SPARK_LIGHT := [Color("#FFFBE8"), Color("#D99A1E")]
const SPARK_DARK := [Color("#FFFFFF"), Color("#8A90E0")]
## Sjaj diše: 2,4 s, prozirnost 0,38..0,72, veličina 0,94..1,02.
const CUE_GLOW_SHADER := "shader_type canvas_item;
varying float v_g;
void vertex() {
	vec2 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	v_g = 0.5 + 0.5 * sin(6.2831853 * (TIME / 2.4 + dot(wp, vec2(0.0023, 0.0041))));
	VERTEX *= 0.94 + 0.08 * v_g;
}
void fragment() {
	COLOR.a *= mix(0.38, 0.72, v_g);
}
"
## Iskrica treperi: 1,8 s, k = max(0, sin)², skala 0,4..1, prozirnost k, lagano okretanje ±20°.
const CUE_SPARK_SHADER := "shader_type canvas_item;
uniform float offset = 0.0;
varying float v_k;
void vertex() {
	vec2 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float ph = TIME / 1.8 + dot(wp, vec2(0.0031, 0.0019)) + offset;
	float k = max(0.0, sin(6.2831853 * ph));
	v_k = k * k;
	float a = 0.35 * sin(3.14159265 * ph);
	VERTEX = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * (VERTEX * (0.4 + 0.6 * v_k));
}
void fragment() {
	COLOR.a *= v_k;
}
"
const GREY_SHADER := "shader_type canvas_item;
void fragment() {
	vec4 c = COLOR;
	float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(c.rgb, vec3(g), 0.85) * 0.92 + 0.06, c.a * 0.9);
}
"
static var _grey_material: ShaderMaterial = null
var _side: float = 76.0
var _layout_scale: float = 1.0
var _grow: float = 1.0
var _bow_rot: float = 0.0
var _bow_s: float = 1.0
var _sway: float = 0.0
var _fx_tween: Tween = null
var _puff_t: float = -1.0
var _puff_mesh: Dictionary = {}
## Build 21 (10e): latice u svom sloju — bez sivog shadera izdanka i bez naklona / rasta (drži
## transformaciju cvijeta s početka animacije), pa idu preko sivog izdanka u boji.
var _puff_node: PuffLayer = null
var _puff_xform0: Transform2D = Transform2D.IDENTITY
static var _grey_warm: bool = false
## Znak „spreman" (FIX-HOME-1): polje dozvoli, cvijet je ★3 i nije u berbi.
var _cue_allowed: bool = false
var _cue_k: float = 0.0
var _cue_rot: float = 0.0
var _cue_s: float = 1.0
## true = GPU animacija (shaderi); false = mirna slika (Reduce motion).
var _cue_live: bool = false
var _cue_glow: Sprite2D = null
var _cue_sparks: Array[Node2D] = []
var _spot_i: int = -1
static var _glow_tex: GradientTexture2D = null
static var _glow_mat: ShaderMaterial = null
static var _spark_mats: Array[ShaderMaterial] = []
var _art: ArtLayer = null


## Sjena + cvijet: crta se jednom (dok se faza, sivilo ili veličina ne promijene), ne na njihanje.
## Interni child na početku liste — iza latica i iskrica, ispred sjaja (show_behind_parent), kao
## kad je crtao sam cvijet; get_children() ga ne vraća.
class ArtLayer:
	extends Node2D
	var flower: SeasonFieldFlower = null

	func _draw() -> void:
		if flower != null:
			flower._paint_art(self)


## Sloj latica (njuškanje i berba): crta ga cvijet, svoj canvas item bez materijala.
class PuffLayer:
	extends Node2D
	var flower: SeasonFieldFlower = null

	func _draw() -> void:
		if flower != null and flower._puff_t >= 0.0:
			flower._draw_puffs(self)


## Iskrica s četiri kraka (kao na ikoni), obrub u stilu crteža; crta se jednom, treperi u shaderu.
class CueSpark:
	extends Node2D
	var r: float = 6.0
	var fill: Color = Color.WHITE
	var edge: Color = Color.BLACK

	func _draw() -> void:
		var pts := PackedVector2Array()
		for k in 8:
			var a := -PI * 0.5 + float(k) * PI * 0.25
			pts.append(Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.32))
		draw_colored_polygon(pts, fill)
		var ring := pts.duplicate()
		ring.append(pts[0])
		draw_polyline(ring, edge, maxf(1.2, r * 0.2), true)


func _init() -> void:
	_art = ArtLayer.new()
	_art.name = "Art"
	_art.flower = self
	_art.use_parent_material = true
	add_child(_art, false, Node.INTERNAL_MODE_FRONT)
	resized.connect(_art.queue_redraw)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 0
	pivot_offset = Vector2(size.x * 0.5, size.y)


func setup_spot(seed_type: String, side: float, tier: int = 3) -> void:
	type_id = seed_type
	plant_tier = clampi(tier, 1, 3)
	_shown_tier = plant_tier
	_side = maxf(side, 8.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 0
	custom_minimum_size = Vector2(_side, _side)
	size = custom_minimum_size
	pivot_offset = Vector2(size.x * 0.5, size.y)
	add_to_group("meadow_flower")
	_art.queue_redraw()


func setup(seed_type: String, tier: int) -> void:
	setup_spot(seed_type, _side if _side > 8.0 else 76.0, tier)


## Skala iz rasporeda (rect kartice × ulaz cvijeća); rast i naklon se množe preko nje.
## Faza rasta poslije berbe: tier 1 (sivo) / 2 / 3.
## Usred berbe se mijenja samo logika — kraj (ili prekid) berbe je primijeni na crtež.
func set_stage(tier: int, p_grey: bool) -> void:
	plant_tier = clampi(tier, 1, 3)
	grey = p_grey
	if not _picking:
		_show_stage()


## Crtež = logičko stanje (faza, sivilo, skala faze).
func _show_stage() -> void:
	_shown_tier = plant_tier
	_shown_grey = grey
	material = _grey() if _shown_grey else null
	settle_ready_cue()
	_apply_xform()
	_art.queue_redraw()


## Faza koju igrač trenutno vidi (usred berbe još ★3 dok se cvijet klanja).
func get_shown_tier() -> int:
	return _shown_tier


func is_shown_grey() -> bool:
	return _shown_grey


static func _grey() -> ShaderMaterial:
	if _grey_material == null:
		var sh := Shader.new()
		sh.code = GREY_SHADER
		_grey_material = ShaderMaterial.new()
		_grey_material.shader = sh
	return _grey_material


## Berba još traje (naklon + latice prije nego postane izdanak).
func is_picking() -> bool:
	return _picking and is_fx_playing()


func is_ready_to_pick() -> bool:
	return plant_tier >= 3 and not grey


## Berba: cvijet je ODMAH logički sivi ★1 izdanak (is_ready_to_pick = false); animacija samo
## prikaže prelaz — naklon (0,22 s), pa crtež postane izdanak koji izraste (0 → 1, 0,32 s), a latice
## iz glave idu preko u svom sloju (0,8 s). Build 21 (10e): izdanak odmah poslije naklona, ne poslije latica.
## Prekid animacije (njuškanje, nova gradnja, _kill_fx) uvijek ostavi sivi izdanak.
## Reduce motion: odmah izdanak, bez latica.
func play_pick() -> void:
	_kill_fx()
	plant_tier = 1
	grey = true
	# Znak „spreman" nestaje odmah — preuzimaju naklon i latice.
	_cue_hide_now()
	if not UiMotion.fx():
		_show_stage()
		return
	_picking = true
	_puff_xform0 = get_transform()
	var puff_total := _puff_total()
	_fx_tween = create_tween().set_parallel()
	_fx_tween.tween_method(_set_puff, 0.0, puff_total, puff_total)
	_fx_tween.tween_method(_set_bow, 0.0, 1.0, PICK_BOW_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fx_tween.tween_callback(_swap_to_sprout).set_delay(PICK_BOW_SEC)
	_fx_tween.tween_method(_set_grow, 0.0, 1.0, PICK_GROW_SEC).set_delay(PICK_BOW_SEC) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_fx_tween.chain().tween_callback(_end_fx)


## Kraj naklona berbe: crtež = logičko stanje (siv izdanak), rast kreće od 0.
func _swap_to_sprout() -> void:
	_bow_rot = 0.0
	_bow_s = 1.0
	_grow = 0.0
	_show_stage()


static func _puff_total() -> float:
	var puff: Dictionary = UiSeasons.SNIFF_PUFF
	return float(puff["sec"]) + float(puff["stagger"]) * (int(puff["n"]) - 1)


## Trajanje cijele berbe (za polje i testove): latice su najduže (naklon + rast izdanka su kraći).
static func pick_duration() -> float:
	return maxf(_puff_total(), PICK_BOW_SEC + PICK_GROW_SEC)


## Koliko poslije tapa cvijet na ekranu postane siv izdanak (Reduce motion: odmah).
static func pick_swap_sec() -> float:
	return PICK_BOW_SEC if UiMotion.fx() else 0.0


## Build 21 (10e): sivi shader se kompajlira na prvo crtanje — jednom po pokretanju, pri otvaranju
## polja, sićušan (nevidljiv) crtež s tim materijalom, da prvi tap ne plati kompajliranje.
static func prewarm_grey(host: Node) -> void:
	if _grey_warm or host == null or not host.is_inside_tree():
		return
	_grey_warm = true
	var r := ColorRect.new()
	r.name = "GreyShaderWarm"
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.color = Color(1, 1, 1, 0.01)
	r.size = Vector2(2, 2)
	r.material = _grey()
	host.add_child(r)
	host.get_tree().create_timer(0.2).timeout.connect(r.queue_free)


## Tap na izdanak koji još raste: kratko klimanje ±6°. Reduce motion: ništa.
## Nikad ne prekida drugu animaciju (ni berbu).
func play_nudge() -> void:
	if not UiMotion.fx() or is_fx_playing():
		return
	_kill_fx()
	_fx_tween = create_tween()
	_fx_tween.tween_method(_set_nudge, 0.0, 1.0, 0.36)
	_fx_tween.tween_callback(_end_fx)


func _set_nudge(t: float) -> void:
	_bow_rot = 6.0 * sin(t * TAU * 2.0) * (1.0 - t)
	_apply_xform()


func set_layout_scale(s: float) -> void:
	_layout_scale = s
	_apply_xform()


func is_fx_playing() -> bool:
	return _fx_tween != null and _fx_tween.is_running()


## Njihanje u stepenima (SeasonField · jedna petlja); 0 = miruje.
func set_sway(deg: float) -> void:
	if is_equal_approx(_sway, deg):
		return
	_sway = deg
	_apply_xform()


func get_sway() -> float:
	return _sway


## Novo izraslo mjesto: 0 → 1,12 → 1 za 0,42 s (TRANS_BACK, EASE_OUT).
## Usred berbe ništa — berba sama završi rastom izdanka.
func play_grow(delay: float = 0.0) -> void:
	if _picking:
		return
	_kill_fx()
	_grow = 0.0
	_apply_xform()
	_fx_tween = create_tween()
	_fx_tween.tween_method(_set_grow, 0.0, 1.0, float(UiSeasons.GROW["sec"])) \
		.set_delay(delay).set_trans(UiMotion.trans(Tween.TRANS_BACK)).set_ease(Tween.EASE_OUT)


## Pip njuši: naklon (BOW, ease-out) + 3 čestice oblika ambijenta iz glave cvijeta.
## Usred berbe ništa (FIX-TEL-8b: njuškanje je ubijalo tween berbe → cvijet ostajao šaren).
func play_sniff() -> void:
	if _picking:
		return
	_kill_fx()
	_grow = 1.0
	_puff_xform0 = get_transform()
	var puff_total := _puff_total()
	_fx_tween = create_tween().set_parallel()
	_fx_tween.tween_method(_set_bow, 0.0, 1.0, float(UiSeasons.BOW["sec"])).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fx_tween.tween_method(_set_puff, 0.0, puff_total, puff_total)
	_fx_tween.chain().tween_callback(_end_fx)


## Prekid animacije = skok na njen kraj (rast 1, logičko stanje na crtežu).
func _kill_fx() -> void:
	if _fx_tween != null and _fx_tween.is_valid():
		_fx_tween.kill()
	_fx_tween = null
	_end_fx()


func _end_fx() -> void:
	var was_picking := _picking
	_picking = false
	_bow_rot = 0.0
	_bow_s = 1.0
	_puff_t = -1.0
	if _puff_node != null:
		_puff_node.visible = false
	_grow = 1.0
	_show_stage()
	if was_picking:
		pick_finished.emit()


func _set_grow(k: float) -> void:
	_grow = k
	_apply_xform()


## flowerBow: 0 % → 50 % (1,08, −4°) → 100 %, linearno između ključeva.
func _set_bow(t: float) -> void:
	var k := t / 0.5 if t < 0.5 else (1.0 - t) / 0.5
	_bow_rot = float(UiSeasons.BOW["rot"]) * k
	_bow_s = lerpf(1.0, float(UiSeasons.BOW["scale"]), k)
	_apply_xform()


func _set_puff(t: float) -> void:
	_puff_t = t
	if _puff_node == null:
		_puff_node = PuffLayer.new()
		_puff_node.name = "Puffs"
		_puff_node.flower = self
		add_child(_puff_node)
	_puff_node.visible = true
	_sync_puff_xform()
	_puff_node.queue_redraw()


## Sloj latica poništi trenutni naklon / rast / njihanje cvijeta → ostaje gdje je glava bila na početku.
func _sync_puff_xform() -> void:
	if _puff_node != null and _puff_t >= 0.0:
		_puff_node.transform = get_transform().affine_inverse() * _puff_xform0


## Sloj latica (testovi): postoji, vidljiv i bez materijala (u boji preko sivog izdanka).
func is_puff_showing() -> bool:
	return _puff_node != null and _puff_node.visible and _puff_t >= 0.0


func get_puff_layer() -> Node2D:
	return _puff_node


func _apply_xform() -> void:
	# Najmanje 0,01 (nevidljivo): sloj latica dijeli s ovom skalom (izdanak kreće od 0).
	var s := maxf(0.01, _layout_scale * _grow * _bow_s * _cue_s * float(TIER_SCALE.get(_shown_tier, 1.0)))
	scale = Vector2(s, s)
	rotation = deg_to_rad(_bow_rot + _sway + _cue_rot)
	_sync_puff_xform()


## --- Znak „spreman za berbu" (FIX-HOME-1) ---

## Polje prima tapove → znak smije da se pokaže; bez tapova nestaje odmah.
func set_ready_cue_allowed(on: bool) -> void:
	_cue_allowed = on
	settle_ready_cue()
	_apply_xform()


func is_ready_cue_wanted() -> bool:
	return _cue_allowed and is_ready_to_pick() and not _picking and not _shown_grey and _shown_tier >= 3


## Vidljiv dio znaka 0..1 (pojava / nestanak) — za polje i testove.
func get_ready_cue_level() -> float:
	return _cue_k if _cue_glow != null and _cue_glow.visible else 0.0


## Znak animira GPU (shaderi) — false kad stoji mirno (Reduce motion) ili ga nema.
func is_ready_cue_live() -> bool:
	return _cue_live and get_ready_cue_level() > 0.0


func get_ready_cue_wiggle() -> float:
	return _cue_rot


## Stanje se promijenilo (faza, dozvola, Reduce motion): bez znaka → skloni ga odmah; sa znakom i
## Reduce motion → mirna slika; inače ga petlja polja (tick_ready) uvede.
func settle_ready_cue() -> void:
	if not is_ready_cue_wanted():
		_cue_hide_now()
	elif not UiMotion.idle_loops():
		_cue_still()
	# Oba vraćaju ugao / skalu kratke igre na 0 / 1 — primijeni odmah, inače cvijet ostane nagnut
	# kad Reduce motion stigne usred igre (polje poslije toga ne zove tick_ready; build 22 kapija).
	_apply_xform()


## Jedan korak petlje polja: njihanje (stepeni) + znak; transformacija se primijeni jednom.
## t = sat petlje (s). Reduce motion: polje ga ne zove (settle_ready_cue drži mirnu sliku).
func tick_ready(t: float, delta: float, sway_deg: float) -> void:
	_sway = sway_deg
	var want := is_ready_cue_wanted()
	if want or _cue_k > 0.0:
		var k := move_toward(_cue_k, 1.0 if want else 0.0, delta / CUE_FADE_SEC)
		if k <= 0.0:
			_cue_hide_now()
		else:
			_ensure_cue()
			if not _cue_live or not _cue_glow.visible:
				_cue_k = k
				_cue_set_live()
			elif k != _cue_k:
				_cue_k = k
				_cue_apply_alpha()
			_cue_wiggle(t)
	_apply_xform()


## Kratka igra svakih WIGGLE_EVERY (+ korak po mjestu) s: ±5° koje se smiruje, 1 → 1,06 → 1.
## Dok traje druga animacija (njuškanje, rast) — ništa.
func _cue_wiggle(t: float) -> void:
	_cue_rot = 0.0
	_cue_s = 1.0
	if is_fx_playing():
		return
	if _spot_i < 0:
		_spot_i = int(get_meta("spot_index", 0))
	var u := fposmod(t + 1.3 * float(_spot_i), WIGGLE_EVERY + float(_spot_i % 3) * WIGGLE_STEP)
	if u < WIGGLE_SEC:
		var w := u / WIGGLE_SEC
		_cue_rot = WIGGLE_DEG * sin(w * TAU * 2.0) * (1.0 - w) * _cue_k
		_cue_s = 1.0 + WIGGLE_SCALE * sin(PI * w) * _cue_k


func _cue_set_live() -> void:
	_cue_live = true
	_cue_glow.material = _glow_mat
	_cue_glow.visible = true
	for j in _cue_sparks.size():
		var sp := _cue_sparks[j]
		sp.material = _spark_mats[j]
		sp.scale = Vector2.ONE
		sp.rotation = 0.0
		sp.visible = true
	_cue_apply_alpha()


func _cue_apply_alpha() -> void:
	_cue_glow.modulate = Color(CUE_GLOW_DARK if dark_kit else CUE_GLOW_LIGHT, _cue_k)
	for sp in _cue_sparks:
		sp.modulate = Color(1, 1, 1, _cue_k)


## Reduce motion: sjaj i iskrice kao mirna slika (bez shadera, bez igre).
func _cue_still() -> void:
	_ensure_cue()
	_cue_live = false
	_cue_k = 1.0
	_cue_rot = 0.0
	_cue_s = 1.0
	_cue_glow.material = null
	_cue_glow.visible = true
	_cue_glow.modulate = Color(CUE_GLOW_DARK if dark_kit else CUE_GLOW_LIGHT, CUE_GLOW_STILL_A)
	for sp in _cue_sparks:
		sp.material = null
		sp.visible = true
		sp.modulate = Color(1, 1, 1, CUE_SPARK_STILL)
		sp.scale = Vector2.ONE * (0.4 + 0.6 * CUE_SPARK_STILL)
		sp.rotation = 0.0


func _cue_hide_now() -> void:
	_cue_k = 0.0
	_cue_rot = 0.0
	_cue_s = 1.0
	_cue_live = false
	if _cue_glow == null:
		return
	_cue_glow.visible = false
	for sp in _cue_sparks:
		sp.visible = false


## Sjaj (iza cvijeta) i iskrice (ispred) nastaju tek kad cvijet prvi put zatreba znak;
## tekstura i materijali su zajednički za sve cvjetove.
func _ensure_cue() -> void:
	if _cue_glow != null:
		return
	if _glow_tex == null:
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
		grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		_glow_tex = GradientTexture2D.new()
		_glow_tex.gradient = grad
		_glow_tex.width = 128
		_glow_tex.height = 128
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5)
		_glow_tex.fill_to = Vector2(1.0, 0.5)
		var gsh := Shader.new()
		gsh.code = CUE_GLOW_SHADER
		_glow_mat = ShaderMaterial.new()
		_glow_mat.shader = gsh
		var ssh := Shader.new()
		ssh.code = CUE_SPARK_SHADER
		_spark_mats.clear()
		for off in CUE_SPARK_OFFSET:
			var m := ShaderMaterial.new()
			m.shader = ssh
			m.set_shader_parameter("offset", off)
			_spark_mats.append(m)
	var head := Vector2(size.x * 0.5, size.y * CUE_HEAD_Y)
	_cue_glow = Sprite2D.new()
	_cue_glow.name = "ReadyGlow"
	_cue_glow.texture = _glow_tex
	_cue_glow.show_behind_parent = true
	_cue_glow.position = head
	_cue_glow.scale = Vector2.ONE * (_side * CUE_GLOW_D / float(_glow_tex.width))
	_cue_glow.visible = false
	add_child(_cue_glow)
	var cols: Array = SPARK_DARK if dark_kit else SPARK_LIGHT
	for j in CUE_SPARK_AT.size():
		var sp := CueSpark.new()
		sp.name = "ReadySpark_%d" % j
		sp.r = _side * CUE_SPARK_R[j]
		sp.fill = cols[0]
		sp.edge = cols[1]
		sp.position = head + CUE_SPARK_AT[j] * _side
		sp.visible = false
		add_child(sp)
		_cue_sparks.append(sp)


## Crtež cvijeta u sloju `ci` (Art; isti lokalni koordinatni sistem kao cvijet).
func _paint_art(ci: CanvasItem) -> void:
	if type_id.is_empty() or _shown_tier <= 0:
		return
	# Senka = pilula 56 % x 17 %, 2 px od dna (FieldScreen.dc.html · shade).
	var sh := Vector2(roundf(size.x * 0.56), roundf(size.y * 0.17))
	var shadow := Rect2(Vector2((size.x - sh.x) * 0.5, size.y - 2.0 - sh.y), sh)
	ci.draw_style_box(UiStage.box(shadow_color, roundi(sh.y * 0.5)), shadow)
	var tex := FlowerAssets.get_texture(type_id, _shown_tier) if crop_fill else null
	if tex != null:
		var src := PLANT_DRAW._crop_rect(tex)
		var k := size.y / maxf(1.0, maxf(src.size.x, src.size.y))
		var dest := src.size * k
		ci.draw_texture_rect_region(tex, Rect2(Vector2((size.x - dest.x) * 0.5, size.y - dest.y), dest), src)
	else:
		PLANT_DRAW.draw_fitted_plant(ci, size * 0.5, type_id, _shown_tier, _side)


## SniffPuff (faza 2): 3 oblika prvog sloja ambijenta (14 px, boje [pal[0]] + pal2) iz glave
## cvijeta (dno − 0,7 visine), start dx / 2, let (dx, −80), skala 0,6 → 1, alpha 0 → 1 (20 %)
## → 0, ease out, razmak 0,05 s. Bez sloja ambijenta: krugovi polena (rub 3).
func _draw_puffs(ci: CanvasItem) -> void:
	var puff: Dictionary = UiSeasons.SNIFF_PUFF
	var dxs: Array = puff["dx"]
	var sec := float(puff["sec"])
	var d := float(puff["d"])
	var origin := Vector2(size.x * 0.5, size.y * 0.3)
	var mesh := _puff_shape_mesh()
	var cols: Array = PUFF_DARK if dark_kit else PUFF_LIGHT
	for i in dxs.size():
		var t := clampf((_puff_t - float(puff["stagger"]) * i) / sec, 0.0, 1.0)
		if t >= 1.0 or t <= 0.0:
			continue
		var e := 1.0 - pow(1.0 - t, 3.0)
		var dx := float(dxs[i])
		var at := origin + Vector2(dx * 0.5 + dx * e, -float(puff["rise"]) * e)
		var a := t / 0.2 if t < 0.2 else (1.0 - t) / 0.8
		var s := lerpf(0.6, 1.0, e)
		if mesh.is_empty():
			var r := d * 0.5 * s
			ci.draw_circle(at, r, Color(cols[0], a))
			ci.draw_arc(at, r - PUFF_BORDER * 0.5, 0.0, TAU, 16, Color(cols[1], a), PUFF_BORDER, true)
			continue
		var faded := PackedColorArray()
		for c in mesh["cols"]:
			faded.append(Color(c, (c as Color).a * a))
		var pts: PackedVector2Array = Transform2D(0.0, Vector2(s, s), 0.0, at) * (mesh["pts"] as PackedVector2Array)
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), mesh["idx"], pts, faded)


## Mreža oblika čestice (14 px, oko 0, 0) — jednom po cvijetu.
func _puff_shape_mesh() -> Dictionary:
	if puff_layer.is_empty():
		return {}
	if _puff_mesh.is_empty():
		var pal: Array = [str((puff_layer["pal"] as Array)[0])]
		pal.append_array(puff_layer.get("pal2", []))
		_puff_mesh = SeasonBackdrop.shape_at(str(puff_layer["shape"]), pal, Vector2.ZERO, float(UiSeasons.SNIFF_PUFF["d"]))
	return _puff_mesh

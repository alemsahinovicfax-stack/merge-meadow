class_name ItemPreview
extends Control

## Ormar · ItemPreview (design_handoff_wardrobe/design/ItemPreview.dc.html).
## Ista komponenta za karticu (210 x 150) i pozornicu (1032 x 300). Vrsta pregleda
## dolazi iz slot.preview u cosmetics.json:
##   companion — trake livade aktivne sezone + Pip rig (UiPip) u skinu stavke
##               (pozornica dodaje 2 cvijeta iz rostera sezone);
##   meadow    — tlo i staza runa iz kita sezone × look.tint (kao lane_background), Pip u skinu;
##   album     — stranica Bloom Albuma kao u Shopu (okvir / papir / naslov);
##   trail     — desni dio staze runa (kao u runu, uvećano) i ukras uz desni rub
##               (build 24 · kozmetika 3; TrailDecorArt, trail_decor.json);
##   swatch    — rezerva za slot bez vlastite vrste: naljepnica s 1–2 boje.
## Okvir (rub + zaobljeni uglovi) se crta ovdje: uglovi se prekriju bojom roditelja
## (`corner_bg`), pa nema clip maske ni shadera.

const SIZE_THUMB := "thumb"
const SIZE_STAGE := "stage"
const TITLE_PATH := "res://assets/ui/title_bloom_album.png"
const LOCK_PATH := "res://assets/ui/chrome/icon_lock_ink.svg"
## Katanac nekupljene stavke: pun (neproziran) bedž u gornjem desnom uglu, IZNAD Pipa — ranije
## se crtao u sredini ispod prigušenog Pipa pa su se stopili (FIX-TEL-2 2026-11-12).
const LOCK_BADGE := 60.0
const LOCK_BADGE_INSET := 8.0
const LOCK_ICON := 38.0
## Najviši skin u pozi seže 107 % kutije iznad stopala (uši Pip Sky); rezerva do okvira.
const PIP_TOP_RATIO := 1.09
const PIP_TOP_MARGIN := 6.0
const ALBUM_ROWS: Array[Color] = [Color("b8d4f0"), Color("e0c4ff"), Color("ffe8b8"), Color("e4e4e0")]
const CREATURE_SHADOW := Color(0.102, 0.102, 0.078, 0.16)
const RUN_SHADOW := Color(0.071, 0.110, 0.086, 0.28)
const CREAM := Color("fff8f0")
const VEIL_PIP_ALPHA := 0.45

var kind: String = "companion"
var subject: String = "pip"
var look: Dictionary = {}
## Look Pipa koji se nosi uz ovaj pregled (meadow: Pip u izabranom skinu) —
## CosmeticCatalog.get_pip_look; gola recolor mapa i dalje radi.
var pip_recolor: Dictionary = {}
var season_id: String = ""
var preview_size: String = SIZE_THUMB
## Nekupljena stavka: veo + prigušen Pip (rig crta iznad vela jer dijelovi imaju z do 11).
var veil: bool = false:
	set(v):
		veil = v
		_apply_veil_alpha()
		_sync_lock()

var frame_border: float = 3.0
var frame_radius: float = 18.0
var frame_color: Color = UiWardrobe.WELL_EDGE
var corner_bg: Color = Color.WHITE

var _hop_k: float = 0.0
var _hop_tween: Tween
## true = Ormar pozornica (stage_idle loop); false = Shop / sličica (poza).
var live_pose: bool = false
var actor: UiPip
var _skin_key: String = "classic"
## Shop u hubu (gradi se dok je igrač na Homeu): atlas skina u pozadini, Pip kad je spreman.
## Ormar ostaje sinhron — tap na skin odmah mijenja pregled.
var async_atlas: bool = false
var _atlas_wait: bool = false
## Build 24 (kozmetika 2): async pregled traži atlas tek kad je kartica vertikalno blizu vidljivog
## dijela skrola (pola ekrana unaprijed). Hub gradi Shop dok je igrač na Homeu: bez ovoga bi
## rasterizovao atlase svih skinova iz Looksa (9 skinova = 48 MB tekstura, kozmetika-2.md § 6).
## Horizontala se ne gleda, pa gornje kartice ostaju spremne prije prvog ulaska u Shop.
## D4 / D1 (LowRamMode — telefon s ≤ 3 GB RAM-a): gleda se i horizontala — atlas tek kad je Shop
## trenutna ili susjedna stranica huba (Journal), ne već na Homeu (~24 MB tekstura manje do Shopa).
const NEAR_CHECK_FRAMES := 8
var _scroll_host: ScrollContainer
var _lock: Control
## Build 24 (kozmetika 3): ukras pregleda "trail" — teksture [osnova, dio], tap pusti pokret jednom.
var _decor_key: String = ""
var _decor_def: Dictionary = {}
var _decor_tex: Array = []
var _decor_wait: bool = false
var _decor_t: float = -1.0

static var _title_tex: Texture2D
static var _lock_tex: Texture2D


func _ready() -> void:
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	clip_children = Control.CLIP_CHILDREN_AND_DRAW


func configure(p_kind: String, p_look: Dictionary, p_pip: Dictionary, p_season: String, p_subject: String = "pip") -> void:
	kind = p_kind if UiWardrobe.PREVIEW_KINDS.has(p_kind) else "swatch"
	look = p_look
	pip_recolor = p_pip
	season_id = p_season
	subject = p_subject if not p_subject.is_empty() else "pip"
	_sync_decor()
	_sync_actor()
	queue_redraw()


func set_frame(border: float, radius: float, color: Color, parent_bg: Color) -> void:
	frame_border = border
	frame_radius = radius
	frame_color = color
	corner_bg = parent_bg
	_sync_lock()
	queue_redraw()


## Pozornica: izabrani lik skoči (1 → 1,12 → 1, y −11 % visine), 280 ms.
## Ukras s pokretnim dijelom (trail) umjesto skoka pusti svoj pokret jednom.
func hop() -> void:
	if kind == "trail" and TrailDecorArt.is_animated(_decor_def):
		play_decor()
		return
	_sync_actor()
	if actor != null and actor.visible:
		actor.play("stage_hop")
		actor.loop_id = "stage_idle"
		return
	if _hop_tween != null and _hop_tween.is_valid():
		_hop_tween.kill()
	# Reduce motion (audit b24): lik koji nije Pip ne skače (Pip rig ima svoju RM verziju klipa).
	if UiMotion.on():
		_set_hop(0.0)
		return
	_hop_tween = create_tween()
	_hop_tween.tween_method(_set_hop, 0.0, 1.0, UiWardrobe.T_STAGE_HOP)
	_hop_tween.tween_callback(_set_hop.bind(0.0))


func is_hopping() -> bool:
	return _hop_tween != null and _hop_tween.is_running()


func _set_hop(k: float) -> void:
	_hop_k = k
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_sync_actor()
		_sync_lock()
		queue_redraw()


## Skin iz looka stavke (companion) ili Pipa koji se nosi uz pregled; look može biti
## {"skin": "knight"} (premium, bez recolora) ili {"recolor": …}.
func _skin_for_preview() -> String:
	if kind == "companion":
		return UiPip.skin_key_from_look(look)
	return UiPip.skin_key_from_look(pip_recolor)


func _sync_actor() -> void:
	var want := subject == "pip" and (kind == "companion" or kind == "meadow")
	if not want:
		if actor != null:
			actor.visible = false
		return
	_skin_key = _skin_for_preview()
	if async_atlas and is_inside_tree() and not UiPip.atlas_ready(_skin_key):
		if actor != null:
			actor.visible = false
		_wait_for_atlas()
		return
	if actor == null:
		actor = UiPip.new()
		actor.name = "Actor"
		actor.view = "three_q"
		actor.follow_equipped = false
		# Pregled sam crta pozadinu: bez pomaka sjena i ogrtač (z < 0) padnu pod nju.
		actor.z_index = UiPip.HOST_LIFT
		# Skin prije add_child: _ready gradi rig jednom, ne classic pa još jednom.
		actor.skin = _skin_key
		add_child(actor)
	actor.visible = true
	actor.set_skin(_skin_key)
	_apply_veil_alpha()
	var inner := Rect2(Vector2(frame_border, frame_border), size - Vector2(frame_border, frame_border) * 2.0)
	var stage := preview_size == SIZE_STAGE
	var h := inner.size.y
	var side := roundf(h * (0.80 if stage else 0.84)) if kind == "companion" else roundf(h * (0.56 if stage else 0.62))
	var feet := h - roundf(h * (0.05 if kind == "companion" else 0.06))
	# Cijeli lik u okviru: uši / kapa najvišeg skina ne smiju preko gornjeg ruba.
	side = minf(side, floorf((feet - PIP_TOP_MARGIN) / PIP_TOP_RATIO))
	actor.set_box(side)
	actor.position = inner.position + Vector2(inner.size.x * 0.5, feet)
	if live_pose:
		actor.still = false
		actor.set_loop("stage_idle")
		# Bina Ormara: tap na Pipa pusti potpis + `pip_pop` (U2, plan § 6.5).
		mouse_filter = Control.MOUSE_FILTER_PASS if stage else Control.MOUSE_FILTER_IGNORE
	else:
		actor.pose(UiPip.pose_for_skin(_skin_key))
		mouse_filter = Control.MOUSE_FILTER_PASS if stage else Control.MOUSE_FILTER_IGNORE


func _apply_veil_alpha() -> void:
	if actor != null:
		actor.modulate.a = VEIL_PIP_ALPHA if veil else 1.0


## Bedž katanca je dijete iznad riga (dijelovi Pipa imaju z do HOST_LIFT + 11).
func _sync_lock() -> void:
	if not veil:
		if _lock != null:
			_lock.visible = false
		return
	if _lock == null:
		_lock = Control.new()
		_lock.name = "LockBadge"
		_lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lock.z_index = UiPip.HOST_LIFT + 12
		_lock.size = Vector2(LOCK_BADGE, LOCK_BADGE)
		_lock.draw.connect(_draw_lock)
		add_child(_lock)
	_lock.visible = true
	_lock.position = Vector2(size.x - frame_border - LOCK_BADGE_INSET - LOCK_BADGE, frame_border + LOCK_BADGE_INSET)
	_lock.queue_redraw()


func lock_badge() -> Control:
	return _lock if _lock != null and _lock.visible else null


func _draw_lock() -> void:
	var r := Rect2(Vector2.ZERO, _lock.size)
	_lock.draw_style_box(UiStage.box(Color.WHITE, 18, 3, UiWardrobe.INK), r)
	if _lock_tex == null and ResourceLoader.exists(LOCK_PATH):
		_lock_tex = load(LOCK_PATH) as Texture2D
	if _lock_tex != null:
		_lock.draw_texture_rect(_lock_tex, Rect2(r.get_center() - Vector2(LOCK_ICON, LOCK_ICON) * 0.5, Vector2(LOCK_ICON, LOCK_ICON)), false)


func _wait_for_atlas() -> void:
	if _atlas_wait:
		return
	_atlas_wait = true
	# Kartica se pravi na y = 0: raspored se slegne prije prve provjere, pa svakih par frejmova.
	while is_inside_tree():
		for _i in NEAR_CHECK_FRAMES:
			if not is_inside_tree():
				break
			await get_tree().process_frame
		if not is_inside_tree() or _may_request_atlas():
			break
	if is_inside_tree():
		UiPip.request_atlas(_skin_for_preview())
	while is_inside_tree() and not UiPip.atlas_ready(_skin_for_preview()):
		await get_tree().process_frame
	# atlas_ready je upravo napravio teksturu (1024 × 2048, 5–10 ms); rig ide frejm kasnije,
	# da se upload i gradnja (~7 ms) ne saberu u isti frejm starta huba.
	if is_inside_tree():
		await get_tree().process_frame
	_atlas_wait = false
	if is_inside_tree():
		_sync_actor()


func _may_request_atlas() -> bool:
	if not _near_scroll_view():
		return false
	return not LowRamMode.on() or near_hub_page(get_global_rect(), get_viewport_rect())


## Čeka dok kartica ne smije učitati slike (ili izađe iz stabla): blizu vidljivog dijela skrola, a uz
## LowRamMode (D4) i na trenutnoj ili susjednoj stranici huba — isto pravilo kao atlas skina (N-19).
## Kartica se pravi na y = 0: raspored se slegne prije prve provjere, pa svakih par frejmova.
func _until_may_request() -> void:
	while is_inside_tree():
		for _i in NEAR_CHECK_FRAMES:
			if not is_inside_tree():
				return
			await get_tree().process_frame
		if not is_inside_tree() or _may_request_atlas():
			return


## Kartica je vertikalno u vidljivom dijelu skrola ili do pola ekrana ispod / iznad njega.
func _near_scroll_view() -> bool:
	if _scroll_host == null or not is_instance_valid(_scroll_host):
		_scroll_host = null
		var p := get_parent()
		while p != null and _scroll_host == null:
			_scroll_host = p as ScrollContainer
			p = p.get_parent()
	var view := _scroll_host.get_global_rect() if _scroll_host != null else get_viewport_rect()
	var ahead := view.size.y * 0.5
	var r := get_global_rect()
	return r.end.y >= view.position.y - ahead and r.position.y <= view.end.y + ahead


## D1: stranice huba stoje jedna do druge vodoravno (SwipePager), pa je „trenutna ili susjedna stranica"
## = kartica je najviše jednu širinu ekrana lijevo ili desno od vidljivog dijela.
static func near_hub_page(card: Rect2, view: Rect2) -> bool:
	return card.end.x > view.position.x - view.size.x and card.position.x < view.end.x + view.size.x


func _gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse == null or not mouse.pressed or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	if kind == "trail":
		# Tap pusti pokret ukrasa jednom (ili skok ukrasa bez pokreta); ne kupuje i ne oprema.
		if not _decor_tex.is_empty():
			# Spec Looks P8: tap na ukras = `ui_tap` (pop-up Shopa i bina Ormara).
			Sfx.play("ui_tap")
			hop()
			accept_event()
		return
	if actor == null or not actor.visible:
		return
	# Tap na Pipa: potpis skina + `pip_pop` (L1 A, kao bina u Shopu); u Ormaru (live_pose) potpis pa
	# nazad u `stage_idle`, na kartici potpis pa poza skina.
	Sfx.play("pip_pop")
	if live_pose:
		actor.still = false
		actor.loop_id = "stage_idle"
		actor.play(UiPip.signature_for_skin(_skin_key))
	else:
		actor.play_then_pose(UiPip.signature_for_skin(_skin_key), UiPip.pose_for_skin(_skin_key))
	accept_event()


func _season() -> String:
	if not season_id.is_empty():
		return season_id
	var sid := GameState.home_season_field_id
	return sid if not sid.is_empty() else GameState.active_season_id


func _draw() -> void:
	if size.x < 4.0 or size.y < 4.0:
		return
	var b := frame_border
	var inner := Rect2(Vector2(b, b), size - Vector2(b, b) * 2.0)
	draw_rect(Rect2(Vector2.ZERO, size), frame_color)
	match kind:
		"companion":
			_draw_companion(inner)
		"meadow":
			_draw_meadow(inner)
		"album":
			_draw_album(inner)
		"trail":
			_draw_trail(inner)
		_:
			_draw_swatch(inner)
	if veil:
		_draw_veil(inner)
	_draw_frame()


# ── trail (build 24 · kozmetika 3) ────────────────────────────────────────────

## Ukras iz looka (look.decor). Shop (async) učitava teksture tek kad je kartica blizu
## vidljivog dijela skrola, kao atlas Pipa (#120); Ormar odmah.
func _sync_decor() -> void:
	if kind != "trail":
		_decor_key = ""
		_decor_def = {}
		_decor_tex = []
		return
	var key := str(look.get("decor", ""))
	if key != _decor_key:
		_decor_key = key
		_decor_def = CosmeticCatalog.get_trail_decor_def(key)
		_decor_tex = []
		_decor_t = -1.0
	mouse_filter = Control.MOUSE_FILTER_PASS if preview_size == SIZE_STAGE else Control.MOUSE_FILTER_IGNORE
	if not _decor_tex.is_empty() or _decor_def.is_empty():
		return
	if async_atlas and is_inside_tree():
		_wait_for_decor()
	else:
		_decor_tex = TrailDecorArt.load_textures(_decor_def)


func _wait_for_decor() -> void:
	if _decor_wait:
		return
	_decor_wait = true
	await _until_may_request()
	_decor_wait = false
	if is_inside_tree() and kind == "trail" and _decor_tex.is_empty():
		_decor_tex = TrailDecorArt.load_textures(_decor_def)
		queue_redraw()


## Tap / kupovina: pokret ukrasa jednom (TrailDecorArt.TAP_SEC), i uz Reduce motion — odgovor na radnju.
func play_decor() -> void:
	if _decor_tex.is_empty():
		return
	_decor_t = 0.0
	set_process(true)
	queue_redraw()


func is_playing_decor() -> bool:
	return _decor_t >= 0.0


func decor_loaded() -> bool:
	return not _decor_tex.is_empty()


func _process(delta: float) -> void:
	if _decor_t < 0.0:
		set_process(false)
		return
	_decor_t += delta
	if _decor_t >= TrailDecorArt.TAP_SEC:
		_decor_t = -1.0
		set_process(false)
	queue_redraw()


## Desni dio staze runa u stvarnom rasporedu (baza 1080), uvećan da ukras (do 220 px) zauzme
## ~86 % visine; ukras stoji na x 995 kao u runu. Bez Pipa i bez dekora sezone.
## Review N-14: u modu za ljevake ukras je u runu uz LIJEVI rub (RunTrailDecor.center_x), pa pregled
## pokazuje lijevi dio staze (zrcalno; staze su simetrične oko 540).
func _draw_trail(r: Rect2) -> void:
	var w := r.size.x
	var h := r.size.y
	var stage := preview_size == SIZE_STAGE
	var c := run_colors([], _season())
	draw_rect(r, c["ground"])
	var k := h * 0.86 / TrailDecorArt.MAX_SIZE.y
	var lh := bool(GameState.left_handed)
	draw_circle(Vector2(_trail_x(r, k, _mirror_x(560.0, lh), lh), r.position.y + h * 0.30), h * 0.34, c["blob"])
	var ew := maxf(2.0, roundf(4.0 * k))
	var per := 124.0 * k
	for i in 3:
		var lr := UiRun.lane_rect(i)
		var x0: float = _trail_x(r, k, lr.position.x, lh)
		var lw := lr.size.x * k
		if x0 + lw < r.position.x or x0 > r.end.x:
			continue
		draw_rect(Rect2(Vector2(x0, r.position.y), Vector2(lw, h)), c["lane"])
		draw_rect(Rect2(Vector2(x0, r.position.y), Vector2(ew, h)), c["edge"])
		draw_rect(Rect2(Vector2(x0 + lw - ew, r.position.y), Vector2(ew, h)), c["edge"])
		var y := r.position.y + roundf(h * 0.05)
		while y < r.end.y:
			draw_rect(Rect2(Vector2(x0 + ew, y), Vector2(lw - ew * 2.0, minf(40.0 * k, r.end.y - y))), c["mow"])
			y += per
	if stage:
		for sx in [405.0, 675.0]:
			var x: float = _trail_x(r, k, sx, lh)
			if x > r.position.x and x < r.end.x:
				_dashed_v(Vector2(x, r.position.y), h, c["seam"])
	_tuft(Vector2(_trail_x(r, k, _mirror_x(940.0, lh), lh), r.position.y + h * 0.18), 1.0 * k, c["tuft"])
	_petal(Vector2(_trail_x(r, k, _mirror_x(1050.0, lh), lh), r.position.y + h * 0.40), 1.0 * k, c["petal"])
	if _decor_tex.is_empty():
		return
	var sz := TrailDecorArt.size_of(_decor_def)
	var foot := TrailDecorArt.foot_of(_decor_def)
	var foot_y := r.end.y - roundf(h * 0.06)
	# Skok ukrasa bez pokreta (luk, gljive): 1 → 1,12 → 1 oko stope, kao hop() lika.
	var arc := sin(PI * _hop_k)
	var sc := k * (1.0 + (UiWardrobe.STAGE_HOP_SCALE - 1.0) * arc)
	var lift := -arc * h * 0.08
	var box := Rect2(Vector2(_trail_x(r, k, RunTrailDecor.center_x(lh), lh) - sz.x * 0.5 * sc, foot_y + lift - foot.y * sc), sz * sc)
	var tap := _decor_t >= 0.0
	var t := _decor_t if tap else 0.0
	TrailDecorArt.draw(
		self, _decor_def, _decor_tex, box, TrailDecorArt.part_xform(_decor_def, t, not tap, true),
		TrailDecorArt.part_visible(_decor_def, t, not tap, true)
	)


## x u bazi runa (1080) → x pregleda: desni rub pregleda = desni rub ekrana runa; ljevak (N-14):
## lijevi rub pregleda = lijevi rub ekrana runa.
static func _trail_x(r: Rect2, k: float, x: float, left_handed: bool = false) -> float:
	if left_handed:
		return r.position.x + x * k
	return r.end.x - (1080.0 - x) * k


## Ukrasni detalji pregleda (mrlja, busen, latica) zrcalno oko sredine runa za ljevaka.
static func _mirror_x(x: float, left_handed: bool) -> float:
	return UiRun.BASE_W - x if left_handed else x


# ── companion ─────────────────────────────────────────────────────────────────
func _draw_companion(r: Rect2) -> void:
	var w := r.size.x
	var h := r.size.y
	var stage := preview_size == SIZE_STAGE
	var g := UiHomeField.meadow_ground(_season())
	draw_rect(r, g)
	draw_rect(Rect2(r.position, Vector2(w, roundf(h * 0.32))), UiHomeField.meadow_sky(g))
	var y2 := roundf(h * 0.68)
	draw_rect(Rect2(r.position + Vector2(0.0, y2), Vector2(w, h - y2)), UiHomeField.meadow_near(g))
	if stage:
		var roster := _roster()
		var fs := roundf(h * 0.42)
		if roster.size() > 0:
			UiHomeV3.draw_flower(self, r.position + Vector2(w * 0.13, h * 0.74 - fs * 0.5), roster[0], fs)
		if roster.size() > 4:
			var f2 := fs * 0.9
			UiHomeV3.draw_flower(self, r.position + Vector2(w * 0.87 - fs * 0.45 + f2 * 0.5, h * 0.70 - fs * 0.9 + f2 * 0.5), roster[4], f2)
	var side := roundf(h * (0.80 if stage else 0.84))
	_draw_creature(r, subject, side, h - roundf(h * 0.05), CREATURE_SHADOW)


func _roster() -> Array[String]:
	var out: Array[String] = []
	var def: SeasonDef = GameState.get_season_def(_season())
	if def != null:
		out = def.seed_type_ids
	return out


## Mochi (crtež) sa stopalima na `feet` i sjenkom. Pip je uvijek rig (UiPip, sam crta sjenu):
## dok se atlas skina pravi ne crta se ništa (build 22 P13: stari pip_idle.svg je obrisan).
func _draw_creature(r: Rect2, who: String, side: float, feet: float, shadow: Color) -> void:
	if who == "pip":
		return
	var ratio := 0.95
	var cx := r.position.x + r.size.x * 0.5
	var fy := r.position.y + feet
	var sh := Rect2(cx - side * 0.315, fy - side * 0.075, side * 0.63, side * 0.137)
	draw_style_box(UiStage.box(shadow, roundi(sh.size.y * 0.5)), sh)
	var arc := sin(PI * _hop_k)
	var sc := 1.0 + (UiWardrobe.STAGE_HOP_SCALE - 1.0) * arc
	var lift := -arc * side * 0.11
	var pivot := Vector2(cx, fy - side * ratio + side * ratio)
	var top_left := Vector2(cx - side * 0.5, fy - side * ratio)
	draw_set_transform(pivot + Vector2(0.0, lift), 0.0, Vector2(sc, sc))
	var local := Rect2(top_left - pivot, Vector2(side, side))
	MochiDraw.draw_mochi(self, local.get_center(), side / 56.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)


# ── meadow ────────────────────────────────────────────────────────────────────
func _draw_meadow(r: Rect2) -> void:
	var w := r.size.x
	var h := r.size.y
	var o := r.position
	var stage := preview_size == SIZE_STAGE
	var c := run_colors(look.get("tint", []), _season())
	draw_rect(r, c["ground"])
	draw_circle(o + Vector2(w * 0.10 + h * 0.31, h * 0.05 + h * 0.31), h * 0.31, c["blob"])
	draw_circle(o + Vector2(w * 0.78 + h * 0.35, h * 0.42 + h * 0.35), h * 0.35, c["blob"])
	var lanes: Array = [0.25, 0.5, 0.75] if stage else [0.5]
	var lw := roundf(w * 200.0 / 1080.0) if stage else roundf(w * 0.46)
	var ew := 4.0 if stage else 3.0
	var per := roundf(h * 0.31)
	var sh := roundf(h * 0.105)
	for f in lanes:
		var x := roundf(w * float(f) - lw * 0.5)
		draw_rect(Rect2(o + Vector2(x, 0.0), Vector2(lw, h)), c["lane"])
		draw_rect(Rect2(o + Vector2(x, 0.0), Vector2(ew, h)), c["edge"])
		draw_rect(Rect2(o + Vector2(x + lw - ew, 0.0), Vector2(ew, h)), c["edge"])
		var y := roundf(h * 0.05)
		while y < h:
			draw_rect(Rect2(o + Vector2(x + ew, y), Vector2(lw - ew * 2.0, minf(sh, h - y))), c["mow"])
			y += per
	if stage:
		for sx in [405.0, 675.0]:
			_dashed_v(o + Vector2(w * sx / 1080.0, 0.0), h, c["seam"])
	var z := 1.2 if stage else 0.8
	if stage:
		_tuft(o + Vector2(w * 0.045, h * 0.22), z, c["tuft"])
		_petal(o + Vector2(w * 0.08, h * 0.78), z, c["petal"])
		_tuft(o + Vector2(w * 0.955, h * 0.66), z, c["tuft"])
		_petal(o + Vector2(w * 0.93, h * 0.3), z, c["petal"])
		_tuft(o + Vector2(w * 0.62, h * 0.86), z, c["tuft"])
	else:
		_tuft(o + Vector2(w * 0.1, h * 0.3), z, c["tuft"])
		_petal(o + Vector2(w * 0.12, h * 0.8), z, c["petal"])
		_tuft(o + Vector2(w * 0.9, h * 0.72), z, c["tuft"])
		_petal(o + Vector2(w * 0.88, h * 0.22), z, c["petal"])
	var side := roundf(h * (0.56 if stage else 0.62))
	_draw_creature(r, "pip", side, h - roundf(h * 0.06), RUN_SHADOW)


## Boje pregleda staze = run sezone (kit: ground / lane) × tint kozmetike — isto što
## lane_background crta u runu (Season Kit faza 2: bez tinta sezone). + blob / seam.
static func run_colors(tint: Variant, season: String) -> Dictionary:
	var t := Color.WHITE
	if tint is Array and (tint as Array).size() >= 3:
		var a: Array = tint
		t = Color(float(a[0]), float(a[1]), float(a[2]), 1.0)
	var m: Color = t
	m.a = 1.0
	var run := UiSeasons.run_def(season)
	var ground := UiSeasons.col(str(run["ground"])) if run.has("ground") else UiRun.GROUND
	var lane := UiSeasons.col(str(run["lane"])) if run.has("lane") else UiRun.LANE
	return {
		"ground": _mul(ground, m),
		"lane": _mul(lane, m),
		"edge": _mul(lane.lerp(CREAM, 0.20), m),
		"mow": _mul(lane.lerp(CREAM, 0.055), m),
		"tuft": _mul(UiRun.TUFT, m),
		"petal": _mul(UiRun.PETAL, m),
		"blob": _mul(ground.lerp(CREAM, 0.05), m),
		"seam": _mul(ground.lerp(CREAM, 0.16), m),
	}


static func _mul(c: Color, m: Color) -> Color:
	return Color(clampf(c.r * m.r, 0.0, 1.0), clampf(c.g * m.g, 0.0, 1.0), clampf(c.b * m.b, 0.0, 1.0), 1.0)


func _tuft(p: Vector2, z: float, col: Color) -> void:
	draw_circle(p + Vector2(-8.0 * z + 7.0 * z, 4.0 * z), 7.0 * z, col)
	draw_circle(p + Vector2(8.0 * z, 4.0 * z), 7.0 * z, col)
	draw_circle(p + Vector2(0.0, -8.0 * z), 8.0 * z, col)


func _petal(p: Vector2, z: float, col: Color) -> void:
	draw_circle(p, 6.0 * z, col)
	draw_circle(p + Vector2(0.0, -8.0 * z), 4.5 * z, col)


func _dashed_v(top: Vector2, h: float, col: Color) -> void:
	var y := 0.0
	while y < h:
		draw_rect(Rect2(top + Vector2(0.0, y), Vector2(3.0, minf(9.0, h - y))), col)
		y += 15.0


# ── album ─────────────────────────────────────────────────────────────────────
func _draw_album(r: Rect2) -> void:
	var w := r.size.x
	var h := r.size.y
	var stage := preview_size == SIZE_STAGE
	draw_rect(r, UiWardrobe.ALBUM_BG)
	var pw := 560.0 if stage else w - 24.0
	var ph := h - (40.0 if stage else 24.0)
	var page := Rect2(r.position + Vector2((w - pw) * 0.5, (h - ph) * 0.5), Vector2(pw, ph))
	var s := 1.2 if stage else 0.62
	var fr: Dictionary = look.get("frame", {})
	var bw := maxf(4.0, roundf(float(fr.get("width", 0)) * s)) if not fr.is_empty() else 0.0
	var paper := Color(str(look.get("paper", "#FFF8F0")))
	# Build 24: okvir s "edge" (Pressed Petals, Night Sky) = tamna ivica pa traka u boji, kao u Albumu.
	var band := Color(str(fr.get("color", "#E8C44A")))
	var sb := UiStage.box(paper, roundi(14.0 * s), int(bw), Color(str(fr["edge"])) if fr.has("edge") else band)
	draw_style_box(sb, page)
	if fr.has("edge") and bw >= 4.0:
		var inner_bw := maxf(2.0, roundf(bw * 0.5))
		var band_sb := UiStage.box(Color(0, 0, 0, 0), roundi(14.0 * s - bw * 0.25), int(inner_bw), band)
		band_sb.draw_center = false
		draw_style_box(band_sb, page.grow(-roundf(bw * 0.25)))
	var orn := str(look.get("ornament", ""))
	if not orn.is_empty():
		AlbumOrnaments.draw_corners(self, AlbumOrnaments.texture_for(orn), page, roundf(30.0 * s), 0.0)
	var pad := roundf(14.0 * s) + bw
	var th := roundf(34.0 * s)
	var tw := th * 13.0
	var cw := pw - pad * 2.0
	if _title_tex == null and ResourceLoader.exists(TITLE_PATH):
		_title_tex = load(TITLE_PATH) as Texture2D
	if _title_tex != null:
		var tm: Variant = look.get("title_modulate", null)
		var mod := Color.WHITE
		if tm is Array and (tm as Array).size() >= 3:
			mod = Color(float(tm[0]), float(tm[1]), float(tm[2]), 1.0)
		var tw2 := minf(tw, cw)
		var th2 := minf(th, cw / 13.0)
		draw_texture_rect(_title_tex, Rect2(page.position + Vector2(pad + (cw - tw2) * 0.5, pad), Vector2(tw2, th2)), false, mod)
	var gap := roundf(10.0 * s)
	var rh := roundf((ph - pad * 2.0 - th - 4.0 * 10.0 * s) / 4.0)
	for i in ALBUM_ROWS.size():
		var row := Rect2(page.position + Vector2(pad, pad + th + gap + float(i) * (rh + gap)), Vector2(cw, rh))
		draw_style_box(UiStage.box(ALBUM_ROWS[i], roundi(10.0 * s)), row)


# ── swatch ────────────────────────────────────────────────────────────────────
func _draw_swatch(r: Rect2) -> void:
	var w := r.size.x
	var h := r.size.y
	var stage := preview_size == SIZE_STAGE
	draw_rect(r, UiWardrobe.ALBUM_BG)
	var cols: Array = look.get("colors", ["#FFF8F0"])
	if cols.is_empty():
		cols = ["#FFF8F0"]
	var sw := 420.0 if stage else w - 48.0
	var shh := h - 90.0 if stage else h - 44.0
	var rect := Rect2(r.position + Vector2((w - sw) * 0.5, (h - shh) * 0.5), Vector2(sw, shh))
	var rad := 28 if stage else 16
	draw_style_box(UiStage.box(Color(str(cols[0])), rad, 3, UiWardrobe.INK), rect)
	if cols.size() > 1:
		var low := Rect2(rect.position + Vector2(3.0, shh * 0.62), Vector2(sw - 6.0, shh * 0.38 - 3.0))
		var sb := UiStage.box(Color(str(cols[1])), 0)
		sb.corner_radius_bottom_left = rad - 3
		sb.corner_radius_bottom_right = rad - 3
		draw_style_box(sb, low)


# ── veo (kartica "none") i okvir ──────────────────────────────────────────────
func _draw_veil(r: Rect2) -> void:
	draw_rect(r, UiWardrobe.LOCK_VEIL)


func _draw_frame() -> void:
	var rad := frame_radius
	if rad > 0.5:
		for corner in 4:
			draw_colored_polygon(_corner_mask(corner, rad), corner_bg)
	if frame_border > 0.0:
		var sb := UiStage.box(Color.TRANSPARENT, roundi(rad), roundi(frame_border), frame_color)
		sb.draw_center = false
		draw_style_box(sb, Rect2(Vector2.ZERO, size))


## Područje između ugla pravougaonika i luka radijusa `rad` (prekriva se bojom roditelja).
func _corner_mask(corner: int, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps := 10
	var c: Vector2
	var a0: float
	var tip: Vector2
	match corner:
		0:
			c = Vector2(rad, rad); a0 = PI; tip = Vector2.ZERO
		1:
			c = Vector2(size.x - rad, rad); a0 = PI * 1.5; tip = Vector2(size.x, 0.0)
		2:
			c = Vector2(size.x - rad, size.y - rad); a0 = 0.0; tip = size
		_:
			c = Vector2(rad, size.y - rad); a0 = PI * 0.5; tip = Vector2(0.0, size.y)
	pts.append(tip)
	for i in steps + 1:
		var a := a0 + (PI * 0.5) * float(i) / float(steps)
		pts.append(c + Vector2(cos(a), sin(a)) * (rad + 0.5))
	return pts

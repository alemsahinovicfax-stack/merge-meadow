class_name SeasonSheet
extends ShopSheet

## Shop › Seasons (U1, plan-ugradnje § 6.4; spec § 5): pop-up sezone. Raste iz pravougaonika
## kartice do cijele školjke Shopa kao prelaz Home kartica → polje (`season_stage._run_field_tween`):
## 0,56 s CUBIC IN-OUT (zatvaranje 0,44 s × koliko je otvoren), radijus → 0; Reduce motion × 0,55.
## Odstupanje (zapisano u izvještaju): zaglavlje huba (coini) ostaje vidljivo iznad, pa pop-up ne
## crta svoj coin čip; X je gore desno.
## Sadržaj:
##   · livada sezone (SeasonBackdropView u PUNOJ veličini, pripremljena unaprijed) + sjaj neba u boji
##     izabranog cvijeta + prstenovi pod njegovim mjestima — sve kroz `window_clip.gdshader`: prozor
##     raste, livada se ne crta ponovo (GL Compat ne reže, katalog #24);
##   · SeasonField u pregledu (`preview_tier`): 13 mjesta, cvijeće ulazi po formuli igre u T1, pa raste
##     T2 → T3 (tiho); Pip (UiPip + hod iz season_field_pip.gd) mahne kad se otvori, hoda gdje tapneš;
##   · ladica: 6 čipova cvijeća, bina (ui-art pozadina flower_bg tog cvijeta i tiera), T1/T2/T3,
##     sadržaj sezone i red kupovine (SeasonSheetBuy — ista stanja i tapovi kao kartica).
## Pravila FPS (fps-budzet § 9): gradi se unaprijed (stranica: prepare_step u komadima, pravilo 12),
## prvo crtanje ispod pokrivača huba (pravilo 14), lista ispod je sakrivena kad je otvoren (pravilo 5),
## petlje: ambijent + njihanje (≤ 2), ambijent ≤ 24 čestice.

signal flower_selected(type_id: String)
## Lista ispod je skrivena / vraćena (pravilo 5): stranica tad pauzira / pušta svoj ambijent (CPU čestice).
signal under_paused(paused: bool)

const CLIP_SHADER: Shader = preload("res://shaders/redesign/window_clip.gdshader")
const FIELD_PIP_SCRIPT := preload("res://scripts/ui/season_field_pip.gd")
const PALETTE_PATH := "res://data/seasons/flower_palette.json"
const FLOWER_BG_DIR := "res://assets/ui/redesign/seasons/flower_bg/"
const DEFAULT_PAL := ["#FFB88C", "#FFD56B", "#FFF0E0"]

## Niži telefon (< 800 mock px visine): zbijena ladica (spec § 5.6).
const COMPACT_VIEW_H := 2133.0
const CARD_RADIUS := 32.0
const FADE_IN_END := 0.25
const CHROME_IN := Vector2(0.6, 0.92)
const CHROME_LIFT := 16.0
const AMBIENT_CAP := 24
const TIER_STEP_SEC := 0.45
const SWAP_SEC := 0.22
const DETAIL_SEC := 0.2
const RING_SEC := 0.2
const STAGE_GROW_SEC := 0.42
const PIP_IN_SEC := 0.18
const BOUGHT_GREET_DELAY := 1.1
## Zadnji korak pripreme (prepare_step 0–13).
const PREP_LAST := 13
## N-53: koliko nepreuzetih tekstura take_orphans() pusti po pozivu (komad ≤ 2,5 ms, pravilo 12).
const ORPHAN_TAKE := 6

# --- vrh (mock × 2,6667) ---
const TOP_PAD := 27.0
const CLOSE_HIT := 128.0
const X_D := 107.0
const HEAD_TOP := 160.0
const TITLE_PX := 80.0
const TAG_PX := 37.0

# --- ladica ---
const DRAWER_RADIUS := 69
const DRAWER_EDGE := 6
const FIELD_OVERLAP := 69.0
const GRAB := Vector2(117.0, 13.0)
const DRAWER_FULL := {
	"pad_top": 21.0, "pad_x": 37.0, "pad_bottom": 37.0, "gap": 24.0,
	"chip": 128.0, "chip_img": 107.0, "stage": 309.0, "tier": 101.0, "tier_img": 80.0,
}
const DRAWER_COMPACT := {
	"pad_top": 16.0, "pad_x": 32.0, "pad_bottom": 27.0, "gap": 16.0,
	"chip": 117.0, "chip_img": 96.0, "stage": 224.0, "tier": 91.0, "tier_img": 72.0,
}
const CHIP_GAP := 24.0
const CHIP_MARK := 40.0
const STAGE_BORDER := 7
const STAGE_RADIUS := 37
const STAGE_SHADOW := 8.0
const STAGE_FLOWER := 0.76
const DETAIL_GAP := 32.0
const NAME_PX := 53.0
const RAR_PX := 35.0
const RAR_MARK := 37.0
const TIER_GAP := 11.0
const TIER_ARROW := 27.0
const CAP_PX := 35.0
const CONTENTS_PX := 35.0
const CONTENTS_ICON := 40.0
const CONTENTS_H := 46.0
const S_GROWS := "Grows in"
const S_TIERS := "3 tiers"

static var _palette: Dictionary = {}
## A/B (bench, MM_RS_HIDE=0): false = stari put (`under.visible`), true = skrivanje na RenderingServeru.
static var rs_hide := true

var season_id: String = ""
var def: SeasonDef
var card: SeasonShopCard
## Tok kupovine Shopa (oblačić „Need N more coins" se sklanja kad se pop-up zatvara).
var flow: ShopPurchaseFlow
var u: float = 0.0
var compact: bool = false
## Sezona čije je polje izgrađeno (pregled spreman prije tapa, § 8).
var prepared_id: String = ""

var field: SeasonField
var buy_row: SeasonSheetBuy
var _layer: Control
var _base: _Base
var _backdrop: SeasonBackdropView
var _glow: _Glow
var _rings: _Rings
var _top: _Top
var _close_x: _CloseBtn
var _drawer: _Drawer
var _stage: _Stage
var _chips: Array[_Chip] = []
var _tiers: Array[_TierBtn] = []
var _clip: ShaderMaterial
var _from: Rect2 = Rect2()
var _full: Rect2 = Rect2()
var _field_h: float = 0.0
var _drawer_h: float = 0.0
var _grow: Tween
var _seq: Tween
var _swap: Tween
var _pip_tween: Tween
var _bought_timer: SceneTreeTimer
var _sel: String = ""
var _prev_sel: String = ""
var _swap_k: float = 1.0
var _detail_k: float = 1.0
var _ring_k: float = 1.0
var _stage_tier: int = 3
var _field_tier: int = 3
var _bg_tex: Dictionary = {}
var _prep_i: int = 0
var _prep_id: String = ""
## N-53: pozadine bine koje je prekinuta priprema zatražila (koraci 7–9), a nije preuzela (11–13):
## putanja → true. take_orphans() ih preuzme čim thread završi i pusti ih (pravilo 7: teksture samo
## sezone u pregledu). Inače ResourceLoader drži PNG-ove svake sezone preko koje je lista prešla.
var _bg_orphans: Dictionary = {}
var _bloom_log: Array[int] = []


# ── slojevi ────────────────────────────────────────────────────────────────

## Podloga ispod livade (boja tla sezone) — prozor je pokazuje ispod polja dok ladica još ne pokriva.
class _Base:
	extends Control
	var sheet: SeasonSheet

	func _draw() -> void:
		if sheet.def == null:
			return
		draw_rect(Rect2(Vector2.ZERO, size), UiHomeField.meadow_ground(sheet.season_id))


## Sjaj neba u boji izabranog cvijeta (radijalni, kao `.ss-tint`: 120 % × 62 % u 50 % / 14 %).
class _Glow:
	extends Control
	var sheet: SeasonSheet

	func _draw() -> void:
		sheet._draw_glow(self)


class _Rings:
	extends Control
	var sheet: SeasonSheet

	func _draw() -> void:
		sheet._draw_rings(self)


class _Top:
	extends Control
	var sheet: SeasonSheet

	func _draw() -> void:
		sheet._draw_top(self)


class _Drawer:
	extends Control
	var sheet: SeasonSheet

	func _draw() -> void:
		sheet._draw_drawer(self)


class _Stage:
	extends Control
	var sheet: SeasonSheet

	func _draw() -> void:
		sheet._draw_stage(self)


## X (48 dp): `ui_back` na tap, pa zatvaranje (`field_close`).
class _CloseBtn:
	extends HubPressable

	func _init() -> void:
		tap_sfx = "ui_back"
		action_on_release = true

	func _apply_state() -> void:
		queue_redraw()

	func _draw() -> void:
		var down := 4.0 if is_pressing() else 0.0
		var r := SeasonSheet.X_D * 0.5
		var c := size * 0.5
		draw_circle(c + Vector2(0.0, 6.0), r, Color(0.102, 0.102, 0.078, 0.28))
		draw_circle(c + Vector2(0.0, down), r, UiShopV2.CREAM)
		draw_arc(c + Vector2(0.0, down), r - 2.5, 0.0, TAU, 40, UiShopV2.INK, 5.0, true)
		var a := r * 0.3
		var cc := c + Vector2(0.0, down)
		draw_line(cc + Vector2(-a, -a), cc + Vector2(a, a), UiShopV2.INK, 7.0, true)
		draw_line(cc + Vector2(a, -a), cc + Vector2(-a, a), UiShopV2.INK, 7.0, true)


## Čip cvijeta (48 dp): disk u boji rijetkosti + znak; izabran = debeli ink rub.
class _Chip:
	extends HubPressable
	var sheet: SeasonSheet
	var flower_id: String = ""
	var rarity: int = 1

	func _init() -> void:
		action_on_release = true

	func _apply_state() -> void:
		queue_redraw()

	func _draw() -> void:
		sheet._draw_chip(self)


## T1 / T2 / T3 pored bine (dodir ≥ 48 dp): `ui_tab`, bez `bloom_step`.
class _TierBtn:
	extends HubPressable
	var sheet: SeasonSheet
	var tier: int = 1

	func _init() -> void:
		tap_sfx = "ui_tab"
		action_on_release = true

	func _apply_state() -> void:
		queue_redraw()

	func _draw() -> void:
		sheet._draw_tier(self)


func _init() -> void:
	super()
	name = "SeasonSheet"
	with_close_button = false
	veil_color = Color(0.0, 0.0, 0.0, 0.0)
	_clip = ShaderMaterial.new()
	_clip.shader = CLIP_SHADER
	_layer = Control.new()
	_layer.name = "FieldLayer"
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_layer)
	_base = _Base.new()
	_base.sheet = self
	_base.name = "Base"
	_add_clipped(_base)
	_backdrop = SeasonBackdropView.new()
	_backdrop.name = "Meadow"
	_add_clipped(_backdrop)
	_glow = _Glow.new()
	_glow.sheet = self
	_glow.name = "Glow"
	_add_clipped(_glow)
	_rings = _Rings.new()
	_rings.sheet = self
	_rings.name = "Rings"
	_add_clipped(_rings)
	field = SeasonField.new()
	field.name = "SeasonField"
	field.preview_tier = 3
	var ground := Panel.new()
	ground.name = "MeadowGround"
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	field.add_child(ground)
	var pip: Control = FIELD_PIP_SCRIPT.new()
	pip.name = "MeadowPip"
	pip.visible = false
	pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(pip)
	_layer.add_child(field)
	field.preview_flower_tapped.connect(_on_field_flower)
	_top = _Top.new()
	_top.sheet = self
	_top.name = "Top"
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top)
	_close_x = _CloseBtn.new()
	_close_x.name = "SeasonSheetClose"
	_close_x.clicked.connect(close)
	_top.add_child(_close_x)
	_drawer = _Drawer.new()
	_drawer.sheet = self
	_drawer.name = "Drawer"
	_drawer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_drawer)
	_stage = _Stage.new()
	_stage.sheet = self
	_stage.name = "Stage"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drawer.add_child(_stage)
	for t in 3:
		var tb := _TierBtn.new()
		tb.sheet = self
		tb.tier = t + 1
		tb.name = "Tier%d" % (t + 1)
		tb.clicked.connect(_on_tier.bind(t + 1))
		_drawer.add_child(tb)
		_tiers.append(tb)
	buy_row = SeasonSheetBuy.new()
	_drawer.add_child(buy_row)


func _add_clipped(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.material = _clip
	_layer.add_child(c)


func _notification(what: int) -> void:
	# N-53: pop-up nestaje (Shop se gradi iznova): gotovi nepreuzeti zahtjevi se puste odmah; oni još
	# u threadu ostaju BackgroundLoad._drain-u na izlazu.
	if what == NOTIFICATION_PREDELETE:
		_orphan_requests(_prep_id)
		while not _bg_orphans.is_empty():
			var before := _bg_orphans.size()
			take_orphans()
			if _bg_orphans.size() == before:
				break


func _ready() -> void:
	super()
	panel.visible = false
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(UiMotion.RM_GROUP)
	_set_u(0.0)


# ── raspored ───────────────────────────────────────────────────────────────

func tokens() -> Dictionary:
	return DRAWER_COMPACT if compact else DRAWER_FULL


func drawer_height() -> float:
	var t := tokens()
	return float(t["pad_top"]) + GRAB.y + 3.0 + float(t["gap"]) + float(t["chip"]) + 8.0 + float(t["gap"]) \
		+ float(t["stage"]) + float(t["gap"]) + CONTENTS_H + float(t["gap"]) \
		+ UiCoinPrice.footprint(UiCoinPrice.L).y + float(t["pad_bottom"])


func field_rect() -> Rect2:
	return Rect2(0.0, 0.0, size.x, _field_h)


func _layout() -> void:
	if _layer == null or size.x < 8.0 or size.y < 8.0:
		return
	compact = get_viewport_rect().size.y < COMPACT_VIEW_H
	_full = Rect2(Vector2.ZERO, size)
	_drawer_h = drawer_height()
	_field_h = maxf(400.0, size.y - _drawer_h + FIELD_OVERLAP)
	_layer.position = Vector2.ZERO
	_layer.size = size
	_base.position = Vector2.ZERO
	_base.size = size
	for c in [_backdrop, _glow, _rings, field]:
		(c as Control).position = Vector2.ZERO
		(c as Control).size = Vector2(size.x, _field_h)
	_top.size = Vector2(size.x, HEAD_TOP + 64.0 + 13.0 + TITLE_PX * 1.05 + 8.0 + TAG_PX * 1.2)
	_close_x.size = Vector2(CLOSE_HIT, CLOSE_HIT)
	_close_x.position = Vector2(size.x - TOP_PAD - CLOSE_HIT, TOP_PAD)
	_drawer.size = Vector2(size.x, _drawer_h + float(DRAWER_RADIUS))
	_layout_drawer()
	_set_u(u)


func _layout_drawer() -> void:
	var t := tokens()
	var px := float(t["pad_x"])
	var y := float(t["pad_top"]) + GRAB.y + 3.0 + float(t["gap"])
	# Čipovi u redu, centrirani.
	var cd := float(t["chip"])
	var n := _chips.size()
	var row_w := float(n) * cd + float(maxi(0, n - 1)) * CHIP_GAP
	var x := (size.x - row_w) * 0.5
	for c in _chips:
		c.size = Vector2(cd, cd)
		c.position = Vector2(x, y + 4.0)
		x += cd + CHIP_GAP
	y += cd + 8.0 + float(t["gap"])
	var sd := float(t["stage"])
	_stage.position = Vector2(px, y)
	_stage.size = Vector2(sd, sd)
	# Tierovi: ispod imena i rijetkosti, desno od bine.
	var tx := px + sd + DETAIL_GAP
	var td := float(t["tier"])
	var ty := y + sd - td - 8.0
	for tb in _tiers:
		tb.size = Vector2(td, td)
		tb.position = Vector2(tx, ty)
		tx += td + TIER_GAP + TIER_ARROW + TIER_GAP
	y += sd + float(t["gap"]) + CONTENTS_H + float(t["gap"])
	buy_row.position = Vector2(px, y)
	buy_row.set_row_width(size.x - px * 2.0)


func is_compact() -> bool:
	return compact


# ── priprema (stranica: prepare_step, pravilo 12) ─────────────────────────────

## Priprema pregleda sezone u komadima (≤ ~2,5 ms, osim gradnje polja ~ jednog frejma): scena
## livade, crtanje u veličini polja, cvjetovi pregleda, teksture tierova i pozadine bine.
## true = spremno (tap na karticu onda samo pokaže).
## `blocking` (rezerva u frejmu tapa): ne čeka thread korakom, nego ga load_threaded_get sačeka.
func prepare_step(p_season_id: String, blocking: bool = false) -> bool:
	if p_season_id.is_empty() or size.x < 8.0:
		return true
	if p_season_id != _prep_id:
		_orphan_requests(_prep_id)
		_prep_id = p_season_id
		_prep_i = 0
		_adopt_requests(p_season_id)
	var d := SeasonCatalog.get_def(p_season_id)
	if d == null:
		return true
	take_orphans()
	match _prep_i:
		0:
			SeasonBackdrop.field_scene(p_season_id)
			_prep_i += 1
			return false
		1:
			if not SeasonBackdrop.prepare_step(SeasonBackdrop.field_scene(p_season_id), Vector2(size.x, _field_h)):
				return false
			_prep_i += 1
			return false
		2, 3, 4:
			FlowerAssets.prefetch(d.seed_type_ids, _prep_i - 1)
			_prep_i += 1
			return false
		5:
			_apply_season(d)
			_prep_i += 1
			return false
		6:
			_build_chips(d)
			_base.queue_redraw()
			_prep_i += 1
			return false
		7, 8, 9:
			# Pozadine bine (6 cvjetova × 3 tiera, samo ova sezona — pravilo 7) u threadu: dekodiranje
			# u glavnom threadu je bilo ~6 ms po slici. Zahtjevi 6 po koraku (~0,45 ms svaki).
			var paths := _bg_paths(d)
			var k := _prep_i - 7
			for j in 6:
				var idx := k * 6 + j
				if idx >= paths.size():
					break
				var path := paths[idx]
				if not ResourceLoader.has_cached(path) and ResourceLoader.exists(path) \
						and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
					BackgroundLoad.request(path)
			_prep_i += 1
			return false
		10:
			for path in _bg_paths(d):
				if not blocking and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					return false
			_prep_i += 1
			return false
		11, 12, 13:
			# Preuzimanje gotovih tekstura (bez dekodiranja): 6 po koraku.
			var k2 := _prep_i - 11
			for j in 6:
				var idx := k2 * 6 + j
				if idx < 18 and idx / 3 < d.roster.size():
					_flower_bg(str(d.roster[idx / 3].get("id", "")), idx % 3 + 1)
			_prep_i += 1
			return _prep_i > PREP_LAST
	return true


## N-53: nepreuzeti zahtjevi pozadina sezone `old_id` (priprema prelazi na drugu) idu u red.
func _orphan_requests(old_id: String) -> void:
	var d := SeasonCatalog.get_def(old_id) if not old_id.is_empty() else null
	if d == null:
		return
	for path in _bg_paths(d):
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_bg_orphans[path] = true


## Priprema se vraća sezoni čiji zahtjevi čekaju u redu: preuzmu ih njeni koraci 11–13 (bez novog
## zahtjeva i bez dekodiranja u glavnom threadu).
func _adopt_requests(new_id: String) -> void:
	if _bg_orphans.is_empty():
		return
	var d := SeasonCatalog.get_def(new_id)
	if d == null:
		return
	for path in _bg_paths(d):
		_bg_orphans.erase(path)


## Preuzme i pusti gotove nepreuzete zahtjeve, najviše ORPHAN_TAKE po pozivu (bez čekanja threada).
## true = red je prazan.
func take_orphans() -> bool:
	if _bg_orphans.is_empty():
		return true
	var n := 0
	for path: String in _bg_orphans.keys():
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if st != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(path)
		_bg_orphans.erase(path)
		n += 1
		if n >= ORPHAN_TAKE:
			break
	return _bg_orphans.is_empty()


func has_orphans() -> bool:
	return not _bg_orphans.is_empty()


func is_prepared(p_season_id: String) -> bool:
	return prepared_id == p_season_id and _prep_id == p_season_id and _prep_i > PREP_LAST


func _bg_paths(d: SeasonDef) -> Array[String]:
	var out: Array[String] = []
	for r in d.roster:
		for t in 3:
			out.append("%s%s/%s_t%d.png" % [FLOWER_BG_DIR, d.id, str(r.get("id", "")), t + 1])
	return out


func _apply_season(d: SeasonDef) -> void:
	if prepared_id != d.id:
		_bg_tex.clear()
	def = d
	season_id = d.id
	prepared_id = d.id
	_backdrop.scene = SeasonBackdrop.field_scene(d.id)
	field.preview_tier = _field_tier
	field.hold_pip()
	field.apply_season(d.id)
	var amb := field.get_ambient()
	if amb != null:
		amb.set_season(d.id if field.has_kit() else "", AMBIENT_CAP)


func _build_chips(d: SeasonDef) -> void:
	for c in _chips:
		c.queue_free()
	_chips.clear()
	for r in d.roster:
		var c := _Chip.new()
		c.sheet = self
		c.flower_id = str(r.get("id", ""))
		c.rarity = clampi(int(r.get("rarity", 1)), 1, 3)
		c.name = "Chip_%s" % c.flower_id
		c.clicked.connect(_on_chip.bind(c.flower_id))
		_drawer.add_child(c)
		_chips.append(c)
	_layout_drawer()


func _flower_bg(fid: String, tier: int) -> Texture2D:
	var key := "%s:%d" % [fid, tier]
	if _bg_tex.has(key):
		return _bg_tex[key]
	var path := "%s%s/%s_t%d.png" % [FLOWER_BG_DIR, season_id, fid, tier]
	var tex: Texture2D = null
	if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		tex = ResourceLoader.load_threaded_get(path) as Texture2D
	elif ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_bg_tex[key] = tex
	return tex


static func palette(fid: String) -> Array:
	if _palette.is_empty():
		var f := FileAccess.open(PALETTE_PATH, FileAccess.READ)
		if f != null:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_palette = (d as Dictionary).get("flowers", {})
	var p: Variant = _palette.get(fid)
	return p if p is Array and (p as Array).size() >= 3 else DEFAULT_PAL


# ── otvaranje / zatvaranje ─────────────────────────────────────────────────

## Otvori za karticu (raste iz njenog pravougaonika umjetnosti).
func open_for(p_card: SeasonShopCard, animated: bool = true) -> void:
	if p_card == null or p_card.def == null:
		return
	card = p_card
	_layout()
	if prepared_id != p_card.season_id or not is_prepared(p_card.season_id):
		# Rezerva (tap prije pripreme): sve odjednom u frejmu tapa.
		while not prepare_step(p_card.season_id, true):
			pass
	var inv := get_global_transform().affine_inverse()
	var g := p_card.art_global_rect()
	_from = Rect2(inv * g.position, inv.basis_xform(g.size))
	sync_from_card(false)
	open(animated)


func open(animated: bool = true) -> void:
	if def == null:
		return
	if _open and not _closing:
		return
	var reopen := _open and _closing
	_open = true
	_closing = false
	visible = true
	add_to_group(OPEN_GROUP)
	add_to_group(BLOCK_HUB_SWIPE_GROUP)
	_pause_scrollers()
	if not reopen:
		_reset_content()
	if animated:
		Sfx.play("field_open")
	_run(1.0, animated)


func close(animated: bool = true) -> void:
	if not _open or _closing:
		return
	_closing = true
	_show_under()
	closing.emit()
	_stop_sequences()
	field.hold_pip()
	_bubble_hide()
	if animated:
		Sfx.play("field_close")
	_run(0.0, animated)


func _run(target: float, animated: bool) -> void:
	if _grow != null and _grow.is_valid():
		_grow.kill()
	_grow = null
	if not animated or not is_inside_tree():
		_set_u(target)
		_on_run_done(target)
		return
	var base_sec := UiMotion.SEASON_POPUP_IN_SEC if target >= 1.0 else UiMotion.SEASON_POPUP_OUT_SEC
	var sec := UiMotion.dur(base_sec * maxf(0.2, absf(target - u)))
	_grow = create_tween()
	_grow.tween_method(_set_u, u, target, sec).set_trans(Tween.TRANS_LINEAR)
	_grow.finished.connect(_on_run_done.bind(target), CONNECT_ONE_SHOT)


func _on_run_done(target: float) -> void:
	_grow = null
	if target >= 1.0:
		if not _open or _closing:
			return
		_hide_under()
		_pip_enter()
		_start_open_sequence()
		opened.emit()
	else:
		_finish_close()


## Pravilo 5 bez cijene pri zatvaranju (katalog #339): lista ispod se skriva na RenderingServeru, a ne
## `visible = false`. Godot pri `visible = true` ponovo zove `_draw` cijelog podstabla (8 kartica, okviri,
## umjetnost), i to u frejmu tapa „zatvori" (pravilo 6). Ovako lista zadrži komande crtanja i vrati se bez
## crtanja; GPU je i dalje ne crta dok je pop-up otvoren. Ulaz ne stiže do nje: veo pop-upa pokriva školjku.
func _hide_under() -> void:
	if not rs_hide:
		super()
		if _under_hidden:
			under_paused.emit(true)
		return
	if under == null or not is_instance_valid(under) or _under_hidden or not under.visible:
		return
	RenderingServer.canvas_item_set_visible(under.get_canvas_item(), false)
	_under_hidden = true
	under_paused.emit(true)


func _show_under() -> void:
	if not _under_hidden:
		return
	if not rs_hide:
		super()
		under_paused.emit(false)
		return
	_under_hidden = false
	if under != null and is_instance_valid(under):
		RenderingServer.canvas_item_set_visible(under.get_canvas_item(), under.visible)
	under_paused.emit(false)


func _finish_close() -> void:
	if _grow != null and _grow.is_valid():
		_grow.kill()
	_grow = null
	_stop_sequences()
	_open = false
	_closing = false
	visible = false
	field.hold_pip()
	_set_u(0.0)
	if is_in_group(OPEN_GROUP):
		remove_from_group(OPEN_GROUP)
	if is_in_group(BLOCK_HUB_SWIPE_GROUP):
		remove_from_group(BLOCK_HUB_SWIPE_GROUP)
	_resume_scrollers()
	_show_under()
	closed.emit()


func _on_veil_input(_event: InputEvent) -> void:
	# Pop-up pokriva cijelu školjku: tap van sadržaja (npr. tokom rasta) ne zatvara.
	pass


## Prvo crtanje ispod pokrivača huba (stranica: prewarm_step, pravilo 14): pop-up otvoren do kraja,
## bez zvuka, Pipa i niza tierova; `on = false` ga vrati u zatvoreno stanje.
func show_for_cover(on: bool) -> void:
	if _open:
		return
	if on and def != null:
		_layout()
		_reset_content()
		visible = true
		_set_u(1.0)
	else:
		field.hold_pip()
		_set_u(0.0)
		visible = false


func is_fully_open() -> bool:
	return _open and not _closing and u >= 1.0


func open_progress() -> float:
	return u


func _reset_content() -> void:
	_stop_sequences()
	_bloom_log.clear()
	var epic := ""
	for r in def.roster:
		if int(r.get("rarity", 1)) >= 3:
			epic = str(r.get("id", ""))
	if epic.is_empty() and not def.roster.is_empty():
		epic = str(def.roster[0].get("id", ""))
	_sel = epic
	_prev_sel = epic
	_swap_k = 1.0
	_detail_k = 1.0
	_ring_k = 1.0
	var calm := not UiMotion.fx()
	_stage_tier = 3 if calm else 1
	_field_tier = 3 if calm else 1
	field.set_preview_tier(_field_tier, false)
	_redraw_all()


func _set_u(v: float) -> void:
	u = clampf(v, 0.0, 1.0)
	var e := UiHomeV3.ease_t(u)
	var from := _from if _from.size.x >= 8.0 else Rect2(_full.position + Vector2(0.0, _full.size.y * 0.3), Vector2(_full.size.x, _full.size.y * 0.3))
	var w := Rect2(from.position.lerp(_full.position, e), from.size.lerp(_full.size, e))
	_clip.set_shader_parameter("win", Vector4(w.position.x, w.position.y, w.size.x, w.size.y))
	_clip.set_shader_parameter("radius", lerpf(CARD_RADIUS, 0.0, e))
	_clip.set_shader_parameter("fade", UiHomeV3.ease_out(clampf(u / FADE_IN_END, 0.0, 1.0)))
	var chrome := UiHomeV3.ease_out(UiHomeV3.win(u, CHROME_IN.x, CHROME_IN.y))
	_top.modulate.a = chrome
	_top.position.y = CHROME_LIFT * (1.0 - chrome)
	_top.visible = chrome > 0.0
	_drawer.modulate.a = chrome
	_drawer.position.y = size.y - _drawer_h + CHROME_LIFT * (1.0 - chrome)
	_drawer.visible = chrome > 0.0
	if field != null and field.is_inside_tree():
		field.apply_reveal(u)
		_gate_flowers(w)


## Cvijet se vidi tek kad je cijeli u prozoru (GL Compat ne reže; prozor raste odozgo / odozdo).
func _gate_flowers(w: Rect2) -> void:
	if u >= 1.0:
		return
	var fade := UiHomeV3.ease_out(clampf(u / FADE_IN_END, 0.0, 1.0))
	for c in field.get_children():
		if not c.has_meta("spot_index"):
			continue
		var fl := c as Control
		var r := fl.get_rect()
		var inside := w.grow(-2.0).encloses(r)
		if not inside:
			fl.modulate.a = 0.0
		else:
			fl.modulate.a *= fade


func _pip_enter() -> void:
	field.release_pip()
	var pip := field.meadow_pip
	if pip != null and UiMotion.fx():
		pip.modulate.a = 0.0
		if _pip_tween != null and _pip_tween.is_valid():
			_pip_tween.kill()
		_pip_tween = create_tween()
		_pip_tween.tween_property(pip, "modulate:a", 1.0, PIP_IN_SEC)
	elif pip != null:
		pip.modulate.a = 1.0
	field.play_pip_moment("greet")


## Polje T1 → T2 → T3 (tiho, rast), bina isto s `bloom_step` (T2 korak 1, T3 korak 2). RM: odmah T3.
func _start_open_sequence() -> void:
	if not UiMotion.fx():
		_set_stage_tier(3, false)
		field.set_preview_tier(3, false)
		_field_tier = 3
		return
	_run_tier_sequence(true)


func _run_tier_sequence(with_field: bool) -> void:
	if _seq != null and _seq.is_valid():
		_seq.kill()
	_set_stage_tier(1, false)
	if not UiMotion.fx():
		_set_stage_tier(3, false)
		return
	_seq = create_tween()
	for t in [2, 3]:
		_seq.tween_interval(TIER_STEP_SEC)
		_seq.tween_callback(_tier_step.bind(t, with_field))


func _tier_step(t: int, with_field: bool) -> void:
	_set_stage_tier(t, true)
	if Sfx.bloom_step(t, false):
		_bloom_log.append(t)
	if with_field:
		_field_tier = t
		field.set_preview_tier(t, true)


func _stop_sequences() -> void:
	for tw in [_seq, _swap]:
		if tw != null and (tw as Tween).is_valid():
			(tw as Tween).kill()
	_seq = null
	_swap = null


## Testovi: tierovi kojima je pušten `bloom_step` (od otvaranja).
func bloom_log() -> Array[int]:
	return _bloom_log.duplicate()


func stage_tier() -> int:
	return _stage_tier


func field_tier() -> int:
	return _field_tier


func selected_flower() -> String:
	return _sel


## Kupljeno / otključano dok je pop-up otvoren: Pip skoči (`binky`), pa mahne (S3 A), bez praska.
func on_owned() -> void:
	if not is_fully_open():
		return
	field.play_pip_moment("binky")
	_bought_timer = get_tree().create_timer(BOUGHT_GREET_DELAY)
	var t := _bought_timer
	t.timeout.connect(func() -> void:
		if t == _bought_timer and is_fully_open():
			field.play_pip_moment("greet")
	)


func on_reduce_motion_changed() -> void:
	if not UiMotion.fx() and _open:
		_stop_sequences()
		_set_stage_tier(3, false)
		_field_tier = 3
		field.set_preview_tier(3, false)
		_swap_k = 1.0
		_detail_k = 1.0
		_ring_k = 1.0
		_redraw_all()


# ── stanje iz kartice ──────────────────────────────────────────────────────

## Stranica zove poslije svakog refresh-a (stanje kartice = stanje pop-upa).
func sync_from_card(pop: bool = true) -> void:
	if card == null:
		return
	buy_row.sync_from(card, pop)
	_top.queue_redraw()


func get_state() -> String:
	return buy_row.get_state()


func kind_chip() -> Array:
	if def == null:
		return ["", ""]
	var st := card.get_card_state() if card != null else ""
	match st:
		UiSeasonShop.SOON:
			return ["soon", UiSeasonShop.S_SOON_KIND]
		UiSeasonShop.ACTIVE:
			return ["playing", UiSeasonShop.S_PLAYING]
		UiSeasonShop.OWNED:
			return ["yours", UiSeasonShop.S_YOURS]
	return ["premium", UiSeasonShop.S_PREMIUM] if def.is_paid() else ["", UiSeasonShop.S_FREE_KIND]


func _bubble_hide() -> void:
	if flow != null and flow.need_bubble != null:
		flow.need_bubble.hide_now()


# ── izbor cvijeta i tierovi ────────────────────────────────────────────────

func _on_chip(fid: String) -> void:
	select_flower(fid, true)
	# Pip hopka do najbližeg takvog cvijeta; cvijet klimne.
	var best: Control = null
	var best_d := INF
	var feet := field.pip_feet()
	for f in field.preview_flowers_of(fid):
		var dd := field._spot_base(f).distance_to(feet)
		if dd < best_d:
			best_d = dd
			best = f
	if best != null:
		(best as SeasonFieldFlower).play_nudge()
		field._pip_visit(best as SeasonFieldFlower)


func _on_field_flower(fid: String) -> void:
	select_flower(fid, true)


## Izbor cvijeta: pozadina (sjaj, ladica, bina) se pretopi 0,22 s CUBIC IN-OUT, detalj uđe 0,2 s,
## prsten pod mjestima 0,2 s; bina ponovo T1 → T3. Reduce motion: samo boja, odmah T3.
func select_flower(fid: String, animated: bool = true) -> void:
	if fid.is_empty() or def == null:
		return
	if fid == _sel:
		_run_tier_sequence(false)
		return
	_prev_sel = _sel
	_sel = fid
	flower_selected.emit(fid)
	if _swap != null and _swap.is_valid():
		_swap.kill()
	var fx := animated and UiMotion.fx() and is_inside_tree()
	if not fx:
		_swap_k = 1.0
		_detail_k = 1.0
		_ring_k = 1.0
		_set_stage_tier(3, false)
		_redraw_all()
		return
	_swap_k = 0.0
	_detail_k = 0.0
	_ring_k = 0.0
	_swap = create_tween().set_parallel(true)
	_swap.tween_method(_set_swap, 0.0, 1.0, SWAP_SEC).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_swap.tween_method(_set_detail, 0.0, 1.0, DETAIL_SEC).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_run_tier_sequence(false)
	_redraw_all()


func _set_swap(k: float) -> void:
	_swap_k = k
	_glow.queue_redraw()
	_drawer.queue_redraw()
	_stage.queue_redraw()


func _set_detail(k: float) -> void:
	_detail_k = k
	_ring_k = k
	_drawer.queue_redraw()
	_rings.queue_redraw()


func _on_tier(t: int) -> void:
	if _seq != null and _seq.is_valid():
		_seq.kill()
	_set_stage_tier(t, false)


func _set_stage_tier(t: int, grow: bool) -> void:
	_stage_tier = clampi(t, 1, 3)
	_stage.set_meta(&"grow_k", 0.0 if grow and UiMotion.fx() else 1.0)
	if grow and UiMotion.fx() and is_inside_tree():
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void:
			_stage.set_meta(&"grow_k", k)
			_stage.queue_redraw()
		, 0.0, 1.0, STAGE_GROW_SEC).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for tb in _tiers:
		tb.queue_redraw()
	_stage.queue_redraw()
	_drawer.queue_redraw()


func _redraw_all() -> void:
	for c in [_base, _glow, _rings, _top, _drawer, _stage]:
		(c as CanvasItem).queue_redraw()
	for c in _chips:
		c.queue_redraw()
	for tb in _tiers:
		tb.queue_redraw()


func _mix_pal(i: int) -> Color:
	var a := Color(str(palette(_prev_sel)[i]))
	var b := Color(str(palette(_sel)[i]))
	return a.lerp(b, UiHomeV3.ease_t(_swap_k))


func _dark() -> bool:
	return UiSeasons.is_dark(season_id)


# ── crtanje ────────────────────────────────────────────────────────────────

func _draw_glow(ci: Control) -> void:
	if def == null:
		return
	var main := _mix_pal(0)
	var dark := _dark()
	var c0 := Color(main, 0.5 if dark else 0.42)
	var c1 := Color(main, 0.2 if dark else 0.16)
	var c2 := Color(main, 0.0)
	var sz := ci.size
	var center := Vector2(sz.x * 0.5, sz.y * 0.14)
	var rad := Vector2(sz.x * 1.2, sz.y * 0.62)
	var n := 40
	var pts := PackedVector2Array([center])
	var cols := PackedColorArray([c0])
	for ring in [[0.42, c1], [0.74, c2]]:
		for i in n:
			var a := TAU * float(i) / float(n)
			pts.append(center + Vector2(cos(a) * rad.x, sin(a) * rad.y) * float(ring[0]))
			cols.append(ring[1])
	var idx := PackedInt32Array()
	for i in n:
		idx.append_array([0, 1 + i, 1 + (i + 1) % n])
	for i in n:
		var a0 := 1 + i
		var a1 := 1 + (i + 1) % n
		var b0 := 1 + n + i
		var b1 := 1 + n + (i + 1) % n
		idx.append_array([a0, b0, b1, a0, b1, a1])
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, cols)


func _draw_rings(ci: Control) -> void:
	if def == null or _sel.is_empty() or _ring_k <= 0.0:
		return
	var main := Color(str(palette(_sel)[0]))
	var a := 0.85 * UiHomeV3.ease_out(_ring_k)
	for f in field.preview_flowers_of(_sel):
		if f.modulate.a <= 0.01:
			continue
		var base := field._spot_base(f)
		var side := maxf(f.size.x, f.size.y) * f.scale.x
		var r := Vector2(side * 0.46, side * 0.15)
		var c := base + Vector2(0.0, -side * 0.02)
		var pts := PackedVector2Array()
		for i in 32:
			var t := TAU * float(i) / 32.0
			pts.append(c + Vector2(cos(t) * r.x, sin(t) * r.y))
		ci.draw_colored_polygon(pts, Color(main, 0.28 * a))
		pts.append(pts[0])
		ci.draw_polyline(pts, Color(UiShopV2.CREAM, a), 5.0, true)


func _draw_top(ci: Control) -> void:
	if def == null:
		return
	var dark := _dark()
	var ink := UiSeasonShop.INK_DARK_CARD if dark else UiSeasonShop.INK_LIGHT_CARD
	var glow := UiSeasonShop.GLOW_DARK if dark else UiSeasonShop.GLOW_LIGHT
	var kc := kind_chip()
	var y := HEAD_TOP
	var cw := UiSeasonShop.chip_w(str(kc[0]), str(kc[1]))
	UiSeasonShop.draw_chip(ci, str(kc[0]), str(kc[1]), (ci.size.x + cw) * 0.5, y)
	y += UiSeasonShop.CHIP_H + 13.0
	var max_w := ci.size.x - 2.0 * (TOP_PAD + CLOSE_HIT)
	var tw := minf(UiHomeV3.text_w(900, TITLE_PX, def.display_name), max_w)
	UiSeasonShop.draw_glow_text(ci, 900, TITLE_PX, def.display_name, Vector2((ci.size.x - tw) * 0.5, y), ink, glow, max_w)
	y += TITLE_PX * 1.05 + 8.0
	if not def.tagline.is_empty():
		var gw := minf(UiHomeV3.text_w(800, TAG_PX, def.tagline), ci.size.x - 2.0 * TOP_PAD)
		UiSeasonShop.draw_glow_text(ci, 800, TAG_PX, def.tagline, Vector2((ci.size.x - gw) * 0.5, y), Color(ink, 0.92), glow, ci.size.x - 2.0 * TOP_PAD)


func _draw_drawer(ci: Control) -> void:
	if def == null:
		return
	var t := tokens()
	var soft := _mix_pal(2)
	var fill := UiShopV2.PAGE.lerp(soft, 0.55)
	var r := Rect2(Vector2.ZERO, ci.size)
	ci.draw_style_box(UiShopV2.box(Color(0.102, 0.102, 0.078, 0.18), DRAWER_RADIUS), Rect2(r.position + Vector2(0.0, -8.0), r.size))
	var box := UiShopV2.box(fill, DRAWER_RADIUS, DRAWER_EDGE)
	box.corner_radius_bottom_left = 0
	box.corner_radius_bottom_right = 0
	box.border_width_bottom = 0
	box.border_width_left = 0
	box.border_width_right = 0
	ci.draw_style_box(box, r)
	var g := Rect2(Vector2((ci.size.x - GRAB.x) * 0.5, float(t["pad_top"])), GRAB)
	ci.draw_style_box(UiShopV2.box(Color(UiShopV2.INK, 0.22), int(GRAB.y * 0.5)), g)
	# Detalj: ime, rijetkost, „Grows in 3 tiers" (strelice između tierova).
	var sd := float(t["stage"])
	var x0 := float(t["pad_x"]) + sd + DETAIL_GAP
	var y0 := _stage.position.y
	var a := UiHomeV3.ease_out(_detail_k)
	var rar := _sel_rarity()
	UiHomeV3.draw_text(ci, 900, NAME_PX, GameState.get_seed_display_name(_sel), Vector2(x0, y0 + 6.0 + 10.0 * (1.0 - a)), Color(UiShopV2.INK, a))
	var ry := y0 + 6.0 + NAME_PX * 1.15
	UiPalette.draw_rarity_mark(ci, Vector2(x0 + RAR_MARK * 0.5, ry + RAR_PX * 0.5), rar, RAR_MARK)
	UiHomeV3.draw_text(ci, 900, RAR_PX, UiPalette.rarity_name(rar).to_upper(), Vector2(x0 + RAR_MARK + 13.0, ry), Color(UiPalette.rarity_deep_color(rar), a))
	for i in 2:
		var tb := _tiers[i]
		var cx := tb.position.x + tb.size.x + TIER_GAP + TIER_ARROW * 0.5
		var cy := tb.position.y + tb.size.y * 0.5
		var s := TIER_ARROW * 0.32
		ci.draw_polyline(PackedVector2Array([Vector2(cx - s * 0.6, cy - s), Vector2(cx + s * 0.4, cy), Vector2(cx - s * 0.6, cy + s)]), Color(UiShopV2.INK, 0.6), 6.0, true)
	var last := _tiers[2]
	var capx := last.position.x + last.size.x + 16.0
	if capx + UiHomeV3.text_w(800, CAP_PX, S_GROWS) < ci.size.x - float(t["pad_x"]):
		var cy2 := last.position.y + last.size.y * 0.5
		UiHomeV3.draw_text(ci, 800, CAP_PX, S_GROWS, Vector2(capx, cy2 - CAP_PX * 1.1), UiShopV2.INK_SUB)
		UiHomeV3.draw_text(ci, 800, CAP_PX, S_TIERS, Vector2(capx, cy2 + 2.0), UiShopV2.INK_SUB)
	# Sadržaj sezone (jedan red, centriran).
	var cy3 := _stage.position.y + sd + float(t["gap"]) + CONTENTS_H * 0.5
	_draw_contents(ci, cy3)


func _contents_items() -> Array:
	if def == null:
		return []
	if def.is_free():
		var items := [["icon_flower", "6 new flowers"], ["tab_home", "Home meadow"]]
		var prev := SeasonCatalog.get_def(SeasonCatalog.previous_free_id(def))
		if prev != null:
			items.append(["icon_lock_ink", "After %s" % prev.display_name])
		return items
	return [["icon_flower", "6 flowers"], ["tab_home", "Home meadow"], ["tab_arena", "Run path"], ["pip", "Pip moments"]]


## Tekst reda sadržaja (testovi).
func contents_text() -> String:
	var parts: PackedStringArray = []
	for it in _contents_items():
		parts.append(str(it[1]))
	return " · ".join(parts)


func _draw_contents(ci: Control, cy: float) -> void:
	var items := _contents_items()
	var gap := 34.0
	var total := 0.0
	for it in items:
		total += CONTENTS_ICON + 8.0 + UiHomeV3.text_w(800, CONTENTS_PX, str(it[1]))
	total += gap * float(maxi(0, items.size() - 1))
	var x := (ci.size.x - total) * 0.5
	for it in items:
		var icon: Texture2D = UiPip.hud_texture(UiPip.equipped_skin_key()) if str(it[0]) == "pip" else UiAssets.get_chrome_icon(str(it[0]))
		if icon != null:
			ci.draw_texture_rect(icon, Rect2(Vector2(x, cy - CONTENTS_ICON * 0.5), Vector2.ONE * CONTENTS_ICON), false)
		x += CONTENTS_ICON + 8.0
		UiHomeV3.draw_text(ci, 800, CONTENTS_PX, str(it[1]), Vector2(x, cy - CONTENTS_PX * 0.5), UiShopV2.INK_SUB)
		x += UiHomeV3.text_w(800, CONTENTS_PX, str(it[1])) + gap


func _sel_rarity() -> int:
	if def == null:
		return 1
	for r in def.roster:
		if str(r.get("id", "")) == _sel:
			return clampi(int(r.get("rarity", 1)), 1, 3)
	return 1


func _draw_stage(ci: Control) -> void:
	if def == null or _sel.is_empty():
		return
	var r := Rect2(Vector2.ZERO, ci.size)
	ci.draw_style_box(UiShopV2.box(Color(0.176, 0.204, 0.212, 0.28), STAGE_RADIUS), Rect2(Vector2(0.0, STAGE_SHADOW), r.size))
	var soft := _mix_pal(2)
	ci.draw_style_box(UiShopV2.box(soft, STAGE_RADIUS), r)
	var bg := _flower_bg(_sel, _stage_tier)
	var inner := r.grow(-float(STAGE_BORDER))
	if bg != null:
		ci.draw_texture_rect(bg, inner, false, Color(1.0, 1.0, 1.0, UiHomeV3.ease_t(_swap_k)))
		if _swap_k < 1.0 and not _prev_sel.is_empty():
			var pb := _flower_bg(_prev_sel, _stage_tier)
			if pb != null:
				ci.draw_texture_rect(pb, inner, false, Color(1.0, 1.0, 1.0, 1.0 - UiHomeV3.ease_t(_swap_k)))
	# Uglovi bine (tekstura je kvadrat; GL Compat ne reže) — maska u boji ladice, pa rub.
	SeasonBackdrop.draw_corner_masks(ci, inner, float(STAGE_RADIUS - STAGE_BORDER), UiShopV2.PAGE.lerp(soft, 0.55))
	# Postolje + cvijet (76 % bine), raste 0,42 s BACK.
	var tex := FlowerAssets.get_texture(_sel, _stage_tier)
	var shade := Rect2(Vector2(r.size.x * 0.22, r.size.y * 0.83 - 2.0), Vector2(r.size.x * 0.56, r.size.y * 0.17))
	ci.draw_style_box(UiShopV2.box(Color(0.0, 0.0, 0.039, 0.32) if _dark() else Color(0.102, 0.102, 0.078, 0.13), int(shade.size.y * 0.5)), shade)
	if tex != null:
		var src := CampPlantDraw._crop_rect(tex)
		var k := float(_stage.get_meta(&"grow_k", 1.0))
		var side := r.size.x * STAGE_FLOWER * lerpf(0.6, 1.0, k)
		var sc := side / maxf(1.0, maxf(src.size.x, src.size.y))
		var d := src.size * sc
		var base := Vector2(r.size.x * 0.5, r.size.y * 0.9)
		ci.draw_texture_rect_region(tex, Rect2(base - Vector2(d.x * 0.5, d.y), d), src)
	var edge := UiShopV2.box(Color.TRANSPARENT, STAGE_RADIUS, STAGE_BORDER)
	edge.draw_center = false
	ci.draw_style_box(edge, r)


func _draw_chip(c: _Chip) -> void:
	var sel := c.flower_id == _sel
	var d := c.size.x
	var down := 3.0 if c.is_pressing() else 0.0
	var ctr := Vector2(d * 0.5, d * 0.5 + down)
	var rad := d * 0.5
	c.draw_circle(Vector2(d * 0.5, d * 0.5 + 8.0), rad, Color(0.102, 0.102, 0.078, 0.18))
	c.draw_circle(ctr, rad, UiPalette.rarity_bg_color(c.rarity))
	var tex := FlowerAssets.get_texture(c.flower_id, 3)
	if tex != null:
		var src := CampPlantDraw._crop_rect(tex)
		var img := float(tokens()["chip_img"]) * 0.86
		var k := img / maxf(1.0, maxf(src.size.x, src.size.y))
		var sz := src.size * k
		c.draw_texture_rect_region(tex, Rect2(ctr - sz * 0.5, sz), src)
	if sel:
		c.draw_arc(ctr, rad - 4.0, 0.0, TAU, 48, UiShopV2.INK, 8.0, true)
	else:
		c.draw_arc(ctr, rad - 2.5, 0.0, TAU, 48, UiPalette.rarity_edge_color(c.rarity), 5.0, true)
	UiPalette.draw_rarity_mark(c, Vector2(CHIP_MARK * 0.42, CHIP_MARK * 0.42 + down), c.rarity, CHIP_MARK)


func _draw_tier(tb: _TierBtn) -> void:
	var on := tb.tier == _stage_tier
	var lift := -5.0 if on else 0.0
	var down := 3.0 if tb.is_pressing() else 0.0
	var r := Rect2(Vector2(0.0, lift + down), tb.size)
	if on:
		tb.draw_style_box(UiShopV2.box(Color(0.176, 0.204, 0.212, 0.3), 27), Rect2(r.position + Vector2(0.0, 5.0), r.size))
	tb.draw_style_box(UiShopV2.box(UiPalette.TIER_FRAME_BG, 27, 8 if on else 5, UiShopV2.INK if on else UiPalette.TIER_FRAME_EDGE), r)
	var tex := FlowerAssets.get_texture(_sel, tb.tier)
	if tex != null:
		var src := CampPlantDraw._crop_rect(tex)
		var img := float(tokens()["tier_img"])
		var k := img / maxf(1.0, maxf(src.size.x, src.size.y))
		var sz := src.size * k
		tb.draw_texture_rect_region(tex, Rect2(r.get_center() - sz * 0.5, sz), src)
	var label := "T%d" % tb.tier
	var lw := UiHomeV3.text_w(900, 29.0, label) + 16.0
	var lr := Rect2(Vector2(r.end.x - lw + 10.0, r.end.y - 22.0), Vector2(lw, 37.0))
	tb.draw_style_box(UiShopV2.box(UiShopV2.INK, 16), lr)
	UiHomeV3.draw_text(tb, 900, 29.0, label, lr.position + Vector2(8.0, 4.0), UiShopV2.CREAM)


# ── za testove ─────────────────────────────────────────────────────────────

func chip_count() -> int:
	return _chips.size()


func get_chip(fid: String) -> Control:
	for c in _chips:
		if c.flower_id == fid:
			return c
	return null


func get_tier_button(t: int) -> Control:
	return _tiers[clampi(t, 1, 3) - 1]


func get_close_button() -> Control:
	return _close_x


func window_rect() -> Rect2:
	var v: Vector4 = _clip.get_shader_parameter("win")
	return Rect2(v.x, v.y, v.z, v.w)


func drawer_rect() -> Rect2:
	return Rect2(_drawer.position, Vector2(_drawer.size.x, _drawer_h))

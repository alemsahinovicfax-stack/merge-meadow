class_name SeasonCardArt
extends Control

## Shop › Seasons (U1, plan-ugradnje § 6.4): umjetnost kartice sezone u rectu UNUTAR ruba kartice.
## Slojevi (spec § 3, ui-art 1080 × 720, „xMidYMax slice": dno umjetnosti = dno kartice, vrh se
## reže na nižim karticama):
##   back (U5 common/season_scene: nebo + daleko + sredina + blizu, bez dijelova koji se miču)
##   → dijelovi koji se miču (PartMotion: jedna mreža, jedan draw, CPU 0; atlas iz pack_season_parts.py)
##   → front (rub, isječen) → 6 pravih T3 cvjetova (Sprite2D + sway shader) → ambijent (jedan
##   SeasonAmbient, samo na kartici u fokusu; stranica ga premješta) → veo (lanac / uskoro, tamni vrh)
##   → maska uglova + rub.
## Samo kartica u fokusu se miče (`set_focus`); ostale stoje kao slika (pravilo 1, vizuelni-jezik § 9).
## GL Compat ne reže (katalog #24): ništa ne izlazi iz recta. Dio koji bi pokretom izašao iz kadra
## (oblak uz ivicu, traka dima, meteor pri vrhu niske kartice) ostaje miran (kao pod Reduce motion), a
## dio koji vrh kartice siječe se isiječe (region atlasa), pa ni on ne viri.

const MOTIONS_PATH := "res://data/seasons/season_card_motions.json"
const BAKE_PATH := "res://assets/ui/redesign/common/_bake.json"
const SCENE_DIR := "res://assets/ui/redesign/common/season_scene/"
## Kadar scene: SVG ui-arta [2, 0, 1076, 720] pečen na 1016 × 680 px.
const SCENE_PX := Vector2(1016.0, 680.0)
const SCENE_SCALE := 0.94444
const CROP_X := 2.0
const ART_W := 1076.0
const ART_H := 720.0
## Najveći pomak po vrsti (jedinice arta): [lijevo, desno, gore, dole] — iz part_motion.gdshader.
const REACH := {
	"cloud": [26.0, 26.0, 0.0, 0.0],
	"foam": [14.0, 14.0, 4.0, 4.0],
	"ripples": [22.0, 22.0, 0.0, 0.0],
	"pond": [6.0, 6.0, 0.0, 0.0],
	"smoke": [40.0, 40.0, 0.0, 0.0],
	"meteor": [70.0, 230.0, 40.0, 130.0],
	"breathe": [0.0, 0.0, 0.0, 0.0],
	"moon": [0.0, 0.0, 0.0, 0.0],
}
## Kad dio mora stajati (izašao bi iz kadra): disanje alfe umjesto pomaka gdje vrsta ima alfu,
## inače mirno (alfa 1). [a, b, period s, faza].
const FROZEN := {
	"ripples": [0.7, 0.3, 3.5, 0.0],
	"smoke": [0.7, 0.3, 9.0, 0.0],
	"pond": [0.55, 0.45, 4.0, 0.0],
}
const STATIC_BREATHE := [1.0, 0.0, 1.0, 0.0]

## Red cvijeća (spec § 3): Common, Common, Rare, Epic (× 1,24), Rare, Common.
const FLOWER_XS: Array[float] = [0.19, 0.31, 0.43, 0.565, 0.695, 0.815]
const FLOWER_ORDER: Array = [[1, 0], [1, 1], [2, 0], [3, 0], [2, 1], [1, 2]]
## Cvijet: 44 mock px (32 na kartici nižoj od 190 mock) × 2,6667.
const FLOWER_BIG := 117.0
const FLOWER_SMALL := 85.0
const FLOWER_EPIC := 1.24
const TALL_CARD := 507.0
## Dno cvijeća: 10 + 48 + 7 mock px iznad dna kartice (red dugmeta ispod).
const FLOWER_BASE_UP := 173.0
## Sjena cvijeta: pilula 76 % širine, 21 px, od (size − 13).
const FLOWER_SHADOW_H := 21.0
const SHADOW_DARK := Color(0.0, 0.0, 0.0, 0.42)
const SHADOW_LIGHT := Color(0.176, 0.204, 0.212, 0.20)
## Tamne sezone: tamni vrh (čitljivo ime), krem tekst.
const DARK := ["lantern_meadow", "moonlit_warren", "starfall_glade", "ember_fen"]
const VEIL_TOP := Color(0.078, 0.055, 0.118, 0.42)
const VEIL_TOP_K := 0.34
const DIM_CHAIN := Color(0.165, 0.133, 0.2, 0.30)
const DIM_SOON := Color(0.165, 0.133, 0.2, 0.18)
const SILHOUETTE := Color(0.0, 0.0, 0.0, 0.28)

static var _motions: Dictionary = {}
static var _bake: Dictionary = {}

var season_id: String = ""
## Boja stranice iza uglova (maska), radius i rub kartice.
var page_color: Color = UiShopV2.PAGE
var radius: float = float(UiShopV2.RADIUS_CARD)
var border: float = float(UiShopV2.BORDER)
## "" · "chain" (lanac besplatnih) · "soon" (Coming soon: siluete)
var dim: String = "":
	set(v):
		if v == dim:
			return
		dim = v
		_sync_flower_look()
		if _veil != null:
			_veil.queue_redraw()

var _back: Texture2D
var _front: Texture2D
var _front_off: Vector2 = Vector2.ZERO
var _atlas: Texture2D
var _parts_def: Array = []
var _parts: PartMotion
var _front_layer: _Front
var _flowers: Array[Sprite2D] = []
var _flower_ids: Array[String] = []
var _flower_crops: Array[Rect2] = []
var _veil: _Veil
var _frame: _Frame
var _focus: bool = false
var _laid: Vector2 = Vector2(-1.0, -1.0)
var _setup_step: int = 0
var _animated_parts: int = 0


class _Front:
	extends Control
	var art: SeasonCardArt

	func _draw() -> void:
		art._draw_front(self)


class _Veil:
	extends Control
	var art: SeasonCardArt

	func _draw() -> void:
		art._draw_veil(self)


class _Frame:
	extends Control
	var art: SeasonCardArt

	func _draw() -> void:
		art._draw_frame(self)


func _init() -> void:
	name = "SeasonCardArt"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_parts = PartMotion.new()
	_parts.name = "Parts"
	add_child(_parts)
	_front_layer = _Front.new()
	_front_layer.art = self
	_front_layer.name = "Front"
	_full(_front_layer)
	add_child(_front_layer)
	_veil = _Veil.new()
	_veil.art = self
	_veil.name = "Veil"
	_full(_veil)
	add_child(_veil)
	_frame = _Frame.new()
	_frame.art = self
	_frame.name = "Frame"
	_full(_frame)
	add_child(_frame)
	resized.connect(_on_resized)


func _ready() -> void:
	add_to_group(UiMotion.RM_GROUP)


func _full(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_FULL_RECT)


# --- gradnja (koraci ≤ 2,5 ms, pravilo 12) ---


## Teksture kartice (scena, atlas dijelova, 6 cvjetova) u pozadinskom threadu (BackgroundLoad,
## FlowerAssets.prefetch): dekodiranje PNG-a je bilo 6–25 ms po koraku gradnje u glavnom threadu.
## Stranica pita `loads_ready()` i tek onda zove `setup_step` (sad samo čvorovi, bez dekodiranja).
## `part` 0 = scena i atlas, 1 = cvijeće, -1 = sve (zahtjev košta ~0,5 ms po putanji: dva koraka gradnje).
func request_loads(p_season_id: String, part: int = -1) -> void:
	if p_season_id != season_id:
		season_id = p_season_id
		_setup_step = 0
	if part != 1:
		for path in _load_paths():
			if not ResourceLoader.has_cached(path) and ResourceLoader.exists(path) \
					and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				BackgroundLoad.request(path)
	if part != 0:
		FlowerAssets.prefetch(_picked_flowers(), 3)


## Sve teksture kartice su učitane (ili nisu ni tražene / ne postoje): setup_step ne čeka disk.
func loads_ready() -> bool:
	for path in _load_paths():
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	for fid in _picked_flowers():
		var fp := "%s%s_t3.svg" % [FlowerAssets.DIR, fid]
		if ResourceLoader.load_threaded_get_status(fp) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	return true


func _load_paths() -> Array[String]:
	var out: Array[String] = [SCENE_DIR + season_id + "/back.png", SCENE_DIR + season_id + "/front.png"]
	var row: Dictionary = motions().get(season_id, {})
	var atlas := str(row.get("atlas", ""))
	if not atlas.is_empty():
		out.append(atlas)
	return out


## 6 cvjetova kartice (spec § 3: Common, Common, Rare, Epic, Rare, Common) — redom FLOWER_ORDER.
func _picked_flowers() -> Array[String]:
	var out: Array[String] = []
	var def := SeasonCatalog.get_def(season_id)
	if def == null:
		return out
	var by_rarity := {1: [], 2: [], 3: []}
	for r in def.roster:
		var rar := clampi(int(r.get("rarity", 1)), 1, 3)
		(by_rarity[rar] as Array).append(str(r.get("id", "")))
	for pick in FLOWER_ORDER:
		var list: Array = by_rarity[int(pick[0])]
		out.append(str(list[int(pick[1])]) if int(pick[1]) < list.size() else "")
	return out


## Gradnja u koracima: vrati true kad je kartica spremna. Korak 0: tekstura scene; 1: dijelovi
## (atlas + mreža); 2: cvijeće. Poziva se iz pripreme Shopa (jedan korak po frejmu, poslije
## `loads_ready()`); bez toga (testovi, Shop van huba) dekodira odmah, kao prije.
func setup_step(p_season_id: String) -> bool:
	if p_season_id != season_id:
		season_id = p_season_id
		_setup_step = 0
	match _setup_step:
		0:
			_load_scene()
		1:
			_load_parts()
		2:
			_load_flowers()
		_:
			return true
	_setup_step += 1
	if _setup_step >= 3:
		_laid = Vector2(-1.0, -1.0)
		_on_resized()
		return true
	return false


## Sve odjednom (testovi, rezerva).
func setup(p_season_id: String) -> void:
	while not setup_step(p_season_id):
		pass


func is_ready() -> bool:
	return _setup_step >= 3


func _load_scene() -> void:
	_back = _tex(SCENE_DIR + season_id + "/back.png")
	_front = _tex(SCENE_DIR + season_id + "/front.png")
	var meta: Dictionary = _bake_items().get("season_scene/%s/front.png" % season_id, {})
	var off: Array = meta.get("offset", [0, 0])
	_front_off = Vector2(float(off[0]), float(off[1]))


func _load_parts() -> void:
	var row: Dictionary = motions().get(season_id, {})
	_parts_def = row.get("parts", [])
	_atlas = _tex(str(row.get("atlas", ""))) if not _parts_def.is_empty() else null


func _load_flowers() -> void:
	for s in _flowers:
		s.queue_free()
	_flowers.clear()
	_flower_ids.clear()
	_flower_crops.clear()
	var picked := _picked_flowers()
	for k in picked.size():
		var pick: Array = FLOWER_ORDER[k]
		var fid := picked[k]
		if fid.is_empty():
			continue
		var tex := FlowerAssets.get_texture(fid, 3)
		if tex == null:
			continue
		var sprite := PartMotion.make_sway_sprite(tex, Vector2.ZERO, fposmod(0.17 * float(k) + 0.31, 1.0))
		sprite.name = "Flower_%s" % fid
		sprite.set_meta(&"rarity", int(pick[0]))
		add_child(sprite)
		move_child(sprite, _veil.get_index())
		_flowers.append(sprite)
		_flower_ids.append(fid)
		_flower_crops.append(CampPlantDraw._crop_rect(tex))
	_sync_flower_look()


## Tekstura: iz pozadinskog učitavanja ako je tražena (request_loads), inače iz keša / diska.
static func _tex(path: String) -> Texture2D:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		return ResourceLoader.load_threaded_get(path) as Texture2D
	return load(path) as Texture2D


## Dijelovi kartica po sezoni (season_card_motions.json, piše ga pack_season_parts.py).
static func motions() -> Dictionary:
	if _motions.is_empty():
		var f := FileAccess.open(MOTIONS_PATH, FileAccess.READ)
		if f != null:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_motions = (d as Dictionary).get("seasons", {})
	return _motions


static func _bake_items() -> Dictionary:
	if _bake.is_empty():
		var f := FileAccess.open(BAKE_PATH, FileAccess.READ)
		if f != null:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_bake = (d as Dictionary).get("items", {})
	return _bake


# --- raspored ---


func _on_resized() -> void:
	if not is_ready() or size.x < 8.0 or size.y < 8.0 or size == _laid:
		return
	_laid = size
	_layout_parts()
	_layout_flowers()
	queue_redraw()
	_front_layer.queue_redraw()
	_veil.queue_redraw()
	_frame.queue_redraw()


## px rect-a po px scene (kadar 1016 px = širina recta).
func scene_k() -> float:
	return size.x / SCENE_PX.x


## Gdje je (0, 0) kadra scene u rectu (dno kadra = dno recta).
func scene_origin() -> Vector2:
	return Vector2(0.0, size.y - SCENE_PX.y * scene_k())


## Vidljivi vrh u jedinicama arta (sve iznad je odrezano).
func visible_top_units() -> float:
	return maxf(0.0, -scene_origin().y / scene_k()) / SCENE_SCALE


func _layout_parts() -> void:
	var top := visible_top_units()
	var parts: Array = []
	var regions: Array = []
	_animated_parts = 0
	for p0 in _parts_def:
		var p: Dictionary = (p0 as Dictionary).duplicate()
		var r: Array = p.get("region", [0, 0, 0, 0])
		var region := Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
		var kept := fit_part(p, region, top)
		if kept.is_empty():
			continue
		if not bool(kept["frozen"]):
			_animated_parts += 1
		parts.append(kept["part"])
		regions.append(kept["region"])
	var k := scene_k() * SCENE_SCALE
	var origin := scene_origin() - Vector2(CROP_X * k, 0.0)
	if parts.is_empty() or _atlas == null:
		_parts.visible = false
		return
	_parts.visible = true
	_parts.setup(parts, _atlas, regions, k, origin)
	_parts.set_still(not _focus)


## Dio u kadru od `top` (jedinice arta) do dna: {} = ne vidi se; inače {"part", "region", "frozen"}.
## Dio koji bi pokretom izašao iz kadra stoji (FROZEN / mirno), a dio koji vrh siječe se isiječe.
static func fit_part(p: Dictionary, region: Rect2, top: float) -> Dictionary:
	var kind := str(p.get("kind", "breathe"))
	var cx := float(p.get("cx", 0.0))
	var cy := float(p.get("cy", 0.0))
	var w := float(p.get("w", 0.0))
	var h := float(p.get("h", 0.0))
	var y0 := cy - h * 0.5
	var y1 := cy + h * 0.5
	if y1 <= top + 0.5:
		return {}
	var reach: Array = REACH.get(kind, [0.0, 0.0, 0.0, 0.0])
	if kind == "lantern":
		# Njihanje ±4° oko kačenja (vrh): bok ide najviše h · sin 4°.
		var sw := h * sin(deg_to_rad(4.0)) + 2.0
		reach = [sw, sw, 0.0, 2.0]
	elif kind == "rime":
		reach = [w * 0.06, w * 0.06, h * 0.06, h * 0.06]
	var inside := cx - w * 0.5 - float(reach[0]) >= CROP_X - 0.5 \
		and cx + w * 0.5 + float(reach[1]) <= CROP_X + ART_W + 0.5 \
		and y0 - float(reach[2]) >= top - 0.5 and y1 + float(reach[3]) <= ART_H + 0.5
	var frozen := false
	if not inside and kind not in ["breathe", "moon"]:
		frozen = true
		var fb: Array = FROZEN.get(kind, STATIC_BREATHE)
		p["kind"] = "breathe"
		p["a"] = fb[0]
		p["b"] = fb[1]
		p["sway"] = fb[2]
		p["rot"] = fb[3]
	if y0 < top:
		# Isijeci vrh (dio sad stoji ili se miče samo vodoravno / alfom).
		var cut := (top - y0) / maxf(0.001, h)
		region = Rect2(region.position.x, region.position.y + region.size.y * cut, region.size.x, region.size.y * (1.0 - cut))
		p["h"] = y1 - top
		p["cy"] = (top + y1) * 0.5
	return {"part": p, "region": region, "frozen": frozen}


func animated_part_count() -> int:
	return _animated_parts if _parts.visible else 0


func part_count() -> int:
	return _parts.part_count() if _parts.visible else 0


func _layout_flowers() -> void:
	var f0 := FLOWER_BIG if size.y > TALL_CARD else FLOWER_SMALL
	var base_y := size.y - FLOWER_BASE_UP
	for i in _flowers.size():
		var s := _flowers[i]
		var side := f0 * (FLOWER_EPIC if int(s.get_meta(&"rarity", 1)) >= 3 else 1.0)
		var crop := _flower_crops[i]
		var k := side / maxf(1.0, maxf(crop.size.x, crop.size.y))
		var tex_sz := s.texture.get_size()
		var x := FLOWER_XS[mini(i, FLOWER_XS.size() - 1)] * size.x
		# Dno-sredina isječka cvijeta na tački (x, base_y); njihanje ide oko dna teksture.
		var crop_base := Vector2(crop.position.x + crop.size.x * 0.5, crop.end.y)
		s.scale = Vector2(k, k)
		s.position = Vector2(x, base_y) - crop_base * k
		s.set_meta(&"side", side)
		s.set_meta(&"base", Vector2(x, base_y))
		s.visible = tex_sz.x > 0.0


func flower_count() -> int:
	return _flowers.size()


func flower_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for s in _flowers:
		var side := float(s.get_meta(&"side", 0.0))
		var b: Vector2 = s.get_meta(&"base", Vector2.ZERO)
		out.append(Rect2(b - Vector2(side * 0.5, side), Vector2(side, side)))
	return out


# --- fokus, Reduce motion ---


## Kartica u fokusu se miče (dijelovi + njihanje); ostale stoje.
func set_focus(on: bool) -> void:
	_focus = on
	_parts.set_still(not on)
	_sync_flower_look()


func is_focused() -> bool:
	return _focus


func is_moving() -> bool:
	return _focus and not UiMotion.on()


func on_reduce_motion_changed() -> void:
	_parts.sync_reduce_motion()
	_sync_flower_look()


func _sync_flower_look() -> void:
	var still := not _focus or UiMotion.on() or dim == "soon"
	for s in _flowers:
		PartMotion.set_sway_still(s, still)
		s.modulate = SILHOUETTE if dim == "soon" else Color.WHITE


func is_dark() -> bool:
	return DARK.has(season_id)


# --- crtanje ---


func _draw() -> void:
	if _back == null:
		draw_rect(Rect2(Vector2.ZERO, size), UiHomeField.MEADOW_GROUND.get(season_id, Color("e6f2db")))
		return
	_draw_scene_tex(self, _back, Vector2.ZERO, _back.get_size())


## Tekstura scene (pomak `off`, veličina `sz` u px kadra) u rect, odrezana na vrh recta.
func _draw_scene_tex(ci: CanvasItem, tex: Texture2D, off: Vector2, sz: Vector2) -> void:
	var k := scene_k()
	var o := scene_origin()
	var dest := Rect2(o + off * k, sz * k)
	if dest.end.y <= 0.0:
		return
	var src := Rect2(Vector2.ZERO, sz)
	if dest.position.y < 0.0:
		var cut := -dest.position.y / k
		src = Rect2(0.0, cut, sz.x, sz.y - cut)
		dest = Rect2(dest.position.x, 0.0, dest.size.x, dest.end.y)
	# Dno: kadar ne prelazi dno recta (poravnanje na 4 px dodaje providan red).
	if dest.end.y > size.y + 0.5:
		var extra := (dest.end.y - size.y) / k
		src.size.y -= extra
		dest.size.y = size.y - dest.position.y
	ci.draw_texture_rect_region(tex, dest, src)


func _draw_front(ci: CanvasItem) -> void:
	if _front != null:
		_draw_scene_tex(ci, _front, _front_off, _front.get_size())
	# Sjene cvijeća (iznad ruba scene, ispod cvjetova).
	var col := SHADOW_DARK if is_dark() else SHADOW_LIGHT
	if dim == "soon":
		return
	for s in _flowers:
		var side := float(s.get_meta(&"side", 0.0))
		var b: Vector2 = s.get_meta(&"base", Vector2.ZERO)
		var r := Rect2(Vector2(b.x - side * 0.38, b.y - FLOWER_SHADOW_H * 0.6), Vector2(side * 0.76, FLOWER_SHADOW_H))
		ci.draw_style_box(UiStage.box(col, roundi(FLOWER_SHADOW_H * 0.5)), r)


func _draw_veil(ci: CanvasItem) -> void:
	var r := Rect2(Vector2.ZERO, size)
	if is_dark():
		var hgt := size.y * VEIL_TOP_K
		var clear := Color(VEIL_TOP, 0.0)
		ci.draw_polygon(
			PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), Vector2(size.x, hgt), Vector2(0.0, hgt)]),
			PackedColorArray([VEIL_TOP, VEIL_TOP, clear, clear])
		)
	if dim == "chain":
		ci.draw_rect(r, DIM_CHAIN)
	elif dim == "soon":
		ci.draw_rect(r, DIM_SOON)


## Uglovi (maska u boji stranice — kartica nema clip_children) i rub preko umjetnosti.
func _draw_frame(ci: CanvasItem) -> void:
	var inner := Rect2(Vector2.ZERO, size)
	SeasonBackdrop.draw_corner_masks(ci, inner, maxf(0.0, radius - border), page_color)
	var outer := inner.grow(border)
	var edge := UiShopV2.box(Color.TRANSPARENT, roundi(radius), roundi(border))
	edge.draw_center = false
	ci.draw_style_box(edge, outer)

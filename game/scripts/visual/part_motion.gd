class_name PartMotion
extends MeshInstance2D

## Pokret dijelova arta redizajna (plan-ugradnje § 6.2, U0b; fps-budzet-godot § 9 pravila 1, 2, 13).
##
## Jedna statična mreža četvorouglova + vertex shader iz TIME (`shaders/redesign/part_motion.gdshader`):
## CPU po frejmu 0, jedan draw poziv bez obzira na broj dijelova. Parametri su u maloj RGBAF teksturi
## (4 texela po dijelu), slike dijelova u jednom atlasu (peče ga U5; `pack_atlas` za sliku iz koda).
## Reduce motion i „kartica nije u fokusu" su jedan uniform (`still`), bez obilaska čvorova.
## Shader je resurs (pravilo 13): materijal je po instanci (svoja tekstura parametara), shader je zajednički.
##
## Dio (Dictionary, jedinice arta; `k` = piksela po jedinici, `origin` = gdje je (0, 0) arta u pikselima):
##   kind  — Kind ili ime ("drift", "fall", … vidi KIND_BY_NAME)
##   cx, cy, w, h — centar i veličina dijela
##   sec   — period petlje (s); a, b, sway, rot — parametri vrste (kao FX tabela mockupa)
##   ph    — faza 0..1 (podrazumijevano iz indeksa i cy, kao bench); i — indeks u vrsti; n — broj oblaka
##   BREATHE: a = srednja alfa, b = amplituda, sway = period (s), rot = faza (rad)
## Uz U1 (kartica sezone: animira samo kartica u fokusu, ≤ 24 dijela) i U4 (scena stranice, hero).
##
## Njihanje cvijeta (pravilo 2) je drugi shader, na Sprite2D: `make_sway_sprite` / `sway_material`.

const SHADER: Shader = preload("res://shaders/redesign/part_motion.gdshader")
const SWAY_SHADER: Shader = preload("res://shaders/redesign/sway.gdshader")

## Vrste pokreta — kodovi su isti u shaderu (redesign_bench_kit.gd K).
enum Kind {
	DRIFT, FLUTTER, FALL, FLOAT, RISE, TWINKLE, STREAK,
	CLOUD, LANTERN, BREATHE, FOAM, RIPPLES, POND, SMOKE, METEOR, MOON, RIME,
}
const KIND_BY_NAME := {
	"drift": Kind.DRIFT, "flutter": Kind.FLUTTER, "fall": Kind.FALL, "float": Kind.FLOAT,
	"rise": Kind.RISE, "twinkle": Kind.TWINKLE, "streak": Kind.STREAK, "cloud": Kind.CLOUD,
	"lantern": Kind.LANTERN, "breathe": Kind.BREATHE, "foam": Kind.FOAM, "ripples": Kind.RIPPLES,
	"pond": Kind.POND, "smoke": Kind.SMOKE, "meteor": Kind.METEOR, "moon": Kind.MOON, "rime": Kind.RIME,
}
## Pravilo 1: GDScript koji svaki frejm piše transform košta ~35–50 µs po dijelu — dozvoljen samo
## do ovoliko dijelova. PartMotion nema tu granicu (CPU 0), ovo je za pozivaoca.
const GDSCRIPT_MAX_PARTS := 10
## Kapa iz speca Seasons: kartica u fokusu ≤ 24 dijela.
const CARD_MAX_PARTS := 24
## Najveći pomak dijela u jedinicama arta (FALL: 800) — rub za odsijecanje mreže.
const MOTION_REACH := 820.0
## Njihanje (UiSeasons.SWAY_*): ±3°, period 3 + (i % 5) · 0,5 s.
const SWAY_DEG := 3.0
const SWAY_SEC := 3.0
const SWAY_STEP := 0.5
## Materijal po fazi njihanja: faza se zaokruži na ovoliko koraka (najviše 2 × ovo materijala).
const SWAY_PHASE_BUCKETS := 16

static var _sway_shared: Dictionary = {}

var _mat: ShaderMaterial
var _part_count: int = 0
## Vlasnik traži mir (kartica nije u fokusu, pauza). Reduce motion se dodaje sam.
var _hold: bool = false
var _applied_still: float = -1.0


func _init() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	material = _mat


func _ready() -> void:
	add_to_group(UiMotion.RM_GROUP)
	visibility_changed.connect(sync_reduce_motion)
	sync_reduce_motion()


## Gradi mrežu i teksturu parametara — jednom, van frejma tapa (pravilo 6).
## `regions[i]` = Rect2 dijela i u pikselima `atlas`.
func setup(parts: Array, atlas: Texture2D, regions: Array, k: float = 1.0, origin: Vector2 = Vector2.ZERO) -> void:
	texture = atlas
	var built := build_mesh(parts, regions, Vector2(atlas.get_size()) if atlas != null else Vector2.ONE, k, origin)
	mesh = built["mesh"]
	_mat.set_shader_parameter("params", built["params"])
	_mat.set_shader_parameter("k", k)
	_part_count = parts.size()
	sync_reduce_motion()


## Kao setup, ali slike dijelova su u samim dijelovima (`"img": Image`) — atlas se spoji ovdje.
## Za art koji nije pečen unaprijed (rezerva, testovi); pečeni atlas (U5) ide kroz setup.
func setup_from_images(parts: Array, k: float = 1.0, origin: Vector2 = Vector2.ZERO) -> void:
	var images: Array = []
	for p in parts:
		images.append((p as Dictionary).get("img", null))
	var packed := pack_atlas(images)
	setup(parts, packed["tex"], packed["regions"], k, origin)


func part_count() -> int:
	return _part_count


func get_shader_material() -> ShaderMaterial:
	return _mat


## Mir po želji vlasnika (kartica van fokusa). Reduce motion drži mir i kad je ovo false.
func set_still(still: bool) -> void:
	_hold = still
	sync_reduce_motion()


## Da li dijelovi stoje (vlasnik ili Reduce motion).
func is_still() -> bool:
	return _hold or UiMotion.on()


## Uniform `still` prati vlasnika i Reduce motion. Zove se na pokazivanje, set_still i iz RM grupe.
func sync_reduce_motion() -> void:
	var v := 1.0 if is_still() else 0.0
	if v == _applied_still:
		return
	_applied_still = v
	_mat.set_shader_parameter("still", v)


func on_reduce_motion_changed() -> void:
	sync_reduce_motion()


## Mreža (ArrayMesh) i tekstura parametara (ImageTexture RGBAF, 4 × broj dijelova).
static func build_mesh(parts: Array, regions: Array, atlas_size: Vector2, k: float, origin: Vector2) -> Dictionary:
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var prm := Image.create(4, maxi(1, parts.size()), false, Image.FORMAT_RGBAF)
	var bounds := Rect2()
	var asz := Vector2(maxf(1.0, atlas_size.x), maxf(1.0, atlas_size.y))
	for pi in parts.size():
		var p: Dictionary = parts[pi]
		var rg: Rect2 = regions[pi] if pi < regions.size() and regions[pi] is Rect2 else Rect2()
		var cy := float(p.get("cy", 0.0))
		var c := origin + Vector2(float(p.get("cx", 0.0)), cy) * k
		bounds = Rect2(c, Vector2.ZERO) if pi == 0 else bounds.expand(c)
		var base := verts.size()
		for corner in 4:
			verts.append(c)
			uvs.append(Vector2(float(pi), float(corner)))
			cols.append(Color.WHITE)
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
		var i := int(p.get("i", pi))
		var ph := float(p.get("ph", fposmod(float(i) * 0.618 + cy / 720.0, 1.0)))
		var uv0 := rg.position / asz
		var uv1 := rg.end / asz
		prm.set_pixel(0, pi, Color(float(p.get("sec", 1.0)), float(p.get("a", 0.0)), float(p.get("b", 0.0)), float(p.get("sway", 0.0))))
		prm.set_pixel(1, pi, Color(float(p.get("rot", 0.0)), float(i), float(int(p.get("n", i))), cy))
		prm.set_pixel(2, pi, Color(uv0.x, uv0.y, uv1.x, uv1.y))
		prm.set_pixel(3, pi, Color(float(p.get("w", rg.size.x)), float(p.get("h", rg.size.y)), ph, float(kind_of(p))))
	var mesh := ArrayMesh.new()
	if not verts.is_empty():
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_INDEX] = idx
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		# U mirovanju je mreža tačka po dijelu: granice za odsijecanje = centri + najveći pomak.
		var g := bounds.grow(MOTION_REACH * k)
		mesh.custom_aabb = AABB(Vector3(g.position.x, g.position.y, -1.0), Vector3(g.size.x, g.size.y, 2.0))
	return {"mesh": mesh, "params": ImageTexture.create_from_image(prm)}


static func kind_of(p: Dictionary) -> int:
	var v: Variant = p.get("kind", Kind.DRIFT)
	if v is String or v is StringName:
		return int(KIND_BY_NAME.get(str(v).to_lower(), Kind.DRIFT))
	return clampi(int(v), 0, Kind.RIME)


## Polica-pakovanje slika u jedan atlas (red po red, 1 px razmaka). Vraća {"tex", "regions", "size"}.
## Prazna slika (null) dobija region 2 × 2 px.
static func pack_atlas(images: Array, max_w: int = 2048) -> Dictionary:
	var regions: Array = []
	regions.resize(images.size())
	var order: Array = range(images.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _img_size(images[a]).y > _img_size(images[b]).y)
	var x := 0
	var y := 0
	var row_h := 0
	var w_used := 0
	for i: int in order:
		var sz := _img_size(images[i])
		if x + sz.x > max_w:
			x = 0
			y += row_h + 1
			row_h = 0
		regions[i] = Rect2(x, y, sz.x, sz.y)
		x += sz.x + 1
		w_used = maxi(w_used, x)
		row_h = maxi(row_h, sz.y)
	var atlas := Image.create(maxi(4, w_used), maxi(4, y + row_h + 1), false, Image.FORMAT_RGBA8)
	for i in images.size():
		var img := images[i] as Image
		if img != null:
			if img.get_format() != Image.FORMAT_RGBA8:
				img = img.duplicate() as Image
				img.convert(Image.FORMAT_RGBA8)
			atlas.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((regions[i] as Rect2).position))
	return {"tex": ImageTexture.create_from_image(atlas), "regions": regions, "size": atlas.get_size()}


static func _img_size(img: Variant) -> Vector2i:
	return (img as Image).get_size() if img is Image else Vector2i(2, 2)


# ── Njihanje cvijeta (pravilo 2) ─────────────────────────────────────────────

## Zajednički materijal njihanja: `still` = Reduce motion / mir (dva materijala, zamjena `material`,
## ne materijal po cvijetu — pravilo 1). `phase` ≥ 0 = svoja faza (dva cvijeta na istom x); materijal
## po zaokruženoj fazi se dijeli (najviše 2 × SWAY_PHASE_BUCKETS).
static func sway_material(still: bool = false, phase: float = -1.0) -> ShaderMaterial:
	var bucket := -1
	if phase >= 0.0:
		bucket = int(floor(fposmod(phase, 1.0) * float(SWAY_PHASE_BUCKETS))) % SWAY_PHASE_BUCKETS
	var key := "%d:%d" % [bucket, 1 if still else 0]
	var hit: Variant = _sway_shared.get(key)
	if hit is ShaderMaterial:
		return hit
	var m := ShaderMaterial.new()
	m.shader = SWAY_SHADER
	m.set_shader_parameter("deg", SWAY_DEG)
	m.set_shader_parameter("base_sec", SWAY_SEC)
	m.set_shader_parameter("step_sec", SWAY_STEP)
	m.set_shader_parameter("still", 1.0 if still else 0.0)
	m.set_shader_parameter("phase", (float(bucket) + 0.5) / float(SWAY_PHASE_BUCKETS) if bucket >= 0 else -1.0)
	_sway_shared[key] = m
	return m


## Sprite2D koji se njiše oko dna: `base` = dno-sredina cvijeta (u prostoru roditelja).
## Reduce motion: miran materijal. `phase` kao u sway_material.
static func make_sway_sprite(tex: Texture2D, base: Vector2, phase: float = -1.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	var sz := tex.get_size() if tex != null else Vector2.ZERO
	s.position = base - Vector2(sz.x * 0.5, sz.y)
	s.material = sway_material(UiMotion.on(), phase)
	s.set_meta(&"sway_phase", phase)
	return s


## Promjena Reduce motiona / mira za sprite iz make_sway_sprite (samo zamjena materijala).
static func set_sway_still(sprite: CanvasItem, still: bool) -> void:
	if sprite == null:
		return
	sprite.material = sway_material(still, float(sprite.get_meta(&"sway_phase", -1.0)))

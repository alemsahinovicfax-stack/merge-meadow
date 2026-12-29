class_name CampPlantDraw
extends RefCounted

## Biljke u kamp gredicama — T1 sadnica, T2 cvijet, T3 crystal po tipu.

const CONFIG := preload("res://scripts/visual/seed_visual_config.gd")
const FLOWER_ASSETS := preload("res://scripts/visual/flower_assets.gd")

## Flower SVGs share one 256px canvas with the stem base at y=244; this rect
## lands that base on the procedural stem base (+26) at the same plant height.
const TEX_SIZE := 66.0
const TEX_TOP := -36.9

const SOIL := Color(0.42, 0.28, 0.18, 1.0)
const SOIL_EDGE := Color(0.32, 0.2, 0.12, 0.9)
## Album / chip fit — same math as collection_bloom_icon (Bug-029).
const FIT_REF_EXTENT := 28.0
const FIT_FRAC := 0.36
const _PROC_EXTENT_T1 := 45.0
const _PROC_EXTENT_T2 := 68.0
const _PROC_EXTENT_T3 := 60.0
const _PROC_CENTER_Y := -6.0

static var _crop_cache: Dictionary = {}
## "type|tier" → AtlasTexture odrezanog cvijeta (cropped_texture).
static var _cropped_tex: Dictionary = {}


static func draw_bed_soil(canvas: CanvasItem, rect: Rect2, selected: bool) -> void:
	canvas.draw_rect(rect, SOIL, true)
	canvas.draw_rect(rect, SOIL_EDGE, false, 3.0)
	if selected:
		canvas.draw_rect(rect.grow(4.0), Color(1.0, 1.0, 1.0, 0.85), false, 4.0)


static func draw_plant(canvas: CanvasItem, center: Vector2, type_id: String, tier: int) -> void:
	if tier <= 0:
		return
	var tex := FLOWER_ASSETS.get_texture(type_id, tier)
	if tex != null:
		canvas.draw_texture_rect(
			tex,
			Rect2(center + Vector2(-TEX_SIZE * 0.5, TEX_TOP), Vector2(TEX_SIZE, TEX_SIZE)),
			false
		)
		return
	if tier >= 3:
		_draw_crystal(canvas, center, type_id)
	elif tier == 2:
		_draw_bloom(canvas, center, type_id)
	else:
		_draw_sprout(canvas, center, type_id)


## Odrezan crtež: vidljivi piksel (alpha > 0) puni `box` po dužoj strani, centrirano.
## draw_fitted_plant (FIT_FRAC) ostaje samo za polje sezone bez kita.
static func draw_cropped_plant(
	canvas: CanvasItem, center: Vector2, type_id: String, tier: int, box: float
) -> void:
	if tier <= 0 or box < 8.0:
		return
	var tex := FLOWER_ASSETS.get_texture(type_id, tier)
	if tex == null:
		_draw_procedural_box(canvas, center, type_id, tier, box)
		return
	draw_cropped_texture(canvas, center, tex, box)


## Odrezan cvijet kao tekstura (isti odrez kao draw_cropped_plant) — za komade koji lete
## (build 24 #17, let cvijeta pri nadogradnji). null kad vrsta nema teksturu.
static func cropped_texture(type_id: String, tier: int) -> Texture2D:
	var key := "%s|%d" % [type_id, tier]
	if _cropped_tex.has(key):
		return _cropped_tex[key]
	var tex := FLOWER_ASSETS.get_texture(type_id, tier) if tier > 0 else null
	if tex == null:
		return null
	var a := AtlasTexture.new()
	a.atlas = tex
	a.region = _crop_rect(tex)
	_cropped_tex[key] = a
	return a


## Isti odrez za bilo koju teksturu (igra ili placeholder na Home kartici).
static func draw_cropped_texture(
	canvas: CanvasItem, center: Vector2, tex: Texture2D, box: float, modulate: Color = Color.WHITE
) -> void:
	if tex == null or box < 8.0:
		return
	var src := _crop_rect(tex)
	var longer := maxf(src.size.x, src.size.y)
	if longer < 1.0:
		return
	var scale := box / longer
	var dest_size := src.size * scale
	canvas.draw_texture_rect_region(tex, Rect2(center - dest_size * 0.5, dest_size), src, modulate)


static func _crop_rect(tex: Texture2D) -> Rect2:
	var key := tex.resource_path if not tex.resource_path.is_empty() else str(tex.get_instance_id())
	if _crop_cache.has(key):
		return _crop_cache[key]
	var rect := Rect2(Vector2.ZERO, tex.get_size())
	# Tabela (FlowerCropTable, generisana) prije svega: tex.get_image() čita teksturu nazad s
	# grafičke kartice — na telefonu zastoj pri prvom crtanju svake vrste cvijeta.
	var row: Variant = FlowerCropTable.TABLE.get(tex.resource_path)
	if row is Array and row.size() >= 6 and Vector2(row[4], row[5]) == tex.get_size():
		rect = Rect2(row[0], row[1], row[2], row[3])
		_crop_cache[key] = rect
		return rect
	var image := tex.get_image()
	if image != null:
		var used := image.get_used_rect()
		if used.size.x >= 1 and used.size.y >= 1:
			rect = Rect2(used)
	_crop_cache[key] = rect
	return rect


static func _draw_procedural_box(
	canvas: CanvasItem, center: Vector2, type_id: String, tier: int, box: float
) -> void:
	var extent := _PROC_EXTENT_T1
	if tier == 2:
		extent = _PROC_EXTENT_T2
	elif tier >= 3:
		extent = _PROC_EXTENT_T3
	var s := box / extent
	canvas.draw_set_transform(center - Vector2(0.0, _PROC_CENTER_Y * s), 0.0, Vector2(s, s))
	draw_plant(canvas, Vector2.ZERO, type_id, tier)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw_fitted_plant(
	canvas: CanvasItem,
	local_center: Vector2,
	type_id: String,
	tier: int,
	side: float,
	fit_frac: float = FIT_FRAC,
	y_nudge_frac: float = 0.02
) -> void:
	if side < 8.0:
		return
	var s := (side * fit_frac) / FIT_REF_EXTENT
	canvas.draw_set_transform(
		local_center + Vector2(0.0, side * y_nudge_frac),
		0.0,
		Vector2(s, s)
	)
	draw_plant(canvas, Vector2.ZERO, type_id, tier)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _pal(type_id: String) -> Dictionary:
	return CONFIG.palette(type_id)


static func _draw_sprout(canvas: CanvasItem, center: Vector2, type_id: String) -> void:
	var pal := _pal(type_id)
	canvas.draw_line(center + Vector2(0.0, 8.0), center + Vector2(0.0, 22.0), CONFIG.STEM, 4.0)
	match type_id:
		"clover":
			canvas.draw_circle(center + Vector2(-8.0, 4.0), 7.0, CONFIG.LEAF)
			canvas.draw_circle(center + Vector2(8.0, 4.0), 7.0, CONFIG.LEAF)
			canvas.draw_circle(center + Vector2(0.0, -6.0), 7.0, CONFIG.LEAF)
		"daisy", "buttercup":
			canvas.draw_circle(center + Vector2(-6.0, 2.0), 5.0, pal.petal)
			canvas.draw_circle(center + Vector2(6.0, 2.0), 5.0, pal.petal)
			canvas.draw_circle(center + Vector2(0.0, -8.0), 6.0, pal.center)
		"tulip":
			canvas.draw_circle(center + Vector2(0.0, -4.0), 8.0, pal.seed)
		"sunflower":
			canvas.draw_circle(center + Vector2(0.0, -6.0), 9.0, pal.center)
			for i in 4:
				var a := float(i) / 4.0 * TAU
				canvas.draw_circle(center + Vector2(cos(a), sin(a)) * 10.0, 4.0, pal.petal)
		"pumpkin":
			canvas.draw_circle(center + Vector2(0.0, 0.0), 9.0, pal.seed)
			canvas.draw_line(center + Vector2(0.0, -10.0), center + Vector2(0.0, -4.0), CONFIG.STEM, 3.0)
		_:
			_draw_generic_sprout(canvas, center, pal, SeedCatalog.rarity(type_id))


## Rarity → kompleksnost (seeds-flowers-cd-brief.md §4), primijenjeno i na T1
## tako da rarity bude prepoznatljiv i prije nego cvijet dostigne bloom/crystal.
static func _draw_generic_sprout(canvas: CanvasItem, center: Vector2, pal: Dictionary, rarity: int) -> void:
	canvas.draw_circle(center + Vector2(0.0, -6.0), 6.0, pal.seed)
	if rarity >= 2:
		canvas.draw_circle(center + Vector2(-6.0, 1.0), 4.0, pal.seed.lightened(0.1))
		canvas.draw_circle(center + Vector2(6.0, 1.0), 4.0, pal.seed.lightened(0.1))
	if rarity >= 3:
		canvas.draw_circle(center + Vector2(0.0, -14.0), 3.5, pal.center)


static func _draw_bloom(canvas: CanvasItem, center: Vector2, type_id: String) -> void:
	var pal := _pal(type_id)
	canvas.draw_line(center + Vector2(0.0, 10.0), center + Vector2(0.0, 26.0), CONFIG.STEM, 5.0)
	match type_id:
		"clover":
			for offset in [Vector2(-14.0, -4.0), Vector2(14.0, -4.0), Vector2(0.0, -16.0)]:
				canvas.draw_circle(center + offset, 12.0, pal.petal)
			canvas.draw_circle(center + Vector2(0.0, -6.0), 8.0, pal.center)
		"daisy":
			for i in 8:
				var a := float(i) / 8.0 * TAU
				canvas.draw_circle(center + Vector2(cos(a), sin(a)) * 14.0 + Vector2(0, -6), 7.0, pal.petal)
			canvas.draw_circle(center + Vector2(0.0, -6.0), 9.0, pal.center)
		"buttercup":
			for i in 5:
				var a := float(i) / 5.0 * TAU - PI / 2.0
				canvas.draw_circle(center + Vector2(cos(a), sin(a)) * 13.0 + Vector2(0, -4), 8.0, pal.petal)
			canvas.draw_circle(center + Vector2(0.0, -4.0), 7.0, pal.center)
		"tulip":
			canvas.draw_circle(center + Vector2(0.0, -6.0), 14.0, pal.petal)
			canvas.draw_circle(center + Vector2(-9.0, 0.0), 9.0, pal.petal.darkened(0.06))
			canvas.draw_circle(center + Vector2(9.0, 0.0), 9.0, pal.petal.darkened(0.06))
		"sunflower":
			for i in 10:
				var a := float(i) / 10.0 * TAU
				canvas.draw_circle(center + Vector2(cos(a), sin(a)) * 16.0 + Vector2(0, -8), 5.0, pal.petal)
			canvas.draw_circle(center + Vector2(0.0, -8.0), 11.0, pal.center)
		"pumpkin":
			canvas.draw_circle(center + Vector2(0.0, -2.0), 16.0, pal.petal)
			canvas.draw_line(center + Vector2(0.0, -20.0), center + Vector2(0.0, -8.0), CONFIG.STEM, 4.0)
			canvas.draw_circle(center + Vector2(0.0, -22.0), 5.0, CONFIG.LEAF)
		_:
			_draw_generic_bloom(canvas, center, pal, SeedCatalog.rarity(type_id))


static func _draw_generic_bloom(canvas: CanvasItem, center: Vector2, pal: Dictionary, rarity: int) -> void:
	var petal_count := 5
	var radius := 13.0
	if rarity >= 2:
		petal_count = 7
	if rarity >= 3:
		petal_count = 10
		radius = 15.0
	for i in petal_count:
		var a := float(i) / petal_count * TAU
		var petal_color: Color = pal.petal
		if rarity >= 2 and i % 2 == 1:
			petal_color = pal.petal.lightened(0.14)
		canvas.draw_circle(center + Vector2(cos(a), sin(a)) * radius + Vector2(0, -6), 7.0, petal_color)
	canvas.draw_circle(center + Vector2(0.0, -6.0), 8.0, pal.center)
	if rarity >= 3:
		for i in petal_count:
			var a := float(i) / petal_count * TAU + (PI / petal_count)
			canvas.draw_circle(
				center + Vector2(cos(a), sin(a)) * (radius + 7.0) + Vector2(0, -6),
				4.0,
				pal.petal.darkened(0.12)
			)


static func _draw_crystal(canvas: CanvasItem, center: Vector2, type_id: String) -> void:
	var crystal: Color = _pal(type_id).crystal
	canvas.draw_line(center + Vector2(0.0, 12.0), center + Vector2(0.0, 28.0), CONFIG.STEM, 5.0)
	for offset in [Vector2(-16.0, -6.0), Vector2(16.0, -6.0), Vector2(0.0, -18.0), Vector2(0.0, 6.0)]:
		canvas.draw_circle(center + offset, 10.0, crystal)
	canvas.draw_circle(center + Vector2(0.0, -8.0), 10.0, Color(1.0, 0.95, 0.75, 1.0))
	canvas.draw_arc(center + Vector2(0.0, -8.0), 14.0, 0.0, TAU, 24, crystal.lightened(0.2), 3.0)
	if SeedCatalog.rarity(type_id) >= 3:
		for offset in [Vector2(-20.0, -18.0), Vector2(20.0, -18.0), Vector2(0.0, 14.0)]:
			canvas.draw_circle(center + offset, 3.0, Color(1.0, 1.0, 1.0, 0.85))

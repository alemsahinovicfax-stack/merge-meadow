class_name ArenaChipDraw
extends RefCounted

## Crtez sjemenke u Areni — dijele ga ArenaSeedChip i ArenaVacuumFly.
## Smjer B (design_handoff_merge_arena): rim + tamni well; T1 krug, T2 zaobljen kvadrat
## s unutrasnjim prstenom. FIX-TEL-8d: boja rima = raritet (UiPalette plava / ljubičasta /
## zlatna), bez isprekidanog prstena i bez teksta — raritet je samo boja, tier je oblik + crtež.
## Arena v2: SeedBase — tamni prsten 4 px ispod rima (pravilo dvostrukog ruba), crta se prvi.

const PLANT_DRAW := preload("res://scripts/visual/camp_plant_draw.gd")

const CHOMP_SIZE := 54.0

enum Ring { NONE, PULSE, PARTNER, MERGE }


static func draw_chip(
	canvas: CanvasItem,
	center: Vector2,
	type_id: String,
	tier: int,
	rarity: int,
	ring: int = Ring.NONE,
	ring_alpha: float = 1.0,
	dragging: bool = false,
	chomp: bool = false
) -> void:
	if tier >= 3:
		draw_flower(canvas, center, type_id, 3, UiArena.FLOWER_SIZE_T3)
		return
	var side := ArenaSeedChip.CHIP_RADIUS * 2.0
	var rect := Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side))
	# Osnova je jedna tekstura iz ArenaChipBake (perf 2026-10-09); prije baka — StyleBoxovi.
	var baked := ArenaChipBake.get_base(tier, rarity, dragging)
	if baked != null:
		canvas.draw_texture(baked, rect.position - ArenaChipBake.origin())
	else:
		draw_base(canvas, rect, tier, rarity, dragging)
	var box := UiArena.FLOWER_SIZE_T2 if tier == 2 else UiArena.FLOWER_SIZE_T1
	draw_flower(canvas, center, type_id, tier, box)
	if chomp:
		_draw_chomp(canvas, rect)
	# Hint ide iznad rima: inace cream pojede 2 px kojima prsten prelazi rub.
	_draw_ring(canvas, rect, tier, UiArena.chip_corner_radius(tier), ring, ring_alpha)


## Sve ispod cvijeta: SeedBase, sjena, rim (boja rariteta), well i T2 hairline.
## ArenaChipBake ovo iscrta jednom po varijanti.
static func draw_base(canvas: CanvasItem, rect: Rect2, tier: int, rarity: int, dragging: bool) -> void:
	var drop := UiArena.CHIP_SHADOW_OFFSET_DRAG if dragging else UiArena.CHIP_SHADOW_OFFSET
	canvas.draw_style_box(UiArena.chip_base_style(tier), rect.grow(UiArenaV2.SEED_BASE_W))
	canvas.draw_style_box(
		UiArena.chip_shadow_style(tier, dragging), Rect2(rect.position + Vector2(0.0, drop), rect.size)
	)
	canvas.draw_style_box(UiArena.chip_rim_style(tier, rarity), rect)
	canvas.draw_style_box(UiArena.chip_well_style(tier), rect.grow(-UiArena.chip_well_inset(tier)))
	if tier == 2:
		canvas.draw_style_box(UiArena.chip_hairline_style(rarity), rect.grow(-UiArena.T2_HAIRLINE_INSET))


## Samo prsten (pulse / partner / merge) oko sjemenke u `center` — ArenaSeedChip ga crta u
## zasebnom sloju, pa puls mijenja samo modulate, a ne crtež sjemenke.
static func draw_ring(canvas: CanvasItem, center: Vector2, tier: int, ring: int, alpha: float = 1.0) -> void:
	if tier >= 3 or ring == Ring.NONE:
		return
	var side := ArenaSeedChip.CHIP_RADIUS * 2.0
	var rect := Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side))
	_draw_ring(canvas, rect, tier, UiArena.chip_corner_radius(tier), ring, alpha)


## Cvijet u kutiji `box`: odrezan SVG (vidljivi crtež puni dužu stranu) ili proceduralni fallback.
static func draw_flower(canvas: CanvasItem, center: Vector2, type_id: String, tier: int, box: float) -> void:
	PLANT_DRAW.draw_cropped_plant(canvas, center, type_id, tier, box)


static func _draw_ring(
	canvas: CanvasItem, rect: Rect2, tier: int, corner: float, ring: int, alpha: float
) -> void:
	match ring:
		Ring.PULSE:
			# StyleBox rub je unutar recta: grow 10 + širina 12 = vanjski r 77, unutrašnji r 65.
			_draw_hint_ring(canvas, rect, corner, UiArena.HINT_PULSE_OUT, UiArena.HINT_PULSE_W, alpha)
		Ring.PARTNER:
			_draw_hint_ring(canvas, rect, corner, UiArena.HINT_PARTNER_OUT, UiArena.HINT_PARTNER_W, alpha)
		Ring.MERGE:
			canvas.draw_style_box(
				UiArena.ring_style(999.0, 10.0, Color(UiArena.FLASH, 0.55 * alpha)), rect.grow(26.0)
			)


## Prsten „spoji me" (FIX-TEL-8d): krem-bijeli, s tankim ink obrubom spolja — ne zlatni (zlatna je
## raritet 3). Ink je tanka traka odmah izvan krema (bez preklapanja — puls mijenja modulate, pa
## preklop ne bi smio potamniti krem); oba su StyleBox prstena bez punjenja.
static func _draw_hint_ring(
	canvas: CanvasItem, rect: Rect2, corner: float, grow: float, width: float, alpha: float
) -> void:
	var ink_w := UiArena.HINT_RING_INK_W
	canvas.draw_style_box(
		UiArena.ring_style(corner + grow + ink_w, ink_w, Color(UiArena.HINT_RING_INK, alpha * UiArena.HINT_RING_INK.a)),
		rect.grow(grow + ink_w)
	)
	canvas.draw_style_box(
		UiArena.ring_style(corner + grow, width, Color(UiArena.HINT_RING, alpha)), rect.grow(grow)
	)


## Zagriz — roze klin na desnom gornjem rubu dok ga Muncher jede.
static func _draw_chomp(canvas: CanvasItem, rect: Rect2) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = UiArena.MOUTH
	s.border_color = UiArena.MOUTH_EDGE
	s.set_border_width_all(3)
	var r := int(CHOMP_SIZE * 0.5)
	s.corner_radius_top_left = r
	s.corner_radius_bottom_left = r
	s.corner_radius_bottom_right = r
	s.corner_radius_top_right = 0
	s.corner_detail = 12
	var pos := Vector2(rect.end.x + 4.0 - CHOMP_SIZE, rect.position.y + 30.0)
	canvas.draw_style_box(s, Rect2(pos, Vector2(CHOMP_SIZE, CHOMP_SIZE)))

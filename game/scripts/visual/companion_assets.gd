class_name CompanionAssets
extends RefCounted

## Mali portreti pratioca koji se crtaju u _draw (Ormar: dugme „ko trči") i rezerva kad
## rig Pipa nema atlas. Build 22 P13: Pip = glava novog dizajna (UiPip.hud_texture, nošeni
## skin, i Sir Pip), ne više stari pip_idle.svg / proceduralni zec. Mochi ostaje crtež.

const MOCHI_DRAW := preload("res://scripts/visual/mochi_draw.gd")


## Rezerva u runu (PipVisual kad atlas riga ne uspije): glava Pipa centrirana na (0, 0),
## veličine okvira × scale (run_scale → 112 px).
static func draw_run(canvas: CanvasItem, companion_id: String, scale: float = 1.0) -> void:
	if companion_id == CompanionConfig.ID_MOCHI:
		MOCHI_DRAW.draw_mochi(canvas, Vector2.ZERO, scale)
		return
	_draw_pip_head(canvas, Vector2.ZERO, CompanionConfig.SOURCE_FRAME_SIZE * scale)


static func draw_portrait(canvas: CanvasItem, companion_id: String, center: Vector2, side: float) -> void:
	if companion_id == CompanionConfig.ID_MOCHI:
		MOCHI_DRAW.draw_mochi(canvas, center, side / 56.0)
		return
	_draw_pip_head(canvas, center, side)


static func _draw_pip_head(canvas: CanvasItem, center: Vector2, side: float) -> void:
	var tex := UiPip.hud_texture(UiPip.equipped_skin_key())
	if tex == null:
		return
	canvas.draw_texture_rect(tex, Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side)), false)

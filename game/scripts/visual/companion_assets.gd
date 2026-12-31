class_name CompanionAssets
extends RefCounted

## Rezerva kad rig Pipa nema atlas: glava Pipa crtana u _draw. Build 22 P13: glava novog
## dizajna (UiPip.hud_texture, nošeni skin, i Sir Pip), ne više stari pip_idle.svg / proceduralni zec.


## Rezerva u runu (PipVisual kad atlas riga ne uspije): glava Pipa centrirana na (0, 0),
## veličine okvira × scale (run_scale → 112 px).
static func draw_run(canvas: CanvasItem, scale: float = 1.0) -> void:
	_draw_pip_head(canvas, Vector2.ZERO, CompanionConfig.SOURCE_FRAME_SIZE * scale)


static func _draw_pip_head(canvas: CanvasItem, center: Vector2, side: float) -> void:
	var tex := UiPip.hud_texture(UiPip.equipped_skin_key())
	if tex == null:
		return
	canvas.draw_texture_rect(tex, Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side)), false)

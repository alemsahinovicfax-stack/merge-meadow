class_name AlbumOrnaments
extends Control

## Build 24 (kozmetika 2): ukras u četiri ugla okvira Albuma — prešane latice (Pressed Petals)
## ili zvjezdane tačke (Night Sky). Vrsta dolazi iz look.ornament opremljene stavke
## (CosmeticCatalog.get_album_ornament). Crta se jednom (_draw), bez animacije i bez dodira.
## Art: res://assets/ui/album/orn_<vrsta>.svg (48 × 48, lijevi gornji ugao; ostali uglovi su
## zrcaljeni). Claude Design ga može zamijeniti fajlom istog imena i veličine.

const DIR := "res://assets/ui/album/orn_%s.svg"
## Veličina ukrasa u Albumu (px stranice 1080) i razmak od ivice stranice.
const SIZE := 72.0
const INSET := 4.0

static var _tex: Dictionary = {}

var kind: String = "":
	set(v):
		if kind == v:
			return
		kind = v
		visible = not kind.is_empty()
		queue_redraw()


static func texture_for(p_kind: String) -> Texture2D:
	if p_kind.is_empty():
		return null
	if _tex.has(p_kind):
		return _tex[p_kind] as Texture2D
	var path := DIR % p_kind
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_tex[p_kind] = tex
	return tex


## Četiri ugla `rect` (ukras veličine `px`, `inset` od ivice); desni / donji su zrcaljeni.
static func draw_corners(ci: CanvasItem, tex: Texture2D, rect: Rect2, px: float, inset: float) -> void:
	if tex == null:
		return
	var corners := [
		[rect.position + Vector2(inset, inset), Vector2(1, 1)],
		[Vector2(rect.end.x - inset, rect.position.y + inset), Vector2(-1, 1)],
		[Vector2(rect.position.x + inset, rect.end.y - inset), Vector2(1, -1)],
		[rect.end - Vector2(inset, inset), Vector2(-1, -1)],
	]
	for c in corners:
		ci.draw_set_transform(c[0] as Vector2, 0.0, c[1] as Vector2)
		ci.draw_texture_rect(tex, Rect2(Vector2.ZERO, Vector2(px, px)), false)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = not kind.is_empty()
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_corners(self, texture_for(kind), Rect2(Vector2.ZERO, size), SIZE, INSET)

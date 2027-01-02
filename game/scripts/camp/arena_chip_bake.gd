class_name ArenaChipBake
extends Node

## Osnova sjemenke u Areni (SeedBase, sjena, rim, well, T2 hairline) je 4–5
## StyleBoxFlat s AA rubom: ~0,6 ms CPU po crtanju (perf 2026-10-09 — posle mergea se prekrta
## ~25 sjemenki ≈ 16 ms i frejm ispadne). Ovaj čvor svaku varijantu (tier × raritet × drag, 12 ih
## je; FIX-TEL-8d: rim je u boji rariteta 1..3, ranije samo mythic da / ne)
## iscrta jednom u SubViewport i sačuva kao ImageTexture; ArenaChipDraw onda crta jednu teksturu.
## Keš je statičan (cijela sesija igre). Dok bake ne završi, crta se stari put (isti izgled).

const PAD := 12.0                                   # SeedBase 4 + rezerva (bez crtica od 8d)
const DROP := UiArena.CHIP_SHADOW_OFFSET_DRAG      # najdublja sjena (drag) ide ispod recta
const VARIANTS := 12

static var _cache: Dictionary = {}
static var _baking: bool = false
## Broj zadnjeg pokrenutog bakea (review N-10): stariji baker koji se vrati u stablo izađe umjesto
## da peče uporedo s novim, i ne dira _baking novog.
static var _gen: int = 0

var _my_gen: int = 0


static func key(tier: int, rarity: int, dragging: bool) -> String:
	return "%d_%d_%s" % [tier, clampi(rarity, 1, 3), dragging]


static func get_base(tier: int, rarity: int, dragging: bool) -> Texture2D:
	return _cache.get(key(tier, rarity, dragging)) as Texture2D


## Gornji lijevi ugao teksture = rect sjemenke − origin().
static func origin() -> Vector2:
	return Vector2(PAD, PAD)


static func is_ready() -> bool:
	return _cache.size() >= VARIANTS


## Pokreće bake ispod `host` (Arena), ako već nije gotov ili u toku.
static func ensure(host: Node) -> void:
	if is_ready() or _baking or host == null:
		return
	var baker := ArenaChipBake.new()
	baker.name = "ChipBake"
	# Arena stranica van ekrana ima PROCESS_MODE_DISABLED — bake ide i tada.
	baker.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(baker)
	baker.bake()


## Jedna varijanta po frejmu (12 frejmova, svaki ~1 readback) — pri otvaranju Arene, ne u igri.
## FPS b24 (greske-katalog #190): počinje frejm POSLIJE poziva — Arena u frejmu poziva gradi
## vreću, Munchera, combo i Auto Merge (~22 ms), a sam SubViewport je 10–18 ms; prvo crtanje je
## frejm poslije viewporta. Crtanje i čitanje su isti kao ranije (jedan viewport iste veličine —
## mreža svih 12 u jednom viewportu bi bila ±1 u nekoliko bajtova, druga projekcija).
func bake() -> void:
	_gen += 1
	_my_gen = _gen
	_baking = true
	await get_tree().process_frame
	if not _still_current():
		return
	var side := ArenaSeedChip.CHIP_RADIUS * 2.0
	var vp := SubViewport.new()
	vp.name = "BakeViewport"
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.size = Vector2i(ceili(side + PAD * 2.0), ceili(side + PAD * 2.0 + DROP))
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var painter := _Painter.new()
	painter.size = Vector2(vp.size)
	vp.add_child(painter)
	add_child(vp)
	await get_tree().process_frame
	if not _still_current():
		return
	for tier in [1, 2]:
		for rarity in [1, 2, 3]:
			for dragging in [false, true]:
				painter.variant = [tier, rarity, dragging]
				painter.queue_redraw()
				vp.render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
				if not _still_current():
					return
				var img := vp.get_texture().get_image()
				if img != null and not img.is_empty():
					_cache[key(tier, rarity, dragging)] = ImageTexture.create_from_image(img)
	_baking = false
	queue_free()


## Poslije svakog awaita: true ako ovaj bake i dalje peče. Noviji bake ga je zamijenio → ovaj
## baker se ukloni (N-10). Van stabla → stane (zastavicu je već spustio _exit_tree).
func _still_current() -> bool:
	if _my_gen != _gen:
		queue_free()
		return false
	if not is_inside_tree():
		_baking = false
		return false
	return true


## Baker oslobođen usred pečenja (hub zatvoren): sljedeći ensure počinje iznova umjesto da
## _baking ostane true cijelu sesiju (tada se sjemenke crtaju starim, sporijim putem).
## Samo zadnji pokrenuti bake: stari baker koji izlazi ne spušta zastavicu novom (N-10).
func _exit_tree() -> void:
	if _my_gen == _gen and _baking and not is_ready():
		_baking = false


class _Painter:
	extends Control

	var variant: Array = [1, 1, false]

	func _draw() -> void:
		var side := ArenaSeedChip.CHIP_RADIUS * 2.0
		var rect := Rect2(ArenaChipBake.origin(), Vector2(side, side))
		ArenaChipDraw.draw_base(self, rect, int(variant[0]), int(variant[1]), bool(variant[2]))

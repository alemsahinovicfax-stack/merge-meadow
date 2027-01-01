class_name WardrobeAlbumStage
extends Control

## Ormar · bina Albuma (redizajn 2027-01, mockup `.wd-desk` / `.wd-book`): stranica novog Journala (U4)
## na zelenom stolu, u okviru koji igrač nosi (JournalFrameStyle: papir, traka, pečeni uglovi, pločica
## „Bloom Album" s brojem) i 3 × 3 ćelije s prvim cvjetovima iz Albuma igrača (nepoznati = „?").
## Ranije su na tom mjestu bile apstraktne trake (garderoba.md § 1, tačka 10). Mirno: nema _process.
## Okvir bine (radius 64, rub 6, uglovi u boji panela) kao bina u Looksu.

const CELLS := 9
const CORNER := 104.0
## Stranica u punoj veličini (bina 21:9 / 20:9). Niža bina (16:9, ~425) crta istu stranicu umanjenu
## (draw_set_transform), da pločica, broj i ćelije ne ulete jedno u drugo.
const REF_PAGE_H := 700.0

var frame_id: String = ""
var panel_fill: Color = UiShopV2.CREAM

var _style: JournalFrameStyle
var _corner: Texture2D
var _cells: Array[Dictionary] = []
var _found: int = 0
var _total: int = 0
## Slike cvjetova stižu iz pozadine (FlowerAssets.peek_texture, U4-c): crtanje se ponovi najviše ovoliko frejmova.
var _waits: int = 0
const MAX_WAITS := 90
## Transformacija stranice u ovom _draw (ishodište na bini, umanjenje).
var _origin: Vector2 = Vector2.ZERO
var _sc: float = 1.0


func _init() -> void:
	name = "AlbumStage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_frame(id: String) -> void:
	frame_id = id
	_style = JournalFrameStyle.for_item(id)
	var path := _style.corner_path()
	_corner = load(path) as Texture2D if _style.band_w > 0.0 and UiJournal.res_exists(path) else null
	_read_album()
	_waits = 0
	queue_redraw()


func found_text() -> String:
	return "%d / %d" % [_found, _total]


## Cvjetovi iz Albuma igrača (redom kataloga): prvih 9 za ćelije, broj nađenih za pločicu.
func _read_album() -> void:
	_cells.clear()
	_found = 0
	var entries := GameState.get_collection_journal_entries()
	_total = entries.size()
	for e in entries:
		var seen := str(e.get("state", "locked")) != "locked"
		if seen:
			_found += 1
		if _cells.size() < CELLS:
			_cells.append({"type": str(e.get("type_id", "")), "tier": maxi(1, int(e.get("display_tier", 1))), "seen": seen})


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	if _style == null or size.x < 8.0:
		return
	var full := Rect2(Vector2.ZERO, size)
	draw_rect(full, UiWardrobe.ALBUM_BG)
	var top := clampf(size.y * 0.14, 64.0, 120.0)
	var bottom := clampf(size.y * 0.05, 24.0, 40.0)
	var ph := size.y - top - bottom
	var sc := minf(1.0, ph / REF_PAGE_H)
	var pw := minf(size.x - 120.0, ph * 0.86)
	var origin := Vector2((size.x - pw) * 0.5, top)
	_origin = origin
	_sc = sc
	# Sve ispod je u jedinicama stranice pune veličine; transformacija je umanji na binu.
	draw_set_transform(origin, 0.0, Vector2(sc, sc))
	pw /= sc
	ph /= sc
	var page := Rect2(Vector2.ZERO, Vector2(pw, ph))
	# Sjena stranice + papir + traka okvira (isto kao _Frame u collection_journal: ivica pa traka).
	draw_style_box(UiStage.box(Color(0.0, 0.0, 0.0, 0.25), 40), Rect2(page.position + Vector2(0.0, 12.0), page.size))
	draw_style_box(UiStage.box(_style.paper, 40, 4, UiShopV2.INK), page)
	if _style.band_w > 0.0:
		var band := page.grow(-JournalFrameStyle.BAND_INSET)
		draw_style_box(UiJournal.band_style(_style.band_edge, 40, 3.0 + _style.band_w + 4.0), band.grow(JournalFrameStyle.EDGE_W))
		draw_style_box(UiJournal.band_style(_style.band, 36, _style.band_w), band)
	var pad := _style.pad() + 16.0
	# Pločica „Bloom Album" s trakom-oznakom i brojem nađenih.
	var plaque := Rect2(page.position + Vector2(pad, pad), Vector2(minf(pw - pad * 2.0 - 120.0, 420.0), 74.0))
	draw_style_box(UiStage.box(_style.plaque, 20, 3, _style.plaque_edge), plaque)
	draw_rect(Rect2(plaque.position + Vector2(18.0, -8.0), Vector2(22.0, plaque.size.y + 16.0)), _style.ribbon)
	var ink := _style.plaque_ink
	_text(900, 38.0, "Bloom Album", Vector2(plaque.position.x + 58.0, plaque.get_center().y - 19.0), ink)
	var n := found_text()
	var nw := UiHomeV3.text_w(900, 34, n)
	_text(900, 34.0, n, Vector2(page.end.x - pad - nw, plaque.get_center().y - 17.0), UiShopV2.INK_SUB)
	# 3 × 3 ćelije.
	var grid := Rect2(Vector2(page.position.x + pad, plaque.end.y + 28.0), Vector2(pw - pad * 2.0, page.end.y - pad - plaque.end.y - 28.0))
	var gap := 18.0
	var cw := (grid.size.x - gap * 2.0) / 3.0
	var ch := (grid.size.y - gap * 2.0) / 3.0
	for i in CELLS:
		var cell := Rect2(grid.position + Vector2(float(i % 3) * (cw + gap), float(i / 3) * (ch + gap)), Vector2(cw, ch))
		var c: Dictionary = _cells[i] if i < _cells.size() else {"seen": false}
		var seen := bool(c.get("seen", false))
		draw_style_box(UiStage.box(_style.well if seen else _style.paper, 18, 3, Color(UiShopV2.INK, 0.25 if seen else 0.14)), cell)
		if seen:
			var tex := FlowerAssets.peek_texture(str(c["type"]), int(c["tier"]))
			if tex != null:
				var s := minf(cw, ch) * 0.78
				var k := s / maxf(1.0, maxf(tex.get_width(), tex.get_height()))
				var ts := Vector2(tex.get_size()) * k
				draw_texture_rect(tex, Rect2(cell.get_center() - ts * 0.5, ts), false)
			elif _waits < MAX_WAITS:
				_waits += 1
				queue_redraw.call_deferred()
		else:
			var q := "?"
			var qw := UiHomeV3.text_w(900, 44, q)
			_text(900, 44.0, q, cell.get_center() - Vector2(qw * 0.5, 22.0), Color(UiShopV2.INK, 0.3))
	if _corner != null:
		for i in 4:
			var flip := Vector2(-1.0 if i % 2 == 1 else 1.0, -1.0 if i >= 2 else 1.0)
			var at := Vector2(page.position.x if i % 2 == 0 else page.end.x, page.position.y if i < 2 else page.end.y)
			draw_set_transform(origin + at * sc, 0.0, flip * sc)
			draw_texture_rect(_corner, Rect2(Vector2.ZERO, Vector2(CORNER, CORNER)), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_frame()


## Tekst u jedinicama stranice. UiHomeV3.draw_text postavi svoju transformaciju i vrati IDENTITY, pa bi sve
## poslije njega (ćelije) ispalo neumanjeno (greske-katalog #504): ovdje je slovo veličine px × _sc, oštro.
func _text(weight: int, px: float, text: String, pos: Vector2, color: Color) -> void:
	var n := maxi(1, ceili(px * _sc - 0.001))
	var f := UiStage.font(weight, n, 1.0, 0.0)
	var k := px * _sc / float(n)
	draw_set_transform(_origin + pos * _sc, 0.0, Vector2(k, k))
	draw_string(f, Vector2(0.0, f.get_ascent(n)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, n, color)
	draw_set_transform(_origin, 0.0, Vector2(_sc, _sc))


## Okvir bine: uglovi u boji panela, pa rub tinte (kao ItemPreview._draw_frame / LookStagePip maska).
func _draw_frame() -> void:
	var rad := float(UiWardrobe.STAGE2_RADIUS)
	for c in 4:
		var corner := Vector2(0.0 if c % 3 == 0 else size.x, 0.0 if c < 2 else size.y)
		var center := Vector2(rad if corner.x == 0.0 else size.x - rad, rad if corner.y == 0.0 else size.y - rad)
		var a0 := [PI, PI * 1.5, 0.0, PI * 0.5][c] as float
		var pts := PackedVector2Array([corner])
		for s in 9:
			var a := a0 + PI * 0.5 * float(s) / 8.0
			pts.append(center + Vector2(cos(a), sin(a)) * (rad + 0.5))
		draw_colored_polygon(pts, panel_fill)
	var sb := UiStage.box(Color.TRANSPARENT, int(rad), UiWardrobe.STAGE2_BORDER, UiShopV2.INK)
	sb.draw_center = false
	draw_style_box(sb, Rect2(Vector2.ZERO, size))

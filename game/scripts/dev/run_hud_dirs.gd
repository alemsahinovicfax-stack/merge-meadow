extends RefCounted

## Build 22 P1 (izmjena 14): prototipi tri smjera Run HUD-a — SAMO za slike (run_hud_dirs_capture.gd).
## Isti elementi kao sada: level + traka težine, coini, sjeme, pauza, napredak (start, sredina, cilj,
## Pip), Endless sat / Pace / Best. Izabrani smjer se pravi u pravom HUD-u u P8.
##   A „Livadska traka“: jedna tamna providna traka gore + kratka vodoravna loza napretka ispod nje.
##   B „Naljepnice i loza“: obojene naljepnice (kao Home pločice) + kratak kolac s lozom i pupoljkom.
##   C „Kamenčići“: brojevi bez kutija + kratka kolona kamenčića (kao Level Path), Pip skače po njima.
##   D = naljepnice iz B + kamenčići iz C.

const INK := Color("#2D3436")
const CREAM := Color("#FFF8F0")
const MINT := Color("#A8E6CF")
const MINT_DEEP := Color("#5FBF98")
const PEACH := Color("#FFB88C")
const GOLD := Color("#FFD56B")
const PINK := Color("#FFCCD5")
const LEAF := Color("#7FC79B")
const WOOD := Color("#B8895A")
const WOOD_EDGE := Color("#7A5636")
const NIGHT := Color("#16261C")
const LOW_REMAINING := 0.17


static func apply(run: Node, dir_id: String, progress: float, endless: bool) -> void:
	var top := run.get_node_or_null("HUD/TopHud") as CanvasItem
	if top:
		top.visible = false
	var rail := run.get("progress_rail") as CanvasItem
	if rail:
		rail.visible = false
	var hud := run.get_node("HUD")
	var view: Vector2 = run.get_viewport().get_visible_rect().size
	var parts: Array[DirHud] = []
	match dir_id:
		"a":
			parts.append(DirA.new())
		"b":
			parts.append(DirB.new())
		"c":
			parts.append(DirC.new())
		_:
			var head := DirB.new()
			head.draw_rail = false
			var path := DirC.new()
			path.draw_header = false
			parts.append(head)
			parts.append(path)
	for h in parts:
		h.view = view
		h.progress = progress
		h.endless = endless
		h.size = view
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(h)


class DirHud:
	extends Control
	var view := Vector2(1080, 1920)
	var progress := 0.5
	var endless := false
	var draw_header := true
	var draw_rail := true
	var level := 12
	var coins := 23
	var seeds := 6
	var clock := "1:14"
	var pace := 2
	var best := "2:05"
	var font: Font = UiChrome.heavy_font(0.5)
	var coin_tex: Texture2D = UiAssets.get_chrome_icon("icon_coin")
	var seed_tex: Texture2D = UiAssets.get_chrome_icon("icon_seed")
	var pause_tex: Texture2D = load("res://assets/ui/run/icon_pause.svg") as Texture2D
	var flag_tex: Texture2D = load(RunProgressRail.FLAG_TEX) as Texture2D
	# P13: stari pip_idle.svg je obrisan — prototip crta glavu novog dizajna.
	var pip_tex: Texture2D = UiPip.hud_texture("classic")
	var band_tex: Texture2D = UiLevels.tag_tex(12)

	func low() -> bool:
		return not endless and 1.0 - progress <= LOW_REMAINING

	func box(rect: Rect2, fill: Color, radius: int, edge: Color = Color.TRANSPARENT, edge_w: int = 0,
			shadow: float = 0.0) -> void:
		var s := StyleBoxFlat.new()
		s.bg_color = fill
		s.set_corner_radius_all(radius)
		s.anti_aliasing = true
		if edge_w > 0:
			s.set_border_width_all(edge_w)
			s.border_color = edge
		if shadow > 0.0:
			s.shadow_color = Color(0.05, 0.09, 0.07, shadow)
			s.shadow_size = 10
			s.shadow_offset = Vector2(0, 6)
		draw_style_box(s, rect)

	func ring(c: Vector2, r: float, col: Color, w: float) -> void:
		draw_arc(c, r, 0.0, TAU, 64, col, w, true)

	func disc(c: Vector2, r: float, fill: Color, edge: Color = INK, edge_w: float = 4.0) -> void:
		draw_circle(c, r, fill, true, -1.0, true)
		if edge_w > 0.0:
			ring(c, r - edge_w * 0.5, edge, edge_w)

	func text(pos: Vector2, s: String, px: int, col: Color, outline: int = 0, outline_col: Color = INK,
			align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
		if outline > 0:
			draw_string_outline(font, pos, s, align, width, px, outline, outline_col)
		draw_string(font, pos, s, align, width, px, col)

	func text_w(s: String, px: int) -> float:
		return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

	func tex(t: Texture2D, rect: Rect2, mod := Color.WHITE) -> void:
		if t:
			draw_texture_rect(t, rect, false, mod)

	func tex_h(t: Texture2D, at: Vector2, h: float) -> float:
		if t == null:
			return 0.0
		var w := h * float(t.get_width()) / maxf(1.0, float(t.get_height()))
		draw_texture_rect(t, Rect2(at, Vector2(w, h)), false)
		return w

	func leaf(c: Vector2, length: float, angle: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 18:
			var t := float(i) / 17.0 * PI
			pts.append(Vector2(cos(t) * length * 0.5 - length * 0.5, sin(t) * length * 0.22))
		for i in range(17, -1, -1):
			var t := float(i) / 17.0 * PI
			pts.append(Vector2(cos(t) * length * 0.5 - length * 0.5, -sin(t) * length * 0.22))
		draw_set_transform(c, angle, Vector2.ONE)
		draw_colored_polygon(pts, col)
		draw_polyline(pts, INK, 2.5, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func pause_bars(c: Vector2, h: float, col: Color) -> void:
		var w := h * 0.26
		box(Rect2(c + Vector2(-w * 1.45, -h * 0.5), Vector2(w, h)), col, int(w * 0.5))
		box(Rect2(c + Vector2(w * 0.45, -h * 0.5), Vector2(w, h)), col, int(w * 0.5))

	func pip_head(c: Vector2, d: float, rim: Color = INK) -> void:
		disc(c, d * 0.5, CREAM, rim, 4.0)
		tex(pip_tex, Rect2(c - Vector2.ONE * d * 0.45, Vector2.ONE * d * 0.9))


## A — Livadska traka: jedna traka gore (tamna, providna), vodoravna loza napretka ispod.
class DirA:
	extends DirHud

	func _draw() -> void:
		var bar := Rect2(24, 40, view.x - 48, 156)
		box(bar, Color(NIGHT, 0.80), 44, Color(CREAM, 0.22), 3, 0.35)
		# Level / Endless.
		var lc := Vector2(104, 118)
		if endless:
			box(Rect2(48, 66, 308, 104), Color(MINT, 0.18), 52, Color(MINT, 0.6), 3)
			text(Vector2(70, 136), "∞", 54, MINT)
			text(Vector2(128, 140), clock, 54, CREAM)
			box(Rect2(250, 82, 92, 72), MINT, 36, INK, 3)
			text(Vector2(250, 132), "P%d" % pace, 34, INK, 0, INK, HORIZONTAL_ALIGNMENT_CENTER, 92)
		else:
			disc(lc, 60, MINT, INK, 4)
			text(lc + Vector2(-60, -14), "LEVEL", 20, INK, 0, INK, HORIZONTAL_ALIGNMENT_CENTER, 120)
			text(lc + Vector2(-60, 32), str(level), 54, INK, 0, INK, HORIZONTAL_ALIGNMENT_CENTER, 120)
			tex_h(band_tex, Vector2(180, 96), 46)
		# Coin / sjeme: bez kutija, svijetli broj na tamnoj traci.
		var cx := 500.0
		tex(coin_tex, Rect2(cx, 88, 60, 60))
		text(Vector2(cx + 72, 140), str(coins), 56, CREAM)
		var sx := 694.0
		tex(seed_tex, Rect2(sx, 86, 60, 62))
		text(Vector2(sx + 72, 140), str(seeds), 56, CREAM)
		if endless:
			text(Vector2(452, 186), "Best %s" % best, 26, Color(CREAM, 0.7))
		# Pauza: krug.
		var pc := Vector2(view.x - 106, 118)
		disc(pc, 54, MINT, INK, 4)
		pause_bars(pc, 44, INK)
		if endless:
			return
		# Loza napretka ispod trake: 0 lijevo → cilj desno.
		var x0 := 110.0
		var x1 := view.x - 150.0
		var y := 250.0
		box(Rect2(x0 - 18, y - 18, x1 - x0 + 36, 36), Color(NIGHT, 0.70), 18, Color(CREAM, 0.40), 3)
		var px := lerpf(x0, x1, progress)
		var fill := PEACH if low() else MINT
		box(Rect2(x0 - 12, y - 12, px - x0 + 12, 24), fill, 12, INK, 3)
		var step := 70.0
		var x := x0 + step * 0.5
		var i := 0
		while x < px - 30.0:
			leaf(Vector2(x, y + (-10 if i % 2 == 0 else 10)), 40, -0.7 if i % 2 == 0 else 0.7, LEAF)
			x += step
			i += 1
		# Start: humka zemlje.
		box(Rect2(x0 - 40, y - 16, 30, 32), Color("#8A6A46"), 12, INK, 3)
		# Sredina: mali cvijet.
		var mid := Vector2(lerpf(x0, x1, 0.5), y)
		for k in 5:
			draw_circle(mid + Vector2(10, 0).rotated(TAU * k / 5.0), 7, PINK)
		draw_circle(mid, 6, GOLD)
		# Cilj: zastavica na zlatnom disku na kraju loze.
		var goal := Vector2(x1 + 50, y)
		disc(goal, 38, GOLD if progress >= 0.999 else Color(NIGHT, 0.85), INK if progress >= 0.999 else Color(CREAM, 0.6), 4)
		tex(flag_tex, Rect2(goal + Vector2(-12, -40), Vector2(40, 60)))
		if low():
			ring(goal, 50, Color(PEACH, 0.95), 6)
		pip_head(Vector2(px, y), 88)


## B — Naljepnice i loza: obojene naljepnice s debelim rubom (kao pločice na Homeu) + kratak kolac.
class DirB:
	extends DirHud

	func sticker(rect: Rect2, fill: Color) -> void:
		box(Rect2(rect.position + Vector2(0, 6), rect.size), Color(INK, 0.9), 34)
		box(rect, fill, 34, INK, 4)
		box(Rect2(rect.position + Vector2(10, 8), Vector2(rect.size.x - 20, 14)), Color(1, 1, 1, 0.35), 7)

	func _draw() -> void:
		if draw_header:
			_header()
		if draw_rail and not endless:
			_rail()

	func _header() -> void:
		var y := 52.0
		if endless:
			sticker(Rect2(36, y, 380, 116), MINT)
			text(Vector2(60, y + 80), "∞ %s" % clock, 52, INK)
			box(Rect2(282, y + 24, 112, 66), CREAM, 33, INK, 3)
			text(Vector2(282, y + 72), "Pace %d" % pace, 28, INK, 0, INK, HORIZONTAL_ALIGNMENT_CENTER, 112)
		else:
			sticker(Rect2(36, y, 400, 116), MINT)
			tex(flag_tex, Rect2(58, y + 28, 38, 57))
			text(Vector2(106, y + 80), "Level %d" % level, 48, INK)
			tex_h(band_tex, Vector2(326, y + 38), 40)
		sticker(Rect2(468, y, 196, 116), GOLD)
		tex(coin_tex, Rect2(486, y + 28, 58, 58))
		text(Vector2(552, y + 80), str(coins), 54, INK)
		sticker(Rect2(684, y, 196, 116), Color("#CDEBC0"))
		tex(seed_tex, Rect2(702, y + 26, 58, 60))
		text(Vector2(770, y + 80), str(seeds), 54, INK)
		sticker(Rect2(view.x - 168, y, 128, 116), PINK)
		pause_bars(Vector2(view.x - 104, y + 58), 50, INK)
		if endless:
			text(Vector2(468, y + 160), "Best %s" % best, 30, CREAM, 8, INK)

	func _rail() -> void:
		# Kratak kolac s lozom: dno 880, vrh 300 (580 px umjesto 1400).
		var top := 330.0
		var bottom := 940.0
		var cx := 80.0
		box(Rect2(cx - 22, top, 44, bottom - top), WOOD, 22, INK, 4)
		draw_line(Vector2(cx - 8, top + 24), Vector2(cx - 8, bottom - 24), Color(1, 1, 1, 0.25), 6)
		var py := lerpf(bottom - 18, top + 18, progress)
		var vine := PEACH if low() else MINT_DEEP
		var pts := PackedVector2Array()
		var yy := bottom - 10.0
		while yy >= py:
			pts.append(Vector2(cx + sin(yy * 0.045) * 16.0, yy))
			yy -= 8.0
		if pts.size() > 1:
			draw_polyline(pts, INK, 15, true)
			draw_polyline(pts, vine, 9, true)
		var k := 0
		yy = bottom - 40.0
		while yy > py + 20.0:
			var side := -1.0 if k % 2 == 0 else 1.0
			leaf(Vector2(cx + sin(yy * 0.045) * 16.0, yy), 46, PI + 0.5 if side < 0 else -0.5, LEAF)
			yy -= 60.0
			k += 1
		# Sredina: čvor na kolcu.
		var mid_y := lerpf(bottom - 18, top + 18, 0.5)
		box(Rect2(cx - 22, mid_y - 6, 44, 12), WOOD_EDGE, 6)
		# Dno: humka zemlje. Vrh: pupoljak (cilj) koji se otvara pred kraj.
		box(Rect2(cx - 40, bottom - 4, 80, 30), Color("#8A6A46"), 15, INK, 3)
		var bud := Vector2(cx, top - 26)
		var open := clampf((progress - 0.75) / 0.25, 0.0, 1.0)
		for i in 5:
			var a := TAU * i / 5.0 - PI * 0.5
			var pc := bud + Vector2(0, -6) + Vector2(18 + 12 * open, 0).rotated(a)
			draw_circle(pc, 17 + 5 * open, INK)
			draw_circle(pc, 14 + 5 * open, PINK)
		draw_circle(bud + Vector2(0, -6), 15, GOLD)
		ring(bud + Vector2(0, -6), 15, INK, 3)
		if low():
			ring(bud + Vector2(0, -6), 44, Color(PEACH, 0.9), 5)
		pip_head(Vector2(cx, py), 96)


## C — Kamenčići: brojevi bez kutija (krem s tintom), traka sezone za level, kolona kamenčića lijevo.
class DirC:
	extends DirHud

	func ribbon(rect: Rect2, fill: Color) -> void:
		var r := rect
		var pts := PackedVector2Array([
			r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x - 26, r.position.y + r.size.y * 0.5),
			Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)])
		var sh := PackedVector2Array()
		for p in pts:
			sh.append(p + Vector2(0, 6))
		draw_colored_polygon(sh, Color(INK, 0.85))
		draw_colored_polygon(pts, fill)
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, INK, 4, true)

	func _draw() -> void:
		if draw_header:
			_header()
		if draw_rail and not endless:
			_rail()

	func _header() -> void:
		var y := 70.0
		if endless:
			ribbon(Rect2(0, y, 420, 104), MINT)
			text(Vector2(34, y + 72), "∞ %s" % clock, 52, INK)
			draw_circle(Vector2(348, y + 52), 34, CREAM)
			ring(Vector2(348, y + 52), 34, INK, 4)
			draw_arc(Vector2(348, y + 52), 26, -PI * 0.5, -PI * 0.5 + TAU * 0.6, 32, MINT_DEEP, 8, true)
			text(Vector2(314, y + 64), str(pace), 34, INK, 0, INK, HORIZONTAL_ALIGNMENT_CENTER, 68)
		else:
			ribbon(Rect2(0, y, 430, 104), MINT)
			tex(flag_tex, Rect2(30, y + 22, 38, 57))
			text(Vector2(80, y + 72), "Level %d" % level, 46, INK)
			tex_h(band_tex, Vector2(300, y + 32), 40)
		tex(coin_tex, Rect2(470, y + 16, 70, 70))
		text(Vector2(550, y + 76), str(coins), 62, CREAM, 14, INK)
		tex(seed_tex, Rect2(668, y + 14, 70, 72))
		text(Vector2(748, y + 76), str(seeds), 62, CREAM, 14, INK)
		var pc := Vector2(view.x - 96, y + 52)
		draw_circle(pc + Vector2(0, 5), 52, Color(INK, 0.8))
		disc(pc, 52, Color(NIGHT, 0.72), CREAM, 4)
		pause_bars(pc, 44, CREAM)
		if endless:
			text(Vector2(470, y + 132), "Best %s" % best, 32, CREAM, 10, INK)

	func _rail() -> void:
		# 9 kamenčića, 86 px razmak: dno 1060 → vrh 372 (690 px). Pređeni = mint, sljedeći = tamni.
		var n := 9
		var bottom := 1100.0
		var gap := 90.0
		var cx := 86.0
		var at := progress * float(n - 1)
		var cur := int(floor(at + 0.0001))
		for i in n:
			var c := Vector2(cx + (10.0 if i % 2 == 0 else -10.0), bottom - gap * i)
			var big := i == n - 1 or i == (n - 1) / 2
			var rx := 44.0 if big else 36.0
			var done := i <= cur
			var col := MINT if done else Color(CREAM, 0.30)
			if i == n - 1:
				col = GOLD if progress >= 0.999 else (PEACH if low() else Color(CREAM, 0.30))
			var pts := PackedVector2Array()
			var sh := PackedVector2Array()
			for k in 28:
				var a := TAU * k / 28.0
				pts.append(c + Vector2(cos(a) * rx, sin(a) * rx * 0.62))
				sh.append(c + Vector2(cos(a) * rx, sin(a) * rx * 0.62 + 7.0))
			draw_colored_polygon(sh, Color(INK, 0.75 if done else 0.35))
			draw_colored_polygon(pts, col)
			var closed := pts.duplicate()
			closed.append(pts[0])
			draw_polyline(closed, INK if done or i == n - 1 else Color(CREAM, 0.75), 4.0, true)
			if done:
				draw_colored_polygon(PackedVector2Array([c + Vector2(-rx * 0.5, -rx * 0.28), c + Vector2(rx * 0.1, -rx * 0.42),
					c + Vector2(rx * 0.2, -rx * 0.3), c + Vector2(-rx * 0.4, -rx * 0.16)]), Color(1, 1, 1, 0.45))
		tex(flag_tex, Rect2(cx - 6, bottom - gap * (n - 1) - 92, 44, 66))
		var frac := at - float(cur)
		var a0 := Vector2(cx + (10.0 if cur % 2 == 0 else -10.0), bottom - gap * cur)
		var nxt := mini(cur + 1, n - 1)
		var a1 := Vector2(cx + (10.0 if nxt % 2 == 0 else -10.0), bottom - gap * nxt)
		var hop := sin(frac * PI) * 26.0
		pip_head(a0.lerp(a1, frac) - Vector2(0, 34 + hop), 88)

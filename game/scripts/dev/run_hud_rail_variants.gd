extends RefCounted

## Build 22 P8 (izmjena 14): dvije varijante trake napretka SAMO za slike, za poređenje sa glavnim
## smjerom (kamenovi + Pip koji skače, RunProgressRail). Igra ih ne koristi.
##   b „Staza“: kratka zemljana staza koja vijuga nagore; Pip TRČI po njoj, iza njega ostaju tragovi
##     stopala; na vrhu isti cvijet kao u glavnom smjeru.
##   c „Maslačak“: Pip visi ispod maslačkovog padobrana i lebdi nagore uz isprekidanu liniju vjetra;
##     oblačići su kontrolne tačke (pređeni postaju mint); na vrhu cvijet.
## `phase` (0 … 1) = trenutak u ciklusu pokreta (za nizove frejmova).

const INK := Color("#2D3436")
const CREAM := Color("#FFF8F0")
const MINT := Color("#A8E6CF")
const MINT_DEEP := Color("#5FBF98")
const PEACH := Color("#FFB88C")
const GOLD := Color("#FFD56B")
const LEAF := Color("#7FC79B")
const LEAF_DEEP := Color("#4E9C6C")
const DIRT := Color("#C9A47A")
const DIRT_DEEP := Color("#8A6A46")
const PIP_FRAME := 100.0
const PIP_FEET := 238.0 / 256.0
const TOP := 330.0
const BOTTOM := 1120.0
const LOW_REMAINING := 0.17


static func apply(run: Node, variant: String, progress: float, phase: float) -> Control:
	var rail := run.get("progress_rail") as CanvasItem
	if rail:
		rail.visible = false
	var hud := run.get_node("HUD/TopHud")
	var v: Base = RunPath.new() if variant == "b" else Dandelion.new()
	v.progress = progress
	v.phase = phase
	v.position = UiRun.RAIL_RECT.position
	v.size = Vector2(300, 1300)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(v)
	hud.move_child(v, 0)
	return v


class Base:
	extends Control
	var progress := 0.5
	var phase := 0.0
	# P13: stari pip_idle.svg je obrisan — prototip crta glavu novog dizajna.
	var pip_tex: Texture2D = UiPip.hud_texture(UiPip.equipped_skin_key())

	func low() -> bool:
		return 1.0 - progress < LOW_REMAINING

	func pip(feet: Vector2, scale_xy: Vector2, angle: float = 0.0, alpha: float = 1.0) -> void:
		draw_set_transform(feet, angle, scale_xy)
		if pip_tex:
			draw_texture_rect(pip_tex, Rect2(-PIP_FRAME * 0.5, -PIP_FRAME * PIP_FEET, PIP_FRAME, PIP_FRAME), false,
				Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func flower(c: Vector2, open: float) -> void:
		draw_line(c + Vector2(0, 70), c + Vector2(0, 10), INK, 9.0, true)
		draw_line(c + Vector2(0, 70), c + Vector2(0, 10), LEAF_DEEP, 5.0, true)
		var r := 30.0
		if open <= 0.01:
			draw_circle(c + Vector2(0, -6), 18.0, INK)
			draw_circle(c + Vector2(0, -6), 15.0, PEACH)
			draw_circle(c + Vector2(0, 4), 15.0, INK)
			draw_circle(c + Vector2(0, 4), 12.0, LEAF)
			return
		for i in 5:
			var a := TAU * float(i) / 5.0 - PI * 0.5
			draw_circle(c + Vector2(cos(a), sin(a)) * r * (0.25 + 0.55 * open), r * (0.45 + 0.45 * open) + 3.0, INK)
		for i in 5:
			var a := TAU * float(i) / 5.0 - PI * 0.5
			draw_circle(c + Vector2(cos(a), sin(a)) * r * (0.25 + 0.55 * open), r * (0.45 + 0.45 * open), PEACH)
		draw_circle(c, r * 0.42 + 3.0, INK)
		draw_circle(c, r * 0.42, GOLD)


## b — zemljana staza, Pip trči, tragovi iza.
class RunPath:
	extends Base

	func path_at(u: float) -> Vector2:
		var y := lerpf(BOTTOM, TOP + 90.0, u)
		return Vector2(80.0 + sin(u * TAU * 1.6) * 22.0, y) - Vector2(24, 200)

	func _draw() -> void:
		var pts := PackedVector2Array()
		for i in 61:
			pts.append(path_at(float(i) / 60.0))
		draw_polyline(pts, INK, 40.0, true)
		draw_polyline(pts, DIRT, 32.0, true)
		draw_polyline(pts, Color(1, 1, 1, 0.18), 8.0, true)
		# Rubovi staze: travke.
		for i in 14:
			var p := path_at(float(i) / 13.0)
			var s := -1.0 if i % 2 == 0 else 1.0
			draw_line(p + Vector2(22 * s, 0), p + Vector2(28 * s, -12), LEAF_DEEP, 3.0, true)
		# Tragovi stopala iza Pipa (pređeni dio).
		var steps := int(progress * 30.0)
		for i in steps:
			var u := float(i) / 30.0
			var p := path_at(u)
			var s := -1.0 if i % 2 == 0 else 1.0
			draw_set_transform(p + Vector2(7 * s, 0), 0.0, Vector2(1.0, 0.7))
			draw_circle(Vector2.ZERO, 5.5, DIRT_DEEP)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Pola puta: kamen-oznaka; cilj: cvijet.
		var mid := path_at(0.5)
		draw_circle(mid + Vector2(34, 0), 9.0, INK)
		draw_circle(mid + Vector2(34, 0), 6.0, MINT if progress >= 0.5 else CREAM)
		flower(path_at(1.0) - Vector2(0, 80), 1.0 if low() else 0.0)
		# Pip trči: bob, nagib, squash pri dodiru tla (2 koraka po ciklusu).
		var feet := path_at(progress)
		var step := absf(sin(phase * TAU))
		var bob := step * 12.0
		var contact := 1.0 - step
		var lean := sin(phase * TAU) * 0.10
		pip(feet - Vector2(0, bob), Vector2(1.0 + 0.10 * contact, 1.0 - 0.10 * contact), lean)
		if contact > 0.8:
			draw_circle(feet + Vector2(-18, -2), 6.0 * contact, Color("#E8DCC8"))
			draw_circle(feet + Vector2(16, -4), 5.0 * contact, Color("#E8DCC8"))


## c — maslačak: Pip lebdi pod padobranom, oblačići su kontrolne tačke.
class Dandelion:
	extends Base

	func line_at(u: float) -> Vector2:
		var y := lerpf(BOTTOM, TOP + 120.0, u)
		return Vector2(80.0 + sin(u * TAU * 1.2 + 0.6) * 18.0, y) - Vector2(24, 200)

	func _draw() -> void:
		# Isprekidana linija vjetra.
		for i in 40:
			if i % 2 == 1:
				continue
			var a := line_at(float(i) / 40.0)
			var b := line_at(float(i + 1) / 40.0)
			draw_line(a, b, Color(CREAM, 0.7), 5.0, true)
		# Oblačići (8 kontrolnih tačaka).
		for i in 8:
			var u := float(i + 1) / 9.0
			var c := line_at(u) + Vector2(30.0 if i % 2 == 0 else -30.0, 0)
			var done := progress >= u
			var col := MINT if done else Color(CREAM, 0.55)
			for k in 3:
				draw_circle(c + Vector2(-12 + 12 * k, -4 if k == 1 else 0), 13.0 if k == 1 else 10.0, INK)
			for k in 3:
				draw_circle(c + Vector2(-12 + 12 * k, -4 if k == 1 else 0), 10.0 if k == 1 else 7.5, col)
		flower(line_at(1.0) - Vector2(0, 90), 1.0 if low() else 0.0)
		# Pip pod maslačkom: lagano se njiše.
		var at := line_at(progress)
		var sway := sin(phase * TAU) * 0.12
		var bob := sin(phase * TAU * 2.0) * 4.0
		var feet := at + Vector2(0, 40 + bob)
		var top := feet + Vector2(0, -150).rotated(sway)
		# Konci.
		draw_line(feet + Vector2(-16, -80).rotated(sway), top + Vector2(-26, 8), Color(INK, 0.6), 2.0, true)
		draw_line(feet + Vector2(16, -80).rotated(sway), top + Vector2(26, 8), Color(INK, 0.6), 2.0, true)
		# Padobran maslačka: zrake + bijele pahuljice.
		for i in 13:
			var a := PI + PI * float(i) / 12.0
			var tip := top + Vector2(cos(a), sin(a) * 0.8) * 40.0
			draw_line(top, tip, Color(INK, 0.55), 2.0, true)
			draw_circle(tip, 7.0, Color(INK, 0.5))
			draw_circle(tip, 5.5, CREAM)
		draw_circle(top, 6.0, DIRT_DEEP)
		pip(feet, Vector2.ONE, sway * 0.6)

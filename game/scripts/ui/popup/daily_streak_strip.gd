class_name DailyStreakStrip
extends Control

## Build 23 (G2): traka niza od 7 dana u prozoru „Daily gift" (main_menu). Ćelija po danu: broj
## dana gore, coini dole. Uzeti dani ove sedmice = MINT + kvačica, `current` = zlatna (dan koji
## je upravo uzet), budući = bijeli; 7. dan ima tamniji rub i iskricu (rijetko sjeme).
## Prozor „Tomorrow" (`done`): i današnji dan je uzet (kvačica), a sutrašnji je blijedo zlatan
## („up_next"); poslije 7. dana su svi uzeti (sutra kreće dan 1).
## Bez teksta o vremenu (bez odbrojavanja, Pillar 2).
## Plan: docs/06-production/build-23/G2-G4-dnevni-pokloni.md.

const W := 880.0
const H := 158.0
const GAP := 12.0
const RADIUS := 26
const DAY_PX := 46
const COIN_PX := 30
const COIN_ICON := 30.0

## Dan 1…7 koji je istaknut (zlatni); dani prije njega su uzeti ove sedmice.
var current: int = 1
## true = prozor „Tomorrow": `current` je danas već uzet.
var done: bool = false

var _coin_tex: Texture2D = null


func _init() -> void:
	custom_minimum_size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(day: int, p_done: bool = false) -> DailyStreakStrip:
	current = clampi(day, 1, DailyGiftDomain.LADDER.size())
	done = p_done
	queue_redraw()
	return self


## "taken" / "current" / "up_next" / "next" za dan 1…7 (testovi i crtež).
func cell_state(day: int) -> String:
	if done:
		if day <= current:
			return "taken"
		return "up_next" if day == current + 1 else "next"
	if day == current:
		return "current"
	if day < current:
		return "taken"
	return "next"


func cell_rect(day: int) -> Rect2:
	var n := DailyGiftDomain.LADDER.size()
	var cw := (size.x - GAP * float(n - 1)) / float(n)
	return Rect2(Vector2((day - 1) * (cw + GAP), 0.0), Vector2(cw, size.y))


func _draw() -> void:
	if _coin_tex == null:
		_coin_tex = UiPopups.icon("icon_coin")
	for day in range(1, DailyGiftDomain.LADDER.size() + 1):
		_draw_cell(day)


func _draw_cell(day: int) -> void:
	var r := cell_rect(day)
	var state := cell_state(day)
	var reward := DailyGiftDomain.ladder_reward(day - 1)
	var big := bool(reward.get("rare", false))
	var fill := UiPopups.WARM_WHITE
	var border := 3
	var edge := UiPopups.OUTLINE
	match state:
		"taken":
			fill = UiPopups.MINT
		"current":
			fill = UiPopups.COIN_GOLD
			border = 5
		"up_next":
			fill = UiPopups.COIN_GOLD.lerp(UiPopups.WARM_WHITE, 0.55)
			border = 5
	if big and state == "next":
		fill = UiPopups.ACTIVE_RIM
		edge = UiPopups.STAR_INK
		border = 4
	var sb := UiPopups._box(fill, RADIUS, border, edge)
	if state == "current":
		UiPopups._hard_shadow(sb, 6, UiPopups.DROP)
	draw_style_box(sb, r)
	var ink := UiPopups.OUTLINE
	# Broj dana (ili kvačica kad je uzet i nije današnji).
	var top := Rect2(r.position + Vector2(0, 14), Vector2(r.size.x, DAY_PX + 6))
	if state == "taken":
		_draw_check(Rect2(top.get_center() - Vector2(24, 22), Vector2(48, 44)))
	else:
		UiPopups.draw_text_centered(self, 900, DAY_PX, str(day), top, ink)
	# Coini dolje: ikona + broj, centrirano.
	var txt := str(int(reward.get("coins", 0)))
	var tw := UiPopups.text_w(900, COIN_PX, txt)
	var total := COIN_ICON + 6.0 + tw
	var y := r.end.y - 22.0 - COIN_PX
	var x := r.position.x + (r.size.x - total) * 0.5
	if _coin_tex != null:
		draw_texture_rect(_coin_tex, Rect2(Vector2(x, y), Vector2(COIN_ICON, COIN_ICON)), false)
	UiPopups.draw_text(self, 900, COIN_PX, txt, Vector2(x + COIN_ICON + 6.0, y), ink)
	if big:
		_draw_sparkle(r.position + Vector2(r.size.x - 20.0, 20.0), 13.0)


## Kvačica (✓) linijama — font nema garantovan glif.
func _draw_check(box: Rect2) -> void:
	var pts := PackedVector2Array([
		box.position + Vector2(box.size.x * 0.08, box.size.y * 0.55),
		box.position + Vector2(box.size.x * 0.40, box.size.y * 0.88),
		box.position + Vector2(box.size.x * 0.94, box.size.y * 0.12),
	])
	draw_polyline(pts, UiPopups.OUTLINE, 9.0, true)


## Iskrica s 4 kraka (7. dan = rijetko sjeme) — zlatna s ink rubom.
func _draw_sparkle(c: Vector2, rad: float) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var a := -PI * 0.5 + i * PI / 4.0
		var rr := rad if i % 2 == 0 else rad * 0.38
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, UiPopups.COIN_GOLD)
	pts.append(pts[0])
	draw_polyline(pts, UiPopups.OUTLINE, 3.0, true)
